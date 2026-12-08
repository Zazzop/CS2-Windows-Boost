$script:ManifestPath = Join-Path $PSScriptRoot 'tweaks.psd1'
$script:HighPerfGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:StartupApprovedPaths = @(
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
)

# Not Import-PowerShellDataFile: it goes missing when Windows PowerShell is started from PowerShell 7.
function Get-Manifest { & ([scriptblock]::Create((Get-Content -LiteralPath $script:ManifestPath -Raw))) }

function Get-Tweaks {
    param([ValidateSet('Safe', 'Aggressive', 'Extreme')][string]$Profile = 'Safe')
    $m = Get-Manifest
    $list = @($m.Safe)
    if ($Profile -ne 'Safe') { $list += $m.Aggressive }
    if ($Profile -eq 'Extreme') {
        $list += $m.Extreme
        # Only matters on PCs with two GPUs; harmless elsewhere.
        $exe = Get-Cs2Exe
        if ($exe) {
            $list += @{ Id = 'gpu.cs2'; Path = 'HKCU:\SOFTWARE\Microsoft\DirectX\UserGpuPreferences'; Name = $exe
                Kind = 'String'; Value = 'GpuPreference=2;'; Why = 'CS2 always uses the high performance GPU' }
        }
    }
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

# --- CS2 location --------------------------------------------------------------

function Get-Cs2Exe {
    param([string]$SteamPath = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath)
    if (-not $SteamPath -or -not (Test-Path -LiteralPath $SteamPath)) { return }
    $libraries = @($SteamPath -replace '/', '\')
    $vdf = Join-Path $SteamPath 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
        $libraries += Select-String -LiteralPath $vdf -Pattern '"path"\s+"([^"]+)"' -AllMatches |
            ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }
    }
    foreach ($library in $libraries) {
        $exe = Join-Path $library 'steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe'
        if (Test-Path -LiteralPath $exe -ErrorAction SilentlyContinue) { return $exe }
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

# Records the original value once; later runs never overwrite it.
function Add-Backup($StatePath, $Id, $Path, $Name) {
    $state = @(Read-State $StatePath)
    if ($state | Where-Object { $_.Id -eq $Id }) { return }
    $old = Get-RegValue $Path $Name
    $state += [pscustomobject]@{ Id = $Id; Path = $Path; Name = $Name; Existed = $old.Existed; Value = $old.Value; Kind = $old.Kind }
    Save-State $StatePath $state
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
            try {
                Add-Backup $StatePath $t.Id $t.Path $t.Name
                Set-RegValue $t.Path $t.Name $t.Kind $t.Value
            } catch { $status = "Failed: $($_.Exception.Message)" }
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
        if ($e.Id -eq 'power.lowlatency') {
            if ("$($e.Value)" -match '^[0-9a-fA-F-]{36}$' -and "$($e.Name)" -match '^[0-9a-fA-F-]{36}$') {
                Invoke-PowerCfg '/setactive', $e.Value | Out-Null
                # delete only the copy this tool made
                if (Invoke-PowerCfg '/list' | Select-String -Pattern "$($e.Name).*$($script:PlanName)") {
                    Invoke-PowerCfg '/delete', $e.Name | Out-Null
                }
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
            if ($e.Existed) { Set-RegValue $target.Path $target.Name $e.Kind $e.Value }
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

# --- Services that must keep working ----------------------------------------------

function Get-ServiceStart($Name) {
    (Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" -Name Start -ErrorAction SilentlyContinue).Start
}

# Installed keep-list services that are disabled (by this tool, another tool or by hand).
function Get-KeepServiceProblems {
    param([Parameter(Mandatory)][string[]]$Names)
    foreach ($n in $Names) {
        if ((Get-ServiceStart $n) -eq 4) { [pscustomobject]@{ Service = $n; Problem = 'Disabled' } }
    }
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

# A copy of your current plan, so undo is simply switching back and deleting the copy.
$script:PlanName = 'CS2 Boost'
$script:PlanSettings = @(
    @('2a737441-1930-4402-8d77-b2bebba308a3', '48e6b7a6-50f5-4782-a5d4-53bb8f07e226', 0)   # USB selective suspend off
    @('501a4d13-42af-4429-9fd1-a8218c268e20', 'ee12f906-d277-404b-b6da-e5fa1a576df5', 0)   # PCIe link power saving off
    @('54533251-82be-4824-96c1-47b60b740d00', '893dee8e-2bef-41e0-89c6-b55d0929964c', 100) # minimum CPU state 100 %
)

function Invoke-PowerCfg([string[]]$Arguments) { & powercfg.exe @Arguments }

function Get-ActivePlan { [regex]::Match("$(Invoke-PowerCfg '/getactivescheme')", '[0-9a-fA-F-]{36}').Value }

function New-LowLatencyPlan {
    param([Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    $result = { param($s) [pscustomobject]@{ Id = 'power.lowlatency'; Status = $s; Why = 'USB / PCIe power saving off and CPU at full speed when plugged in (more heat)' } }
    $state = @(Read-State $StatePath)
    if ($state | Where-Object { $_.Id -eq 'power.lowlatency' }) { return & $result 'AlreadySet' }
    if ($DryRun) { return & $result 'WouldApply' }
    $previous = Get-ActivePlan
    $copy = [regex]::Match("$(Invoke-PowerCfg '/duplicatescheme', $previous)", '[0-9a-fA-F-]{36}').Value
    if (-not $copy) { return & $result 'Failed: could not copy the power plan' }
    $state += [pscustomobject]@{ Id = 'power.lowlatency'; Path = ''; Name = $copy; Existed = $true; Value = $previous; Kind = '' }
    Save-State $StatePath $state
    Invoke-PowerCfg '/changename', $copy, $script:PlanName | Out-Null
    foreach ($s in $script:PlanSettings) { Invoke-PowerCfg '/setacvalueindex', $copy, $s[0], $s[1], $s[2] | Out-Null }
    Invoke-PowerCfg '/setactive', $copy | Out-Null
    & $result 'Applied'
}

# --- Actions shared by Optimize.ps1 and GUI.ps1 ----------------------------------

function Invoke-OptimizeProfile {
    param([Parameter(Mandatory)][ValidateSet('Safe', 'Aggressive', 'Extreme')][string]$Profile,
        [Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    $results = @(Invoke-Tweaks -Tweaks (Get-Tweaks -Profile $Profile) -StatePath $StatePath -DryRun:$DryRun)
    $m = Get-Manifest
    $tasks = @($m.Tasks)
    if ($Profile -eq 'Extreme') { $tasks += $m.ExtremeTasks }
    $results += Disable-Tasks -Tasks $tasks -StatePath $StatePath -DryRun:$DryRun
    if ($Profile -eq 'Extreme') { $results += New-LowLatencyPlan -StatePath $StatePath -DryRun:$DryRun }
    else { $results += Set-HighPerformancePlan -StatePath $StatePath -DryRun:$DryRun }
    $results
}

function Invoke-RestoreAll {
    param([Parameter(Mandatory)][string]$StatePath)
    $m = Get-Manifest
    Restore-Tweaks -Tweaks (Get-Tweaks -Profile Extreme) -Tasks (@($m.Tasks) + $m.ExtremeTasks) -StatePath $StatePath
}

function Get-ResultSummary {
    param([Parameter(Mandatory)][AllowEmptyCollection()]$Results)
    $count = { param($pattern) @($Results | Where-Object { $_.Status -match $pattern }).Count }
    [pscustomobject]@{
        Changed    = & $count '^(Applied|WouldApply|Restored)$'
        AlreadySet = & $count '^AlreadySet$'
        Skipped    = & $count '^(NotInstalled|Skipped)'
        Failed     = & $count '^Failed'
    }
}

# Read-only. Values are $true, $false or 'unknown' (needs administrator rights).
function Get-SecurityStatus {
    $secureBoot = try { Confirm-SecureBootUEFI -ErrorAction Stop } catch { 'unknown' }
    $tpm = try { (Get-Tpm -ErrorAction Stop).TpmReady } catch { 'unknown' }
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    [pscustomobject]@{
        SecureBoot      = $secureBoot
        TpmReady        = $tpm
        Vbs             = if ($dg) { $dg.VirtualizationBasedSecurityStatus -eq 2 } else { 'unknown' }
        MemoryIntegrity = if ($dg) { @($dg.SecurityServicesRunning) -contains 2 } else { 'unknown' }
        BrokenServices  = @(Get-KeepServiceProblems -Names (Get-Manifest).KeepServices | ForEach-Object { $_.Service })
    }
}

# --- Startup programs ----------------------------------------------------------

function Get-StartupItems {
    foreach ($hive in 'HKCU', 'HKLM') {
        $run = Get-Item "${hive}:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -ErrorAction SilentlyContinue
        if (-not $run) { continue }
        $approved = "${hive}:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"
        foreach ($name in ($run.GetValueNames() | Where-Object { $_ })) {
            $flag = (Get-RegValue $approved $name).Value
            [pscustomobject]@{
                Name     = $name
                Command  = $run.GetValue($name)
                Enabled  = -not ($flag -and ($flag[0] % 2) -eq 1)
                Approved = $approved
                Id       = "startup|$hive|$name"
            }
        }
    }
}

# Same effect as the toggle in Task Manager > Startup apps.
function Disable-StartupItem {
    param([Parameter(Mandatory)]$Item, [Parameter(Mandatory)][string]$StatePath)
    Add-Backup $StatePath $Item.Id $Item.Approved $Item.Name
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
    Get-GpuFamily, ConvertTo-NvidiaVersion, Get-DriverAdvice, New-ComparisonReport, Disable-Tasks, Get-Cs2Exe, New-LowLatencyPlan, Get-KeepServiceProblems,
    Invoke-OptimizeProfile, Invoke-RestoreAll, Get-ResultSummary, Get-SecurityStatus
