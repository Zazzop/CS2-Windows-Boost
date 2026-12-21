# Run: powershell -NoProfile -Command "Invoke-Pester .\tests"   (Pester 3.4+, ships with Windows)
$root = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $root 'src\CS2Boost.psm1') -Force

Describe 'Tweak manifest safety' {
    $tweaks = Get-Tweaks -Profile Aggressive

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
        $safe.Count | Should BeLessThan $tweaks.Count
        @($safe | Where-Object { $tweaks.Id -notcontains $_.Id }).Count | Should Be 0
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
        Remove-Item $state -Force -ErrorAction SilentlyContinue
        New-Item $key -Force | Out-Null
        New-ItemProperty $key -Name Existing -PropertyType DWord -Value 7 | Out-Null
    }
    AfterEach {
        Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item $state -Force -ErrorAction SilentlyContinue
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

    It 'keeps no backup entry for a change that failed' {
        Mock -ModuleName CS2Boost Set-RegValue { throw 'denied' } -ParameterFilter { $Name -eq 'Existing' }
        $r = Invoke-Tweaks -Tweaks $tweaks -StatePath $state
        $r[0].Status | Should Match '^Failed'
        $r[1].Status | Should Be 'Applied'
        @((Get-Content $state -Raw | ConvertFrom-Json) | ForEach-Object { $_.Id }) -join ',' | Should Be 't.missing'
    }

    It 'changes nothing on a dry run' {
        Invoke-Tweaks -Tweaks $tweaks -StatePath $state -DryRun | Out-Null
        (Get-ItemProperty $key).Existing | Should Be 7
        Test-Path $state | Should Be $false
    }

    It 'ignores state entries that are not in the manifest' {
        New-ItemProperty $key -Name Victim -PropertyType DWord -Value 1 | Out-Null
        '[{"Id":"evil","Path":"HKCU:\\Software\\CS2BoostTest","Name":"Victim","Existed":true,"Value":99,"Kind":"DWord"}]' |
            Set-Content $state
        Restore-Tweaks -Tweaks $tweaks -StatePath $state -WarningAction SilentlyContinue | Out-Null
        (Get-ItemProperty $key).Victim | Should Be 1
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

Describe 'Scheduled tasks' {
    $state = Join-Path $env:TEMP "cs2boost-task-$PID.json"
    $tasks = @('\Microsoft\Windows\Test\On', '\Microsoft\Windows\Test\Off', '\Microsoft\Windows\Test\Gone')

    BeforeEach {
        Remove-Item $state -Force -ErrorAction SilentlyContinue
        Mock -ModuleName CS2Boost Get-TaskState {
            switch ($FullName) { '\Microsoft\Windows\Test\On' { 'Ready' } '\Microsoft\Windows\Test\Off' { 'Disabled' } default { $null } }
        }
        Mock -ModuleName CS2Boost Set-TaskEnabled {}
    }
    AfterEach { Remove-Item $state -Force -ErrorAction SilentlyContinue }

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
        $all = (Get-Manifest).Tasks
        $all.Count | Should BeGreaterThan 0
        @($all | Where-Object { $_ -match 'Defender|WindowsUpdate|UpdateOrchestrator|Servicing|SystemRestore|TPM|BitLocker' }).Count | Should Be 0
    }
}
