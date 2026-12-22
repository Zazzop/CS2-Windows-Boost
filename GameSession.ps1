<#
.SYNOPSIS
  Frees RAM for one play session: closes background apps, starts CS2, reopens them when you quit.
  It only looks for cs2.exe by name and never opens the game process.
  Run WITHOUT administrator rights. Edit the list in src\tweaks.psd1 (SessionProcesses).
#>
param([switch]$NoLaunch, [switch]$Yes)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force

$manifest = Get-Manifest
$names = $manifest.SessionProcesses
$running = @(Get-Process | Where-Object { $names -contains $_.ProcessName })
$before = Get-SystemSnapshot
$reopen = @()

if ($running.Count) {
    $running | Group-Object ProcessName | ForEach-Object {
        '{0,-24} {1,6:N0} MB' -f $_.Name, (($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB)
    }
    if ($Yes -or (Read-Host "`nSave your work first. Close these apps? (y/N)") -eq 'y') {
        $paths = @{}
        foreach ($p in $running) { $paths[$p.Id] = try { $p.Path } catch { $null } }
        $running | ForEach-Object { try { [void]$_.CloseMainWindow() } catch {} }
        # OneDrive has no window, but a command that lets it finish what it is writing.
        $oneDrive = $running | Where-Object { $_.ProcessName -eq 'OneDrive' -and $paths[$_.Id] } | Select-Object -First 1
        if ($oneDrive) { Start-Process $paths[$oneDrive.Id] -ArgumentList '/shutdown' }
        Start-Sleep -Seconds 3
        foreach ($p in $running) {
            try { if (-not $p.HasExited -and $manifest.SyncProcesses -notcontains $p.ProcessName) { Stop-Process -Id $p.Id -Force } } catch {}
        }
        Start-Sleep -Seconds 2
        $left = @($running | Where-Object { try { -not $_.HasExited } catch { $false } })
        if ($left.Count) { "Still running, not forced: $(($left.ProcessName | Sort-Object -Unique) -join ', ')" }
        $reopen = @($paths.Values | Where-Object { $_ } | Sort-Object -Unique)
    }
} else { 'No listed background apps are running.' }

$after = Get-SystemSnapshot
"`nProcesses: $($before.Processes) -> $($after.Processes)   RAM in use: $($before.RamUsedMB) -> $($after.RamUsedMB) MB"

if (-not $NoLaunch) { Start-Process 'steam://rungameid/730' }
if (-not $reopen.Count) { return }

'Waiting for CS2. Keep this window open; your apps reopen when you quit the game.'
$deadline = (Get-Date).AddMinutes(10)
while (-not (Get-Process cs2 -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 5 }
while (Get-Process cs2 -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 10 }

foreach ($path in $reopen) {
    if (Get-Process ([IO.Path]::GetFileNameWithoutExtension($path)) -ErrorAction SilentlyContinue) { continue }   # it never closed, or is back already
    # Store apps cannot be started from their install path; Windows brings them back itself.
    try {
        if ($path -like '*\OneDrive.exe') { Start-Process $path -ArgumentList '/background' }   # without opening its folder
        else { Start-Process $path }
    } catch { "Could not reopen $path" }
}
