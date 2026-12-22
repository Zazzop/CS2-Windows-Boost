<#
  Applies the Aggressive profile for real, restores it, and compares the PC before and after.
  Then the same for the power plan switch, the optional entries and a backup made by the first release.
  Only for throwaway machines: it refuses to run outside CI.
#>
$ErrorActionPreference = 'Stop'
if ($env:CI -ne 'true') { throw 'This test changes Windows for real. It only runs in CI.' }
# GitHub sets this to Stop for the whole session. A user has Continue, and modules see the global value.
$global:ErrorActionPreference = 'Continue'
trap { $global:ErrorActionPreference = 'Stop'; break }   # a failure still has to fail the job

$root = Split-Path $PSScriptRoot -Parent
$optimize = Join-Path $root 'Optimize.ps1'
Import-Module (Join-Path $root 'src\CS2Boost.psm1') -Force
$state = Join-Path $env:LOCALAPPDATA 'CS2Boost\state.json'
$highPerformance = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
$durations = [ordered]@{}

function Measure-Step([string]$Name, [scriptblock]$Do) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    & $Do
    $durations[$Name] = $clock.Elapsed.TotalSeconds
}
function Get-Plan { [regex]::Match((powercfg /getactivescheme), '[0-9a-fA-F-]{36}').Value }
function Get-Snapshot {
    $snap = [ordered]@{}
    foreach ($t in Get-Tweaks -Profile All) {
        $key = Get-Item -LiteralPath $t.Path -ErrorAction SilentlyContinue
        $snap[$t.Id] = if ($key -and $key.GetValueNames() -contains $t.Name) { "$($key.GetValueKind($t.Name)):$($key.GetValue($t.Name))" } else { 'absent' }
    }
    foreach ($t in Get-ScheduledTask) { $snap["task|$($t.TaskPath)$($t.TaskName)"] = [string]($t.State -ne 'Disabled') }
    $snap['power plan'] = Get-Plan
    $snap
}
function Compare-Snapshot($A, $B) { @($A.Keys | Where-Object { $A[$_] -ne $B[$_] }) }
function Assert-Restored($Before, [string]$What) {
    $after = Get-Snapshot
    $left = @(Compare-Snapshot $Before $after)
    foreach ($k in $left) { Write-Host "NOT RESTORED $k : $($Before[$k]) -> $($after[$k])" }
    if ($left.Count) { throw "$($left.Count) entries differ after Restore ($What)" }
    if ((Test-Path $state) -or (Test-Path "$state.bak")) { throw "Restore left entries in the backup ($What)" }
}

Write-Host '--- Read only'
Measure-Step 'Status' { & $optimize -Status }
if (@(& $optimize -List).Count -lt 60) { throw 'The list is incomplete' }
$before = Get-Snapshot
Measure-Step 'Preview' { & $optimize -Profile Aggressive -DryRun }
if (Compare-Snapshot $before (Get-Snapshot)) { throw 'The dry run changed something' }
if (Test-Path $state) { throw 'The dry run wrote a backup' }

Write-Host '--- Both profiles leave the power plan and the retired entries alone'
$retired = @(Get-Tweaks -Profile Retired | ForEach-Object { $_.Id }) + @((Get-Manifest).RetiredTasks | ForEach-Object { "task|$_" }) + @(Get-Tweaks -Profile Optional | ForEach-Object { $_.Id })
foreach ($profile in 'Safe', 'Aggressive') {
    Measure-Step "Apply $profile" { & $optimize -Profile $profile }
    $changed = @(Compare-Snapshot $before (Get-Snapshot))
    Write-Host "Changed: $($changed.Count)"
    if ($changed -contains 'power plan') { throw "The $profile profile switched the power plan" }
    $wrong = @($changed | Where-Object { $retired -contains $_ })
    if ($wrong.Count) { throw "The $profile profile changed $($wrong -join ', ')" }
}
if ($changed.Count -lt 20) { throw 'Apply changed fewer entries than expected' }

Write-Host '--- A second run keeps the first originals'
$first = [IO.File]::ReadAllText($state)
Measure-Step 'Apply again' { & $optimize -Profile Aggressive }
if ([IO.File]::ReadAllText($state) -ne $first) { throw 'The second run rewrote the backup' }

Measure-Step 'Restore' { & $optimize -Restore }
Assert-Restored $before 'profiles'

Write-Host '--- Power plan: only on request, and back again'
powercfg /setactive $balanced
& $optimize -PowerPlan
if (Get-CimInstance Win32_Battery) { Write-Host 'This machine reports a battery, so the plan stays' }
elseif ((Get-Plan) -ne $highPerformance) { throw 'The -PowerPlan switch did not switch the plan' }
& $optimize -Restore
if ((Get-Plan) -ne $balanced) { throw 'Restore did not bring the power plan back' }
powercfg /setactive $before['power plan']
Assert-Restored $before 'power plan'

Write-Host '--- Optional entries'
& $optimize -Optional svc.WerSvc, bg.wer, priv.consumer
if (@(Compare-Snapshot $before (Get-Snapshot)) -notcontains 'bg.wer') { throw 'The optional entry was not applied' }
& $optimize -Restore
Assert-Restored $before 'optional entries'

Write-Host '--- A backup of the first release, with entries this version no longer makes'
$appraiser = '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
$sticky = 'HKCU:\Control Panel\Accessibility\StickyKeys'
$search = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'
$stickyBefore = (Get-ItemProperty $sticky -ErrorAction SilentlyContinue).Flags
$cortanaBefore = (Get-ItemProperty $search -ErrorAction SilentlyContinue).AllowCortana   # GitHub's image has it
if (-not (Test-Path $sticky)) { New-Item $sticky -Force | Out-Null }
if (-not (Test-Path $search)) { New-Item $search -Force | Out-Null }
$old = @(
    [pscustomobject]@{ Id = 'power.plan'; Path = ''; Name = ''; Existed = $true; Value = $balanced; Kind = '' }
    [pscustomobject]@{ Id = 'keys.sticky'; Path = $sticky; Name = 'Flags'; Existed = $true; Value = '511'; Kind = 'String' }
    [pscustomobject]@{ Id = 'ui.cortana'; Path = $search; Name = 'AllowCortana'; Existed = $false; Value = $null; Kind = $null }
    [pscustomobject]@{ Id = 'task|\Microsoft\Windows\NoSuchFolder\NoSuchTask'; Path = ''; Name = ''; Existed = $true; Value = ''; Kind = '' }
)
$hasAppraiser = $before["task|$appraiser"] -eq 'True'
if ($hasAppraiser) {
    $old += [pscustomobject]@{ Id = "task|$appraiser"; Path = ''; Name = ''; Existed = $true; Value = ''; Kind = '' }
    Disable-ScheduledTask -TaskPath '\Microsoft\Windows\Application Experience\' -TaskName 'Microsoft Compatibility Appraiser' | Out-Null
} else { Write-Host 'This Windows has no enabled Compatibility Appraiser task, so that part is not tested here' }
powercfg /setactive $highPerformance
New-ItemProperty $sticky -Name Flags -PropertyType String -Value '506' -Force | Out-Null
New-ItemProperty $search -Name AllowCortana -PropertyType DWord -Value 0 -Force | Out-Null
New-Item -ItemType Directory (Split-Path $state) -Force | Out-Null
ConvertTo-Json -InputObject $old -Depth 4 | Set-Content -LiteralPath $state -Encoding UTF8   # exactly how it wrote it
& $optimize -RestoreOutdated
if ((Get-Plan) -ne $balanced) { throw 'The old power plan did not come back' }
if ((Get-ItemProperty $sticky).Flags -ne '511') { throw 'Sticky Keys did not come back' }
if ((Get-Item $search).GetValueNames() -contains 'AllowCortana') { throw 'A retired policy is still there' }
if ($hasAppraiser -and (Get-ScheduledTask -TaskPath '\Microsoft\Windows\Application Experience\' -TaskName 'Microsoft Compatibility Appraiser').State -eq 'Disabled') { throw 'The Compatibility Appraiser is still disabled' }
& $optimize -Profile Safe
if ((Get-ItemProperty $sticky).Flags -ne '511') { throw 'Apply switched Sticky Keys off for someone who uses it' }
& $optimize -Restore
$kept = @([IO.File]::ReadAllText($state) | ConvertFrom-Json | ForEach-Object { $_ })
if ($kept.Count -ne 1 -or $kept[0].Id -notlike '*NoSuchTask') { throw "Only the unknown entry should stay in the backup, found: $(@($kept | ForEach-Object { $_.Id }) -join ', ')" }
Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
if ($null -eq $stickyBefore) { Remove-ItemProperty $sticky -Name Flags } else { Set-ItemProperty $sticky -Name Flags -Value $stickyBefore }
if ($null -ne $cortanaBefore) { New-ItemProperty $search -Name AllowCortana -PropertyType DWord -Value $cortanaBefore -Force | Out-Null }
powercfg /setactive $before['power plan']
Assert-Restored $before 'old backup'

Write-Host "`nDurations"
foreach ($k in $durations.Keys) { Write-Host ('  {0,-18} {1,6:N1} s' -f $k, $durations[$k]) }
Write-Host 'Round trip clean.' -ForegroundColor Green
