# Run: powershell -NoProfile -Command "Invoke-Pester .\tests"   (Pester 3.4+, ships with Windows)
$root = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $root 'src\CS2Boost.psm1') -Force

Describe 'Tweak manifest safety' {
    $tweaks = Get-Tweaks -Profile All

    It 'never touches FACEIT requirements, Defender, updates, firewall, audio or boot settings' {
        $forbidden = 'DeviceGuard|HypervisorEnforcedCodeIntegrity|CredentialGuard|SecureBoot|\\TPM|IOMMU|Hypervisor|' +
            'Windows Defender|WinDefend|WdNisSvc|SecurityHealth|wscsvc|\\Sense\b|mpssvc|\\BFE\b|FirewallPolicy|' +
            'wuauserv|UsoSvc|\\BITS\b|DoSvc|WindowsUpdate|Audiosrv|AudioEndpointBuilder|Dnscache|\\Dhcp\b|' +
            'SysMain|PagingFiles|EnableLUA|SmartScreen|UCPD'
        $hits = $tweaks | Where-Object { "$($_.Path)\$($_.Name)" -match $forbidden }
        ($hits | ForEach-Object { $_.Id }) -join ',' | Should BeNullOrEmpty
    }

    It 'has unique ids and complete fields' {
        ($tweaks.Id | Sort-Object -Unique).Count | Should Be $tweaks.Count
        $bad = $tweaks | Where-Object { -not ($_.Id -and $_.Path -and $_.Name -and $_.Kind -and $_.Why -and $null -ne $_.Value) }
        @($bad).Count | Should Be 0
    }

    It 'makes Aggressive a strict superset of Safe' {
        $safe = Get-Tweaks -Profile Safe
        $aggressive = Get-Tweaks -Profile Aggressive
        $safe.Count | Should BeLessThan $aggressive.Count
        @($safe | Where-Object { $aggressive.Id -notcontains $_.Id }).Count | Should Be 0
    }

    It 'gives every entry a class, and every documented one a link' {
        @($tweaks | Where-Object { 'documented', 'community' -notcontains $_.Class }).Count | Should Be 0
        @($tweaks | Where-Object { $_.Class -eq 'documented' -and $_.Source -notlike 'https://*' }).Count | Should Be 0
    }

    It 'never applies a retired entry' {
        $retired = @(Get-Tweaks -Profile Retired | ForEach-Object { $_.Id })
        $retired.Count | Should BeGreaterThan 0
        $applied = @(Get-Tweaks -Profile Aggressive) + @(Get-Tweaks -Profile Optional)
        @($applied | Where-Object { $retired -contains $_.Id }).Count | Should Be 0
        $m = Get-Manifest
        @($m.Tasks | Where-Object { $m.RetiredTasks -contains $_ }).Count | Should Be 0
        $m.RetiredTasks -contains '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser' | Should Be $true
    }

    It 'can still undo every entry a released version could apply' {
        # The 70 ids of the versions of 8 December 2026.
        $released = 'svc.DiagTrack,svc.MapsBroker,svc.RetailDemo,dvr.capture,dvr.config,gamebar.button,priv.telemetry,priv.adid,priv.consumer,' +
            'ui.widgets,ui.feeds10,mouse.speed,mouse.t1,mouse.t2,ads.silentapps,ads.startpane,ads.softlanding,ads.tips,' +
            'ads.startsuggest,ads.welcome,ads.settings1,ads.settings2,ads.settings3,ads.lockscreen,ads.recommend,ads.explorer,ads.scoobe,' +
            'priv.adiduser,priv.tailored,priv.feedback,priv.feedbackpolicy,priv.activityfeed,priv.activitypublish,priv.activityupload,priv.ink,priv.typing,' +
            'search.suggest,search.bing,edge.startupboost,edge.background,keys.sticky,keys.toggle,keys.filter,svc.XblAuthManager,svc.XblGameSave,' +
            'svc.XboxNetApiSvc,svc.XboxGipSvc,svc.Spooler,svc.Fax,svc.WSearch,svc.lfsvc,svc.PhoneSvc,svc.WMPNetworkSvc,svc.MessagingService,' +
            'svc.BcastDVRUserService,apps.background,ai.recall,ai.copilot,ui.visualfx,svc.dmwappushservice,svc.WerSvc,svc.TrkWks,svc.wisvc,' +
            'bg.wer,bg.deliverypeers,bg.chrome,ui.cortana,ui.chat,ui.transparency,ui.animate'
        $known = @($tweaks.Id)
        @($released -split ',' | Where-Object { $known -notcontains $_ }) -join ',' | Should BeNullOrEmpty
        $tasks = @((Get-Manifest).Tasks) + @((Get-Manifest).RetiredTasks)
        $tasks.Count | Should Be 9
    }
}

Describe 'Apply and restore' {
    $key = 'HKCU:\Software\CS2BoostTest'
    $state = Join-Path $env:TEMP "cs2boost-test-$PID.json"
    $tweaks = @(
        @{ Id = 't.existing'; Path = $key; Name = 'Existing'; Kind = 'DWord'; Value = 0; Why = 'x' }
        @{ Id = 't.missing'; Path = "$key\Sub"; Name = 'Missing'; Kind = 'String'; Value = '0'; Why = 'x' }
        @{ Id = 't.absentservice'; Path = "$key\NoSuchService"; Name = 'Start'; Kind = 'DWord'; Value = 4; Why = 'x'; OnlyIfKeyExists = $true }
    )

    BeforeEach {
        Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
        New-Item $key -Force | Out-Null
        New-ItemProperty $key -Name Existing -PropertyType DWord -Value 7 | Out-Null
    }
    AfterEach {
        Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
    }

    It 'applies values' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 0
        (Get-ItemProperty "$key\Sub").Missing | Should Be '0'
    }

    It 'does not create keys for services that are not installed' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        Test-Path "$key\NoSuchService" | Should Be $false
    }

    It 'restores the original value and removes values that did not exist' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        Restore-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        (Get-ItemProperty "$key\Sub" -ErrorAction SilentlyContinue).Missing | Should BeNullOrEmpty
        Test-Path $state | Should Be $false
    }

    It 'keeps the first original when applied twice' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        Restore-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
    }

    Context 'with its own mocks' {
        It 'keeps no backup entry for a change that failed' {
            Mock -ModuleName CS2Boost Set-RegValue { throw 'denied' } -ParameterFilter { $Name -eq 'Existing' }
            $r = Invoke-Tweaks -Tweaks $tweaks -StatePath $state
            $r[0].Status | Should Match '^Failed'
            $r[1].Status | Should Be 'Applied'
            @((Get-Content $state -Raw | ConvertFrom-Json) | ForEach-Object { $_.Id }) -join ',' | Should Be 't.missing'
        }
    }

    It 'changes nothing on a dry run' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state -DryRun | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        Test-Path $state | Should Be $false
    }

    Context 'with its own mocks' {
        It 'has every original on disk before the first change' {
            Mock -ModuleName CS2Boost Set-RegValue { throw "saved: $(@((Get-Content $global:cs2boostTestState -Raw | ConvertFrom-Json) | ForEach-Object { $_.Id }) -join ',')" }
            $global:cs2boostTestState = $state
            try { $r = Invoke-Tweaks -Tweaks $tweaks -StatePath $state } finally { Remove-Variable cs2boostTestState -Scope Global }
            $r[0].Status | Should Match 'saved: t\.existing,t\.missing'
            $r[1].Status | Should Match 'saved: t\.existing,t\.missing'
            Test-Path $state | Should Be $false   # nothing changed, so nothing is left to undo
        }
    }

    Context 'with its own mocks' {
        It 'changes nothing when the backup cannot be written' {
            Mock -ModuleName CS2Boost Write-FileAtomic { throw 'disk full' }
            { Invoke-Tweaks -Tweaks $tweaks -StatePath $state } | Should Throw 'disk full'
            (Get-ItemProperty $key).Existing | Should Be 7
        }
    }

    It 'survives a damaged backup by using the copy before it' {
        Invoke-Tweaks -Tweaks @($tweaks[0]) -StatePath $state | Out-Null
        Invoke-Tweaks -Tweaks @($tweaks[1]) -StatePath $state | Out-Null
        Test-Path "$state.bak" | Should Be $true
        '[{"Id":"t.exis' | Set-Content $state
        Restore-Tweaks -Tweaks $tweaks -StatePath $state -WarningAction SilentlyContinue | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        Test-Path $state | Should Be $false
        Test-Path "$state.bak" | Should Be $false
        # The damaged file is newer than the copy, so it is kept.
        Get-Content "$state.damaged-*" -Raw | Should Match 't\.exis'
        Remove-Item "$state.damaged-*"
    }

    It 'does not take a locked backup for a damaged one' {
        Invoke-Tweaks -Tweaks @($tweaks[0]) -StatePath $state | Out-Null
        Invoke-Tweaks -Tweaks @($tweaks[1]) -StatePath $state | Out-Null
        $lock = [IO.File]::Open($state, 'Open', 'Read', 'None')
        try { { Restore-Tweaks -Tweaks $tweaks -StatePath $state } | Should Throw 'cannot be opened' } finally { $lock.Dispose() }
        (Get-ItemProperty $key).Existing | Should Be 0
        Restore-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        (Get-ItemProperty "$key\Sub" -ErrorAction SilentlyContinue).Missing | Should BeNullOrEmpty
    }

    It 'refuses to start over when no readable backup is left' {
        '[{"Id":"t.exis' | Set-Content $state
        { Invoke-Tweaks -Tweaks $tweaks -StatePath $state } | Should Throw 'cannot be read'
        (Get-ItemProperty $key).Existing | Should Be 7
        Get-Content $state -Raw | Should Match 't\.exis'
        Remove-Item "$state.damaged-*"
    }

    It 'finishes after an interrupted run and still knows the originals' {
        # Backup written, first value changed, then the power went out.
        '[{"Id":"t.existing","Path":"x","Name":"Existing","Existed":true,"Value":7,"Kind":"DWord"},{"Id":"t.missing","Path":"x","Name":"Missing","Existed":false,"Value":null,"Kind":null}]' | Set-Content $state
        Set-ItemProperty $key -Name Existing -Value 0
        (Invoke-Tweaks -Tweaks $tweaks -StatePath $state | ForEach-Object { $_.Status }) -join ',' | Should Be 'AlreadySet,Applied,NotInstalled'
        Restore-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        (Get-ItemProperty "$key\Sub" -ErrorAction SilentlyContinue).Missing | Should BeNullOrEmpty
    }

    It 'reads the other shapes Windows PowerShell gives a list' {
        foreach ($json in '{"value":[{"Id":"t.existing","Existed":true,"Value":7,"Kind":"DWord"}],"Count":1}', '{"Id":"t.existing","Existed":true,"Value":7,"Kind":"DWord"}') {
            Set-ItemProperty $key -Name Existing -Value 0
            $json | Set-Content $state
            (Restore-Tweaks -Tweaks $tweaks -StatePath $state).Status | Should Be 'Restored'
            (Get-ItemProperty $key).Existing | Should Be 7
        }
    }

    Context 'with its own mocks' {
        It 'reports a restore that did not work and keeps it for the next try' {
            Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
            Mock -ModuleName CS2Boost Set-RegValue {}   # says nothing, changes nothing
            $r = @(Restore-Tweaks -Tweaks $tweaks -StatePath $state)
            ($r | Where-Object { $_.Id -eq 't.existing' }).Status | Should Match '^Failed'
            ($r | Where-Object { $_.Id -eq 't.missing' }).Status | Should Be 'Restored'
            @((Get-Content $state -Raw | ConvertFrom-Json) | ForEach-Object { $_.Id }) -join ',' | Should Be 't.existing'
        }
    }

    It 'does not bring a removed service back as an empty key' {
        '[{"Id":"t.absentservice","Path":"x","Name":"Start","Existed":true,"Value":3,"Kind":"DWord"}]' | Set-Content $state
        (Restore-Tweaks -Tweaks $tweaks -StatePath $state).Status | Should Match '^Gone'
        Test-Path "$key\NoSuchService" | Should Be $false
        Test-Path $state | Should Be $false
    }

    It 'restores a retired entry from an old backup' {
        $old = @{ Id = 't.retired'; Path = $key; Name = 'Existing'; Kind = 'DWord'; Value = 2; Why = 'x' }
        '[{"Id":"t.retired","Path":"x","Name":"Existing","Existed":true,"Value":5,"Kind":"DWord"}]' | Set-Content $state
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state | Out-Null
        Restore-Tweaks -Tweaks ($tweaks + $old) -StatePath $state -OnlyIds 't.retired' | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 5
        @((Get-Content $state -Raw | ConvertFrom-Json) | ForEach-Object { $_.Id }) -join ',' | Should Be 't.existing,t.missing'
    }

    It 'ignores state entries that are not in the manifest' {
        New-ItemProperty $key -Name Victim -PropertyType DWord -Value 1 | Out-Null
        '[{"Id":"evil","Path":"HKCU:\\Software\\CS2BoostTest","Name":"Victim","Existed":true,"Value":99,"Kind":"DWord"}]' |
            Set-Content $state
        Restore-Tweaks -Tweaks $tweaks -StatePath $state -WarningAction SilentlyContinue | Out-Null
        (Get-ItemProperty $key).Victim | Should Be 1
    }
}

Describe 'Settings you made yourself' {
    $key = 'HKCU:\Software\CS2BoostTest'
    $state = Join-Path $env:TEMP "cs2boost-guard-$PID.json"
    $sticky = @{ Id = 'keys.sticky'; Path = $key; Name = 'Flags'; Kind = 'String'; Value = '506'; Default = '510'; Why = 'x' }

    BeforeEach { New-Item $key -Force | Out-Null }
    AfterEach {
        Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
    }

    It 'guards the three real entries' {
        $real = @{}
        foreach ($t in Get-Tweaks -Profile Safe) { if ($t.Default) { $real[$t.Id] = "$($t.Default)>$($t.Value)" } }
        $real.Count | Should Be 3
        $real['keys.sticky'] | Should Be '510>506'
        $real['keys.toggle'] | Should Be '62>58'
        $real['keys.filter'] | Should Be '126>122'
    }

    It 'leaves Sticky Keys alone when it is on or customised' {
        foreach ($mine in '511', '507', '26') {
            New-ItemProperty $key -Name Flags -PropertyType String -Value $mine -Force | Out-Null
            (Invoke-Tweaks -Tweaks @($sticky) -StatePath $state).Status | Should Match '^Skipped'
            (Get-ItemProperty $key).Flags | Should Be $mine
        }
        Test-Path $state | Should Be $false
    }

    It 'turns the shortcut off at the Windows default, and when the value is absent' {
        New-ItemProperty $key -Name Flags -PropertyType String -Value '510' -Force | Out-Null
        (Invoke-Tweaks -Tweaks @($sticky) -StatePath $state).Status | Should Be 'Applied'
        (Get-ItemProperty $key).Flags | Should Be '506'
        Restore-Tweaks -Tweaks @($sticky) -StatePath $state | Out-Null
        (Get-ItemProperty $key).Flags | Should Be '510'
        Remove-ItemProperty $key -Name Flags
        (Invoke-Tweaks -Tweaks @($sticky) -StatePath $state).Status | Should Be 'Applied'
        Restore-Tweaks -Tweaks @($sticky) -StatePath $state | Out-Null
        (Get-Item $key).GetValueNames() -contains 'Flags' | Should Be $false
    }

    It 'does not raise a stricter telemetry setting' {
        New-ItemProperty $key -Name AllowTelemetry -PropertyType DWord -Value 0 -Force | Out-Null
        $t = @{ Id = 'x'; Path = $key; Name = 'AllowTelemetry'; Kind = 'DWord'; Value = 1; Keep = '0'; Why = 'x' }
        (Invoke-Tweaks -Tweaks @($t) -StatePath $state).Status | Should Match '^Skipped'
        (Get-ItemProperty $key).AllowTelemetry | Should Be 0
    }

    It 'finds what an older version should not have changed' {
        @'
[{"Id":"keys.sticky","Path":"","Name":"Flags","Existed":true,"Value":"511","Kind":"String"},
 {"Id":"keys.toggle","Path":"","Name":"Flags","Existed":true,"Value":"62","Kind":"String"},
 {"Id":"ui.cortana","Path":"","Name":"AllowCortana","Existed":false,"Value":null,"Kind":null},
 {"Id":"task|\\Microsoft\\Windows\\Application Experience\\Microsoft Compatibility Appraiser","Path":"","Name":"","Existed":true,"Value":"","Kind":""},
 {"Id":"power.plan","Path":"","Name":"","Existed":true,"Value":"381b4222-f694-41f0-9685-ff5bb260df2e","Kind":""},
 {"Id":"svc.WerSvc","Path":"","Name":"Start","Existed":true,"Value":3,"Kind":"DWord"},
 {"Id":"bg.wer","Path":"","Name":"Disabled","Existed":false,"Value":null,"Kind":null,"Chosen":true},
 {"Id":"dvr.config","Path":"","Name":"GameDVR_Enabled","Existed":true,"Value":1,"Kind":"DWord"}]
'@ | Set-Content $state
        (Get-OutdatedBackupIds -StatePath $state) -join ',' | Should Be 'keys.sticky,ui.cortana,task|\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser,power.plan,svc.WerSvc'
    }

    It 'remembers what you picked yourself, also when an older version had set it already' {
        $t = @{ Id = 'svc.WerSvc'; Path = $key; Name = 'Start'; Kind = 'DWord'; Value = 4; Why = 'x' }
        New-ItemProperty $key -Name Start -PropertyType DWord -Value 4 -Force | Out-Null
        '[{"Id":"svc.WerSvc","Path":"","Name":"Start","Existed":true,"Value":3,"Kind":"DWord"}]' | Set-Content $state
        @(Get-OutdatedBackupIds -StatePath $state).Count | Should Be 1
        Invoke-Tweaks -Tweaks @($t) -StatePath $state -Chosen | Out-Null
        @(Get-OutdatedBackupIds -StatePath $state).Count | Should Be 0
        $entry = Get-Content $state -Raw | ConvertFrom-Json | ForEach-Object { $_ }
        $entry.Value | Should Be 3
    }
}

Describe 'Power plan' {
    $state = Join-Path $env:TEMP "cs2boost-plan-$PID.json"
    $high = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    $mine = '11111111-2222-3333-4444-555555555555'
    $balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'

    BeforeEach {
        Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
        Mock -ModuleName CS2Boost Get-CimInstance {} -ParameterFilter { $ClassName -eq 'Win32_Battery' }
        Mock -ModuleName CS2Boost Get-CpuName { 'AMD Ryzen 7 7800X3D 8-Core Processor' }
        Mock -ModuleName CS2Boost Test-ModernStandby { $false }
        Mock -ModuleName CS2Boost Get-PlanIds { '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', '11111111-2222-3333-4444-555555555555', '381b4222-f694-41f0-9685-ff5bb260df2e' }
        Mock -ModuleName CS2Boost Get-ActivePlan { '11111111-2222-3333-4444-555555555555' }
        Mock -ModuleName CS2Boost Set-ActivePlan {}
    }
    AfterEach { Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue }

    It 'knows the X3D processors with the big cache on one of two chiplets' {
        foreach ($name in 'AMD Ryzen 9 7900X3D 12-Core Processor', 'AMD Ryzen 9 7950X3D 16-Core Processor', 'AMD Ryzen 9 9950X3D 16-Core Processor', 'AMD Ryzen 9 9955HX3D 16-Core Processor') {
            Test-DualCcdX3D $name | Should Be $true
        }
        foreach ($name in 'AMD Ryzen 7 9800X3D 8-Core Processor', 'AMD Ryzen 9 9950X3D2 16-Core Processor', 'AMD Ryzen 9 9950X 16-Core Processor', 'Intel(R) Core(TM) i7-14700K') {
            Test-DualCcdX3D $name | Should Be $false
        }
    }

    Context 'with its own mocks' {
        It 'refuses where the plan can do harm or is not supported' {
            Mock -ModuleName CS2Boost Test-ModernStandby { $true }
            (Set-HighPerformancePlan -StatePath $state).Status | Should Match 'Modern Standby'
            Mock -ModuleName CS2Boost Get-CpuName { 'AMD Ryzen 9 7950X3D 16-Core Processor' }
            (Set-HighPerformancePlan -StatePath $state).Status | Should Match 'X3D'
            Assert-MockCalled -ModuleName CS2Boost Set-ActivePlan -Times 0 -Exactly -Scope It
            Test-Path $state | Should Be $false
        }
    }

    It 'applies on request, remembers your plan and puts it back' {
        (Set-HighPerformancePlan -StatePath $state -DryRun).Status | Should Be 'WouldApply'
        Test-Path $state | Should Be $false
        (Set-HighPerformancePlan -StatePath $state).Status | Should Be 'Applied'
        @(Get-OutdatedBackupIds -StatePath $state).Count | Should Be 0   # you asked for this one
        Assert-MockCalled -ModuleName CS2Boost Set-ActivePlan -Times 1 -Exactly -Scope It -ParameterFilter { $Id -eq '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' }
        (Restore-Tweaks -Tweaks @() -StatePath $state).Status | Should Be 'Restored'
        Assert-MockCalled -ModuleName CS2Boost Set-ActivePlan -Times 1 -Exactly -Scope It -ParameterFilter { $Id -eq '11111111-2222-3333-4444-555555555555' }
        Test-Path $state | Should Be $false
    }

    It 'falls back to Balanced when the old plan was deleted, and keeps a broken entry' {
        '[{"Id":"power.plan","Path":"","Name":"","Existed":true,"Value":"99999999-2222-3333-4444-555555555555","Kind":""}]' | Set-Content $state
        (Restore-Tweaks -Tweaks @() -StatePath $state).Status | Should Match 'Balanced'
        '[{"Id":"power.plan","Path":"","Name":"","Existed":true,"Value":"rubbish","Kind":""}]' | Set-Content $state
        (Restore-Tweaks -Tweaks @() -StatePath $state).Status | Should Match '^Failed'
        Test-Path $state | Should Be $true
    }

    It 'is not part of a profile' {
        @(Get-Tweaks -Profile All | Where-Object { "$($_.Id) $($_.Path)" -match 'power' }).Count | Should Be 0
        $script = Get-Content (Join-Path $root 'Optimize.ps1') -Raw
        [regex]::Matches($script, 'Set-HighPerformancePlan').Count | Should Be 1
        $script | Should Match '(?m)^if \(\$PowerPlan\) \{ Invoke-PowerPlan'
    }
}

Describe 'Signed-in user' {
    Context 'with its own mocks' {
        It 'notices that another account elevated the window' {
            Mock -ModuleName CS2Boost Get-ShellOwners { [pscustomobject]@{ Sid = 'S-1-5-21-1-2-3-1001'; Name = 'PC\player' } }
            Get-OtherSignedInUser | Should Be 'PC\player'
        }
    }

    Context 'with its own mocks' {
        It 'says nothing for your own account or without a desktop' {
            Mock -ModuleName CS2Boost Get-ShellOwners { [pscustomobject]@{ Sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value; Name = 'me' } }
            Get-OtherSignedInUser | Should BeNullOrEmpty
            Mock -ModuleName CS2Boost Get-ShellOwners {}
            Get-OtherSignedInUser | Should BeNullOrEmpty
        }
    }
}

Describe 'Windows version note' {
    It 'warns only when updates have ended or FACEIT refuses the version' {
        Get-WindowsNote 26300 'Professional' | Should BeNullOrEmpty
        Get-WindowsNote 26200 'Core' | Should BeNullOrEmpty
        Get-WindowsNote 26100 'Core' | Should Match 'no more security updates'
        Get-WindowsNote 26100 'EnterpriseS' | Should BeNullOrEmpty
        Get-WindowsNote 19045 'Professional' | Should Match 'Extended Security Updates'
        Get-WindowsNote 20348 'ServerDatacenter' | Should BeNullOrEmpty
    }
}

Describe 'Startup programs' {
    $state = Join-Path $env:TEMP "cs2boost-startup-$PID.json"
    $run32 = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'
    $approved32 = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')

    It 'finds, disables and restores a 32-bit program' -Skip:(-not $admin) {
        if (-not (Test-Path $run32)) { New-Item $run32 -Force | Out-Null }
        New-ItemProperty $run32 -Name CS2BoostTest -Value 'C:\test.exe' -Force | Out-Null
        try {
            $item = @(Get-StartupItems | Where-Object { $_.Name -eq 'CS2BoostTest' })
            $item.Count | Should Be 1
            $item[0].Id | Should Be 'startup|HKLM32|CS2BoostTest'
            Disable-StartupItem -Item $item[0] -StatePath $state
            @(Get-StartupItems | Where-Object { $_.Name -eq 'CS2BoostTest' })[0].Enabled | Should Be $false
            Restore-Tweaks -Tweaks @() -StatePath $state | Out-Null
            @(Get-StartupItems | Where-Object { $_.Name -eq 'CS2BoostTest' })[0].Enabled | Should Be $true
        } finally {
            Remove-ItemProperty $run32 -Name CS2BoostTest -ErrorAction SilentlyContinue
            Remove-ItemProperty $approved32 -Name CS2BoostTest -ErrorAction SilentlyContinue
            Remove-Item $state -Force -ErrorAction SilentlyContinue
        }
    }

    It 'finds, disables and restores a program in the Startup folder, switch included' {
        $folder = [Environment]::GetFolderPath('Startup')
        if (-not $folder) { $folder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup' }
        if (-not (Test-Path $folder)) { New-Item -ItemType Directory $folder -Force | Out-Null }
        $approved = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
        $link = Join-Path $folder 'CS2BoostTest.cmd'
        '@exit' | Set-Content $link
        if (-not (Test-Path $approved)) { New-Item $approved -Force | Out-Null }
        # The switch as Task Manager writes it, with a date in the last bytes.
        New-ItemProperty $approved -Name 'CS2BoostTest.cmd' -PropertyType Binary -Value ([byte[]](2, 0, 0, 0, 9, 8, 7, 6, 5, 4, 3, 2)) -Force | Out-Null
        try {
            $item = @(Get-StartupItems | Where-Object { $_.Name -eq 'CS2BoostTest.cmd' })
            $item.Count | Should Be 1
            $item[0].Id | Should Be 'startup|UserFolder|CS2BoostTest.cmd'
            $item[0].Enabled | Should Be $true
            Disable-StartupItem -Item $item[0] -StatePath $state
            @(Get-StartupItems | Where-Object { $_.Name -eq 'CS2BoostTest.cmd' })[0].Enabled | Should Be $false
            (Restore-Tweaks -Tweaks @() -StatePath $state).Status | Should Be 'Restored'
            "$((Get-ItemProperty $approved).'CS2BoostTest.cmd')" | Should Be '2 0 0 0 9 8 7 6 5 4 3 2'
            @(Get-StartupItems | Where-Object { $_.Name -eq 'desktop.ini' }).Count | Should Be 0
        } finally {
            Remove-Item $link -Force -ErrorAction SilentlyContinue
            Remove-ItemProperty $approved -Name 'CS2BoostTest.cmd' -ErrorAction SilentlyContinue
            Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'Run.bat' {
    It 'does not test for admin rights with a command that needs the Server service' {
        $bat = Get-Content (Join-Path $root 'Run.bat') -Raw
        $bat | Should Match '(?m)^fltmc'
        $bat | Should Not Match '(?m)^net session'
    }
}

Describe 'Frame statistics' {
    It 'computes average and low FPS from frametimes' {
        $ms = @(5) * 990 + @(20) * 10
        $s = Get-FrameStats -FrameTimes $ms
        $s.Frames | Should Be 1000
        $s.AvgFps | Should Be 194.2      # 1000*1000 / 5150
        $s.Low1Fps | Should Be 200       # 99th percentile is still 5 ms
        $s.Low01Fps | Should Be 50       # 99.9th percentile is 20 ms
    }

    It 'reads PresentMon CSV by column name' {
        $csv = Join-Path $env:TEMP "cs2boost-pm-$PID.csv"
        "Application,MsBetweenPresents`ncs2.exe,4`ncs2.exe,4`ncs2.exe,NA" | Set-Content $csv
        (Import-FrameTimes $csv).Count | Should Be 2
        Remove-Item $csv
    }

    It 'measures the spread and recognises a frame limit' {
        $free = 0..999 | ForEach-Object { 2 + ($_ % 100) / 100 }
        $s = Get-FrameStats -FrameTimes $free
        $s.AvgFps | Should Be 400.8
        $s.Low1Fps | Should Be 335.6
        $s.Low01Fps | Should Be 334.4
        $s.SpreadMs | Should Be 0.9
        $s.Capped | Should Be $false
        (Get-FrameStats -FrameTimes (@(4.16) * 900 + @(9) * 100)).Capped | Should Be $true
    }

    It 'uses only the main swap chain of cs2.exe and skips a cut-off last line' {
        $csv = Join-Path $env:TEMP "cs2boost-chain-$PID.csv"
        $rows = @('Application,ProcessID,SwapChainAddress,PresentMode,MsBetweenPresents,MsAllInputToPhotonLatency')
        $rows += @('cs2.exe,1,0xA,Hardware: Independent Flip,4.00,NA') * 6 + @('cs2.exe,1,0xA,Hardware: Independent Flip,4.00,12.5') * 4
        $rows += @('cs2.exe,1,0xB,Composed: Flip,500,90') * 3 + @('dwm.exe,2,0xC,Composed: Flip,16.6,NA') * 20
        $rows += 'cs2.exe,1,0xA,Hardw'
        $rows | Set-Content $csv
        $culture = [Threading.Thread]::CurrentThread.CurrentCulture
        try {
            [Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]'tr-TR'   # decimal comma
            $c = Import-PresentMonCsv $csv
            $c.FrameTimes.Count | Should Be 10
            ($c.FrameTimes | Measure-Object -Maximum).Maximum | Should Be 4
            $c.InputMs.Count | Should Be 4
            $c.InputMs[0] | Should Be 12.5
            $c.PresentMode | Should Be 'Hardware: Independent Flip'
            $c.SwapChains | Should Be 2
            $run = Get-RunStats $csv
            $run.AvgFps | Should Be 250
            $run.InputMs | Should Be 12.5
            $run.InputSamples | Should Be 4
        } finally { [Threading.Thread]::CurrentThread.CurrentCulture = $culture; Remove-Item $csv }
    }

    It 'reads the 2.x column names and says clearly when CS2 is not in the file' {
        $csv = Join-Path $env:TEMP "cs2boost-v2-$PID.csv"
        "Application,SwapChainAddress,FrameTime,AllInputToPhotonLatency`ncs2.exe,0x1,5,8" | Set-Content $csv
        (Import-PresentMonCsv $csv).InputMs[0] | Should Be 8
        "Application,SwapChainAddress,FrameTime`ndwm.exe,0x1,5" | Set-Content $csv
        { Import-PresentMonCsv $csv } | Should Throw 'No frames of cs2.exe'
        "Application,Something`ncs2.exe,5" | Set-Content $csv
        { Import-PresentMonCsv $csv } | Should Throw 'No frametime column'
        Remove-Item $csv
    }

    It 'reads one minute at 700 FPS quickly' {
        $csv = Join-Path $env:TEMP "cs2boost-big-$PID.csv"
        $line = 'cs2.exe,4242,0x1,DXGI,0,512,1,Hardware: Independent Flip,0.0025,NA,1.43,2.50,0.20,1.10,1.30,0.0,2.50,2.10,0.40,0.30,1.20,1.10,1.40,0.00,0.0,0.00,7.5,NA'
        $head = 'Application,ProcessID,SwapChainAddress,PresentRuntime,SyncInterval,PresentFlags,AllowsTearing,PresentMode,TimeInSeconds,MsBetweenSimulationStart,MsBetweenPresents,MsBetweenDisplayChange,MsInPresentAPI,MsRenderPresentLatency,MsUntilDisplayed,CPUStartTimeInSeconds,MsBetweenAppStart,MsCPUBusy,MsCPUWait,MsGPULatency,MsGPUTime,MsGPUBusy,MsGPUWait,MsAnimationError,AnimationTime,MsFlipDelay,MsAllInputToPhotonLatency,MsClickToPhotonLatency'
        [IO.File]::WriteAllLines($csv, [string[]](@($head) + @($line) * 42000))
        $clock = [Diagnostics.Stopwatch]::StartNew()
        (Get-RunStats $csv).Frames | Should Be 42000
        Write-Host "    42,000 frames read in $([math]::Round($clock.Elapsed.TotalSeconds, 1)) s"
        $clock.Elapsed.TotalSeconds | Should BeLessThan 30
        Remove-Item $csv
    }
}

Describe 'Comparing runs' {
    # Reference values from an independent calculation in Python (exact variances, same t table).
    function Assert-Compared($r, $Delta, $Low, $High, $Detectable, $Verdict) {
        [math]::Round($r.Delta, 2) | Should Be $Delta
        [math]::Round($r.Low, 2) | Should Be $Low
        [math]::Round($r.High, 2) | Should Be $High
        [math]::Round($r.Detectable, 2) | Should Be $Detectable
        $r.Verdict | Should Be $Verdict
    }

    It 'sees a clear gain and a clear loss' {
        Assert-Compared (Compare-Runs 400, 404, 396, 402, 398 420, 424, 416, 422, 418) 5 3.79 6.22 1.6 'Higher'
        Assert-Compared (Compare-Runs 100, 102, 98, 101, 99 90, 92, 88, 91, 89) -10 -12.22 -7.72 3.51 'Lower'
    }

    It 'does not call noise a difference' {
        Assert-Compared (Compare-Runs 400, 404, 396, 402, 398 402, 406, 398, 404, 400) 0.5 -0.68 1.69 1.64 'Unclear'
        Assert-Compared (Compare-Runs 150, 165, 140 158, 150, 171) 5.36 -13.23 27.93 28.88 'Unclear'
    }

    It 'survives identical runs' {
        Assert-Compared (Compare-Runs 300, 300, 300 300, 300, 300) 0 -0.14 0.14 0.19 'Unclear'
    }

    It 'does not judge from fewer than three runs' {
        $r = Compare-Runs 400, 404 420, 424, 416
        $r.Verdict | Should Be 'TooFewRuns'
        $r.Low | Should BeNullOrEmpty
        (Compare-Runs @() 1, 2, 3).Verdict | Should Be 'TooFewRuns'
        (Compare-Runs 0, 1, 2 1, 2, 3).Verdict | Should Be 'TooFewRuns'
    }
}

Describe 'Driver advice' {
    It 'recognises GPU families' {
        (Get-GpuFamily 'NVIDIA GeForce GTX 1060 6GB') | Should Be 'Legacy'
        (Get-GpuFamily 'NVIDIA GeForce GTX 1660 Ti') | Should Be 'Turing'
        (Get-GpuFamily 'NVIDIA GeForce RTX 2070 SUPER') | Should Be 'Turing'
        (Get-GpuFamily 'NVIDIA GeForce RTX 3080') | Should Be 'Ampere'
        (Get-GpuFamily 'NVIDIA GeForce RTX 4060 Laptop GPU') | Should Be 'Ada'
        (Get-GpuFamily 'NVIDIA GeForce RTX 5070 Ti') | Should Be 'Blackwell'
        (Get-GpuFamily 'AMD Radeon RX 7800 XT') | Should BeNullOrEmpty
    }

    It 'does not mistake workstation cards for GeForce cards' {
        foreach ($name in 'Quadro RTX 4000', 'NVIDIA Quadro RTX 5000 with Max-Q Design', 'NVIDIA RTX 4000 Ada Generation', 'NVIDIA RTX 2000 Ada Generation Laptop GPU') {
            Get-GpuFamily $name | Should BeNullOrEmpty
        }
    }

    It 'converts the Windows driver version to the NVIDIA version' {
        ConvertTo-NvidiaVersion '32.0.16.2147' | Should Be '621.47'
        ConvertTo-NvidiaVersion '31.0.15.6094' | Should Be '560.94'
    }
}

Describe 'Driver recommendation' {
    It 'recommends the newest Game Ready driver on Windows 11' {
        $a = Get-DriverAdvice -GpuName 'NVIDIA GeForce RTX 4070' -Version '566.36' -WindowsBuild 26200
        $a.Recommended | Should Be '621.47'
        $a.SecurityOk | Should Be $false
    }

    It 'keeps GTX 10 on the security branch' {
        $a = Get-DriverAdvice -GpuName 'NVIDIA GeForce GTX 1080' -Version '582.78' -WindowsBuild 26200
        $a.Recommended | Should Be '582.78'
        $a.SecurityOk | Should Be $true
    }

    It 'does not claim a version for Windows 10 RTX users' {
        $a = Get-DriverAdvice -GpuName 'NVIDIA GeForce RTX 3060' -Version '616.56' -WindowsBuild 19045
        $a.Recommended | Should BeNullOrEmpty
        $a.SecurityOk | Should Be $true
    }

    It 'knows the fixed versions per branch' {
        (Get-DriverAdvice -GpuName 'RTX 5070' -Version '610.47' -WindowsBuild 26200).SecurityOk | Should Be $false
        (Get-DriverAdvice -GpuName 'RTX 5070' -Version '610.88' -WindowsBuild 26200).SecurityOk | Should Be $true
        (Get-DriverAdvice -GpuName 'RTX 5070' -Version '616.02' -WindowsBuild 26200).SecurityOk | Should Be $false
    }

    It 'returns nothing for non-GeForce cards' {
        Get-DriverAdvice -GpuName 'AMD Radeon RX 9070 XT' -Version '1.0' -WindowsBuild 26200 | Should BeNullOrEmpty
    }
}

Describe 'Before/after report' {
    $before = [pscustomobject]@{ Gpu = 'RTX 4070'; Cpu = 'i5'; Driver = '621.47'; WindowsBuild = 26200; Processes = 200; RamUsedMB = 8000; AvgFps = 300; Low1Fps = 150 }
    $after = [pscustomobject]@{ Gpu = 'RTX 4070'; Cpu = 'i5'; Driver = '621.47'; WindowsBuild = 26200; Processes = 150; RamUsedMB = 6000; AvgFps = 303; Low1Fps = 165 }

    It 'lists changes with an invariant decimal point' {
        $md = New-ComparisonReport -Before $before -After $after
        $md | Should Match '\| Processes \| 200 \| 150 \| -25\.0 % \|'
        $md | Should Match '\| 1% low FPS \| 150 \| 165 \| \+10\.0 % \|'
        $md | Should Match 'RTX 4070'
    }

    It 'draws an FPS chart only when FPS was captured' {
        (New-ComparisonReport -Before $before -After $after) | Should Match 'xychart-beta'
        $noFps = [pscustomobject]@{ Processes = 200 }
        (New-ComparisonReport -Before $noFps -After $noFps) | Should Not Match 'xychart-beta'
    }

    It 'warns when the driver differs between runs' {
        $other = $after.PSObject.Copy(); $other.Driver = '617.42'
        (New-ComparisonReport -Before $before -After $other) | Should Match 'Not a like-for-like'
    }
}

Describe 'Report from single runs' {
    # One round per list. Boot is made up from the number of the round.
    function New-Data([double[][]]$Rounds, [string]$Side, [hashtable]$Extra = @{}) {
        $n = 0
        $sessions = foreach ($fps in $Rounds) {
            $n++
            $runs = foreach ($x in $fps) {
                $run = @{ AvgFps = $x; Low1Fps = $x / 2; Low01Fps = $x / 3; SpreadMs = 300 / $x; InputMs = 4000 / $x; InputSamples = 500; Capped = $false; PresentMode = 'Hardware: Independent Flip' }
                foreach ($k in $Extra.Keys) { $run[$k] = $Extra[$k] }
                [pscustomobject]$run
            }
            [pscustomobject]@{ Boot = ([datetime]'2026-12-22').AddHours(2 * $n + $(if ($Side -eq 'after') { 1 })).ToString('s'); System = [pscustomobject]@{ Gpu = 'RTX 4070' }; Snapshot = $null; Runs = @($runs) }
        }
        [pscustomobject]@{ Schema = 2; Name = $Side; Sessions = @($sessions) }
    }
    $base = 400, 404, 396, 402, 398
    $better = 420, 424, 416, 422, 418

    It 'says faster, with the range, and asks for another round' {
        $md = New-ComparisonReport -Before (New-Data @(, $base) before) -After (New-Data @(, $better) after)
        $md | Should Match '\*\*Faster: average FPS \+5\.0 % \(95 % range \+3\.8 to \+6\.2 %\), 1% low \+5\.0 %'
        $md | Should Match '\| Average FPS \| \+5\.0 % \| \+3\.8 to \+6\.2 % \| 1\.6 % \| higher \|'
        $md | Should Match '\| Frame-time spread \| -4\.8 % .*\| more even \|'
        $md | Should Match '\| Software input latency \| -4\.8 % .*\| shorter \|'
        $md | Should Match 'Fewer than 3 known starts of Windows'
        $md | Should Match '\| Average FPS \| 400 \| 420 \| \+5\.0 % \|'
    }

    It 'says slower when it got slower' {
        New-ComparisonReport -Before (New-Data @(, $better) before) -After (New-Data @(, $base) after) | Should Match '\*\*Slower: average FPS -4\.8 %'
    }

    It 'says when nothing is proven, and what these runs could have shown' {
        $md = New-ComparisonReport -Before (New-Data @(, $base) before) -After (New-Data @(, (402, 406, 398, 404, 400)) after)
        $md | Should Match 'No difference proven\. With these runs only a change of about 1\.6 % in average FPS'
    }

    It 'does not trust rounds that disagree' {
        $md = New-ComparisonReport -Before (New-Data @((400, 401, 399), (430, 431, 429)) before) -After (New-Data @((460, 461, 459), (429, 428, 427)) after)
        $md | Should Match 'held in 1 of 2 rounds'
        $md | Should Match 'No difference proven: the rounds disagree'
        $md | Should Not Match 'Faster'
    }

    It 'counts each start of Windows once when there are three or more' {
        $md = New-ComparisonReport -Before (New-Data @((400, 404, 396), (410, 414, 406), (390, 394, 386)) before) -After (New-Data @((420, 424, 416), (430, 434, 426), (410, 414, 406)) after)
        $md | Should Match 'each start counts as one sample'
        $md | Should Match 'held in 3 of 3 rounds'
        # 9 runs a side would call this +5 % proven. 3 starts that differ by 5 % among themselves do not.
        $md | Should Match 'No difference proven\. '
    }

    It 'warns about a frame limit and a composed picture' {
        $md = New-ComparisonReport -Before (New-Data @(, $base) before @{ Capped = $true }) -After (New-Data @(, $better) after @{ PresentMode = 'Composed: Flip' })
        $md | Should Match 'A frame limit was active'
        $md | Should Match 'Use Fullscreen in CS2'
    }

    It 'leaves input latency out when there are too few samples' {
        New-ComparisonReport -Before (New-Data @(, $base) before @{ InputSamples = 20 }) -After (New-Data @(, $better) after) | Should Not Match 'Software input latency'
    }

    It 'says that an old file has no single runs' {
        $old = [pscustomobject]@{ Gpu = 'RTX 4070'; AvgFps = 300; Low1Fps = 150; Low01Fps = 90 }
        New-ComparisonReport -Before $old -After (New-Data @(, $better) after) | Should Match 'holds no single runs'
    }
}

Describe 'Measure.ps1' {
    $measure = Join-Path $root 'Measure.ps1'
    $dir = Join-Path $env:TEMP "cs2boost-measure-$PID"
    BeforeEach {
        New-Item -ItemType Directory $dir -Force | Out-Null
        foreach ($i in 1..3) {
            # Every fourth frame is long, so that this does not look like a frame limit.
            $times = foreach ($n in 1..200) { if ($n % 4) { 2 + $i / 100 } else { 4 } }
            @('Application,MsBetweenPresents') + @($times | ForEach-Object { "cs2.exe,$($_.ToString([Globalization.CultureInfo]::InvariantCulture))" }) | Set-Content "$dir\$i.csv"
        }
    }
    AfterEach { Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue }

    It 'stores every run, adds a round under the same name and keeps the first' {
        & $measure -Name a -FromCsv "$dir\1.csv", "$dir\2.csv", "$dir\3.csv" -ResultsPath $dir 6>$null | Out-Null
        $first = Get-Content "$dir\a.json" -Raw | ConvertFrom-Json
        @($first.Sessions).Count | Should Be 1
        @($first.Sessions[0].Runs).Count | Should Be 3
        & $measure -Name a -FromCsv "$dir\3.csv,$dir\2.csv,$dir\1.csv" -ResultsPath $dir 6>$null | Out-Null
        $second = Get-Content "$dir\a.json" -Raw | ConvertFrom-Json
        @($second.Sessions).Count | Should Be 2
        ($second.Sessions[0] | ConvertTo-Json -Depth 8) | Should Be ($first.Sessions[0] | ConvertTo-Json -Depth 8)
        & $measure -Name b -FromCsv "$dir\1.csv", "$dir\2.csv", "$dir\3.csv" -ResultsPath $dir 6>$null | Out-Null
        $md = & $measure -Compare a, b -ResultsPath $dir 6>$null
        "$md" | Should Match 'No difference proven'
        Test-Path "$dir\a-vs-b.md" | Should Be $true
    }

    It 'does not overwrite a file from an older version unless told, and then keeps it' {
        '{"Date":"2026-12-08T10:00:00","Gpu":"RTX 4070","AvgFps":300,"Low1Fps":150,"Low01Fps":90}' | Set-Content "$dir\old.json"
        { & $measure -Name old -FromCsv "$dir\1.csv" -ResultsPath $dir 6>$null } | Should Throw 'older version'
        & $measure -Name old -Replace -FromCsv "$dir\1.csv" -ResultsPath $dir 6>$null | Out-Null
        @(Get-ChildItem $dir -Filter 'old.old-*.json').Count | Should Be 1
        (Get-Content "$dir\old.json" -Raw | ConvertFrom-Json).Schema | Should Be 2
    }

    It 'measures the PC without CS2' {
        $r = & $measure -Name idle -ResultsPath $dir -WarningAction SilentlyContinue 6>$null
        $r.Processes | Should BeGreaterThan 10
        ($r.CpuBusyPct -ge 0 -and $r.CpuBusyPct -le 100) | Should Be $true
        $saved = (Get-Content "$dir\idle.json" -Raw | ConvertFrom-Json).Sessions[0]
        $saved.Boot | Should Match '^\d{4}-\d\d-\d\dT'
        $saved.System.Windows | Should Match '^\d+\.\d+$'
        $saved.System.Cpu | Should Not BeNullOrEmpty
    }
}

Describe 'Scripts' {
    It 'never opens the game process and claims no anti-cheat approval' {
        $session = Get-Content (Join-Path $root 'GameSession.ps1') -Raw
        $session | Should Not Match 'WaitForExit'
        $session | Should Match 'Get-Process cs2 -ErrorAction SilentlyContinue'
        (Get-Manifest).SessionProcesses -contains 'cs2' | Should Be $false
        Get-Content (Join-Path $root 'Measure.ps1') -Raw | Should Match "publish no statement about it"
    }

    It 'never writes the CS2 configuration from the autoexec' {
        $cfg = Get-Content (Join-Path $root 'cs2\autoexec.cfg') -Raw
        $cfg | Should Not Match 'host_writeconfig|gameinstructor_enable'
        $cfg | Should Match 'while you are on a server'
    }
}

Describe 'Scheduled tasks' {
    $state = Join-Path $env:TEMP "cs2boost-task-$PID.json"
    $tasks = @('\Microsoft\Windows\Test\On', '\Microsoft\Windows\Test\Off', '\Microsoft\Windows\Test\Gone')

    BeforeEach {
        Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue
        Mock -ModuleName CS2Boost Get-TaskState {
            switch ($FullName) { '\Microsoft\Windows\Test\On' { 'Ready' } '\Microsoft\Windows\Test\Off' { 'Disabled' } default { $null } }
        }
        Mock -ModuleName CS2Boost Set-TaskEnabled {}
    }
    AfterEach { Remove-Item $state, "$state.bak" -Force -ErrorAction SilentlyContinue }

    It 'drops a task that Windows no longer has' {
        '[{"Id":"task|\\Microsoft\\Windows\\Test\\Gone","Path":"","Name":"","Existed":true,"Value":"","Kind":""}]' | Set-Content $state
        (Restore-Tweaks -Tweaks @() -Tasks $tasks -StatePath $state).Status | Should Match '^Gone'
        Test-Path $state | Should Be $false
    }

    It 'keeps a task that stays disabled for the next try' {
        '[{"Id":"task|\\Microsoft\\Windows\\Test\\Off","Path":"","Name":"","Existed":true,"Value":"","Kind":""}]' | Set-Content $state
        (Restore-Tweaks -Tweaks @() -Tasks $tasks -StatePath $state).Status | Should Match '^Failed'
        Test-Path $state | Should Be $true
    }

    It 'disables only tasks that exist and are enabled' {
        $r = Disable-Tasks -Tasks $tasks -StatePath $state
        ($r.Status -join ',') | Should Be 'Applied,AlreadySet,NotInstalled'
        Assert-MockCalled -ModuleName CS2Boost Set-TaskEnabled -Times 1 -Exactly -Scope It
    }

    It 'changes nothing on a dry run' {
        (Disable-Tasks -Tasks $tasks -StatePath $state -DryRun)[0].Status | Should Be 'WouldApply'
        Assert-MockCalled -ModuleName CS2Boost Set-TaskEnabled -Times 0 -Scope It
        Test-Path $state | Should Be $false
    }

    It 're-enables on restore, but only tasks listed in the manifest' {
        Disable-Tasks -Tasks $tasks -StatePath $state | Out-Null
        Restore-Tweaks -Tweaks @() -Tasks $tasks -StatePath $state | Out-Null
        Assert-MockCalled -ModuleName CS2Boost Set-TaskEnabled -Times 1 -Scope It -ParameterFilter { $Enabled }

        '[{"Id":"task|\\Evil\\Task","Path":"","Name":"","Existed":true,"Value":"","Kind":""}]' | Set-Content $state
        Restore-Tweaks -Tweaks @() -Tasks $tasks -StatePath $state -WarningAction SilentlyContinue | Out-Null
        Assert-MockCalled -ModuleName CS2Boost Set-TaskEnabled -Times 1 -Scope It -ParameterFilter { $Enabled }
    }

    It 'never lists Defender or Windows Update tasks' {
        $all = @((Get-Manifest).Tasks) + @((Get-Manifest).RetiredTasks)
        $all.Count | Should BeGreaterThan 0
        @($all | Where-Object { $_ -match 'Defender|WindowsUpdate|UpdateOrchestrator|Servicing|SystemRestore|TPM|BitLocker' }).Count | Should Be 0
    }
}
