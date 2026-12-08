<#
.SYNOPSIS
  Shows your NVIDIA driver and what to install. Read-only: downloads and installs nothing.
#>
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force

$build = [Environment]::OSVersion.Version.Build
$found = $false
foreach ($gpu in Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA') {
    $found = $true
    $advice = Get-DriverAdvice -GpuName $gpu.Name -Version (ConvertTo-NvidiaVersion $gpu.DriverVersion) -WindowsBuild $build
    if ($advice) { $advice | Format-List }
    else { "$($gpu.Name): not a GeForce GTX/RTX card, no recommendation. Use your vendor's certified driver." }
}
if (-not $found) { 'No NVIDIA GPU found.' }
'Download: https://www.nvidia.com/drivers   Laptop users: pick the notebook driver.'
