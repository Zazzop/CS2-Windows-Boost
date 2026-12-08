<#
.SYNOPSIS
  Prove it on your own PC: process count, RAM and CS2 frametimes before and after.
.EXAMPLE
  .\Measure.ps1 -Name before -Fps      # admin PowerShell, CS2 open on a benchmark map
  .\Measure.ps1 -Name after -Fps
  .\Measure.ps1 -Compare before,after
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[\w.-]+$')][string]$Name,
    [switch]$Fps,
    [ValidateRange(10, 600)][int]$Seconds = 60,
    [ValidateRange(1, 10)][int]$Runs = 3,
    [string[]]$Compare
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force
$results = Join-Path $PSScriptRoot 'results'

# Official Intel PresentMon release, pinned by SHA-256.
$pmVersion = '2.6.1'
$pmUrl = "https://github.com/GameTechDev/PresentMon/releases/download/v$pmVersion/PresentMon-$pmVersion-x64.exe"
$pmHash = '809C339627136CB618B1C702A330045614D90BED42A9A4C74F0D817D8142845A'

function Get-PresentMon {
    $exe = Join-Path $PSScriptRoot "tools\PresentMon-$pmVersion-x64.exe"
    if (-not (Test-Path $exe)) {
        New-Item -ItemType Directory (Split-Path $exe) -Force | Out-Null
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Write-Host "Downloading PresentMon $pmVersion from GitHub..."
        Invoke-WebRequest $pmUrl -OutFile $exe -UseBasicParsing
    }
    if ((Get-FileHash $exe -Algorithm SHA256).Hash -ne $pmHash) {
        Remove-Item $exe -Force
        throw 'PresentMon download does not match the expected SHA-256. Deleted it.'
    }
    $exe
}

function Get-Median([double[]]$values) {
    $s = @($values | Sort-Object)
    $mid = [int][math]::Floor($s.Count / 2)
    if ($s.Count % 2) { $s[$mid] } else { [math]::Round(($s[$mid - 1] + $s[$mid]) / 2, 1) }
}

if ($Compare) {
    $Compare = @($Compare -split ',')   # "powershell -File" passes a,b as one string
    if ($Compare.Count -ne 2) { throw 'Use -Compare before,after' }
    $first, $second = $Compare | ForEach-Object { Get-Content (Join-Path $results "$_.json") -Raw | ConvertFrom-Json }
    $markdown = New-ComparisonReport -Before $first -After $second
    $file = Join-Path $results "$($Compare[0])-vs-$($Compare[1]).md"
    $markdown | Set-Content $file -Encoding UTF8
    $markdown
    Write-Host "`nSaved: $file (paste it into a GitHub issue to share your result)"
    return
}

if (-not $Name) { throw 'Give the measurement a name, e.g. -Name before' }
New-Item -ItemType Directory $results -Force | Out-Null
$report = [ordered]@{ Date = (Get-Date -Format s) }
$gpu = Get-CimInstance Win32_VideoController | Sort-Object { $_.Name -notmatch 'NVIDIA|Radeon RX' } | Select-Object -First 1
$report.Gpu = $gpu.Name
$report.Driver = if ($gpu.Name -match 'NVIDIA') { ConvertTo-NvidiaVersion $gpu.DriverVersion } else { $gpu.DriverVersion }
$report.Cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
$report.WindowsBuild = [Environment]::OSVersion.Version.Build
$snapshot = Get-SystemSnapshot
foreach ($p in $snapshot.PSObject.Properties) { $report[$p.Name] = $p.Value }

if ($Fps) {
    if (-not (Get-Process cs2 -ErrorAction SilentlyContinue)) { throw 'Start CS2 and load a benchmark map first.' }
    $pm = Get-PresentMon
    $runStats = @()
    for ($i = 1; $i -le $Runs; $i++) {
        Read-Host "Run $i/$Runs - press Enter, switch to CS2 and start the benchmark (capture begins in 10 s)" | Out-Null
        Start-Sleep -Seconds 10
        $csv = Join-Path $results "$Name-run$i.csv"
        Remove-Item $csv -ErrorAction SilentlyContinue
        & $pm --process_name cs2.exe --output_file $csv --timed $Seconds --terminate_after_timed --stop_existing_session
        if (-not (Test-Path $csv)) { throw 'PresentMon produced no CSV. Run this from an administrator PowerShell.' }
        $stats = Get-FrameStats -FrameTimes (Import-FrameTimes $csv)
        Write-Host ('Run {0}: avg {1}  1% low {2}  0.1% low {3}' -f $i, $stats.AvgFps, $stats.Low1Fps, $stats.Low01Fps)
        $runStats += $stats
    }
    foreach ($metric in 'AvgFps', 'Low1Fps', 'Low01Fps') { $report[$metric] = Get-Median $runStats.$metric }
}

$report | ConvertTo-Json | Set-Content (Join-Path $results "$Name.json") -Encoding UTF8
[pscustomobject]$report
