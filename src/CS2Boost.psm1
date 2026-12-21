$script:ManifestPath = Join-Path $PSScriptRoot 'tweaks.psd1'
$script:HighPerfGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:StartupApprovedPaths = @(
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
)

# Not Import-PowerShellDataFile: it goes missing when Windows PowerShell is started from PowerShell 7.
function Get-Manifest { & ([scriptblock]::Create((Get-Content -LiteralPath $script:ManifestPath -Raw))) }

function Get-Tweaks {
    param([ValidateSet('Safe', 'Aggressive')][string]$Profile = 'Safe')
    $m = Get-Manifest
    $list = @($m.Safe)
    if ($Profile -eq 'Aggressive') { $list += $m.Aggressive }
    foreach ($t in $list) {
        $c = $t.Clone()
        if ($c.Service) {
            $c.Path = "HKLM:\SYSTEM\CurrentControlSet\Services\$($c.Service)"
            $c.Name = 'Start'
            $c.Kind = 'DWord'
            $c.OnlyIfKeyExists = $true
        }
        [pscustomobject]$c
    }
}

# --- Registry + backup state -------------------------------------------------

function Get-RegValue($Path, $Name) {
    $key = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if ($key -and ($key.GetValueNames() -contains $Name)) {
        return @{
            Existed = $true
            Value   = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
            Kind    = [string]$key.GetValueKind($Name)
        }
    }
    @{ Existed = $false; Value = $null; Kind = $null }
}

function Set-RegValue($Path, $Name, $Kind, $Value) {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force -ErrorAction Stop | Out-Null }
    if ($Kind -eq 'Binary') { $Value = [byte[]]$Value }
    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType $Kind -Value $Value -Force -ErrorAction Stop | Out-Null
}

function Read-State($StatePath) {
    if (-not (Test-Path -LiteralPath $StatePath)) { return @() }
    $data = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
    @($data)
}

function Save-State($StatePath, $Entries) {
    $dir = Split-Path $StatePath -Parent
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    ConvertTo-Json -InputObject @($Entries) -Depth 4 | Set-Content -LiteralPath $StatePath -Encoding UTF8
}

# Records the original value once; later runs never overwrite it. Returns $true when it added an entry.
function Add-Backup($StatePath, $Id, $Path, $Name) {
    $state = @(Read-State $StatePath)
    if ($state | Where-Object { $_.Id -eq $Id }) { return $false }
    $old = Get-RegValue $Path $Name
    $state += [pscustomobject]@{ Id = $Id; Path = $Path; Name = $Name; Existed = $old.Existed; Value = $old.Value; Kind = $old.Kind }
    Save-State $StatePath $state
    $true
}

function Remove-Backup($StatePath, $Id) {
    $state = @(Read-State $StatePath | Where-Object { $_.Id -ne $Id })
    if ($state.Count) { Save-State $StatePath $state } else { Remove-Item -LiteralPath $StatePath -Force -ErrorAction SilentlyContinue }
}

# Some service keys (TrkWks, for example) are read-only even for administrators. The service manager may still change them.
function Set-TweakValue($Path, $Name, $Kind, $Value) {
    try { Set-RegValue $Path $Name $Kind $Value }
    catch {
        $service = [regex]::Match($Path, '^HKLM:\\SYSTEM\\CurrentControlSet\\Services\\([^\\]+)$').Groups[1].Value
        if (-not $service -or $Name -ne 'Start') { throw }
        $mode = @{ 2 = 'auto'; 3 = 'demand'; 4 = 'disabled' }[[int]$Value]
        if (-not $mode) { throw }
        & sc.exe config $service start= $mode | Out-Null
        if ((Get-RegValue $Path $Name).Value -ne $Value) { throw }
    }
}

function Invoke-Tweaks {
    param([Parameter(Mandatory)]$Tweaks, [Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    foreach ($t in $Tweaks) {
        $status = 'Applied'
        $current = Get-RegValue $t.Path $t.Name
        if ($t.OnlyIfKeyExists -and -not (Test-Path -LiteralPath $t.Path)) { $status = 'NotInstalled' }
        elseif ($current.Existed -and "$($current.Value)" -eq "$($t.Value)") { $status = 'AlreadySet' }
        elseif ($DryRun) { $status = 'WouldApply' }
        else {
            $added = $false
            try {
                $added = Add-Backup $StatePath $t.Id $t.Path $t.Name
                Set-TweakValue $t.Path $t.Name $t.Kind $t.Value
            } catch {
                $status = "Failed: $($_.Exception.Message)"
                if ($added) { Remove-Backup $StatePath $t.Id }   # nothing changed, so there is nothing to undo
            }
        }
        [pscustomobject]@{ Id = $t.Id; Status = $status; Why = $t.Why }
    }
}

# Only entries that match the manifest (or the Run startup list) are restored, so an edited
# state file cannot make an elevated restore write to arbitrary registry locations.
function Restore-Tweaks {
    param([Parameter(Mandatory)][AllowEmptyCollection()]$Tweaks, [Parameter(Mandatory)][string]$StatePath, [string[]]$Tasks = @())
    $remaining = @()
    foreach ($e in (Read-State $StatePath)) {
        if ($e.Id -eq 'power.plan') {
            if ("$($e.Value)" -match '^[0-9a-fA-F-]{36}$') {
                powercfg /setactive $e.Value
                [pscustomobject]@{ Id = $e.Id; Status = 'Restored' }
            }
            continue
        }
        if ($e.Id -like 'task|*' -and $Tasks -contains $e.Id.Substring(5)) {
            try { Set-TaskEnabled $e.Id.Substring(5) $true; [pscustomobject]@{ Id = $e.Id; Status = 'Restored' } }
            catch { $remaining += $e; [pscustomobject]@{ Id = $e.Id; Status = "Failed: $($_.Exception.Message)" } }
            continue
        }
        $target = $Tweaks | Where-Object { $_.Id -eq $e.Id } | Select-Object -First 1
        if (-not $target -and $e.Id -like 'startup|*' -and $script:StartupApprovedPaths -contains $e.Path) { $target = $e }
        if (-not $target) {
            Write-Warning "Skipping unknown backup entry '$($e.Id)'"
            $remaining += $e
            continue
        }
        try {
            if ($e.Existed) { Set-TweakValue $target.Path $target.Name $e.Kind $e.Value }
            else { Remove-ItemProperty -LiteralPath $target.Path -Name $target.Name -ErrorAction SilentlyContinue }
            [pscustomobject]@{ Id = $e.Id; Status = 'Restored' }
        } catch {
            $remaining += $e
            [pscustomobject]@{ Id = $e.Id; Status = "Failed: $($_.Exception.Message)" }
        }
    }
    if ($remaining.Count) { Save-State $StatePath $remaining }
    else { Remove-Item -LiteralPath $StatePath -Force -ErrorAction SilentlyContinue }
}

# --- Scheduled tasks ----------------------------------------------------------

function Split-TaskName($FullName) {
    $i = $FullName.LastIndexOf('\')
    @{ TaskPath = $FullName.Substring(0, $i + 1); TaskName = $FullName.Substring($i + 1) }
}

function Get-TaskState($FullName) {
    $name = Split-TaskName $FullName
    $task = Get-ScheduledTask @name -ErrorAction SilentlyContinue
    if ($task) { [string]$task.State }
}

function Set-TaskEnabled($FullName, [bool]$Enabled) {
    $name = Split-TaskName $FullName
    if ($Enabled) { Enable-ScheduledTask @name -ErrorAction Stop | Out-Null }
    else { Disable-ScheduledTask @name -ErrorAction Stop | Out-Null }
}

function Disable-Tasks {
    param([Parameter(Mandatory)][string[]]$Tasks, [Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    foreach ($task in $Tasks) {
        $current = Get-TaskState $task
        if (-not $current) { $status = 'NotInstalled' }
        elseif ($current -eq 'Disabled') { $status = 'AlreadySet' }
        elseif ($DryRun) { $status = 'WouldApply' }
        else {
            try {
                $state = @(Read-State $StatePath)
                if (-not ($state | Where-Object { $_.Id -eq "task|$task" })) {
                    $state += [pscustomobject]@{ Id = "task|$task"; Path = ''; Name = ''; Existed = $true; Value = ''; Kind = '' }
                    Save-State $StatePath $state
                }
                Set-TaskEnabled $task $false
                $status = 'Applied'
            } catch { $status = "Failed: $($_.Exception.Message)" }
        }
        [pscustomobject]@{ Id = "task|$(($task -split '\\')[-1])"; Status = $status; Why = 'Telemetry / feedback scheduled task' }
    }
}

# --- Power plan --------------------------------------------------------------

function Set-HighPerformancePlan {
    param([Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    $result = { param($s) [pscustomobject]@{ Id = 'power.plan'; Status = $s; Why = 'High performance power plan' } }
    if (Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue) { return & $result 'Skipped: laptop (battery present)' }
    if (-not (powercfg /list | Select-String $script:HighPerfGuid)) { return & $result 'Skipped: plan not available' }
    $active = [regex]::Match((powercfg /getactivescheme), '[0-9a-fA-F-]{36}').Value
    if ($active -eq $script:HighPerfGuid) { return & $result 'AlreadySet' }
    if ($DryRun) { return & $result 'WouldApply' }
    $state = @(Read-State $StatePath)
    if (-not ($state | Where-Object { $_.Id -eq 'power.plan' })) {
        $state += [pscustomobject]@{ Id = 'power.plan'; Path = ''; Name = ''; Existed = $true; Value = $active; Kind = '' }
        Save-State $StatePath $state
    }
    powercfg /setactive $script:HighPerfGuid
    & $result 'Applied'
}

# --- Startup programs ----------------------------------------------------------

function Get-StartupItems {
    # HKLM32: 32-bit programs register under WOW6432Node, and Task Manager keeps their switch in Run32.
    $keys = @(
        @{ Hive = 'HKCU'; Run = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Approved = $script:StartupApprovedPaths[0] }
        @{ Hive = 'HKLM'; Run = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Approved = $script:StartupApprovedPaths[1] }
        @{ Hive = 'HKLM32'; Run = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = $script:StartupApprovedPaths[2] }
    )
    foreach ($k in $keys) {
        $run = Get-Item $k.Run -ErrorAction SilentlyContinue
        if (-not $run) { continue }
        $approved = $k.Approved
        foreach ($name in ($run.GetValueNames() | Where-Object { $_ })) {
            $flag = (Get-RegValue $approved $name).Value
            [pscustomobject]@{
                Name     = $name
                Command  = $run.GetValue($name)
                Enabled  = -not ($flag -and ($flag[0] % 2) -eq 1)
                Approved = $approved
                Id       = "startup|$($k.Hive)|$name"
            }
        }
    }
}

# Same effect as the toggle in Task Manager > Startup apps.
function Disable-StartupItem {
    param([Parameter(Mandatory)]$Item, [Parameter(Mandatory)][string]$StatePath)
    [void](Add-Backup $StatePath $Item.Id $Item.Approved $Item.Name)
    Set-RegValue $Item.Approved $Item.Name 'Binary' ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
}

# --- Measurement ---------------------------------------------------------------

function Import-FrameTimes {
    param([Parameter(Mandatory)][string]$CsvPath)
    $rows = @(Import-Csv -LiteralPath $CsvPath)
    if (-not $rows.Count) { throw "No frames in $CsvPath. Was CS2 rendering during the capture?" }
    $column = 'MsBetweenPresents', 'FrameTime' | Where-Object { $rows[0].PSObject.Properties.Name -contains $_ } | Select-Object -First 1
    if (-not $column) { throw "No frametime column in $CsvPath (expected MsBetweenPresents or FrameTime)." }
    $culture = [Globalization.CultureInfo]::InvariantCulture
    foreach ($row in $rows) {
        $ms = 0.0
        if ([double]::TryParse($row.$column, [Globalization.NumberStyles]::Float, $culture, [ref]$ms) -and $ms -gt 0) { $ms }
    }
}

function Get-FrameStats {
    param([Parameter(Mandatory)][double[]]$FrameTimes)
    $sorted = [double[]]($FrameTimes | Sort-Object)
    $n = $sorted.Count
    # nearest-rank percentile; [decimal] avoids 0.999 * 1000 rounding up to rank 1000
    $at = { param([decimal]$p) $sorted[[int][math]::Ceiling($p * $n) - 1] }
    $p99 = & $at 0.99
    $p999 = & $at 0.999
    [pscustomobject]@{
        Frames   = $n
        AvgFps   = [math]::Round(1000 * $n / ($sorted | Measure-Object -Sum).Sum, 1)
        Low1Fps  = [math]::Round(1000 / $p99, 1)
        Low01Fps = [math]::Round(1000 / $p999, 1)
    }
}

function Get-SystemSnapshot {
    $os = Get-CimInstance Win32_OperatingSystem
    [pscustomobject]@{
        Processes       = @(Get-Process).Count
        RunningServices = @(Get-Service | Where-Object Status -eq 'Running').Count
        RamUsedMB       = [int](($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1KB)
        RamTotalMB      = [int]($os.TotalVisibleMemorySize / 1KB)
    }
}

# --- GPU / driver --------------------------------------------------------------

function Get-GpuFamily {
    param([string]$Name)
    # Workstation cards reuse the numbers ("Quadro RTX 4000", "NVIDIA RTX 4000 Ada") but need other drivers.
    if ($Name -match 'NVIDIA|Quadro' -and $Name -notmatch 'GeForce') { return $null }
    if ($Name -notmatch '(GTX|RTX|GT)\s*(\d{3,4})') { return $null }
    $model = [int]$Matches[2]
    if ($model -ge 5000) { 'Blackwell' }
    elseif ($model -ge 4000) { 'Ada' }
    elseif ($model -ge 3000) { 'Ampere' }
    elseif ($model -ge 1600) { 'Turing' }
    else { 'Legacy' }
}

# Windows reports 32.0.16.2147 for NVIDIA driver 621.47.
function ConvertTo-NvidiaVersion {
    param([Parameter(Mandatory)][string]$WindowsVersion)
    $digits = ($WindowsVersion -replace '\.', '')
    $tail = $digits.Substring($digits.Length - 5)
    '{0}.{1}' -f $tail.Substring(0, 3), $tail.Substring(3)
}

# Recommendation is based on support and security status, not FPS: see docs/DRIVERS.md.
function Get-DriverAdvice {
    param([string]$GpuName, [string]$Version, [int]$WindowsBuild)
    $family = Get-GpuFamily $GpuName
    if (-not $family) { return }
    $data = & ([scriptblock]::Create((Get-Content -LiteralPath (Join-Path $PSScriptRoot 'drivers.psd1') -Raw)))
    $v = [version]$Version
    # Fixed versions from NVIDIA's 2026-09-30 security bulletin.
    if ($family -eq 'Legacy') { $ok = $v -ge [version]'582.78' }
    else { $ok = ($v -ge [version]'616.56') -or ($v -ge [version]'610.88' -and $v -lt [version]'615.0') }

    $recommended = $data.Latest
    $note = "If $($data.Latest) misbehaves, try $($data.Fallback)."
    if ($family -eq 'Legacy') {
        $recommended = $data.LegacySecurity
        $note = 'GTX 10 and older get security updates only (until October 2028).'
    } elseif ($WindowsBuild -lt 22000) {
        $recommended = $null
        $note = 'Windows 10 now gets quarterly security releases: take the newest one nvidia.com offers for your card.'
    }
    [pscustomobject]@{
        Gpu = $GpuName; Family = $family; Installed = $Version; Recommended = $recommended
        SecurityOk = $ok; Note = $note; DataChecked = $data.Checked
    }
}

# --- Before/after report ---------------------------------------------------------

function New-ComparisonReport {
    param([Parameter(Mandatory)]$Before, [Parameter(Mandatory)]$After)
    $c = [Globalization.CultureInfo]::InvariantCulture
    $lines = @('# CS2 before / after', '')
    foreach ($p in 'Gpu', 'Cpu', 'Driver', 'WindowsBuild') {
        if ($After.$p) { $lines += "- ${p}: $($After.$p)" }
    }
    $differs = @('Gpu', 'Cpu', 'Driver', 'WindowsBuild' | Where-Object { "$($Before.$_)" -ne "$($After.$_)" })
    if ($differs.Count) { $lines += '', "> Not a like-for-like comparison, these changed: $($differs -join ', ')" }
    $lines += '', '| Metric | Before | After | Change |', '|---|---|---|---|'
    $metrics = [ordered]@{
        Processes = 'Processes'; RunningServices = 'Running services'; RamUsedMB = 'RAM in use (MB)'
        AvgFps = 'Average FPS'; Low1Fps = '1% low FPS'; Low01Fps = '0.1% low FPS'
    }
    foreach ($m in $metrics.Keys) {
        $x = $Before.$m; $y = $After.$m
        if ($null -eq $x -or $null -eq $y) { continue }
        $change = if ($x) { [string]::Format($c, '{0:+0.0;-0.0;0.0} %', (100.0 * ($y - $x) / $x)) } else { '-' }
        $lines += [string]::Format($c, '| {0} | {1} | {2} | {3} |', $metrics[$m], $x, $y, $change)
    }
    if ($Before.AvgFps -and $After.AvgFps) {
        $values = @($Before.AvgFps, $After.AvgFps, $Before.Low1Fps, $After.Low1Fps)
        $top = [int]([math]::Ceiling(($values | Measure-Object -Maximum).Maximum / 100) * 100)
        $bars = ($values | ForEach-Object { [string]::Format($c, '{0}', $_) }) -join ', '
        $lines += '', '```mermaid', 'xychart-beta', '    title "CS2 FPS"',
            '    x-axis ["Avg before", "Avg after", "1% low before", "1% low after"]',
            "    y-axis `"FPS`" 0 --> $top", "    bar [$bars]", '```'
    }
    $lines -join "`n"
}

Export-ModuleMember -Function Get-Manifest, Get-Tweaks, Invoke-Tweaks, Restore-Tweaks, Set-HighPerformancePlan,
    Get-StartupItems, Disable-StartupItem, Import-FrameTimes, Get-FrameStats, Get-SystemSnapshot,
    Get-GpuFamily, ConvertTo-NvidiaVersion, Get-DriverAdvice, New-ComparisonReport, Disable-Tasks
