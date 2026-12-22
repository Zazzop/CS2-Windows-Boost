# Users have no $ErrorActionPreference = 'Stop', and a module does not inherit the one of the calling script.
# Without this line a refused registry write would count as done.
$ErrorActionPreference = 'Stop'

$script:ManifestPath = Join-Path $PSScriptRoot 'tweaks.psd1'
$script:HighPerfGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:BalancedGuid = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:GuidPattern = '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}'
$script:StartupApprovedPaths = @(
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
)

# Not Import-PowerShellDataFile: it goes missing when Windows PowerShell is started from PowerShell 7.
function Get-Manifest { & ([scriptblock]::Create((Get-Content -LiteralPath $script:ManifestPath -Raw))) }

# Aggressive contains Safe. All is everything Restore may touch, Retired entries included.
function Get-Tweaks {
    param([ValidateSet('Safe', 'Aggressive', 'Optional', 'Retired', 'All')][string]$Profile = 'Safe')
    $m = Get-Manifest
    $list = @(
        if ('Safe', 'Aggressive', 'All' -contains $Profile) { $m.Safe }
        if ('Aggressive', 'All' -contains $Profile) { $m.Aggressive }
        if ('Optional', 'All' -contains $Profile) { $m.Optional }
        if ('Retired', 'All' -contains $Profile) { $m.Retired }
    )
    foreach ($t in $list) {
        $c = $t.Clone()
        if ($c.Service) {
            $c.Path = "HKLM:\SYSTEM\CurrentControlSet\Services\$($c.Service)"
            $c.Name = 'Start'
            $c.Kind = 'DWord'
            $c.OnlyIfKeyExists = $true
        }
        $c.Class = if ($c.Source) { 'documented' } else { 'community' }
        if ($c.Source) { $c.Source = $m.Sources[$c.Source] }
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

# A crash or power cut leaves either the old file or the new one, never half of one.
function Write-FileAtomic([string]$Path, [string]$Text, [string]$Backup) {
    $dir = Split-Path $Path -Parent
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $tmp = "$Path.tmp"
    $utf8 = New-Object Text.UTF8Encoding $true
    $bytes = [byte[]]($utf8.GetPreamble() + $utf8.GetBytes($Text))
    $stream = New-Object IO.FileStream $tmp, ([IO.FileMode]::Create)
    try {
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Flush($true)   # onto the disk, not only into the Windows cache
    } finally { $stream.Dispose() }
    if (-not (Test-Path -LiteralPath $Path)) { [IO.File]::Move($tmp, $Path) }
    elseif ($Backup) { [IO.File]::Replace($tmp, $Path, $Backup) }
    else { [IO.File]::Replace($tmp, $Path, [NullString]::Value) }
}

# Antivirus and backup programs hold a file for a moment.
function Read-FileText([string]$Path) {
    for ($try = 1; ; $try++) {
        try { return [IO.File]::ReadAllText($Path) }
        catch {
            if ($try -ge 5) { throw "The backup $Path cannot be opened, so nothing was changed: $($_.Exception.Message)" }
            Start-Sleep -Milliseconds 200
        }
    }
}

function ConvertFrom-StateJson([string]$Text) {
    if (-not $Text.Trim([char[]](0, 9, 10, 13, 32, 0xFEFF))) { throw 'the file is empty' }
    $data = ConvertFrom-Json -InputObject $Text
    # Windows PowerShell can write a list as {"value":[...],"Count":2}
    if ($data -isnot [array] -and -not $data.Id -and $data.PSObject.Properties['value']) { $data = $data.value }
    foreach ($entry in @($data)) {
        if (-not $entry.Id) { throw 'an entry has no Id' }
        $entry
    }
}

# The format is the one of the first release, so every version can read every backup.
function Read-State($StatePath) {
    $files = @($StatePath, "$StatePath.bak" | Where-Object { Test-Path -LiteralPath $_ })
    if (-not $files.Count) { return }
    foreach ($file in $files) {
        $text = Read-FileText $file   # throws when the file cannot be opened: a locked file is not a damaged one
        try { $entries = @(ConvertFrom-StateJson $text) }
        catch {
            $problem = $_.Exception.Message
            # It is newer than the .bak copy, so it may hold originals that exist nowhere else.
            if ($file -eq $StatePath) {
                $keep = "$file.damaged-$((Get-Item -LiteralPath $file).LastWriteTimeUtc.ToString('yyyyMMddHHmmss', [Globalization.CultureInfo]::InvariantCulture))"
                if (-not (Test-Path -LiteralPath $keep)) { Copy-Item -LiteralPath $file -Destination $keep }
            }
            continue
        }
        if ($file -ne $StatePath) { Write-Warning "$StatePath is missing or damaged. Using the copy from one step earlier: $file" }
        return $entries
    }
    # Going on with an empty backup would record today's changed values as your originals.
    throw "The backup $StatePath cannot be read ($problem). Nothing was changed. Keep the file; only if you want to start over, rename it and its .bak copy."
}

function Save-State($StatePath, $Entries) {
    Write-FileAtomic $StatePath (ConvertTo-Json -InputObject @($Entries) -Depth 4) "$StatePath.bak"
}

function Remove-State($StatePath) {
    # The copy goes first: if this stops halfway, the full backup is what is left.
    foreach ($file in "$StatePath.bak", $StatePath) {
        if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
    }
}

function New-BackupEntry($Id, $Path, $Name, $Now) {
    [pscustomobject]@{ Id = $Id; Path = $Path; Name = $Name; Existed = $Now.Existed; Value = $Now.Value; Kind = $Now.Kind }
}

# Records originals, all in one write, before anything changes. An entry that is already there is never
# overwritten: it holds the value from before the very first run. Returns the ids it added.
function Add-Backup($StatePath, [object[]]$Entries) {
    $state = @(Read-State $StatePath)
    $known = @($state | ForEach-Object { $_.Id })
    $new = @($Entries | Where-Object { $_ -and $known -notcontains $_.Id })
    if (-not $new.Count) { return }
    Save-State $StatePath ($state + $new)
    $new | ForEach-Object { $_.Id }
}

# Notes that the user picked these changes, so they are never called a leftover of an older version.
function Set-Chosen($StatePath, [string[]]$Ids) {
    $state = @(Read-State $StatePath)
    $new = @($state | Where-Object { $Ids -contains $_.Id -and -not $_.Chosen })
    if (-not $new.Count) { return }
    $new | Add-Member -NotePropertyName Chosen -NotePropertyValue $true -Force
    Save-State $StatePath $state
}

function Remove-Backup($StatePath, [string[]]$Ids) {
    $state = @(Read-State $StatePath | Where-Object { $Ids -notcontains $_.Id })
    if ($state.Count) { Save-State $StatePath $state } else { Remove-State $StatePath }
}

function Test-RegValue($Path, $Name, $Value) {
    $now = Get-RegValue $Path $Name
    $now.Existed -and "$($now.Value)" -eq "$Value"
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
    if (-not (Test-RegValue $Path $Name $Value)) { throw 'Windows did not keep the new value.' }
}

function Get-TweakStatus($Tweak, $Now) {
    if ($Tweak.OnlyIfKeyExists -and -not (Test-Path -LiteralPath $Tweak.Path)) { return 'NotInstalled' }
    if ($Now.Existed) {
        if ("$($Now.Value)" -eq "$($Tweak.Value)") { return 'AlreadySet' }
        if ($Tweak.Default -and "$($Now.Value)" -ne $Tweak.Default) { return 'Skipped: you set this up yourself' }
        if ($Tweak.Keep -and "$($Now.Value)" -eq $Tweak.Keep) { return 'Skipped: your value is stricter' }
    }
    'WouldApply'
}

function Invoke-Tweaks {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()]$Tweaks,
        [string[]]$Tasks = @(),
        [Parameter(Mandatory)][string]$StatePath,
        [switch]$DryRun,
        [switch]$Chosen   # picked one by one, not part of a profile
    )
    # 1. Look only.
    $plan = @(
        foreach ($t in $Tweaks) {
            $now = Get-RegValue $t.Path $t.Name
            [pscustomobject]@{
                Id = $t.Id; Status = Get-TweakStatus $t $now; Why = $t.Why; Tweak = $t; Task = $null
                Entry = New-BackupEntry $t.Id $t.Path $t.Name $now
            }
        }
        foreach ($task in $Tasks) {
            $status = try {
                $state = Get-TaskState $task
                if (-not $state) { 'NotInstalled' } elseif ($state -eq 'Disabled') { 'AlreadySet' } else { 'WouldApply' }
            } catch { "Failed: $($_.Exception.Message)" }
            [pscustomobject]@{
                Id = "task|$(($task -split '\\')[-1])"; Status = $status; Why = 'Telemetry / feedback scheduled task'; Tweak = $null; Task = $task
                Entry = New-BackupEntry "task|$task" '' '' @{ Existed = $true; Value = ''; Kind = '' }
            }
        }
    )
    $todo = @($plan | Where-Object { $_.Status -eq 'WouldApply' })
    if ($todo.Count -and -not $DryRun) {
        # 2. Every original goes to disk in one write. If that fails, this throws and nothing has changed.
        $added = @(Add-Backup $StatePath @($todo | ForEach-Object { $_.Entry }))
        # 3. Change.
        $unchanged = @()
        foreach ($p in $todo) {
            try {
                if ($p.Task) { Set-TaskEnabled $p.Task $false }
                else { Set-TweakValue $p.Tweak.Path $p.Tweak.Name $p.Tweak.Kind $p.Tweak.Value }
                $p.Status = 'Applied'
            } catch {
                $p.Status = "Failed: $($_.Exception.Message)"
                if ($added -contains $p.Entry.Id -and (Test-Unchanged $p)) { $unchanged += $p.Entry.Id }
            }
        }
        # A change that did not happen leaves nothing to undo.
        if ($unchanged.Count) { Remove-Backup $StatePath $unchanged }
    }
    if ($Chosen -and -not $DryRun) {
        Set-Chosen $StatePath @($plan | Where-Object { 'Applied', 'AlreadySet' -contains $_.Status } | ForEach-Object { $_.Entry.Id })
    }
    $plan | Select-Object Id, Status, Why
}

function Test-Unchanged($Planned) {
    try {
        if ($Planned.Task) { return (Get-TaskState $Planned.Task) -ne 'Disabled' }
        $old = $Planned.Entry
        if ($old.Existed) { return Test-RegValue $old.Path $old.Name $old.Value }
        -not (Get-RegValue $old.Path $old.Name).Existed
    } catch { $false }
}

# Returns what happened, or throws. Only entries that match the lists in tweaks.psd1 (or a startup switch)
# are restored, so an edited state file cannot make an elevated restore write anywhere else.
function Restore-Entry($Entry, $Tweaks, $Tasks) {
    if ($Entry.Id -eq 'power.plan') { return Restore-PowerPlan $Entry.Value }
    if ($Entry.Id -like 'task|*') {
        $task = $Entry.Id.Substring(5)
        if ($Tasks -notcontains $task) { return 'Kept: unknown to this version' }
        if (-not (Get-TaskState $task)) { return 'Gone: Windows no longer has this task' }
        Set-TaskEnabled $task $true
        if ((Get-TaskState $task) -eq 'Disabled') { throw 'The task is still disabled.' }
        return 'Restored'
    }
    $target = $Tweaks | Where-Object { $_.Id -eq $Entry.Id } | Select-Object -First 1
    if (-not $target -and $Entry.Id -like 'startup|*' -and $script:StartupApprovedPaths -contains $Entry.Path) { $target = $Entry }
    if (-not $target) { return 'Kept: unknown to this version' }
    if ($target.OnlyIfKeyExists -and -not (Test-Path -LiteralPath $target.Path)) { return 'Gone: no longer installed' }
    if ($Entry.Existed) {
        $value = $Entry.Value
        if ($Entry.Kind -eq 'Binary' -and $value -isnot [array] -and $value.PSObject.Properties['value']) { $value = $value.value }
        Set-TweakValue $target.Path $target.Name $Entry.Kind $value
    } elseif ((Get-RegValue $target.Path $target.Name).Existed) {
        Remove-ItemProperty -LiteralPath $target.Path -Name $target.Name
        if ((Get-RegValue $target.Path $target.Name).Existed) { throw 'The value is still there.' }
    }
    'Restored'
}

# What could not be put back stays in the backup, so the next Restore tries it again.
function Restore-Tweaks {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()]$Tweaks,
        [Parameter(Mandatory)][string]$StatePath,
        [string[]]$Tasks = @(),
        [string[]]$OnlyIds
    )
    $remaining = @()
    $entries = @(Read-State $StatePath)
    foreach ($e in $entries) {
        if ($PSBoundParameters.ContainsKey('OnlyIds') -and $OnlyIds -notcontains $e.Id) { $remaining += $e; continue }
        $status = try { Restore-Entry $e $Tweaks $Tasks } catch { "Failed: $($_.Exception.Message)" }
        if ($status -match '^(Failed|Kept)') { $remaining += $e }
        [pscustomobject]@{ Id = $e.Id; Status = $status }
    }
    if (-not $remaining.Count) { Remove-State $StatePath }
    elseif ($remaining.Count -lt $entries.Count) { Save-State $StatePath $remaining }
}

# Changes in this PC's backup that this version would not make any more: retired entries, Sticky Keys
# settings an older version overwrote, a power plan nobody asked for, and entries that used to be in a
# profile and are optional now.
function Get-OutdatedBackupIds {
    param([Parameter(Mandatory)][string]$StatePath)
    $m = Get-Manifest
    $retired = @($m.Retired | ForEach-Object { $_.Id }) + @($m.RetiredTasks | ForEach-Object { "task|$_" })
    $optional = @($m.Optional | ForEach-Object { $_.Id })
    $guarded = @{}
    foreach ($t in Get-Tweaks -Profile All) { if ($t.Default) { $guarded[$t.Id] = $t.Default } }
    foreach ($e in @(Read-State $StatePath)) {
        if ($retired -contains $e.Id) { $e.Id }
        elseif ($e.Existed -and $guarded[$e.Id] -and "$($e.Value)" -ne $guarded[$e.Id]) { $e.Id }
        elseif (($e.Id -eq 'power.plan' -or $optional -contains $e.Id) -and -not $e.Chosen) { $e.Id }
    }
}

# --- Scheduled tasks ----------------------------------------------------------

function Split-TaskName($FullName) {
    $i = $FullName.LastIndexOf('\')
    @{ TaskPath = $FullName.Substring(0, $i + 1); TaskName = $FullName.Substring($i + 1) }
}

# Nothing when the task does not exist. Any other problem throws, so it is not mistaken for "no such task".
function Get-TaskState($FullName) {
    $name = Split-TaskName $FullName
    try { [string](Get-ScheduledTask @name -ErrorAction Stop).State }
    catch { if ($_.CategoryInfo.Category -ne 'ObjectNotFound') { throw } }
}

function Set-TaskEnabled($FullName, [bool]$Enabled) {
    $name = Split-TaskName $FullName
    if ($Enabled) { Enable-ScheduledTask @name -ErrorAction Stop | Out-Null }
    else { Disable-ScheduledTask @name -ErrorAction Stop | Out-Null }
}

function Disable-Tasks {
    param([Parameter(Mandatory)][string[]]$Tasks, [Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    Invoke-Tweaks -Tweaks @() -Tasks $Tasks -StatePath $StatePath -DryRun:$DryRun
}

# --- Power plan (only when you ask for it) ------------------------------------

function Get-ActivePlan { [regex]::Match("$(powercfg /getactivescheme)", $script:GuidPattern).Value }
function Get-PlanIds { [regex]::Matches("$(powercfg /list)", $script:GuidPattern) | ForEach-Object { $_.Value } }
function Set-ActivePlan($Id) {
    powercfg /setactive $Id | Out-Null
    if ((Get-ActivePlan) -ne $Id) { throw 'Windows kept another power plan active.' }
}

function Restore-PowerPlan($Id) {
    if ("$Id" -notmatch "^$($script:GuidPattern)$") { throw 'The backup holds no valid power plan.' }
    $plans = @(Get-PlanIds)
    if ($plans -contains $Id) { Set-ActivePlan $Id; return 'Restored' }
    if ($plans -notcontains $script:BalancedGuid) { throw 'Your old power plan no longer exists.' }
    Set-ActivePlan $script:BalancedGuid
    'Restored: your old power plan no longer exists, so Balanced is active'
}

# 7900X3D, 7950X3D, 9900X3D, 9950X3D, 7945HX3D, 9955HX3D: only one of the two chiplets has the big cache.
# The 9950X3D2 has it on both. Every single-chiplet X3D is a Ryzen 5 or 7.
function Test-DualCcdX3D([string]$CpuName) { $CpuName -match 'Ryzen 9\s+\w*X3D(?!2)' }

function Get-CpuName {
    "$((Get-RegValue 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' 'ProcessorNameString').Value)".Trim()
}

function Test-ModernStandby {
    $api = 'CS2Boost.PowerApi' -as [type]
    if (-not $api) { $api = Add-Type -Namespace CS2Boost -Name PowerApi -PassThru -MemberDefinition @'
[DllImport("powrprof.dll")]
public static extern uint CallNtPowerInformation(int level, IntPtr input, uint inputSize, [Out] byte[] output, uint outputSize);
'@
    }
    $capabilities = New-Object byte[] 76   # SYSTEM_POWER_CAPABILITIES, AoAc is byte 20
    if ($api::CallNtPowerInformation(4, [IntPtr]::Zero, 0, $capabilities, 76) -ne 0) { return $false }
    $capabilities[20] -ne 0
}

function Get-PowerPlanBlocker {
    if (Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue) { return 'laptop (battery present)' }
    if (Test-DualCcdX3D (Get-CpuName)) { return 'this X3D processor needs Balanced: High performance stops Windows from keeping a game on the cores with the big cache' }
    if (Test-ModernStandby) { return 'Modern Standby PCs only support Balanced' }
}

function Set-HighPerformancePlan {
    param([Parameter(Mandatory)][string]$StatePath, [switch]$DryRun)
    $result = { param($s) [pscustomobject]@{ Id = 'power.plan'; Status = $s; Why = 'High performance power plan. The one CS2 test we found measured no gain' } }
    $blocker = Get-PowerPlanBlocker
    if ($blocker) { return & $result "Skipped: $blocker" }
    if (@(Get-PlanIds) -notcontains $script:HighPerfGuid) { return & $result 'Skipped: plan not available' }
    $active = Get-ActivePlan
    if ($active -eq $script:HighPerfGuid) {
        if (-not $DryRun) { Set-Chosen $StatePath 'power.plan' }
        return & $result 'AlreadySet'
    }
    if ($DryRun) { return & $result 'WouldApply' }
    [void](Add-Backup $StatePath (New-BackupEntry 'power.plan' '' '' @{ Existed = $true; Value = $active; Kind = '' }))
    # Versions before the -PowerPlan switch did it unasked, without this note.
    Set-Chosen $StatePath 'power.plan'
    Set-ActivePlan $script:HighPerfGuid
    & $result 'Applied'
}

# --- Who is signed in ----------------------------------------------------------

# Owners of the desktop in this session, as Sid + Name.
function Get-ShellOwners {
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    foreach ($shell in Get-CimInstance Win32_Process -Filter "Name='explorer.exe' AND SessionId=$session" -ErrorAction SilentlyContinue) {
        $sid = (Invoke-CimMethod -InputObject $shell -MethodName GetOwnerSid).Sid
        $owner = Invoke-CimMethod -InputObject $shell -MethodName GetOwner
        if ($sid) { [pscustomobject]@{ Sid = $sid; Name = "$($owner.Domain)\$($owner.User)" } }
    }
}

# When a standard user types another account's password into the administrator prompt, every HKCU change
# would go to that other account. Returns the name of the signed-in user in that case, else nothing.
function Get-OtherSignedInUser {
    try { $owners = @(Get-ShellOwners) } catch { return }
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    if ($owners.Count -and @($owners | ForEach-Object { $_.Sid }) -notcontains $me) { $owners[0].Name }
}

# --- Windows version -----------------------------------------------------------

# Source: https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information (2026-12-11)
# and https://support.faceit.com/hc/en-us/articles/23117181142556-Windows-Security-Requirements-FAQ
function Get-WindowsNote([int]$Build, [string]$Edition) {
    if ($Edition -like 'Server*') { return }
    if ($Build -eq 19045) { return 'Windows 10: FACEIT accepts 22H2 with Extended Security Updates until October 2027, then Windows 11 only.' }
    if ($Build -lt 22000) { return 'This Windows version is too old for FACEIT.' }
    if ($Build -lt 26200 -and $Edition -match '^(Core|Professional)') {
        'This Windows version gets no more security updates on Home and Pro. Install the newest one in Windows Update.'
    }
}

# --- Startup programs ----------------------------------------------------------

function New-StartupItem($Hive, $Name, $Command, $Approved) {
    $flag = (Get-RegValue $Approved $Name).Value
    [pscustomobject]@{
        Name     = $Name
        Command  = $Command
        Enabled  = -not ($flag -and ($flag[0] % 2) -eq 1)
        Approved = $Approved
        Id       = "startup|$Hive|$Name"
    }
}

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
        foreach ($name in ($run.GetValueNames() | Where-Object { $_ })) {
            New-StartupItem $k.Hive $name ($run.GetValue($name)) $k.Approved
        }
    }
    # Startup folders: Task Manager keeps the switch under the file name.
    $folders = @(
        @{ Hive = 'UserFolder'; Path = [Environment]::GetFolderPath('Startup'); Approved = $script:StartupApprovedPaths[3] }
        @{ Hive = 'CommonFolder'; Path = [Environment]::GetFolderPath('CommonStartup'); Approved = $script:StartupApprovedPaths[4] }
    )
    foreach ($f in $folders) {
        if (-not $f.Path -or -not (Test-Path -LiteralPath $f.Path)) { continue }
        foreach ($file in Get-ChildItem -LiteralPath $f.Path -File | Where-Object { $_.Name -ne 'desktop.ini' }) {
            New-StartupItem $f.Hive $file.Name $file.FullName $f.Approved
        }
    }
}

# Same effect as the toggle in Task Manager > Startup apps.
function Disable-StartupItem {
    param([Parameter(Mandatory)]$Item, [Parameter(Mandatory)][string]$StatePath)
    $entry = New-BackupEntry $Item.Id $Item.Approved $Item.Name (Get-RegValue $Item.Approved $Item.Name)
    [void](Add-Backup $StatePath $entry)
    Set-TweakValue $Item.Approved $Item.Name 'Binary' ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
}

# --- Measurement ---------------------------------------------------------------

# Reads a PresentMon CSV (1.x, 2.x or default columns). Keeps only CS2's busiest swap chain: a second one,
# such as an overlay window, has long gaps that would end up in the 1% low.
# Import-Csv would build an object of 28 properties for each of some 40,000 frames.
function Import-PresentMonCsv {
    param([Parameter(Mandatory)][string]$CsvPath, [string]$ProcessName = 'cs2.exe')
    $path = (Resolve-Path -LiteralPath $CsvPath).ProviderPath
    $invariant = [Globalization.CultureInfo]::InvariantCulture
    $float = [Globalization.NumberStyles]::Float
    $comma = [char[]]','
    $chains = @{}
    $width = 0
    $ms = 0.0
    # Not [IO.File]::ReadLines: an error halfway would leave the file locked.
    $reader = New-Object IO.StreamReader $path
    try { while ($null -ne ($line = $reader.ReadLine())) {
        $f = $line.Split($comma)
        if (-not $width) {
            $width = $f.Length
            $index = @{}
            for ($i = 0; $i -lt $width; $i++) { $index[$f[$i].Trim([char[]]' "')] = $i }
            $column = { param([string[]]$Names) foreach ($n in $Names) { if ($index.ContainsKey($n)) { return $index[$n] } }; -1 }
            $time = & $column 'MsBetweenPresents', 'FrameTime'
            $app = & $column 'Application', 'ProcessName'
            $chain = & $column 'SwapChainAddress', 'SwapChain'
            $mode = & $column 'PresentMode'
            $latency = & $column 'MsAllInputToPhotonLatency', 'AllInputToPhotonLatency'
            if ($time -lt 0) { throw "No frametime column in $CsvPath (expected MsBetweenPresents or FrameTime)." }
            continue
        }
        if ($f.Length -ne $width) { continue }   # a cut-off last line
        if ($app -ge 0 -and $f[$app] -ne $ProcessName) { continue }
        if (-not [double]::TryParse($f[$time], $float, $invariant, [ref]$ms) -or $ms -le 0) { continue }
        $id = if ($chain -ge 0) { $f[$chain] } else { 'all' }
        $c = $chains[$id]
        if (-not $c) {
            $c = [pscustomobject]@{
                Times = New-Object 'Collections.Generic.List[double]'
                Input = New-Object 'Collections.Generic.List[double]'
                Modes = @{}
            }
            $chains[$id] = $c
        }
        $c.Times.Add($ms)
        if ($mode -ge 0) { $c.Modes[$f[$mode]]++ }
        if ($latency -ge 0 -and [double]::TryParse($f[$latency], $float, $invariant, [ref]$ms) -and $ms -gt 0) { $c.Input.Add($ms) }
    } } finally { $reader.Dispose() }
    if (-not $chains.Count) { throw "No frames of $ProcessName in $CsvPath. Was CS2 rendering during the capture?" }
    $main = $chains.Values | Sort-Object { $_.Times.Count } -Descending | Select-Object -First 1
    [pscustomobject]@{
        FrameTimes  = $main.Times.ToArray()
        InputMs     = $main.Input.ToArray()
        PresentMode = "$(($main.Modes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key)"
        SwapChains  = $chains.Count
    }
}

function Import-FrameTimes {
    param([Parameter(Mandatory)][string]$CsvPath)
    (Import-PresentMonCsv $CsvPath).FrameTimes
}

function Get-Median([double[]]$Values) {
    if (-not $Values.Length) { return }
    $s = [double[]]$Values.Clone()
    [array]::Sort($s)
    $mid = [int][math]::Floor($s.Length / 2)
    if ($s.Length % 2) { $s[$mid] } else { ($s[$mid - 1] + $s[$mid]) / 2 }
}

function Get-FrameStats {
    param([Parameter(Mandatory)][double[]]$FrameTimes)
    $sorted = [double[]]$FrameTimes.Clone()
    [array]::Sort($sorted)
    $n = $sorted.Length
    # nearest-rank percentile; [decimal] avoids 0.999 * 1000 rounding up to rank 1000
    $at = { param([decimal]$p) $sorted[[int][math]::Ceiling($p * $n) - 1] }
    $median = & $at 0.5
    $sum = 0.0
    $near = 0
    foreach ($ms in $sorted) {
        $sum += $ms
        if ($ms -ge 0.97 * $median -and $ms -le 1.03 * $median) { $near++ }
    }
    [pscustomobject]@{
        Frames   = $n
        Seconds  = [math]::Round($sum / 1000, 1)
        AvgFps   = [math]::Round(1000 * $n / $sum, 1)
        Low1Fps  = [math]::Round(1000 / (& $at 0.99), 1)    # 99th percentile, not the average of the worst 1 %
        Low01Fps = [math]::Round(1000 / (& $at 0.999), 1)
        SpreadMs = [math]::Round((& $at 0.95) - (& $at 0.05), 3)   # the middle 90 % of the frames fit in this
        Capped   = $near -ge 0.8 * $n                        # a frame limiter holds nearly every frame at one length
    }
}

# Measures one run from a CSV: what Measure.ps1 stores and compares.
function Get-RunStats {
    param([Parameter(Mandatory)][string]$CsvPath)
    $capture = Import-PresentMonCsv $CsvPath
    $run = Get-FrameStats -FrameTimes $capture.FrameTimes
    $median = Get-Median $capture.InputMs
    $run | Add-Member -NotePropertyMembers @{
        File         = Split-Path $CsvPath -Leaf
        PresentMode  = $capture.PresentMode
        InputMs      = $(if ($null -ne $median) { [math]::Round($median, 2) })
        InputSamples = $capture.InputMs.Length
    } -PassThru
}

# Student's t: two-sided 95 %, and the point that gives an 80 % chance to find a difference. Index = df - 1.
$script:T95 = 12.706, 4.303, 3.182, 2.776, 2.571, 2.447, 2.365, 2.306, 2.262, 2.228, 2.201, 2.179, 2.160, 2.145, 2.131, 2.120, 2.110, 2.101
$script:T80 = 1.376, 1.061, 0.978, 0.941, 0.920, 0.906, 0.896, 0.889, 0.883, 0.879, 0.876, 0.873, 0.870, 0.868, 0.866, 0.865, 0.863, 0.862

# Ratio of the geometric means (B against A) with a Welch 95 % interval on the logarithms, in percent.
# One number per run goes in, never single frames: 40,000 frames of one run are still one run.
function Compare-Runs([double[]]$A, [double[]]$B) {
    $result = [pscustomobject]@{ Verdict = 'TooFewRuns'; Delta = $null; Low = $null; High = $null; Detectable = $null }
    if (-not $A.Length -or -not $B.Length -or @(@($A) + @($B) | Where-Object { $_ -le 0 }).Count) { return $result }
    $sides = foreach ($side in $A, $B) {
        $logs = @(foreach ($x in $side) { [math]::Log($x) })
        $mean = ($logs | Measure-Object -Average).Average
        $squares = 0.0
        foreach ($x in $logs) { $squares += ($x - $mean) * ($x - $mean) }
        $variance = if ($logs.Count -gt 1) { $squares / ($logs.Count - 1) / $logs.Count } else { 0.0 }
        @{ Mean = $mean; Variance = $variance; Df = $logs.Count - 1 }
    }
    $percent = { param($x) 100 * ([math]::Exp($x) - 1) }
    $d = $sides[1].Mean - $sides[0].Mean
    $result.Delta = & $percent $d
    if ($A.Length -lt 3 -or $B.Length -lt 3) { return $result }

    $v = $sides[0].Variance + $sides[1].Variance
    $df = $sides[0].Df + $sides[1].Df
    if ($v -gt 0) {
        $df = [math]::Floor($v * $v / ($sides[0].Variance * $sides[0].Variance / $sides[0].Df + $sides[1].Variance * $sides[1].Variance / $sides[1].Df))
    }
    # Rounding df down and stopping at 18 both make the interval a little wider, never narrower.
    $i = [math]::Max(1, [math]::Min([int]$df, 18)) - 1
    # Values are stored with one decimal, so runs that look identical are not exact to more than about 0.05 %.
    $se = [math]::Max([math]::Sqrt($v), 0.0005)
    $half = $script:T95[$i] * $se
    $result.Low = & $percent ($d - $half)
    $result.High = & $percent ($d + $half)
    $result.Detectable = & $percent (($script:T95[$i] + $script:T80[$i]) * $se)
    $result.Verdict = if ($d - $half -gt 0) { 'Higher' } elseif ($d + $half -lt 0) { 'Lower' } else { 'Unclear' }
    $result
}

function Get-GeoMean([double[]]$Values) {
    $sum = 0.0
    foreach ($x in $Values) { $sum += [math]::Log($x) }
    [math]::Exp($sum / $Values.Length)
}

function Get-SystemSnapshot {
    $os = Get-CimInstance Win32_OperatingSystem
    [pscustomobject]@{
        Processes       = @(Get-Process).Count
        RunningServices = @(Get-Service -ErrorAction SilentlyContinue | Where-Object Status -eq 'Running').Count
        RamUsedMB       = [int](($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1KB)
        RamTotalMB      = [int]($os.TotalVisibleMemorySize / 1KB)
    }
}

# How busy the processor is right now, in percent. Not Get-Counter: its counter names are translated.
function Get-CpuBusy([int]$Seconds = 5) {
    $read = {
        Get-CimInstance Win32_PerfRawData_PerfOS_Processor | Where-Object { $_.Name -ne '_Total' } | Sort-Object Name
    }
    try {
        $first = @(& $read)
        Start-Sleep -Seconds $Seconds
        $second = @(& $read)
        if (-not $first.Count -or $first.Count -ne $second.Count) { return }
        $busy = for ($i = 0; $i -lt $first.Count; $i++) {
            $idle = [double]$second[$i].PercentIdleTime - [double]$first[$i].PercentIdleTime
            $all = [double]$second[$i].Timestamp_Sys100NS - [double]$first[$i].Timestamp_Sys100NS
            [math]::Max(0.0, [math]::Min(100.0, 100 - 100 * $idle / $all))
        }
        [math]::Round(($busy | Measure-Object -Average).Average, 1)
    } catch { Write-Verbose "CPU load skipped: $($_.Exception.Message)" }
}

# Build number of the installed CS2, from Steam's own manifest.
function Get-Cs2BuildId {
    $steam = (Get-RegValue 'HKCU:\SOFTWARE\Valve\Steam' 'SteamPath').Value
    if (-not $steam) { return }
    $folders = @($steam)
    $list = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $list) {
        $folders += [regex]::Matches([IO.File]::ReadAllText($list), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }
    }
    foreach ($folder in $folders) {
        $manifest = "$folder\steamapps\appmanifest_730.acf"
        if (-not (Test-Path -LiteralPath $manifest)) { continue }
        $id = [regex]::Match([IO.File]::ReadAllText($manifest), '"buildid"\s+"(\d+)"').Groups[1].Value
        if ($id) { return $id }
    }
}

# What has to be equal on both sides of a comparison.
function Get-MeasureSystem {
    $gpu = Get-CimInstance Win32_VideoController | Sort-Object { $_.Name -notmatch 'NVIDIA|Radeon RX' } | Select-Object -First 1
    $windows = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [Environment]::OSVersion.Version.Build
    [pscustomobject]@{
        Gpu          = $gpu.Name
        Driver       = $(if ($gpu.Name -match 'NVIDIA') { ConvertTo-NvidiaVersion $gpu.DriverVersion } else { $gpu.DriverVersion })
        Cpu          = Get-CpuName
        WindowsBuild = $build
        Windows      = "$build.$((Get-RegValue $windows 'UBR').Value)"
        Cs2Build     = Get-Cs2BuildId
        Desktop      = $(if ($gpu.CurrentRefreshRate) { "$($gpu.CurrentHorizontalResolution)x$($gpu.CurrentVerticalResolution) $($gpu.CurrentRefreshRate) Hz" })
        PowerPlan    = Get-ActivePlan
        Hags         = (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode').Value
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
    $note = "If $($data.Latest) misbehaves or your 1% lows got worse, try $($data.Fallback)."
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

function Format-Number([string]$Format, $Values) { [string]::Format([Globalization.CultureInfo]::InvariantCulture, $Format, @($Values)) }

# How many different starts of Windows the sessions cover. Unknown ones (imported files) do not count.
function Get-BootGroups($Sessions) {
    $boots = @()
    foreach ($s in $Sessions) {
        if (-not $s.Boot) { continue }
        $time = [datetime]$s.Boot
        # Windows recalculates the boot time after a clock correction, so allow for two minutes.
        $match = $boots | Where-Object { [math]::Abs(($_.Time - $time).TotalMinutes) -lt 2 } | Select-Object -First 1
        if ($match) { $match.Sessions += $s } else { $boots += [pscustomobject]@{ Time = $time; Sessions = @($s) } }
    }
    $boots
}

# One shape for both file formats. Version 1 files hold a single median and no runs.
function ConvertTo-Measurement($Data) {
    $sessions = @(if ($Data.Schema) { $Data.Sessions } else { [pscustomobject]@{ System = $Data; Snapshot = $Data; Runs = @() } })
    $withRuns = @($sessions | Where-Object { @($_.Runs).Count })
    $m = [pscustomobject]@{
        OldFormat = -not $Data.Schema
        Systems   = @($sessions | ForEach-Object { $_.System })
        Rounds    = $withRuns
        Boots     = @(Get-BootGroups $withRuns)
        Runs      = @($withRuns | ForEach-Object { $_.Runs })
        Values    = @{}
    }
    $snapshot = ($sessions | Where-Object { $_.Snapshot } | Select-Object -Last 1).Snapshot
    foreach ($name in 'Processes', 'RunningServices', 'RamUsedMB', 'CpuBusyPct') { $m.Values[$name] = $snapshot.$name }
    foreach ($name in 'AvgFps', 'Low1Fps', 'Low01Fps') {
        $m.Values[$name] = if ($m.Runs.Count) { [math]::Round((Get-GeoMean @($m.Runs | ForEach-Object { $_.$name })), 1) } else { $Data.$name }
    }
    $m
}

# The independent samples: runs, or with 3 or more starts of Windows on both sides, one value per start.
function Get-Samples($Measurement, [string]$Metric, [bool]$PerBoot) {
    if ($PerBoot) {
        foreach ($b in $Measurement.Boots) { Get-GeoMean @($b.Sessions | ForEach-Object { $_.Runs } | ForEach-Object { $_.$Metric }) }
    } else { $Measurement.Runs | ForEach-Object { $_.$Metric } }
}

function Get-Verdict($Average, $Low1, $Agree, $Pairs) {
    if ($Average.Verdict -eq 'TooFewRuns' -or $Low1.Verdict -eq 'TooFewRuns') { return 'Not enough runs to judge: at least 3 on each side, better 5.' }
    $up = @($Average, $Low1 | Where-Object { $_.Verdict -eq 'Higher' }).Count
    $down = @($Average, $Low1 | Where-Object { $_.Verdict -eq 'Lower' }).Count
    $smallest = Format-Number 'With these runs only a change of about {0:0.0} % in average FPS or {1:0.0} % in 1% low would show (4 times out of 5).' $Average.Detectable, $Low1.Detectable
    if (-not ($up + $down)) { return "No difference proven. $smallest" }
    if ($up -and $down) { return 'Mixed: one of average FPS and 1% low went up, the other went down.' }
    if ($Agree -lt $Pairs) { return "No difference proven: the rounds disagree about the direction. $smallest" }
    $word = if ($up) { 'Faster' } else { 'Slower' }
    $parts = foreach ($x in @(@{ Name = 'average FPS'; Data = $Average }, @{ Name = '1% low'; Data = $Low1 })) {
        if ($x.Data.Verdict -eq 'Unclear') { "$($x.Name) not proven" }
        else { Format-Number "$($x.Name) {0:+0.0;-0.0} % (95 % range {1:+0.0;-0.0;0.0} to {2:+0.0;-0.0;0.0} %)" $x.Data.Delta, $x.Data.Low, $x.Data.High }
    }
    "${word}: $($parts -join ', ')."
}

function New-ComparisonReport {
    param([Parameter(Mandatory)]$Before, [Parameter(Mandatory)]$After)
    $a = ConvertTo-Measurement $Before
    $b = ConvertTo-Measurement $After
    $lines = @('# CS2 before / after', '')
    foreach ($p in 'Gpu', 'Cpu', 'Driver', 'WindowsBuild', 'Cs2Build') {
        $value = $b.Systems[-1].$p
        if ($value) { $lines += "- ${p}: $value" }
    }

    $tables = @()
    $canJudge = $a.Runs.Count -and $b.Runs.Count
    if ($canJudge) {
        $perBoot = $a.Boots.Count -ge 3 -and $b.Boots.Count -ge 3
        $metrics = @(
            @{ Name = 'AvgFps'; Label = 'Average FPS'; Up = 'higher'; Down = 'lower' }
            @{ Name = 'Low1Fps'; Label = '1% low FPS'; Up = 'higher'; Down = 'lower' }
            @{ Name = 'Low01Fps'; Label = '0.1% low FPS (noisy)'; Up = 'higher'; Down = 'lower' }
            @{ Name = 'SpreadMs'; Label = 'Frame-time spread'; Up = 'less even'; Down = 'more even' }
        )
        # Input latency needs enough mouse and keyboard events in every run.
        if (-not @($a.Runs + $b.Runs | Where-Object { -not ($_.InputSamples -ge 200) }).Count) {
            $metrics += @{ Name = 'InputMs'; Label = 'Software input latency'; Up = 'longer'; Down = 'shorter' }
        }
        $compared = @{}
        $tables += '', '| All runs | Change | 95 % range | Smallest change these runs can show | Result |', '|---|---|---|---|---|'
        foreach ($m in $metrics) {
            $r = Compare-Runs @(Get-Samples $a $m.Name $perBoot) @(Get-Samples $b $m.Name $perBoot)
            $compared[$m.Name] = $r
            if ($null -eq $r.Delta) { continue }
            $change = Format-Number '{0:+0.0;-0.0;0.0} %' $r.Delta
            if ($null -eq $r.Low) { $tables += "| $($m.Label) | $change | - | - | too few runs |"; continue }
            $word = switch ($r.Verdict) { 'Higher' { $m.Up } 'Lower' { $m.Down } default { 'not proven' } }
            $tables += Format-Number "| $($m.Label) | $change | {0:+0.0;-0.0;0.0} to {1:+0.0;-0.0;0.0} % | {2:0.0} % | $word |" $r.Low, $r.High, $r.Detectable
        }

        # Does every before/after pair of rounds point the same way?
        $pairs = [math]::Min($a.Rounds.Count, $b.Rounds.Count)
        $lead = if ($compared.AvgFps.Verdict -eq 'Unclear') { 'Low1Fps' } else { 'AvgFps' }
        $agree = 0
        for ($i = 0; $i -lt $pairs; $i++) {
            $x = Get-GeoMean @($a.Rounds[$i].Runs | ForEach-Object { $_.$lead })
            $y = Get-GeoMean @($b.Rounds[$i].Runs | ForEach-Object { $_.$lead })
            if ([math]::Sign($y - $x) -eq [math]::Sign($compared[$lead].Delta)) { $agree++ }
        }
        $lines += '', "**$(Get-Verdict $compared.AvgFps $compared.Low1Fps $agree $pairs)**", ''
        $lines += "Runs: $($a.Runs.Count) before, $($b.Runs.Count) after. Rounds: $($a.Rounds.Count) before, $($b.Rounds.Count) after."
        if ($pairs -ge 2) { $lines += "The direction held in $agree of $pairs rounds." }
        if ($perBoot) { $lines += 'With 3 or more starts of Windows on both sides, each start counts as one sample.' }
        else {
            $lines += 'Fewer than 3 known starts of Windows on a side: a different start alone can look like a gain or loss. To be sure, undo the change, restart, measure "before" again under the same name, then apply it, restart and measure "after" again.'
        }
    }

    $warnings = @()
    $differs = @(foreach ($p in 'Gpu', 'Cpu', 'Driver', 'WindowsBuild', 'Windows', 'Cs2Build', 'Desktop', 'PowerPlan', 'Hags') {
        $seen = @(@($a.Systems) + @($b.Systems) | ForEach-Object { "$($_.$p)" } | Where-Object { $_ } | Sort-Object -Unique)
        if ($seen.Count -gt 1) { $p }
    })
    if ($differs -contains 'Windows') { $differs = @($differs | Where-Object { $_ -ne 'WindowsBuild' }) }
    if ($differs.Count) { $warnings += "Not a like-for-like comparison, these changed: $($differs -join ', '). That is fine only for the one thing you are testing." }
    if (@($a.Runs + $b.Runs | Where-Object { $_.Capped }).Count) { $warnings += 'A frame limit was active (fps_max, V-Sync, G-Sync or the driver). A capped game cannot show a gain in average FPS.' }
    if (@($a.Runs + $b.Runs | Where-Object { "$($_.PresentMode)" -like 'Composed*' }).Count) { $warnings += 'Windows was composing the picture (PresentMode "Composed"). Use Fullscreen in CS2.' }
    if (($a.OldFormat -or $b.OldFormat) -and ($a.Values.AvgFps -or $b.Values.AvgFps)) {
        $warnings += 'A file from an older version holds no single runs, so nobody can say whether this difference is more than noise. Measure again.'
    }
    foreach ($w in $warnings) { $lines += '', "> $w" }

    $lines += '', '| Metric | Before | After | Change |', '|---|---|---|---|'
    $labels = [ordered]@{
        Processes = 'Processes'; RunningServices = 'Running services'; RamUsedMB = 'RAM in use (MB)'; CpuBusyPct = 'Background CPU (%)'
        AvgFps = 'Average FPS'; Low1Fps = '1% low FPS'; Low01Fps = '0.1% low FPS'
    }
    foreach ($m in $labels.Keys) {
        $x = $a.Values[$m]; $y = $b.Values[$m]
        if ($null -eq $x -or $null -eq $y) { continue }
        $change = if ($x) { Format-Number '{0:+0.0;-0.0;0.0} %' (100.0 * ($y - $x) / $x) } else { '-' }
        $lines += Format-Number '| {0} | {1} | {2} | {3} |' $labels[$m], $x, $y, $change
    }
    $lines += $tables
    if ($canJudge) {
        $lines += '', '1% low = 99th percentile of the frame times, shown as FPS. Other tools may show the average of the worst 1 %, which is lower. Frame-time spread = the milliseconds between the 5th and 95th percentile.'
        if ($compared.InputMs) { $lines += '', 'Software input latency = from the moment Windows sees a key or mouse event until the frame reaches the display. The mouse itself and the monitor are not in it.' }
    }

    if ($a.Values.AvgFps -and $b.Values.AvgFps) {
        $values = @($a.Values.AvgFps, $b.Values.AvgFps, $a.Values.Low1Fps, $b.Values.Low1Fps)
        $top = [int]([math]::Ceiling(($values | Measure-Object -Maximum).Maximum / 100) * 100)
        $bars = ($values | ForEach-Object { Format-Number '{0}' $_ }) -join ', '
        $lines += '', '```mermaid', 'xychart-beta', '    title "CS2 FPS"',
            '    x-axis ["Avg before", "Avg after", "1% low before", "1% low after"]',
            "    y-axis `"FPS`" 0 --> $top", "    bar [$bars]", '```'
    }
    $lines -join "`n"
}

Export-ModuleMember -Function Get-Manifest, Get-Tweaks, Invoke-Tweaks, Restore-Tweaks, Get-OutdatedBackupIds,
    Set-HighPerformancePlan, Test-DualCcdX3D, Get-OtherSignedInUser, Get-WindowsNote,
    Get-StartupItems, Disable-StartupItem, Import-PresentMonCsv, Import-FrameTimes, Get-FrameStats, Get-RunStats,
    Compare-Runs, Get-SystemSnapshot, Get-CpuBusy, Get-MeasureSystem, Write-FileAtomic,
    Get-GpuFamily, ConvertTo-NvidiaVersion, Get-DriverAdvice, New-ComparisonReport, Disable-Tasks
