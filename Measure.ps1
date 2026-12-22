<#
.SYNOPSIS
  Compare your PC with itself: CS2 frame times, process count and RAM before and after a change.
.EXAMPLE
  .\Measure.ps1 -Name before -Fps         # admin PowerShell, CS2 open on a benchmark map
  .\Measure.ps1 -Name after -Fps          # the same name again adds a round, nothing is overwritten
  .\Measure.ps1 -Compare before,after
  .\Measure.ps1 -Name before              # without CS2: processes, RAM and background CPU only
  .\Measure.ps1 -Name x -FromCsv a.csv,b.csv,c.csv    # PresentMon files you already have
  .\Measure.ps1 -Check                    # does PresentMon work on this PC?
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[\w.-]+$')][string]$Name,
    [switch]$Fps,
    [ValidateRange(10, 600)][int]$Seconds = 60,
    [ValidateRange(1, 20)][int]$Runs = 5,
    [string[]]$Compare,
    [string[]]$FromCsv,
    [switch]$Replace,
    [switch]$Check,
    [string]$ResultsPath
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force
$results = if ($ResultsPath) { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ResultsPath) } else { Join-Path $PSScriptRoot 'results' }

# Official Intel PresentMon release, pinned by SHA-256.
$pmVersion = '2.6.1'
$pmUrl = "https://github.com/GameTechDev/PresentMon/releases/download/v$pmVersion/PresentMon-$pmVersion-x64.exe"
$pmHash = '809C339627136CB618B1C702A330045614D90BED42A9A4C74F0D817D8142845A'

function Get-Sha256([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try { [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($stream)) -replace '-' }
    finally { $stream.Dispose() }
}

function Get-PresentMon {
    $exe = Join-Path $PSScriptRoot "tools\PresentMon-$pmVersion-x64.exe"
    if (-not (Test-Path -LiteralPath $exe)) {
        New-Item -ItemType Directory (Split-Path $exe) -Force | Out-Null
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Write-Host "Downloading PresentMon $pmVersion from GitHub..."
        $ProgressPreference = 'SilentlyContinue'   # the progress bar makes this download many times slower
        Invoke-WebRequest $pmUrl -OutFile $exe -UseBasicParsing
    }
    if ((Get-Sha256 $exe) -ne $pmHash) {
        Remove-Item -LiteralPath $exe -Force
        throw 'PresentMon download does not match the expected SHA-256. Deleted it. Try again.'
    }
    $exe
}

# A session name of our own: the default one would stop a PresentMon that another program is running.
function Get-CaptureArguments([string]$Csv, [int]$Length) {
    '--process_name', 'cs2.exe', '--output_file', $Csv, '--timed', $Length, '--terminate_after_timed',
    '--session_name', 'CS2Boost', '--stop_existing_session', '--no_console_stats'
}

function Assert-CaptureRights {
    $user = [Security.Principal.WindowsIdentity]::GetCurrent()
    $admin = ([Security.Principal.WindowsPrincipal]$user).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $performanceLogUsers = 'S-1-5-32-559'
    if (-not $admin -and @($user.Groups | ForEach-Object { $_.Value }) -notcontains $performanceLogUsers) {
        throw 'Capturing needs administrator rights. Open PowerShell as administrator and start again.'
    }
}

function Read-Measurement([string]$File) {
    if (-not (Test-Path -LiteralPath $File)) { throw "There is no measurement $File" }
    [IO.File]::ReadAllText($File) | ConvertFrom-Json
}

if ($Check) {
    Assert-CaptureRights
    $pm = Get-PresentMon
    $probe = Join-Path $env:TEMP "cs2boost-check-$PID"
    try {
        Start-Process $pm -ArgumentList '--help' -NoNewWindow -Wait -RedirectStandardOutput "$probe.out" -RedirectStandardError "$probe.err"
        $help = foreach ($file in "$probe.out", "$probe.err") { [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($file)) -replace "`0" }
        $arguments = Get-CaptureArguments "$probe.csv" 2
        $unknown = @($arguments | Where-Object { "$_" -like '--*' -and "$help" -notmatch "$_\b" })
        if ($unknown.Count) { throw "PresentMon does not know: $($unknown -join ', ')" }
        & $pm @arguments
        if ($LASTEXITCODE) { throw "PresentMon could not capture (exit code $LASTEXITCODE)." }
    } finally { Remove-Item "$probe.*" -Force -ErrorAction SilentlyContinue }
    "PresentMon $pmVersion works on this PC."
    return
}

if ($Compare) {
    $Compare = @($Compare -split ',')   # "powershell -File" passes a,b as one string
    if ($Compare.Count -ne 2) { throw 'Use -Compare before,after' }
    $first, $second = $Compare | ForEach-Object { Read-Measurement (Join-Path $results "$_.json") }
    $markdown = New-ComparisonReport -Before $first -After $second
    $file = Join-Path $results "$($Compare[0])-vs-$($Compare[1]).md"
    $markdown | Set-Content -LiteralPath $file -Encoding UTF8
    $markdown
    Write-Host "`nSaved: $file (paste it into a GitHub issue to share your result)"
    return
}

if (-not $Name) { throw 'Give the measurement a name, e.g. -Name before' }
$file = Join-Path $results "$Name.json"
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if ((Test-Path -LiteralPath $file) -and $Replace) {
    Rename-Item -LiteralPath $file -NewName "$Name.old-$stamp.json"
    Write-Host "The old measurement is now $Name.old-$stamp.json"
}
$data = [pscustomobject]@{ Schema = 2; Name = $Name; Sessions = @() }
if (Test-Path -LiteralPath $file) {
    $data = Read-Measurement $file
    if (-not $data.Schema) { throw "$file is from an older version and holds no single runs. Use another name, or add -Replace (the old file is kept under a new name)." }
}

if ($FromCsv) {
    $csvFiles = @($FromCsv | ForEach-Object { if (Test-Path -LiteralPath $_) { $_ } else { $_ -split ',' } })   # "powershell -File" passes a,b as one string
    $session = [pscustomobject]@{ Started = (Get-Date -Format s); Boot = $null; System = $null; Snapshot = $null; Runs = @($csvFiles | ForEach-Object { Get-RunStats $_ }) }
} else {
    if ($Fps) {
        Assert-CaptureRights
        if (-not (Get-Process cs2 -ErrorAction SilentlyContinue)) { throw 'Start CS2 and load a benchmark map first.' }
        $pm = Get-PresentMon
    }
    New-Item -ItemType Directory $results -Force | Out-Null
    $boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
    $session = [pscustomobject]@{ Started = (Get-Date -Format s); Boot = (Get-Date $boot -Format s); System = Get-MeasureSystem; Snapshot = Get-SystemSnapshot; Runs = @() }
    $uptime = [int]((Get-Date) - $boot).TotalMinutes
    if ($uptime -lt 5) { Write-Warning "Windows started $uptime minutes ago and is still busy. Wait until 5 minutes have passed." }
    # Only without the game: during a capture the number would be CS2 itself.
    if (-not $Fps) { $session.Snapshot | Add-Member -NotePropertyName CpuBusyPct -NotePropertyValue (Get-CpuBusy) }
}

if (@($data.Sessions).Count) { Write-Host "Adding round $(@($data.Sessions).Count + 1) to '$Name'. The earlier rounds stay." }
$data.Sessions = @($data.Sessions) + $session
$save = { Write-FileAtomic $file (ConvertTo-Json -InputObject $data -Depth 8) }

if ($Fps -and -not $FromCsv) {
    Write-Host @"
Same map, same route, same settings on both sides, and change only one thing in between.
Set fps_max 0 in the main menu for the test: CS2 ignores it while you are on a server.
Play the route once before you start here; the first run after loading a map is slower.
PresentMon reads Windows event tracing and does not touch the game process. FACEIT and Valve
publish no statement about it, so measure on a local map, not in a match.
"@
    for ($i = 1; $i -le $Runs; $i++) {
        Read-Host "`nRun $i/$Runs - press Enter, switch to CS2 and start the benchmark (capture begins in 10 s)" | Out-Null
        Start-Sleep -Seconds 10
        $csv = Join-Path $results "$Name-$stamp-r$i.csv"
        $arguments = Get-CaptureArguments $csv $Seconds
        & $pm @arguments
        if ($LASTEXITCODE) { throw "PresentMon stopped with exit code $LASTEXITCODE. The runs before this one are saved." }
        if (-not (Test-Path -LiteralPath $csv)) { throw 'PresentMon recorded no frames. Was CS2 open and in front? The runs before this one are saved.' }
        $run = Get-RunStats $csv
        Write-Host ('Run {0}: avg {1}  1% low {2}  0.1% low {3}' -f $i, $run.AvgFps, $run.Low1Fps, $run.Low01Fps)
        if ($run.Seconds -lt 0.8 * $Seconds) { Write-Warning "Only $($run.Seconds) of $Seconds seconds had frames. Keep CS2 in front during the capture." }
        if ($run.Capped) { Write-Warning 'Nearly every frame took the same time: a frame limit is active, so a gain cannot show.' }
        $session.Runs = @($session.Runs) + $run
        & $save   # after every run: closing the window loses nothing
    }
} else { & $save }

if ($FromCsv -or $Fps) { $session.Runs | Select-Object AvgFps, Low1Fps, Low01Fps, SpreadMs, InputMs, Frames, Capped | Format-Table -AutoSize | Out-Host }
Write-Host "Saved: $file"
[pscustomobject]$session.Snapshot
