# Every change the optimizer can make. All are registry values, so one backup/restore path covers them.
# Never add: VBS / Memory Integrity / Secure Boot / TPM / IOMMU (FACEIT), Defender, Windows Update,
# firewall, audio, networking, SysMain, page file, bcdedit. tests/CS2Boost.Tests.ps1 enforces this.
@{
    Safe = @(
        # --- Services (Start = 4 means Disabled, takes effect after reboot) ---
        @{ Id = 'svc.DiagTrack';  Service = 'DiagTrack';  Value = 4; Why = 'Telemetry upload service' }
        @{ Id = 'svc.MapsBroker'; Service = 'MapsBroker'; Value = 4; Why = 'Offline maps downloader' }
        @{ Id = 'svc.RetailDemo'; Service = 'RetailDemo'; Value = 4; Why = 'Store display demo mode' }

        # --- Capture / overlays ---
        @{ Id = 'dvr.capture'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled'; Kind = 'DWord'; Value = 0; Why = 'Xbox Game Bar background recording off' }
        @{ Id = 'dvr.config';  Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled'; Kind = 'DWord'; Value = 0; Why = 'Game DVR off' }
        @{ Id = 'gamebar.button'; Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'UseNexusForGameBarEnabled'; Kind = 'DWord'; Value = 0; Why = 'Controller Guide button no longer opens Game Bar' }

        # --- Telemetry, ads, widgets ---
        @{ Id = 'priv.telemetry'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'AllowTelemetry'; Kind = 'DWord'; Value = 1; Why = 'Required diagnostic data only' }
        @{ Id = 'priv.adid';      Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo'; Name = 'DisabledByGroupPolicy'; Kind = 'DWord'; Value = 1; Why = 'Advertising ID off' }
        @{ Id = 'priv.consumer';  Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableWindowsConsumerFeatures'; Kind = 'DWord'; Value = 1; Why = 'No auto-installed promoted apps' }
        @{ Id = 'ui.widgets';     Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Kind = 'DWord'; Value = 0; Why = 'Windows 11 Widgets processes off' }
        @{ Id = 'ui.feeds10';     Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'; Name = 'EnableFeeds'; Kind = 'DWord'; Value = 0; Why = 'Windows 10 News and Interests off' }

        # --- Mouse acceleration (REG_SZ), applies after sign-out ---
        @{ Id = 'mouse.speed'; Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSpeed';      Kind = 'String'; Value = '0'; Why = 'Enhance pointer precision off' }
        @{ Id = 'mouse.t1';    Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold1'; Kind = 'String'; Value = '0'; Why = 'Enhance pointer precision off' }
        @{ Id = 'mouse.t2';    Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold2'; Kind = 'String'; Value = '0'; Why = 'Enhance pointer precision off' }
    )

    # Added on top of Safe. Each one costs a feature: read Why before applying.
    Aggressive = @(
        @{ Id = 'svc.XblAuthManager'; Service = 'XblAuthManager'; Value = 4; Why = 'BREAKS Xbox / Game Pass sign-in' }
        @{ Id = 'svc.XblGameSave';    Service = 'XblGameSave';    Value = 4; Why = 'BREAKS Xbox cloud saves' }
        @{ Id = 'svc.XboxNetApiSvc';  Service = 'XboxNetApiSvc';  Value = 4; Why = 'BREAKS Xbox multiplayer' }
        @{ Id = 'svc.XboxGipSvc';     Service = 'XboxGipSvc';     Value = 4; Why = 'BREAKS Xbox accessory management' }
        @{ Id = 'svc.Spooler';        Service = 'Spooler';        Value = 4; Why = 'BREAKS printing (including Print to PDF)' }
        @{ Id = 'svc.Fax';            Service = 'Fax';            Value = 4; Why = 'BREAKS fax' }
        @{ Id = 'svc.WSearch';        Service = 'WSearch';        Value = 4; Why = 'No search indexing; Start and Outlook search get slower' }
        @{ Id = 'svc.lfsvc';          Service = 'lfsvc';          Value = 4; Why = 'BREAKS location (maps, Find my device)' }
        @{ Id = 'svc.PhoneSvc';       Service = 'PhoneSvc';       Value = 4; Why = 'BREAKS telephony features' }
        @{ Id = 'svc.WMPNetworkSvc';  Service = 'WMPNetworkSvc';  Value = 4; Why = 'BREAKS Media Player network sharing' }
        @{ Id = 'svc.MessagingService'; Service = 'MessagingService'; Value = 4; Why = 'BREAKS SMS from PC' }
        @{ Id = 'svc.BcastDVRUserService'; Service = 'BcastDVRUserService'; Value = 4; Why = 'BREAKS Game Bar recording and broadcast' }

        @{ Id = 'apps.background'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsRunInBackground'; Kind = 'DWord'; Value = 2; Why = 'Store apps cannot run in the background (no background notifications)' }
        @{ Id = 'ai.recall';       Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableAIDataAnalysis'; Kind = 'DWord'; Value = 1; Why = 'Recall snapshots off (24H2+)' }
        @{ Id = 'ai.copilot';      Path = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Kind = 'DWord'; Value = 1; Why = 'Legacy Copilot sidebar off' }
        @{ Id = 'ui.visualfx';     Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'; Name = 'VisualFXSetting'; Kind = 'DWord'; Value = 2; Why = 'Visual effects: best performance' }
    )

    # Optional, only with -RemoveBloat. Removal deletes app data; reinstall from Microsoft Store.
    Bloat = @(
        'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.MicrosoftSolitaireCollection',
        'Clipchamp.Clipchamp', 'Microsoft.WindowsFeedbackHub', 'Microsoft.GetHelp',
        'Microsoft.MicrosoftOfficeHub', 'Microsoft.Todos', 'Microsoft.PowerAutomateDesktop',
        'Microsoft.Copilot'
    )

    # Closed by GameSession.ps1 while you play, reopened afterwards. Edit to taste.
    # Browsers, Discord and voice apps are deliberately not listed.
    SessionProcesses = @(
        'OneDrive', 'ms-teams', 'PhoneExperienceHost', 'olk', 'Widgets', 'WidgetService',
        'Copilot', 'Dropbox', 'GoogleDriveFS', 'AdobeCollabSync', 'Creative Cloud', 'Spotify',
        'EpicGamesLauncher', 'EADesktop', 'upc', 'Battle.net'
    )
}
