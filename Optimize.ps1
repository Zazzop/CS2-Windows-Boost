<#
.SYNOPSIS
  Windows debloat and tuning for CS2. FACEIT compatible: never changes VBS, Memory Integrity,
  Secure Boot, TPM, IOMMU, Defender or Windows Update.
.EXAMPLE
  .\Optimize.ps1                              # interactive menu
  .\Optimize.ps1 -Profile Safe -DryRun        # preview, changes nothing
  .\Optimize.ps1 -Profile Aggressive
  .\Optimize.ps1 -Restore                     # undo everything
#>
[CmdletBinding()]
param(
    [ValidateSet('Safe', 'Aggressive')][string]$Profile,
    [switch]$DryRun,
    [switch]$Restore,
    [switch]$Startup,
    [switch]$RemoveBloat,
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

# Read-only report of what FACEIT looks for. Nothing here is ever changed.
function Show-Status {
    $s = Get-SystemSnapshot
    "Processes: $($s.Processes)   Running services: $($s.RunningServices)   RAM in use: $($s.RamUsedMB) / $($s.RamTotalMB) MB"
    if (-not (Test-Admin)) { 'Run as administrator to see the Secure Boot / TPM / VBS report.'; return }
    $secureBoot = try { Confirm-SecureBootUEFI } catch { 'unknown (legacy BIOS?)' }
    $tpm = try { (Get-Tpm).TpmReady } catch { 'unknown' }
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    $vbs = if ($dg) { $dg.VirtualizationBasedSecurityStatus -eq 2 } else { 'unknown' }
    $hvci = if ($dg) { $dg.SecurityServicesRunning -contains 2 } else { 'unknown' }
    "Secure Boot: $secureBoot   TPM ready: $tpm   VBS running: $vbs   Memory Integrity running: $hvci"
}

function Invoke-Profile([string]$Name, [bool]$Preview) {
    if (-not $Preview) {
        Assert-Admin
        try { Checkpoint-Computer -Description 'CS2 Windows Boost' -RestorePointType MODIFY_SETTINGS -WarningAction SilentlyContinue }
        catch { Write-Warning "No system restore point: $($_.Exception.Message) The script's own backup still works." }
    }
    $results = @(Invoke-Tweaks -Tweaks (Get-Tweaks -Profile $Name) -StatePath $StatePath -DryRun:$Preview)
    $results += Disable-Tasks -Tasks (Get-Manifest).Tasks -StatePath $StatePath -DryRun:$Preview
    $results += Set-HighPerformancePlan -StatePath $StatePath -DryRun:$Preview
    $results | Format-Table Id, Status, Why -AutoSize -Wrap | Out-Host
    if (-not $Preview) { Write-Host "Done. Backup: $StatePath`nRestart Windows for service changes to take effect." -ForegroundColor Green }
}

function Invoke-Restore {
    Assert-Admin
    if (-not (Test-Path $StatePath)) { Write-Host 'Nothing to restore.'; return }
    Restore-Tweaks -Tweaks (Get-Tweaks -Profile Aggressive) -Tasks (Get-Manifest).Tasks -StatePath $StatePath | Format-Table -AutoSize | Out-Host
    Write-Host 'Restart Windows to finish. Removed Store apps must be reinstalled from Microsoft Store.' -ForegroundColor Green
}

function Invoke-Startup {
    Assert-Admin
    $items = @(Get-StartupItems | Where-Object Enabled)
    if (-not $items.Count) { Write-Host 'No enabled startup entries in the Run keys.'; return }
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
    Assert-Admin
    $found = @((Get-Manifest).Bloat | ForEach-Object { Get-AppxPackage -Name $_ })
    if (-not $found.Count) { Write-Host 'None of the listed apps are installed.'; return }
    $found.Name | Out-Host
    Write-Host "`nRemoval deletes each app's data. -Restore does NOT bring them back (reinstall from Microsoft Store)."
    if ((Read-Host 'Type YES to remove these apps for your user') -cne 'YES') { return }
    foreach ($p in $found) {
        try { Remove-AppxPackage -Package $p.PackageFullName; Write-Host "Removed $($p.Name)" }
        catch { Write-Warning "$($p.Name): $($_.Exception.Message)" }
    }
}

if ($Status) { Show-Status; return }
if ($Restore) { Invoke-Restore; return }
if ($Profile) { Invoke-Profile $Profile $DryRun.IsPresent }
if ($Startup) { Invoke-Startup }
if ($RemoveBloat) { Invoke-Bloat }
if ($Profile -or $Startup -or $RemoveBloat) { return }

while ($true) {
    Write-Host "`n=== CS2 Windows Boost ===" -ForegroundColor Cyan
    Show-Status
    Write-Host @'

 1) Preview Safe profile          5) Choose startup programs to disable
 2) Apply Safe profile            6) Remove preinstalled apps (not auto-restorable)
 3) Preview Aggressive profile    7) Restore everything
 4) Apply Aggressive profile      0) Exit
'@
    try {
        switch (Read-Host 'Choice') {
            '1' { Invoke-Profile Safe $true }
            '2' { Invoke-Profile Safe $false }
            '3' { Invoke-Profile Aggressive $true }
            '4' { Invoke-Profile Aggressive $false }
            '5' { Invoke-Startup }
            '6' { Invoke-Bloat }
            '7' { Invoke-Restore }
            '0' { return }
        }
    } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
}
