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

        # --- Hidden ads and suggestions ---
        @{ Id = 'ads.silentapps'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SilentInstalledAppsEnabled'; Kind = 'DWord'; Value = 0; Why = 'No silently installed apps' }
        @{ Id = 'ads.startpane'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SystemPaneSuggestionsEnabled'; Kind = 'DWord'; Value = 0; Why = 'No suggestions in Start' }
        @{ Id = 'ads.softlanding'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SoftLandingEnabled'; Kind = 'DWord'; Value = 0; Why = 'No Windows tips popups' }
        @{ Id = 'ads.tips'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338389Enabled'; Kind = 'DWord'; Value = 0; Why = 'No tips and suggestions' }
        @{ Id = 'ads.startsuggest'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338388Enabled'; Kind = 'DWord'; Value = 0; Why = 'No app suggestions in Start' }
        @{ Id = 'ads.welcome'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-310093Enabled'; Kind = 'DWord'; Value = 0; Why = 'No welcome experience after updates' }
        @{ Id = 'ads.settings1'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338393Enabled'; Kind = 'DWord'; Value = 0; Why = 'No suggested content in Settings' }
        @{ Id = 'ads.settings2'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-353694Enabled'; Kind = 'DWord'; Value = 0; Why = 'No suggested content in Settings' }
        @{ Id = 'ads.settings3'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-353696Enabled'; Kind = 'DWord'; Value = 0; Why = 'No suggested content in Settings' }
        @{ Id = 'ads.lockscreen'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'RotatingLockScreenOverlayEnabled'; Kind = 'DWord'; Value = 0; Why = 'No tips on the lock screen' }
        @{ Id = 'ads.recommend'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_IrisRecommendations'; Kind = 'DWord'; Value = 0; Why = 'No promotions in Start' }
        @{ Id = 'ads.explorer'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowSyncProviderNotifications'; Kind = 'DWord'; Value = 0; Why = 'No ads in File Explorer' }
        @{ Id = 'ads.scoobe'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\UserProfileEngagement'; Name = 'ScoobeSystemSettingEnabled'; Kind = 'DWord'; Value = 0; Why = 'No "finish setting up your PC" screen' }

        # --- Hidden privacy / telemetry switches ---
        @{ Id = 'priv.adiduser'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; Name = 'Enabled'; Kind = 'DWord'; Value = 0; Why = 'Advertising ID off for your user' }
        @{ Id = 'priv.tailored'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Privacy'; Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Kind = 'DWord'; Value = 0; Why = 'No tailored experiences' }
        @{ Id = 'priv.feedback'; Path = 'HKCU:\SOFTWARE\Microsoft\Siuf\Rules'; Name = 'NumberOfSIUFInPeriod'; Kind = 'DWord'; Value = 0; Why = 'Never ask for feedback' }
        @{ Id = 'priv.feedbackpolicy'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DoNotShowFeedbackNotifications'; Kind = 'DWord'; Value = 1; Why = 'No feedback notifications' }
        @{ Id = 'priv.activityfeed'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableActivityFeed'; Kind = 'DWord'; Value = 0; Why = 'Activity history off' }
        @{ Id = 'priv.activitypublish'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'PublishUserActivities'; Kind = 'DWord'; Value = 0; Why = 'Activity history not collected' }
        @{ Id = 'priv.activityupload'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'UploadUserActivities'; Kind = 'DWord'; Value = 0; Why = 'Activity history not uploaded' }
        @{ Id = 'priv.ink'; Path = 'HKCU:\SOFTWARE\Microsoft\InputPersonalization'; Name = 'RestrictImplicitInkCollection'; Kind = 'DWord'; Value = 1; Why = 'No handwriting data collection' }
        @{ Id = 'priv.typing'; Path = 'HKCU:\SOFTWARE\Microsoft\InputPersonalization'; Name = 'RestrictImplicitTextCollection'; Kind = 'DWord'; Value = 1; Why = 'No typing data collection' }

        # --- Web results in Start search ---
        @{ Id = 'search.suggest'; Path = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Kind = 'DWord'; Value = 1; Why = 'No web suggestions in Start search' }
        @{ Id = 'search.bing'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Kind = 'DWord'; Value = 0; Why = 'No Bing results in Start search' }

        # --- Edge running when closed (Edge will say "managed by your organization") ---
        @{ Id = 'edge.startupboost'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'StartupBoostEnabled'; Kind = 'DWord'; Value = 0; Why = 'Edge no longer preloads at sign-in' }
        @{ Id = 'edge.background'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'BackgroundModeEnabled'; Kind = 'DWord'; Value = 0; Why = 'Edge stops when you close it' }

        # --- Accidental shortcuts that interrupt a round (REG_SZ) ---
        @{ Id = 'keys.sticky'; Path = 'HKCU:\Control Panel\Accessibility\StickyKeys'; Name = 'Flags'; Kind = 'String'; Value = '506'; Why = 'No Sticky Keys popup after pressing Shift 5 times' }
        @{ Id = 'keys.toggle'; Path = 'HKCU:\Control Panel\Accessibility\ToggleKeys'; Name = 'Flags'; Kind = 'String'; Value = '58'; Why = 'No Toggle Keys shortcut' }
        @{ Id = 'keys.filter'; Path = 'HKCU:\Control Panel\Accessibility\Keyboard Response'; Name = 'Flags'; Kind = 'String'; Value = '122'; Why = 'No Filter Keys popup after holding Shift' }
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

        # --- More hidden background work ---
        @{ Id = 'svc.dmwappushservice'; Service = 'dmwappushservice'; Value = 4; Why = 'Telemetry message routing; BREAKS some device management' }
        @{ Id = 'svc.WerSvc'; Service = 'WerSvc'; Value = 4; Why = 'BREAKS Windows error reports' }
        @{ Id = 'svc.TrkWks'; Service = 'TrkWks'; Value = 4; Why = 'Shortcuts no longer follow files moved between drives' }
        @{ Id = 'svc.wisvc'; Service = 'wisvc'; Value = 4; Why = 'BREAKS Windows Insider builds' }
        @{ Id = 'bg.wer'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'; Name = 'Disabled'; Kind = 'DWord'; Value = 1; Why = 'Error report upload off' }
        @{ Id = 'bg.deliverypeers'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Kind = 'DWord'; Value = 0; Why = 'No sharing of update files with other PCs (updates still work)' }
        @{ Id = 'bg.chrome'; Path = 'HKLM:\SOFTWARE\Policies\Google\Chrome'; Name = 'BackgroundModeEnabled'; Kind = 'DWord'; Value = 0; Why = 'Chrome stops when you close it (shows "managed")' }
        @{ Id = 'ui.cortana'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana'; Kind = 'DWord'; Value = 0; Why = 'Cortana off' }
        @{ Id = 'ui.chat'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarMn'; Kind = 'DWord'; Value = 0; Why = 'Chat icon removed from taskbar' }
        @{ Id = 'ui.transparency'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'EnableTransparency'; Kind = 'DWord'; Value = 0; Why = 'Transparency effects off' }
        @{ Id = 'ui.animate'; Path = 'HKCU:\Control Panel\Desktop\WindowMetrics'; Name = 'MinAnimate'; Kind = 'String'; Value = '0'; Why = 'Minimize/maximize animation off' }
    )

    # Added on top of Aggressive. Cuts features most gaming-only PCs never use. Do not use on a work PC.
    # "unproven" = widely recommended, but no measurement shows it lowers input lag.
    Extreme = @(
        # --- Input lag and scheduling ---
        @{ Id = 'lag.powerthrottle'; Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling'; Name = 'PowerThrottlingOff'; Kind = 'DWord'; Value = 1; Why = 'Windows no longer slows background threads to save power' }
        @{ Id = 'lag.priority'; Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'; Name = 'Win32PrioritySeparation'; Kind = 'DWord'; Value = 38; Why = 'Favour the foreground game (unproven)' }
        @{ Id = 'lag.responsiveness'; Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Name = 'SystemResponsiveness'; Kind = 'DWord'; Value = 10; Why = 'Less CPU reserved for background multimedia tasks (unproven)' }
        @{ Id = 'lag.netthrottle'; Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Name = 'NetworkThrottlingIndex'; Kind = 'DWord'; Value = -1; Why = 'No network throttling during media playback (unproven)' }
        @{ Id = 'lag.gamemode'; Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AutoGameModeEnabled'; Kind = 'DWord'; Value = 1; Why = 'Windows Game Mode on' }
        @{ Id = 'lag.startupdelay'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; Name = 'StartupDelayInMSec'; Kind = 'DWord'; Value = 0; Why = 'No artificial delay for startup programs (unproven)' }
        @{ Id = 'lag.menudelay'; Path = 'HKCU:\Control Panel\Desktop'; Name = 'MenuShowDelay'; Kind = 'String'; Value = '0'; Why = 'Menus open instantly (desktop only, not in game)' }

        # --- Remaining hidden background features ---
        @{ Id = 'x.websearch'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch'; Kind = 'DWord'; Value = 1; Why = 'No web search from Windows search' }
        @{ Id = 'x.cloudclip'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'AllowCrossDeviceClipboard'; Kind = 'DWord'; Value = 0; Why = 'BREAKS clipboard sync between devices' }
        @{ Id = 'x.crossdevice'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableCdp'; Kind = 'DWord'; Value = 0; Why = 'BREAKS Nearby sharing and continue-on-PC' }
        @{ Id = 'x.onedrivesync'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive'; Name = 'DisableFileSyncNGSC'; Kind = 'DWord'; Value = 1; Why = 'BREAKS OneDrive sync' }
        @{ Id = 'x.maps'; Path = 'HKLM:\SYSTEM\Maps'; Name = 'AutoUpdateEnabled'; Kind = 'DWord'; Value = 0; Why = 'No automatic map downloads' }

        # --- Services ---
        @{ Id = 'svc.SensorService'; Service = 'SensorService'; Value = 4; Why = 'BREAKS auto brightness and screen rotation' }
        @{ Id = 'svc.SensrSvc'; Service = 'SensrSvc'; Value = 4; Why = 'BREAKS adaptive brightness' }
        @{ Id = 'svc.SensorDataService'; Service = 'SensorDataService'; Value = 4; Why = 'BREAKS sensor features' }
        @{ Id = 'svc.SCardSvr'; Service = 'SCardSvr'; Value = 4; Why = 'BREAKS smart card sign-in (work PCs: do not use)' }
        @{ Id = 'svc.ScDeviceEnum'; Service = 'ScDeviceEnum'; Value = 4; Why = 'BREAKS smart card readers' }
        @{ Id = 'svc.SCPolicySvc'; Service = 'SCPolicySvc'; Value = 4; Why = 'BREAKS smart card removal lock' }
        @{ Id = 'svc.stisvc'; Service = 'stisvc'; Value = 4; Why = 'BREAKS scanners and some cameras' }
        @{ Id = 'svc.icssvc'; Service = 'icssvc'; Value = 4; Why = 'BREAKS mobile hotspot' }
        @{ Id = 'svc.SEMgrSvc'; Service = 'SEMgrSvc'; Value = 4; Why = 'BREAKS NFC payments' }
        @{ Id = 'svc.WalletService'; Service = 'WalletService'; Value = 4; Why = 'BREAKS Wallet' }
        @{ Id = 'svc.SmsRouter'; Service = 'SmsRouter'; Value = 4; Why = 'BREAKS SMS routing' }
        @{ Id = 'svc.autotimesvc'; Service = 'autotimesvc'; Value = 4; Why = 'BREAKS time sync from mobile networks' }
        @{ Id = 'svc.WpcMonSvc'; Service = 'WpcMonSvc'; Value = 4; Why = 'BREAKS parental controls' }
        @{ Id = 'svc.MixedRealityOpenXRSvc'; Service = 'MixedRealityOpenXRSvc'; Value = 4; Why = 'BREAKS Windows Mixed Reality' }
        @{ Id = 'svc.perceptionsimulation'; Service = 'perceptionsimulation'; Value = 4; Why = 'BREAKS Mixed Reality simulation' }
        @{ Id = 'svc.PcaSvc'; Service = 'PcaSvc'; Value = 4; Why = 'No compatibility warnings for old programs' }
        @{ Id = 'svc.diagsvc'; Service = 'diagsvc'; Value = 4; Why = 'BREAKS some troubleshooters' }
        @{ Id = 'svc.diagnosticshub.standardcollector.service'; Service = 'diagnosticshub.standardcollector.service'; Value = 4; Why = 'BREAKS Visual Studio profiling' }
        @{ Id = 'svc.InventorySvc'; Service = 'InventorySvc'; Value = 4; Why = 'No compatibility inventory' }
        @{ Id = 'svc.SSDPSRV'; Service = 'SSDPSRV'; Value = 4; Why = 'BREAKS casting and network device discovery' }
        @{ Id = 'svc.upnphost'; Service = 'upnphost'; Value = 4; Why = 'BREAKS UPnP device hosting' }
        @{ Id = 'svc.fdPHost'; Service = 'fdPHost'; Value = 4; Why = 'BREAKS seeing other PCs on the network' }
        @{ Id = 'svc.FDResPub'; Service = 'FDResPub'; Value = 4; Why = 'BREAKS other PCs seeing this one' }
        @{ Id = 'svc.LanmanServer'; Service = 'LanmanServer'; Value = 4; Why = 'BREAKS sharing files and printers FROM this PC' }
        @{ Id = 'svc.SessionEnv'; Service = 'SessionEnv'; Value = 4; Why = 'BREAKS Remote Desktop into this PC' }
        @{ Id = 'svc.TermService'; Service = 'TermService'; Value = 4; Why = 'BREAKS Remote Desktop into this PC' }
        @{ Id = 'svc.UmRdpService'; Service = 'UmRdpService'; Value = 4; Why = 'BREAKS Remote Desktop device redirection' }
        @{ Id = 'svc.AssignedAccessManagerSvc'; Service = 'AssignedAccessManagerSvc'; Value = 4; Why = 'BREAKS kiosk mode' }

        # --- LTSC-like: services an LTSC install would not miss ---
        @{ Id = 'svc.DPS'; Service = 'DPS'; Value = 4; Why = 'BREAKS Windows troubleshooters' }
        @{ Id = 'svc.WdiServiceHost'; Service = 'WdiServiceHost'; Value = 4; Why = 'BREAKS Windows troubleshooters' }
        @{ Id = 'svc.WdiSystemHost'; Service = 'WdiSystemHost'; Value = 4; Why = 'BREAKS Windows troubleshooters' }
        @{ Id = 'svc.TroubleshootingSvc'; Service = 'TroubleshootingSvc'; Value = 4; Why = 'No recommended troubleshooting' }
        @{ Id = 'svc.wercplsupport'; Service = 'wercplsupport'; Value = 4; Why = 'No problem reports page' }
        @{ Id = 'svc.iphlpsvc'; Service = 'iphlpsvc'; Value = 4; Why = 'BREAKS IPv6 transition tunnels (Teredo, some VPNs)' }
        @{ Id = 'svc.lmhosts'; Service = 'lmhosts'; Value = 4; Why = 'BREAKS old NetBIOS name lookups on home networks' }
        @{ Id = 'svc.NcdAutoSetup'; Service = 'NcdAutoSetup'; Value = 4; Why = 'No automatic setup of network devices' }
        @{ Id = 'svc.AJRouter'; Service = 'AJRouter'; Value = 4; Why = 'BREAKS AllJoyn smart home devices' }
        @{ Id = 'svc.ALG'; Service = 'ALG'; Value = 4; Why = 'BREAKS legacy Internet Connection Sharing protocols' }
        @{ Id = 'svc.SharedAccess'; Service = 'SharedAccess'; Value = 4; Why = 'BREAKS Mobile Hotspot and connection sharing' }
        @{ Id = 'svc.WFDSConMgrSvc'; Service = 'WFDSConMgrSvc'; Value = 4; Why = 'BREAKS Miracast and Wi-Fi Direct' }
        @{ Id = 'svc.CscService'; Service = 'CscService'; Value = 4; Why = 'BREAKS Offline Files' }
        @{ Id = 'svc.NetTcpPortSharing'; Service = 'NetTcpPortSharing'; Value = 4; Why = 'BREAKS .NET TCP port sharing (rare)' }
        @{ Id = 'svc.PrintNotify'; Service = 'PrintNotify'; Value = 4; Why = 'No printer notifications' }
        @{ Id = 'svc.RasAuto'; Service = 'RasAuto'; Value = 4; Why = 'No automatic dial-up / VPN connection' }
        @{ Id = 'svc.GraphicsPerfSvc'; Service = 'GraphicsPerfSvc'; Value = 4; Why = 'Task Manager stops showing some GPU data' }
        @{ Id = 'svc.CDPSvc'; Service = 'CDPSvc'; Value = 4; Why = 'BREAKS Phone Link, Nearby sharing, cloud clipboard' }
        @{ Id = 'svc.CDPUserSvc'; Service = 'CDPUserSvc'; Value = 4; Why = 'BREAKS Phone Link, Nearby sharing, cloud clipboard' }
        @{ Id = 'svc.OneSyncSvc'; Service = 'OneSyncSvc'; Value = 4; Why = 'BREAKS Mail, Calendar and People sync' }
        @{ Id = 'svc.PimIndexMaintenanceSvc'; Service = 'PimIndexMaintenanceSvc'; Value = 4; Why = 'BREAKS contact search in Mail and People' }
        @{ Id = 'svc.WbioSrvc'; Service = 'WbioSrvc'; Value = 4; Why = 'BREAKS Windows Hello fingerprint and face sign-in' }

        # --- Full trim: remote management, backup, peer networking, leftovers ---
        # Checked against CS2, FACEIT and TeamSpeak. Missing services are skipped (NotInstalled).
        @{ Id = 'svc.WinRM'; Service = 'WinRM'; Value = 4; Why = 'BREAKS PowerShell remoting into this PC' }
        @{ Id = 'svc.RemoteRegistry'; Service = 'RemoteRegistry'; Value = 4; Why = 'BREAKS editing this PC''s registry from another PC' }
        @{ Id = 'svc.RemoteAccess'; Service = 'RemoteAccess'; Value = 4; Why = 'BREAKS Routing and Remote Access (server feature)' }
        @{ Id = 'svc.Wecsvc'; Service = 'Wecsvc'; Value = 4; Why = 'BREAKS event log forwarding' }
        @{ Id = 'svc.Netlogon'; Service = 'Netlogon'; Value = 4; Why = 'BREAKS signing in to a work domain (home PCs do not use it)' }
        @{ Id = 'svc.WebClient'; Service = 'WebClient'; Value = 4; Why = 'BREAKS WebDAV network drives' }
        @{ Id = 'svc.MSiSCSI'; Service = 'MSiSCSI'; Value = 4; Why = 'BREAKS iSCSI network disks' }
        @{ Id = 'svc.SNMPTrap'; Service = 'SNMPTrap'; Value = 4; Why = 'BREAKS SNMP trap messages (network admin tools)' }
        @{ Id = 'svc.lltdsvc'; Service = 'lltdsvc'; Value = 4; Why = 'BREAKS the Network Map view' }
        @{ Id = 'svc.p2psvc'; Service = 'p2psvc'; Value = 4; Why = 'BREAKS old peer networking' }
        @{ Id = 'svc.p2pimsvc'; Service = 'p2pimsvc'; Value = 4; Why = 'BREAKS old peer networking' }
        @{ Id = 'svc.PNRPsvc'; Service = 'PNRPsvc'; Value = 4; Why = 'BREAKS old peer name resolution' }
        @{ Id = 'svc.PNRPAutoReg'; Service = 'PNRPAutoReg'; Value = 4; Why = 'BREAKS old peer name resolution' }
        @{ Id = 'svc.fhsvc'; Service = 'fhsvc'; Value = 4; Why = 'BREAKS File History backups' }
        @{ Id = 'svc.SDRSVC'; Service = 'SDRSVC'; Value = 4; Why = 'BREAKS Backup and Restore (Windows 7)' }
        @{ Id = 'svc.wbengine'; Service = 'wbengine'; Value = 4; Why = 'BREAKS system image backups' }
        @{ Id = 'svc.cbdhsvc'; Service = 'cbdhsvc'; Value = 4; Why = 'BREAKS clipboard history (Win+V); Ctrl+C / Ctrl+V still work' }
        @{ Id = 'svc.NaturalAuthentication'; Service = 'NaturalAuthentication'; Value = 4; Why = 'BREAKS Dynamic Lock (lock when your phone leaves)' }
        @{ Id = 'svc.CertPropSvc'; Service = 'CertPropSvc'; Value = 4; Why = 'BREAKS smart card certificates' }
        @{ Id = 'svc.DisplayEnhancementService'; Service = 'DisplayEnhancementService'; Value = 4; Why = 'BREAKS laptop content-adaptive brightness' }
        @{ Id = 'svc.spectrum'; Service = 'spectrum'; Value = 4; Why = 'BREAKS Windows Mixed Reality spatial input' }
        @{ Id = 'svc.SharedRealitySvc'; Service = 'SharedRealitySvc'; Value = 4; Why = 'BREAKS Mixed Reality spatial data' }
        @{ Id = 'svc.PushToInstall'; Service = 'PushToInstall'; Value = 4; Why = 'BREAKS installing Store apps from the web or another device' }
        @{ Id = 'svc.AxInstSV'; Service = 'AxInstSV'; Value = 4; Why = 'BREAKS installing ActiveX controls' }
        @{ Id = 'svc.whesvc'; Service = 'whesvc'; Value = 4; Why = 'No Windows Health and Optimized Experiences (24H2+)' }
        @{ Id = 'ram.svchost'; Path = 'HKLM:\SYSTEM\CurrentControlSet\Control'; Name = 'SvcHostSplitThresholdInKB'; Kind = 'DWord'; Value = -1; Why = 'Groups services into fewer svchost processes (fewer processes; one crash can take a group down)' }
        @{ Id = 'ai.recallenable'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'AllowRecallEnablement'; Kind = 'DWord'; Value = 0; Why = 'Recall cannot be turned on' }
        @{ Id = 'ai.clicktodo'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableClickToDo'; Kind = 'DWord'; Value = 1; Why = 'Click to Do off' }
        @{ Id = 'x.ink'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsInkWorkspace'; Name = 'AllowWindowsInkWorkspace'; Kind = 'DWord'; Value = 0; Why = 'Windows Ink Workspace off' }
    )

    # Extra apps offered by -RemoveBloat on this branch, on top of Bloat.
    ExtremeBloat = @(
        'Microsoft.ZuneMusic', 'Microsoft.ZuneVideo', 'Microsoft.WindowsAlarms', 'Microsoft.WindowsSoundRecorder',
        'Microsoft.MicrosoftStickyNotes', 'microsoft.windowscommunicationsapps', 'Microsoft.OutlookForWindows', 'MSTeams',
        'MicrosoftTeams', 'Microsoft.YourPhone', 'MicrosoftWindows.CrossDevice', 'Microsoft.GamingApp',
        'Microsoft.XboxApp', 'Microsoft.Xbox.TCUI', 'Microsoft.XboxSpeechToTextOverlay', 'Microsoft.BingFinance',
        'Microsoft.BingSports', 'Microsoft.OneConnect', 'Microsoft.Wallet', 'Microsoft.Print3D',
        'Microsoft.MSPaint', 'Microsoft.Office.OneNote', 'MicrosoftWindows.Client.WebExperience', 'Microsoft.WidgetsPlatformRuntime',
        'Microsoft.StartExperiencesApp', 'king.com.CandyCrushSaga', 'king.com.CandyCrushSodaSaga', 'BytedancePte.Ltd.TikTok',
        'FACEBOOK.FACEBOOK', 'Facebook.InstagramBeta', '7EE7776C.LinkedInforWindows', 'AmazonVideo.PrimeVideo',
        '4DF9E0F8.Netflix', 'Disney.37853FC22B2CE'
    )

    # Never disabled: CS2 / Steam (VAC), FACEIT, TeamSpeak audio, network, security, updates, sign-in.
    # Optimize.ps1 -Status warns if any of them is disabled.
    KeepServices = @(
        'Steam Client Service', 'FACEITService', 'FACEIT', 'Audiosrv', 'AudioEndpointBuilder', 'Dhcp',
        'Dnscache', 'nsi', 'NlaSvc', 'netprofm', 'Wcmsvc', 'WlanSvc',
        'mpssvc', 'BFE', 'WinDefend', 'WdNisSvc', 'SecurityHealthService', 'wscsvc',
        'SgrmBroker', 'wuauserv', 'UsoSvc', 'BITS', 'TrustedInstaller', 'WaaSMedicSvc',
        'DoSvc', 'CryptSvc', 'Winmgmt', 'EventLog', 'HvHost', 'vmcompute',
        'TokenBroker', 'TextInputManagementService', 'W32Time', 'WpnService', 'AppXSVC', 'ClipSVC',
        'InstallService', 'ProfSvc', 'Schedule', 'RpcSs', 'PlugPlay', 'Themes',
        'WManSvc', 'DusmSvc', 'edgeupdate', 'edgeupdatem', 'bthserv', 'BthAvctpSvc',
        'SysMain', 'UnistoreSvc', 'UserDataSvc'
    )

    # Extra telemetry / diagnostics tasks disabled by Extreme.
    ExtremeTasks = @(
        '\Microsoft\Windows\Windows Error Reporting\QueueReporting'
        '\Microsoft\Windows\CloudExperienceHost\CreateObjectTask'
        '\Microsoft\Windows\Application Experience\StartupAppTask'
        '\Microsoft\Windows\Application Experience\PcaPatchDbTask'
        '\Microsoft\Windows\Application Experience\MareBackup'
        '\Microsoft\Windows\Maintenance\WinSAT'
        '\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem'
        '\Microsoft\Windows\NetTrace\GatherNetworkInfo'
        '\Microsoft\Windows\Shell\FamilySafetyMonitor'
        '\Microsoft\Windows\Shell\FamilySafetyRefreshTask'
        '\Microsoft\Windows\DiskFootprint\Diagnostics'
        '\Microsoft\Windows\Location\Notifications'
        '\Microsoft\XblGameSave\XblGameSaveTask'
    )

    # Optional, only with -RemoveBloat. Removal deletes app data; reinstall from Microsoft Store.
    Bloat = @(
        'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.MicrosoftSolitaireCollection',
        'Clipchamp.Clipchamp', 'Microsoft.WindowsFeedbackHub', 'Microsoft.GetHelp',
        'Microsoft.MicrosoftOfficeHub', 'Microsoft.Todos', 'Microsoft.PowerAutomateDesktop',
        'Microsoft.Copilot',
        'Microsoft.BingSearch', 'Microsoft.Windows.DevHome', 'Microsoft.MixedReality.Portal',
        'Microsoft.SkypeApp', 'Microsoft.People', 'Microsoft.Getstarted', 'Microsoft.Microsoft3DViewer',
        'Microsoft.549981C3F5F10', 'Microsoft.WindowsMaps', 'MicrosoftCorporationII.MicrosoftFamily'
    )

    # Hidden telemetry and feedback tasks, disabled by both profiles.
    Tasks = @(
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
        '\Microsoft\Windows\Autochk\Proxy'
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip'
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector'
        '\Microsoft\Windows\Feedback\Siuf\DmClient'
        '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload'
        '\Microsoft\Windows\Maps\MapsUpdateTask'
    )

    # Closed by GameSession.ps1 while you play, reopened afterwards. Edit to taste.
    # Browsers, Discord and voice apps are deliberately not listed.
    SessionProcesses = @(
        'OneDrive', 'ms-teams', 'PhoneExperienceHost', 'olk', 'Widgets', 'WidgetService',
        'Copilot', 'Dropbox', 'GoogleDriveFS', 'AdobeCollabSync', 'Creative Cloud', 'Spotify',
        'EpicGamesLauncher', 'EADesktop', 'upc', 'Battle.net'
    )
}
