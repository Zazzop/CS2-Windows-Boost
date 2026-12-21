<#
  Applies the Aggressive profile for real, restores it, and compares the PC before and after.
  Only for throwaway machines: it refuses to run outside CI.
#>
$ErrorActionPreference = 'Stop'
if ($env:CI -ne 'true') { throw 'This test changes Windows for real. It only runs in CI.' }

$root = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $root 'src\CS2Boost.psm1') -Force
$state = Join-Path $env:LOCALAPPDATA 'CS2Boost\state.json'

function Get-Snapshot {
    $snap = [ordered]@{}
    foreach ($t in Get-Tweaks -Profile Aggressive) {
        $key = Get-Item -LiteralPath $t.Path -ErrorAction SilentlyContinue
        $snap[$t.Id] = if ($key -and $key.GetValueNames() -contains $t.Name) { "$($key.GetValueKind($t.Name)):$($key.GetValue($t.Name))" } else { 'absent' }
    }
    foreach ($t in Get-ScheduledTask) { $snap["task|$($t.TaskPath)$($t.TaskName)"] = [string]($t.State -ne 'Disabled') }
    $snap['power plan'] = [regex]::Match((powercfg /getactivescheme), '[0-9a-fA-F-]{36}').Value
    $snap
}
function Compare-Snapshot($A, $B) { @($A.Keys | Where-Object { $A[$_] -ne $B[$_] }) }

$before = Get-Snapshot
& (Join-Path $root 'Optimize.ps1') -Profile Aggressive -DryRun
if (Compare-Snapshot $before (Get-Snapshot)) { throw 'The dry run changed something' }

& (Join-Path $root 'Optimize.ps1') -Profile Aggressive
$changed = Compare-Snapshot $before (Get-Snapshot)
Write-Host "Changed: $($changed.Count)"
if ($changed.Count -lt 20) { throw 'Apply changed fewer entries than expected' }

& (Join-Path $root 'Optimize.ps1') -Restore
$after = Get-Snapshot
$left = Compare-Snapshot $before $after
foreach ($k in $left) { Write-Host "NOT RESTORED $k : $($before[$k]) -> $($after[$k])" }
if ($left.Count) { throw "$($left.Count) entries differ after Restore" }
if (Test-Path $state) { throw 'Restore left entries in the backup' }
Write-Host 'Round trip clean.' -ForegroundColor Green
