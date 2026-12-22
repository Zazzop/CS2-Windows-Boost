# Every change the optimizer can make. All are registry values, so one backup/restore path covers them.
# Never add: VBS / Memory Integrity / Secure Boot / TPM / IOMMU (FACEIT), Defender, Windows Update,
# firewall, audio, networking, SysMain, page file, bcdedit. tests/CS2Boost.Tests.ps1 enforces this.
#
# No entry has a measured FPS or latency gain in CS2: no source we found tested any of them there.
# They stop background work, save some RAM and remove interruptions. Each entry has a class:
#   documented  the maker of the software describes this switch (Source says where)
#   community   it works, but we know it only from guides and tools
# Entries with a Source are documented, the others community. Optimize.ps1 -List shows them all.
@{
    Sources = @{
        services       = 'https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services'
        system         = 'https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system'
        privacy        = 'https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy'
        experience     = 'https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-experience'
        widgets        = 'https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-newsandinterests'
        windowsai      = 'https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-windowsai'
        connections    = 'https://learn.microsoft.com/en-us/windows/privacy/manage-connections-from-windows-operating-system-components-to-microsoft-services'
        delivery       = 'https://learn.microsoft.com/en-us/windows/deployment/do/waas-delivery-optimization-reference'
        edgeboost      = 'https://learn.microsoft.com/DeployEdge/microsoft-edge-browser-policies/startupboostenabled'
        edgebackground = 'https://learn.microsoft.com/DeployEdge/microsoft-edge-browser-policies/backgroundmodeenabled'
        stickykeys     = 'https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-stickykeys'
    }

    Safe = @(
        # --- Services (Start = 4 means Disabled, takes effect after reboot) ---
        @{ Id = 'svc.MapsBroker'; Service = 'MapsBroker'; Value = 4; Source = 'services'; Why = 'Offline maps downloader off; apps cannot use downloaded maps' }
        @{ Id = 'svc.RetailDemo'; Service = 'RetailDemo'; Value = 4; Source = 'services'; Why = 'Store display demo mode' }

        # --- Capture / overlays ---
        @{ Id = 'dvr.capture'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled'; Kind = 'DWord'; Value = 0; Why = 'Xbox Game Bar background recording off. No gain if you never turned it on' }
        @{ Id = 'dvr.config';  Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled'; Kind = 'DWord'; Value = 0; Why = 'Game DVR off' }
        @{ Id = 'gamebar.button'; Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'UseNexusForGameBarEnabled'; Kind = 'DWord'; Value = 0; Why = 'Controller Guide button no longer opens Game Bar' }

        # --- Telemetry, ads, widgets ---
        @{ Id = 'priv.telemetry'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'AllowTelemetry'; Kind = 'DWord'; Value = 1; Keep = '0'; Source = 'system'; Why = 'Required diagnostic data only (what Home and Pro send at least)' }
        @{ Id = 'priv.adid';      Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo'; Name = 'DisabledByGroupPolicy'; Kind = 'DWord'; Value = 1; Source = 'connections'; Why = 'Advertising ID off' }
        @{ Id = 'ui.widgets';     Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Kind = 'DWord'; Value = 0; Source = 'widgets'; Why = 'Windows 11 Widgets processes off' }
        @{ Id = 'ui.feeds10';     Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'; Name = 'EnableFeeds'; Kind = 'DWord'; Value = 0; Why = 'Windows 10 News and Interests off' }

        # --- Mouse acceleration (REG_SZ), applies after you sign out ---
        @{ Id = 'mouse.speed'; Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSpeed';      Kind = 'String'; Value = '0'; Why = 'Pointer acceleration off on the desktop. CS2 aim reads the mouse directly either way' }
        @{ Id = 'mouse.t1';    Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold1'; Kind = 'String'; Value = '0'; Why = 'Part of the same switch' }
        @{ Id = 'mouse.t2';    Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold2'; Kind = 'String'; Value = '0'; Why = 'Part of the same switch' }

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
        @{ Id = 'priv.feedbackpolicy'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DoNotShowFeedbackNotifications'; Kind = 'DWord'; Value = 1; Source = 'experience'; Why = 'No feedback notifications' }
        @{ Id = 'priv.activityfeed'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableActivityFeed'; Kind = 'DWord'; Value = 0; Source = 'privacy'; Why = 'Activity history off' }
        @{ Id = 'priv.activitypublish'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'PublishUserActivities'; Kind = 'DWord'; Value = 0; Source = 'privacy'; Why = 'Activity history not collected' }
        @{ Id = 'priv.activityupload'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'UploadUserActivities'; Kind = 'DWord'; Value = 0; Source = 'privacy'; Why = 'Activity history not uploaded' }
        @{ Id = 'priv.ink'; Path = 'HKCU:\SOFTWARE\Microsoft\InputPersonalization'; Name = 'RestrictImplicitInkCollection'; Kind = 'DWord'; Value = 1; Why = 'No handwriting data collection' }
        @{ Id = 'priv.typing'; Path = 'HKCU:\SOFTWARE\Microsoft\InputPersonalization'; Name = 'RestrictImplicitTextCollection'; Kind = 'DWord'; Value = 1; Why = 'No typing data collection' }

        # --- Web results in Start search ---
        @{ Id = 'search.suggest'; Path = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Kind = 'DWord'; Value = 1; Why = 'No web suggestions in Start search' }
        @{ Id = 'search.bing'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Kind = 'DWord'; Value = 0; Why = 'Same for older Windows versions' }

        # --- Edge running when closed (Edge will say "managed by your organization") ---
        @{ Id = 'edge.startupboost'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'StartupBoostEnabled'; Kind = 'DWord'; Value = 0; Source = 'edgeboost'; Why = 'Edge no longer preloads at sign-in' }
        @{ Id = 'edge.background'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'BackgroundModeEnabled'; Kind = 'DWord'; Value = 0; Source = 'edgebackground'; Why = 'Edge stops when you close it' }

        # --- Accidental shortcuts that interrupt a round (REG_SZ) ---
        # Default: only changed while it is absent or at the Windows default. Any other value means that
        # you set the feature up yourself (511 = Sticky Keys is on), and it stays as it is.
        @{ Id = 'keys.sticky'; Path = 'HKCU:\Control Panel\Accessibility\StickyKeys'; Name = 'Flags'; Kind = 'String'; Value = '506'; Default = '510'; Source = 'stickykeys'; Why = 'No Sticky Keys popup after pressing Shift 5 times' }
        @{ Id = 'keys.toggle'; Path = 'HKCU:\Control Panel\Accessibility\ToggleKeys'; Name = 'Flags'; Kind = 'String'; Value = '58'; Default = '62'; Why = 'No Toggle Keys shortcut' }
        @{ Id = 'keys.filter'; Path = 'HKCU:\Control Panel\Accessibility\Keyboard Response'; Name = 'Flags'; Kind = 'String'; Value = '122'; Default = '126'; Why = 'No Filter Keys popup after holding Shift' }
    )

    # Added on top of Safe. Each one costs a feature: read Why before applying.
    Aggressive = @(
        @{ Id = 'svc.DiagTrack';  Service = 'DiagTrack';  Value = 4; Source = 'services'; Why = 'Telemetry upload off. Can delay Secure Boot certificate updates that Microsoft rolls out in steps' }
        @{ Id = 'svc.XblAuthManager'; Service = 'XblAuthManager'; Value = 4; Source = 'services'; Why = 'BREAKS Xbox / Game Pass sign-in' }
        @{ Id = 'svc.XblGameSave';    Service = 'XblGameSave';    Value = 4; Source = 'services'; Why = 'BREAKS Xbox cloud saves' }
        @{ Id = 'svc.XboxNetApiSvc';  Service = 'XboxNetApiSvc';  Value = 4; Source = 'services'; Why = 'BREAKS Xbox multiplayer' }
        @{ Id = 'svc.XboxGipSvc';     Service = 'XboxGipSvc';     Value = 4; Source = 'services'; Why = 'BREAKS Xbox accessory management' }
        @{ Id = 'svc.Spooler';        Service = 'Spooler';        Value = 4; Source = 'services'; Why = 'BREAKS printing (including Print to PDF)' }
        @{ Id = 'svc.Fax';            Service = 'Fax';            Value = 4; Source = 'services'; Why = 'BREAKS fax' }
        @{ Id = 'svc.WSearch';        Service = 'WSearch';        Value = 4; Source = 'services'; Why = 'No search indexing; Start and Outlook search get slower. The indexer already pauses in Game Mode' }
        @{ Id = 'svc.lfsvc';          Service = 'lfsvc';          Value = 4; Source = 'services'; Why = 'BREAKS location (maps, Find my device)' }
        @{ Id = 'svc.PhoneSvc';       Service = 'PhoneSvc';       Value = 4; Source = 'services'; Why = 'BREAKS telephony features' }
        @{ Id = 'svc.WMPNetworkSvc';  Service = 'WMPNetworkSvc';  Value = 4; Source = 'services'; Why = 'BREAKS Media Player network sharing' }
        @{ Id = 'svc.MessagingService'; Service = 'MessagingService'; Value = 4; Source = 'services'; Why = 'BREAKS SMS from PC' }
        @{ Id = 'svc.BcastDVRUserService'; Service = 'BcastDVRUserService'; Value = 4; Source = 'services'; Why = 'BREAKS Game Bar recording and broadcast' }

        @{ Id = 'apps.background'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsRunInBackground'; Kind = 'DWord'; Value = 2; Why = 'Store apps cannot run in the background (no background notifications)' }

        # --- More hidden background work ---
        @{ Id = 'svc.TrkWks'; Service = 'TrkWks'; Value = 4; Source = 'services'; Why = 'Shortcuts no longer follow files moved between drives' }
        @{ Id = 'svc.wisvc'; Service = 'wisvc'; Value = 4; Source = 'services'; Why = 'BREAKS Windows Insider builds (FACEIT does not support them)' }
        @{ Id = 'bg.deliverypeers'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Kind = 'DWord'; Value = 0; Source = 'delivery'; Why = 'No sharing of update files with other PCs (updates still work)' }
        @{ Id = 'bg.chrome'; Path = 'HKLM:\SOFTWARE\Policies\Google\Chrome'; Name = 'BackgroundModeEnabled'; Kind = 'DWord'; Value = 0; Why = 'Chrome stops when you close it (shows "managed")' }
        @{ Id = 'ui.transparency'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'EnableTransparency'; Kind = 'DWord'; Value = 0; Why = 'Transparency effects off (looks only)' }
        @{ Id = 'ui.animate'; Path = 'HKCU:\Control Panel\Desktop\WindowMetrics'; Name = 'MinAnimate'; Kind = 'String'; Value = '0'; Why = 'Minimize/maximize animation off (looks only)' }
    )

    # In no profile. Apply by name: .\Optimize.ps1 -Optional svc.WerSvc,bg.wer
    Optional = @(
        @{ Id = 'svc.WerSvc'; Service = 'WerSvc'; Value = 4; Source = 'services'; Why = 'BREAKS crash reports: harder to find out why CS2 or a driver crashed. Microsoft: do not disable' }
        @{ Id = 'bg.wer'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'; Name = 'Disabled'; Kind = 'DWord'; Value = 1; Why = 'Crash report upload off' }
        @{ Id = 'svc.dmwappushservice'; Service = 'dmwappushservice'; Value = 4; Source = 'services'; Why = 'Push message routing for managed PCs; idle on a home PC. Microsoft gives no guidance' }
        @{ Id = 'priv.consumer';  Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableWindowsConsumerFeatures'; Kind = 'DWord'; Value = 1; Source = 'experience'; Why = 'No promoted apps. Windows obeys this only on Enterprise and Education' }
        @{ Id = 'ai.recall'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableAIDataAnalysis'; Kind = 'DWord'; Value = 1; Source = 'windowsai'; Why = 'Recall snapshots off (24H2+). DELETES saved snapshots, Undo cannot bring them back' }
    )

    # Older versions changed these. Never applied again, but a backup that holds them can still be undone.
    # When you take an entry out of a list above, move it here: Restore only accepts entries it knows.
    Retired = @(
        @{ Id = 'ai.copilot';      Path = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Kind = 'DWord'; Value = 1; Source = 'windowsai'; Why = 'Deprecated: does not apply to the current Copilot app' }
        @{ Id = 'ui.visualfx';     Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'; Name = 'VisualFXSetting'; Kind = 'DWord'; Value = 2; Why = 'Only moved the radio button in the dialog, the effects stayed as they were' }
        @{ Id = 'ui.cortana'; Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana'; Kind = 'DWord'; Value = 0; Source = 'experience'; Why = 'Cortana was removed from Windows' }
        @{ Id = 'ui.chat'; Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarMn'; Kind = 'DWord'; Value = 0; Why = 'The Chat icon was removed from Windows 11' }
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
        '\Microsoft\Windows\Autochk\Proxy'
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip'
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector'
        '\Microsoft\Windows\Feedback\Siuf\DmClient'
        '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload'
        '\Microsoft\Windows\Maps\MapsUpdateTask'
    )

    # Same rule as Retired. With the Compatibility Appraiser off, Windows may stop offering its next
    # version, and an old version stops getting the security updates that FACEIT asks for.
    # https://www.winhelponline.com/blog/feature-update-not-offered-wu/
    RetiredTasks = @(
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
    )

    # Closed by GameSession.ps1 while you play, reopened afterwards. Edit to taste.
    # Browsers, Discord and voice apps are deliberately not listed.
    SessionProcesses = @(
        'OneDrive', 'ms-teams', 'PhoneExperienceHost', 'olk', 'Widgets', 'WidgetService',
        'Copilot', 'Dropbox', 'GoogleDriveFS', 'AdobeCollabSync', 'Creative Cloud', 'Spotify',
        'EpicGamesLauncher', 'EADesktop', 'upc', 'Battle.net'
    )

    # Asked to close, never forced: killing them could cut off a file that is still uploading.
    SyncProcesses = @('OneDrive', 'Dropbox', 'GoogleDriveFS', 'AdobeCollabSync', 'Creative Cloud')
}
