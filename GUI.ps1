<#
.SYNOPSIS
  Simple window for CS2 Windows Boost. Start it with GUI.bat.
  Same actions as Optimize.ps1; FACEIT requirements, Defender and Windows Update are never touched.
.PARAMETER Screenshot
  Builds the window, saves it as a PNG and exits (used by the tests).
#>
param(
    [string]$Screenshot,
    [ValidateSet('auto', 'en', 'tr')][string]$Lang = 'auto'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
Import-Module (Join-Path $PSScriptRoot 'src\CS2Boost.psm1') -Force

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $Screenshot) {
    Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList @(
        '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Lang', $Lang)
    return
}

$all = & ([scriptblock]::Create((Get-Content (Join-Path $PSScriptRoot 'src\gui-strings.psd1') -Raw -Encoding UTF8)))
if ($Lang -eq 'auto') { $Lang = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'tr') { 'tr' } else { 'en' } }
$T = $all[$Lang]
$StatePath = Join-Path $env:LOCALAPPDATA 'CS2Boost\state.json'

# --- look ------------------------------------------------------------------------
function New-Color([string]$hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
$C = @{
    Bg = New-Color '#0d1117'; Card = New-Color '#161b22'; CardOn = New-Color '#1f2a37'; Line = New-Color '#30363d'
    Text = New-Color '#f0f6fc'; Dim = New-Color '#8b949e'; Accent = New-Color '#ff5500'
    Green = New-Color '#3fb950'; Red = New-Color '#f85149'; Yellow = New-Color '#d29922'
}
function New-Font([float]$size, [string]$style = 'Regular', [string]$family = 'Segoe UI') {
    New-Object Drawing.Font($family, $size, [Drawing.FontStyle]$style)
}

function New-Label($text, $x, $y, $w, $h, $font, $color) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $text; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
    $l.Font = $font; $l.ForeColor = $color; $l.BackColor = [Drawing.Color]::Transparent
    $l
}

function New-Button($text, $x, $y, $w, $h, [bool]$primary = $false) {
    $b = New-Object Windows.Forms.Button
    $b.Text = $text; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, $h)
    $b.FlatStyle = 'Flat'; $b.Cursor = [Windows.Forms.Cursors]::Hand
    $b.Font = New-Font 10.5 $(if ($primary) { 'Bold' } else { 'Regular' })
    $b.BackColor = if ($primary) { $C.Accent } else { $C.Card }
    $b.ForeColor = if ($primary) { $C.Bg } else { $C.Text }
    $b.FlatAppearance.BorderColor = if ($primary) { $C.Accent } else { $C.Line }
    $b.FlatAppearance.MouseOverBackColor = if ($primary) { New-Color '#ff7a33' } else { $C.CardOn }
    $b
}

# --- window ----------------------------------------------------------------------
$form = New-Object Windows.Forms.Form
$form.Text = $T.Title
$form.ClientSize = New-Object Drawing.Size(820, 720)
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.BackColor = $C.Bg; $form.ForeColor = $C.Text; $form.Font = New-Font 10
# Dark title bar on Windows 10 20H1+ and 11; ignored elsewhere.
Add-Type -Namespace CS2Boost -Name Dwm -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr hwnd, int attr, ref int value, int size);'
$form.Add_HandleCreated({ $on = 1; [void][CS2Boost.Dwm]::DwmSetWindowAttribute($this.Handle, 20, [ref]$on, 4) })

$form.Controls.Add((New-Label $T.Title 24 14 600 40 (New-Font 22 'Bold') $C.Text))
$form.Controls.Add((New-Label $T.Subtitle 27 56 700 24 (New-Font 10.5) $C.Dim))
$strip = New-Object Windows.Forms.Panel
$strip.Location = New-Object Drawing.Point(0, 88); $strip.Size = New-Object Drawing.Size(820, 3); $strip.BackColor = $C.Accent
$form.Controls.Add($strip)

# status card
$status = New-Object Windows.Forms.Panel
$status.Location = New-Object Drawing.Point(24, 108); $status.Size = New-Object Drawing.Size(772, 92); $status.BackColor = $C.Card
$form.Controls.Add($status)
$status.Controls.Add((New-Label $T.StatusTitle 16 10 300 20 (New-Font 9 'Bold') $C.Dim))
$numbers = New-Label '' 16 32 600 24 (New-Font 11.5 'Bold') $C.Text
$status.Controls.Add($numbers)
$checks = @{}
$x = 16
foreach ($key in 'SecureBoot', 'Tpm', 'MemInt', 'Services') {
    $w = if ($key -eq 'Services') { 260 } else { 150 }
    $checks[$key] = New-Label '' $x 62 $w 22 (New-Font 10) $C.Dim
    $status.Controls.Add($checks[$key])
    $x += $w + 6
}
$refresh = New-Button $T.Refresh 660 10 96 30
$refresh.Font = New-Font 9
$status.Controls.Add($refresh)

# level cards
$form.Controls.Add((New-Label $T.LevelTitle 24 216 400 22 (New-Font 9.5 'Bold') $C.Dim))
$levels = [ordered]@{
    Safe       = @{ Name = $T.SafeName; Desc = $T.SafeDesc; Color = $C.Green }
    Aggressive = @{ Name = $T.AggrName; Desc = $T.AggrDesc; Color = $C.Yellow }
    Extreme    = @{ Name = $T.ExtremeName; Desc = $T.ExtremeDesc; Color = $C.Red }
}
$script:Selected = 'Safe'
$cards = @{}
$x = 24
foreach ($key in $levels.Keys) {
    $lv = $levels[$key]
    $card = New-Object Windows.Forms.Panel
    $card.Location = New-Object Drawing.Point($x, 242); $card.Size = New-Object Drawing.Size(248, 124)
    $card.BackColor = $C.Card; $card.Cursor = [Windows.Forms.Cursors]::Hand; $card.Tag = $key
    $bar = New-Object Windows.Forms.Panel
    $bar.Location = New-Object Drawing.Point(0, 0); $bar.Size = New-Object Drawing.Size(248, 4); $bar.BackColor = $lv.Color; $bar.Tag = $key
    $card.Controls.Add($bar)
    $name = New-Label $lv.Name 16 16 220 30 (New-Font 15 'Bold') $lv.Color
    $desc = New-Label $lv.Desc 17 52 220 64 (New-Font 9.5) $C.Dim
    $name.Tag = $key; $desc.Tag = $key
    $card.Controls.AddRange(@($name, $desc))
    $form.Controls.Add($card)
    $cards[$key] = $card
    $x += 262
}

function Select-Level([string]$key) {
    $script:Selected = $key
    foreach ($k in $cards.Keys) {
        $on = $k -eq $key
        $cards[$k].BackColor = if ($on) { $C.CardOn } else { $C.Card }
        $cards[$k].Controls[0].Height = if ($on) { 6 } else { 2 }
    }
}
$pick = { Select-Level $this.Tag }
foreach ($card in $cards.Values) {
    $card.Add_Click($pick)
    foreach ($child in $card.Controls) { $child.Add_Click($pick) }
}

# actions
$form.Controls.Add((New-Label $T.ActionTitle 24 382 400 22 (New-Font 9.5 'Bold') $C.Dim))
$preview = New-Button $T.Preview 24 408 250 48
$apply = New-Button $T.Apply 286 408 510 48 $true
$apply.Font = New-Font 13 'Bold'
$undo = New-Button $T.Undo 24 470 184 38
$game = New-Button $T.GameMode 220 470 184 38
$driver = New-Button $T.Driver 416 470 184 38
$apps = New-Button $T.RemoveApps 612 470 184 38
$buttons = @($preview, $apply, $undo, $game, $driver, $apps, $refresh)
$form.Controls.AddRange(@($preview, $apply, $undo, $game, $driver, $apps))

$log = New-Object Windows.Forms.TextBox
$log.Multiline = $true; $log.ReadOnly = $true; $log.ScrollBars = 'Vertical'; $log.WordWrap = $true
$log.Location = New-Object Drawing.Point(24, 524); $log.Size = New-Object Drawing.Size(772, 176)
$log.BackColor = New-Color '#010409'; $log.ForeColor = New-Color '#c9d1d9'; $log.BorderStyle = 'FixedSingle'
$log.Font = New-Font 9.5 'Regular' 'Consolas'
$form.Controls.Add($log)

# --- behaviour -------------------------------------------------------------------
function Write-Log([string]$line) { $log.AppendText($line + "`r`n") }

function Ask([string]$text, [string]$icon = 'Question') {
    [Windows.Forms.MessageBox]::Show($form, $text, $T.Title, 'YesNo', $icon) -eq 'Yes'
}

function Set-Check($label, $text, $value) {
    $dot = [char]0x25CF
    $label.Text = "$dot $text"
    $label.ForeColor = if ($value -eq $true) { $C.Green } elseif ($value -eq $false) { $C.Red } else { $C.Dim }
}

function Update-Status {
    $s = Get-SystemSnapshot
    $numbers.Text = '{0}: {1}      {2}: {3:N1} / {4:N1} GB' -f $T.Processes, $s.Processes, $T.Ram, ($s.RamUsedMB / 1024), ($s.RamTotalMB / 1024)
    $sec = Get-SecurityStatus
    Set-Check $checks.SecureBoot $T.SecureBoot $sec.SecureBoot
    Set-Check $checks.Tpm $T.Tpm $sec.TpmReady
    Set-Check $checks.MemInt $T.MemInt $sec.MemoryIntegrity
    Set-Check $checks.Services $T.Services ($sec.BrokenServices.Count -eq 0)
    if ($sec.BrokenServices.Count) { Write-Log ($T.Problems -f ($sec.BrokenServices -join ', ')) }
}

# Runs an action with the window locked and errors shown in a dialog.
function Invoke-Busy([scriptblock]$action) {
    foreach ($b in $buttons) { $b.Enabled = $false }
    $form.Cursor = [Windows.Forms.Cursors]::WaitCursor
    try {
        Write-Log ''
        Write-Log $T.Working
        [Windows.Forms.Application]::DoEvents()
        & $action
    } catch {
        Write-Log "$($T.Error): $($_.Exception.Message)"
        [Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, $T.Error, 'OK', 'Error') | Out-Null
    } finally {
        foreach ($b in $buttons) { $b.Enabled = $true }
        $form.Cursor = [Windows.Forms.Cursors]::Default
    }
}

function Write-Failures($results) {
    foreach ($r in $results | Where-Object { $_.Status -like 'Failed*' }) { Write-Log "  ! $($r.Id): $($r.Status)" }
}

function Request-Restart {
    if (Ask $T.Restart) { Restart-Computer -Force }
}

$preview.Add_Click({
    Invoke-Busy {
        $r = @(Invoke-OptimizeProfile -Profile $script:Selected -StatePath $StatePath -DryRun)
        $s = Get-ResultSummary $r
        Write-Log ($T.PreviewHead -f $levels[$script:Selected].Name, $s.Changed, $s.AlreadySet, $s.Skipped)
        foreach ($item in $r | Where-Object Status -eq 'WouldApply') { Write-Log "  + $($item.Why)" }
    }
})

$apply.Add_Click({
    if ($script:Selected -eq 'Extreme' -and -not (Ask $T.ExtremeWarn 'Warning')) { return }
    Invoke-Busy {
        try { Checkpoint-Computer -Description 'CS2 Windows Boost' -RestorePointType MODIFY_SETTINGS -WarningAction SilentlyContinue } catch {}
        $r = @(Invoke-OptimizeProfile -Profile $script:Selected -StatePath $StatePath)
        $s = Get-ResultSummary $r
        Write-Log ($T.AppliedHead -f $levels[$script:Selected].Name, $s.Changed, $s.AlreadySet, $s.Skipped, $s.Failed)
        Write-Failures $r
        Update-Status
        Request-Restart
    }
})

$undo.Add_Click({
    if (-not (Test-Path $StatePath)) { Write-Log $T.NothingToUndo; return }
    if (-not (Ask $T.UndoAsk)) { return }
    Invoke-Busy {
        $r = @(Invoke-RestoreAll -StatePath $StatePath)
        $s = Get-ResultSummary $r
        Write-Log ($T.UndoHead -f $s.Changed, $s.Failed)
        Write-Failures $r
        Request-Restart
    }
})

# Explorer starts the batch file as the signed-in user, not as administrator.
$game.Add_Click({
    Start-Process explorer.exe -ArgumentList "`"$(Join-Path $PSScriptRoot 'GameSession.bat')`""
    Write-Log $T.GameModeLog
})

$driver.Add_Click({
    Invoke-Busy {
        $build = [Environment]::OSVersion.Version.Build
        $any = $false
        foreach ($gpu in Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA') {
            $a = Get-DriverAdvice -GpuName $gpu.Name -Version (ConvertTo-NvidiaVersion $gpu.DriverVersion) -WindowsBuild $build
            if (-not $a) { continue }
            $any = $true
            $rec = if ($a.Recommended) { $a.Recommended } else { '-' }
            Write-Log ($T.DriverLine -f $a.Gpu, $a.Installed, $rec, $a.Note)
        }
        if (-not $any) { Write-Log $T.DriverNone; return }
        if (Ask $T.DriverOpen) { Start-Process 'https://www.nvidia.com/drivers' }
    }
})

$apps.Add_Click({
    Invoke-Busy {
        $m = Get-Manifest
        $found = @($m.Bloat + $m.ExtremeBloat | ForEach-Object { Get-AppxPackage -Name $_ })
        if (-not $found.Count) { Write-Log $T.AppsNone; return }
        if (-not (Ask ($T.AppsAsk -f (($found.Name | Sort-Object -Unique) -join ', ')) 'Warning')) { return }
        foreach ($p in $found) {
            try { Remove-AppxPackage -Package $p.PackageFullName; Write-Log ($T.AppsRemoved -f $p.Name) }
            catch { Write-Log "  ! $($p.Name): $($_.Exception.Message)" }
        }
    }
})

$refresh.Add_Click({ Invoke-Busy { Update-Status } })

Select-Level 'Safe'
Write-Log $T.Ready

if ($Screenshot) {
    Update-Status
    $form.Opacity = 0; $form.ShowInTaskbar = $false
    $form.Show(); [Windows.Forms.Application]::DoEvents()
    $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
    $bmp.Save($Screenshot, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose(); $form.Close()
    return
}

$form.Add_Shown({ Invoke-Busy { Update-Status } })
[void]$form.ShowDialog()
