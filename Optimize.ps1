<#
.SYNOPSIS
  Windows debloat and tuning for CS2. FACEIT compatible: never changes VBS, Memory Integrity,
  Secure Boot, TPM, IOMMU, Defender or Windows Update. Changes no CS2 setting either.
.EXAMPLE
  .\Optimize.ps1                              # interactive menu
  .\Optimize.ps1 -Profile Safe -DryRun        # preview, changes nothing
  .\Optimize.ps1 -Profile Aggressive
  .\Optimize.ps1 -PowerPlan                   # High performance power plan: only when you ask for it
  .\Optimize.ps1 -Optional svc.WerSvc,bg.wer  # single entries that are in no profile
  .\Optimize.ps1 -List                        # every entry with its reason, class and source
  .\Optimize.ps1 -Restore                     # undo everything
  .\Optimize.ps1 -RestoreOutdated             # undo only what this version no longer changes
#>
[CmdletBinding()]
param(
    [ValidateSet('Safe', 'Aggressive')][string]$Profile,
    [switch]$PowerPlan,
    [string[]]$Optional,
    [switch]$DryRun,
    [switch]$Restore,
    [switch]$RestoreOutdated,
    [switch]$Startup,
    [switch]$RemoveBloat,
    [switch]$List,
    [switch]$Status
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force
$StatePath = Join-Path $env:LOCALAPPDATA 'CS2Boost\state.json'

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Assert-Admin {
    if (-not (Test-Admin)) { throw 'Administrator rights required. Start Run.bat, or open PowerShell as administrator.' }
}

# Your settings and the backup live in your own account. Another account's password at the administrator
# prompt would change that account instead.
function Assert-CanChange {
    Assert-Admin
    $other = Get-OtherSignedInUser
    if ($other) { throw "Stopped, nothing was changed: this window runs as $env:USERNAME, but $other is signed in. Your own settings would stay as they are. Sign in to Windows with an administrator account and start again." }
}

# Read-only report of what FACEIT looks for. Nothing here is ever changed.
function Show-Status {
    $s = Get-SystemSnapshot
    "Processes: $($s.Processes)   Running services: $($s.RunningServices)   RAM in use: $($s.RamUsedMB) / $($s.RamTotalMB) MB"
    if (-not (Test-Admin)) { 'Run as administrator to see the Secure Boot / TPM / VBS report.'; return }
    if (-not $script:SecurityReport) { $script:SecurityReport = @(Get-SecurityReport) }   # needs a restart to change, so ask once
    $script:SecurityReport
}

function Get-SecurityReport {
    $secureBoot = try { Confirm-SecureBootUEFI } catch { 'unknown (legacy BIOS?)' }
    $tpm = try { (Get-Tpm).TpmReady } catch { 'unknown' }
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    $vbs = if ($dg) { $dg.VirtualizationBasedSecurityStatus -eq 2 } else { 'unknown' }
    $hvci = if ($dg) { $dg.SecurityServicesRunning -contains 2 } else { 'unknown' }
    "Secure Boot: $secureBoot   TPM ready: $tpm   VBS running: $vbs   Memory Integrity running: $hvci"
    Get-WindowsNote ([Environment]::OSVersion.Version.Build) (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
    $gameBar = Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -ErrorAction SilentlyContinue
    if ($gameBar -and $gameBar.AutoGameModeEnabled -eq 0) { 'Game Mode is off. It is on by default (Settings > Gaming > Game Mode).' }
}

function New-RestorePoint {
    $said = $null
    try {
        # Windows makes at most one a day and then only warns, so the warning has to be read.
        Checkpoint-Computer -Description 'CS2 Windows Boost' -RestorePointType MODIFY_SETTINGS -WarningAction SilentlyContinue -WarningVariable said -ErrorAction Stop
        if (-not $said) { Write-Host 'System restore point made.'; return }
        $why = "$($said[0])"
    } catch { $why = $_.Exception.Message }
    Write-Warning "Windows made NO system restore point: $($why.Trim()) The backup of this tool still covers every change it makes."
}

function Show-Results($Results) { $Results | Format-Table Id, Status, Why -AutoSize -Wrap | Out-Host }

function Show-Outdated {
    $old = @(Get-OutdatedBackupIds -StatePath $StatePath)
    if (-not $old.Count) { return }
    Write-Host "`nAn older version changed these, and this one no longer does: $($old -join ', ')" -ForegroundColor Yellow
    Write-Host 'Menu option 9, or .\Optimize.ps1 -RestoreOutdated, puts back only those.'
}

function Invoke-Changes($Tweaks, [string[]]$Tasks, [bool]$Preview, [bool]$Chosen) {
    if (-not $Preview) { Assert-CanChange; New-RestorePoint }
    Show-Results (Invoke-Tweaks -Tweaks $Tweaks -Tasks $Tasks -StatePath $StatePath -DryRun:$Preview -Chosen:$Chosen)
    if ($Preview) { return }
    Write-Host "Done. Backup: $StatePath`nRestart Windows for service changes to take effect." -ForegroundColor Green
    Show-Outdated
}

function Invoke-Profile([string]$Name, [bool]$Preview) {
    Invoke-Changes (Get-Tweaks -Profile $Name) (Get-Manifest).Tasks $Preview
}

function Invoke-Optional([string[]]$Ids, [bool]$Preview) {
    $Ids = @($Ids -split ',')   # "powershell -File" passes a,b as one string
    $all = @(Get-Tweaks -Profile Optional)
    $unknown = @($Ids | Where-Object { $all.Id -notcontains $_ })
    if ($unknown.Count) { throw "Not an optional entry: $($unknown -join ', '). There are: $($all.Id -join ', ')" }
    Invoke-Changes @($all | Where-Object { $Ids -contains $_.Id }) @() $Preview $true
}

function Invoke-PowerPlan([bool]$Preview) {
    if (-not $Preview) { Assert-CanChange }
    Show-Results (Set-HighPerformancePlan -StatePath $StatePath -DryRun:$Preview)
}

function Invoke-Restore([bool]$OutdatedOnly) {
    Assert-Admin
    if (-not (Test-Path $StatePath) -and -not (Test-Path "$StatePath.bak")) {
        Write-Host 'Nothing to restore.'
        $other = Get-OtherSignedInUser
        if ($other) { Write-Host "This window runs as $env:USERNAME, but $other is signed in. Each account has its own backup." }
        return
    }
    $arguments = @{ Tweaks = @(Get-Tweaks -Profile All); Tasks = @((Get-Manifest).Tasks) + @((Get-Manifest).RetiredTasks); StatePath = $StatePath }
    if ($OutdatedOnly) {
        $arguments.OnlyIds = @(Get-OutdatedBackupIds -StatePath $StatePath)
        if (-not $arguments.OnlyIds.Count) { Write-Host 'Nothing outdated in the backup.'; return }
    }
    $results = @(Restore-Tweaks @arguments)
    $results | Format-Table Id, Status -AutoSize -Wrap | Out-Host
    $failed = @($results | Where-Object { $_.Status -like 'Failed*' })
    $damaged = @(Get-Item "$StatePath.damaged-*" -ErrorAction SilentlyContinue)
    if ($failed.Count) { Write-Warning "$($failed.Count) of $($results.Count) could not be put back. They stay in the backup: restart Windows and run Restore again." }
    elseif (-not $damaged.Count -and -not @($results | Where-Object { $_.Status -like 'Kept*' }).Count) { Write-Host 'Everything listed above was put back and checked.' -ForegroundColor Green }
    if (@($results | Where-Object { $_.Status -like 'Kept*' }).Count) { Write-Warning 'This version does not know the entries marked "Kept". Restore them with the version that made them.' }
    if ($damaged.Count) { Write-Warning "The newest backup was damaged, so changes from your last run may still be in place. Its copy is $($damaged[-1].FullName). Delete the copy when you no longer need it." }
    Write-Host 'Restart Windows to finish. Removed Store apps must be reinstalled from Microsoft Store.'
}

function Invoke-Startup {
    Assert-CanChange
    $items = @(Get-StartupItems | Where-Object Enabled)
    Write-Host 'Store apps (Teams, Phone Link, Spotify...) are not in this list: Settings > Apps > Startup.'
    if (-not $items.Count) { Write-Host 'No enabled programs in the Run keys or the Startup folders.'; return }
    for ($i = 0; $i -lt $items.Count; $i++) { Write-Host ('[{0}] {1}  ->  {2}' -f ($i + 1), $items[$i].Name, $items[$i].Command) }
    Write-Host "`nKeep your antivirus, audio, touchpad and GPU entries."
    $answer = Read-Host 'Numbers to disable (comma separated, Enter = none)'
    foreach ($n in ($answer -split '[,\s]+' | Where-Object { $_ -match '^\d+$' })) {
        $index = [int]$n - 1
        if ($index -ge 0 -and $index -lt $items.Count) {
            Disable-StartupItem -Item $items[$index] -StatePath $StatePath
            Write-Host "Disabled: $($items[$index].Name)"
        }
    }
}

function Invoke-Bloat {
    Assert-CanChange
    $listed = (Get-Manifest).Bloat
    $found = @(Get-AppxPackage | Where-Object { $listed -contains $_.Name })
    if (-not $found.Count) { Write-Host 'None of the listed apps are installed.'; return }
    $found.Name | Out-Host
    Write-Host "`nRemoval deletes each app's data. -Restore does NOT bring them back (reinstall from Microsoft Store)."
    if ((Read-Host 'Type YES to remove these apps for your user') -cne 'YES') { return }
    foreach ($p in $found) {
        try { Remove-AppxPackage -Package $p.PackageFullName; Write-Host "Removed $($p.Name)" }
        catch { Write-Warning "$($p.Name): $($_.Exception.Message)" }
    }
}

if ($DryRun -and ($Restore -or $RestoreOutdated -or $Startup -or $RemoveBloat -or -not ($Profile -or $Optional -or $PowerPlan))) {
    throw '-DryRun works with -Profile, -Optional and -PowerPlan only. Nothing was changed.'
}
if ($List) {
    foreach ($group in 'Safe', 'Aggressive', 'Optional') {
        $skip = if ($group -eq 'Aggressive') { @(Get-Tweaks -Profile Safe).Id } else { @() }
        Get-Tweaks -Profile $group | Where-Object { $skip -notcontains $_.Id } |
            Select-Object @{ Name = 'Group'; Expression = { $group } }, Id, Class, Why, Source
    }
    return
}
if ($Status) { Show-Status; return }
if ($Restore -or $RestoreOutdated) { Invoke-Restore ($RestoreOutdated -and -not $Restore); return }
if ($Profile) { Invoke-Profile $Profile $DryRun.IsPresent }
if ($Optional) { Invoke-Optional $Optional $DryRun.IsPresent }
if ($PowerPlan) { Invoke-PowerPlan $DryRun.IsPresent }
if ($Startup) { Invoke-Startup }
if ($RemoveBloat) { Invoke-Bloat }
if ($Profile -or $Optional -or $PowerPlan -or $Startup -or $RemoveBloat) { return }

while ($true) {
    Write-Host "`n=== CS2 Windows Boost ===" -ForegroundColor Cyan
    Show-Status
    Write-Host @'

 1) Preview Safe profile          5) Choose startup programs to disable
 2) Apply Safe profile            6) Remove preinstalled apps (not auto-restorable)
 3) Preview Aggressive profile    7) Restore everything
 4) Apply Aggressive profile      8) High performance power plan (no gain in the CS2 test we found)
                                  9) Restore only what this version no longer changes
 0) Exit
'@
    try {
        switch (Read-Host 'Choice') {
            '1' { Invoke-Profile Safe $true }
            '2' { Invoke-Profile Safe $false }
            '3' { Invoke-Profile Aggressive $true }
            '4' { Invoke-Profile Aggressive $false }
            '5' { Invoke-Startup }
            '6' { Invoke-Bloat }
            '7' { Invoke-Restore $false }
            '8' { Invoke-PowerPlan $false }
            '9' { Invoke-Restore $true }
            '0' { return }
        }
    } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
}
