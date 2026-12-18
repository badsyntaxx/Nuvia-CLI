function init {
    $logDirectory = getConfigPath -name log
    $script:scriptStarted = Get-Date
    $stamp = $script:scriptStarted.ToString('yyyy-MM-dd_HH-mm-ss')
    $script:logPath = "$logDirectory\$stamp.log"
    $script:errors = $([ordered]@{})
    $location = ""
    $computerType = ""

    writeText -type "header" -text "Initializing Nuvia Onboarding Script"
    writeText -type "plain" -text "Hostname : $env:COMPUTERNAME"
    writeText -type "plain" -text "Started  : $script:scriptStarted"
    writeText -type "plain" -text "Context  : $(if (isSystemContext) { 'SYSTEM' } else { $env:USERNAME })"
    writeText -type "plain" -text "Log      : $script:logPath" -lineAfter

    $locationType = readOption -options $([ordered]@{
            "OTHER"  = "All other types"
            "ADV"    = "Advanced Dentistry"
            "CLI"    = "Clinic"
            "LAB"    = "Lab"
            "Cancel" = "Do nothing and exit"
        }) -prompt "Select a location type:" -returnKey -lineAfter

    if ($locationType -eq "Cancel") { 
        return
    }

    if ($locationType -ne "OTHER") {
        writeText -type "prompt" -text "What is the location of this computer? Example: ALX, DAL, IND" -lineBefore
        $location = readInput -prompt "Location:"
        $location = $location.ToUpper()

        writeText -type "notice" -text "$location-$locationType-XXX"

        $validSet = @(
            "FD",
            "FD1", 
            "FD2", 
            "FD3", 
            "OM", 
            "HAL", 
            "EX1", 
            "EX2", 
            "EX3", 
            "EX4", 
            "EX5", 
            "CN1", 
            "CN2", 
            "CN3", 
            "IOS", 
            "MM", 
            "MM1", 
            "MM2", 
            "SED1", 
            "SED2", 
            "SED3", 
            "SUR1", 
            "SUR2", 
            "SUR3", 
            "SUR4", 
            "TRN", 
            "DR1", 
            "DR2", 
            "DR3", 
            "DR4",
            "LLT",
            "ML",
            "BKS",
            "BKU",
            "CAM",
            "iCAM"
            "iCAM1"
            "iCAM2"
            "iCAM3"
            "SCAN",
            "SCAN1",
            "SCAN2",
            "PANO"
        )

        writeText -type "prompt" -text "What type of computer is this? Example: DR1, FD1, EX2"
        $computerType = readInput -prompt "Computer type:" -validSet $validSet
        $computerType = $computerType.ToUpper()

        writeText -type "notice" -text "$location-$locationType-$computerType"
    }

    debloat
    optimize
    installApps -computerType $computerType
    # After installApps, because installers (Adobe in particular) add their own desktop shortcuts
    declutter
    normalizeEnvironment -location $location -locationType $locationType -computerType $computerType
    writeSummary

    # Restart explorer to see GUI changes.
    # Under SYSTEM, Start-Process explorer would launch in session 0 where the
    # user never sees it. Kill it and let Windows respawn it in the interactive
    # session instead.
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    if (-not (isSystemContext)) {
        Start-Sleep -Seconds 2
        Start-Process explorer
    }
}
function debloat {
    try {
        writeText -type "header" -text "Debloating" -lineBefore
        foreach ($lang in @("es-es", "fr-fr", "pt-br")) { 
            uninstallWin32App -AppName "Microsoft 365 - $lang" 
        }

        foreach ($lang in @("en-us", "es-es", "fr-fr", "pt-br")) { 
            uninstallWin32App -AppName "Microsoft OneNote - $lang" 
        }

        uninstallOneDrive
        uninstallTeams
        uninstallWin32App -AppName "Microsoft Copilot"
        uninstallWin32App -AppName "Copilot"
        uninstallWin32App -AppName "Microsoft 365 Copilot"

        $appxList = @(
            @{ Name = "Disney+"; Package = "Disney.37853FC22B2CE" },
            @{ Name = "Netflix"; Package = "4DF9E0F8.Netflix" },
            @{ Name = "Amazon Prime Video"; Package = "AmazonVideo.PrimeVideo" },
            @{ Name = "Kindle"; Package = "AMZNMobileLLC.KindleforWindows8" },
            @{ Name = "Facebook"; Package = "Facebook.Facebook" },
            @{ Name = "TikTok"; Package = "BytedancePte.Ltd.TikTok" },
            @{ Name = "Instagram"; Package = "Facebook.InstagramBeta" },
            @{ Name = "Twitter"; Package = "9E2F88E3.Twitter" },
            @{ Name = "Family Safety"; Package = "Microsoft.FamilySafety" },
            @{ Name = "Family Safety (Corp)"; Package = "MicrosoftCorporationII.MicrosoftFamily" },
            @{ Name = "Feedback Hub"; Package = "Microsoft.WindowsFeedbackHub" },
            @{ Name = "Game Bar"; Package = "Microsoft.XboxGameOverlay" },
            @{ Name = "Get Help"; Package = "Microsoft.GetHelp" },
            @{ Name = "Get Started"; Package = "Microsoft.Getstarted" },
            @{ Name = "Microsoft Office Hub"; Package = "Microsoft.MicrosoftOfficeHub" },
            @{ Name = "Microsoft Copilot (AppX)"; Package = "Microsoft.Copilot" },
            @{ Name = "Microsoft News"; Package = "Microsoft.BingNews" },
            @{ Name = "Microsoft To Do"; Package = "Microsoft.Todos" },
            @{ Name = "Microsoft 3D Builder"; Package = "Microsoft.3DBuilder" },
            @{ Name = "Bing Finance"; Package = "Microsoft.BingFinance" },
            @{ Name = "Bing Sports"; Package = "Microsoft.BingSports" },
            @{ Name = "Bing Weather"; Package = "Microsoft.BingWeather" },
            @{ Name = "Bing Travel"; Package = "Microsoft.BingTravel" },
            @{ Name = "Bing Health And Fitness"; Package = "Microsoft.BingHealthAndFitness" },
            @{ Name = "Bing Food And Drink"; Package = "Microsoft.BingFoodAndDrink" },
            @{ Name = "Clipchamp"; Package = "Clipchamp.Clipchamp" },
            @{ Name = "Office OneNote"; Package = "Microsoft.Office.OneNote" },
            @{ Name = "Office Sway"; Package = "Microsoft.Office.Sway" },
            @{ Name = "People"; Package = "Microsoft.People" },
            @{ Name = "Skype"; Package = "Microsoft.SkypeApp" },
            @{ Name = "Alarms And Clock"; Package = "Microsoft.WindowsAlarms" },
            @{ Name = "Maps"; Package = "Microsoft.WindowsMaps" },
            @{ Name = "Windows Phone"; Package = "Microsoft.WindowsPhone" },
            @{ Name = "Sound Recorder"; Package = "Microsoft.WindowsSoundRecorder" },
            @{ Name = "Groove Music"; Package = "Microsoft.ZuneMusic" },
            @{ Name = "Movies And TV"; Package = "Microsoft.ZuneVideo" },
            @{ Name = "App Connector"; Package = "Microsoft.AppConnector" },
            @{ Name = "Connectivity Store"; Package = "Microsoft.ConnectivityStore" },
            @{ Name = "Messaging"; Package = "Microsoft.Messaging" },
            @{ Name = "Comms Phone"; Package = "Microsoft.CommsPhone" },
            @{ Name = "OneConnect"; Package = "Microsoft.OneConnect" },
            @{ Name = "Network Speed Test"; Package = "Microsoft.NetworkSpeedTest" },
            @{ Name = "3D Viewer"; Package = "Microsoft.Microsoft3DViewer" },
            @{ Name = "Print 3D"; Package = "Microsoft.Print3D" },
            @{ Name = "Music Preview"; Package = "Microsoft.Music.Preview" },
            @{ Name = "Mixed Reality Portal"; Package = "Microsoft.MixedReality.Portal" },
            @{ Name = "Quick Assist"; Package = "MicrosoftCorporationII.QuickAssist" },
            @{ Name = "Solitaire"; Package = "Microsoft.MicrosoftSolitaireCollection" },
            @{ Name = "Xbox"; Package = "Microsoft.GamingApp" },
            @{ Name = "Xbox (Legacy)"; Package = "Microsoft.XboxApp" },
            @{ Name = "Xbox Live"; Package = "Microsoft.Xbox.TCUI" },
            @{ Name = "Xbox Gaming Overlay"; Package = "Microsoft.XboxGamingOverlay" },
            @{ Name = "Xbox Identity Provider"; Package = "Microsoft.XboxIdentityProvider" },
            @{ Name = "Xbox Speech To Text"; Package = "Microsoft.XboxSpeechToTextOverlay" },
            @{ Name = "CandyCrushSodaSaga"; Package = "king.com.CandyCrushSodaSaga" },
            @{ Name = "DrawboardPDF"; Package = "Drawboard.DrawboardPDF" },
            @{ Name = "FarmVille2CountryEscape"; Package = "D52A8D61.FarmVille2CountryEscape" },
            @{ Name = "Asphalt8Airborne"; Package = "GAMELOFTSA.Asphalt8Airborne" },
            @{ Name = "RoyalRevolt2"; Package = "flaregamesGmbH.RoyalRevolt2" },
            @{ Name = "AdobePhotoshopExpress"; Package = "AdobeSystemsIncorporated.AdobePhotoshopExpress" },
            @{ Name = "ActiproSoftwareLLC"; Package = "ActiproSoftwareLLC.562882FEEB491" },
            @{ Name = "Duolingo-LearnLanguagesforFree"; Package = "D5EA27B7.Duolingo-LearnLanguagesforFree" },
            @{ Name = "EclipseManager"; Package = "46928bounde.EclipseManager" },
            @{ Name = "MarchofEmpires"; Package = "A278AB0D.MarchofEmpires" },
            @{ Name = "BubbleWitch3Saga"; Package = "king.com.BubbleWitch3Saga" },
            @{ Name = "AutodeskSketchBook"; Package = "89006A2E.AutodeskSketchBook" },
            @{ Name = "Plex"; Package = "CAF9E577.Plex" },
            @{ Name = "DisneyMagicKingdoms"; Package = "A278AB0D.DisneyMagicKingdoms" },
            @{ Name = "HiddenCityMysteryofShadows"; Package = "828B5831.HiddenCityMysteryofShadows" },
            @{ Name = "WinZipUniversal"; Package = "WinZipComputing.WinZipUniversal" },
            @{ Name = "SpotifyMusic"; Package = "SpotifyAB.SpotifyMusic" },
            @{ Name = "PandoraMediaInc"; Package = "PandoraMediaInc.29680B314EFC2" },
            @{ Name = "Viber"; Package = "2414FC7A.Viber" },
            @{ Name = "OneCalendar"; Package = "64885BlueEdge.OneCalendar" },
            @{ Name = "ACGMediaPlayer"; Package = "41038Axilesoft.ACGMediaPlayer" }
        )

        # Dedupe so the same package is not attempted twice
        $appxList = $appxList | Group-Object { $_.Package } | ForEach-Object { $_.Group[0] }

        foreach ($app in $appxList) { 
            uninstallAppXApp -PackageName $app.Package -FriendlyName $app.Name 
        }
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function declutter {
    try {
        writeText -type "header" -text "Decluttering" -lineBefore
        disableBingSearch
        disableTaskbarWidgets
        removeTaskbarPins
        removeUnwantedShortcuts
        disableEdge
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
    
}
function optimize {
    try {
        writeText -type "header" -text "Optimizing" -lineBefore
        disableTelemetry
        disableWiFiSense
        disableAppSuggestions
        disableLockScreenSpotlight
        disableFeedback
        disableAdvertisingID
        disableCortana     
        enableErrorReporting 
        disableAutoLogger
        disableDiagTrack
        disableWAPPush
        disableSMB1
        setCurrentNetworkPrivate
        disableUpdateRestart
        disableRemoteAssistance
        disableRemoteDesktop
        disableAutoplay
        disableAutorun
        disableHibernation
        showShutdownOnLockScreen
        disableStickyKeys
        showFileOperationsDetails
        hideTaskbarSearchBox
        hideTaskView
        hideTaskbarPeopleIcon
        showTrayIcons                
        showThisPCOnDesktop          
        showDesktopInThisPC
        showDesktopInExplorer
        showDocumentsInThisPC
        showDocumentsInExplorer
        showDownloadsInThisPC
        showDownloadsInExplorer
        disableXboxFeatures
        disableGameModeAndGameBar
        setVisualEffects
        setFolderOptions
        disableSearchAppInStore
        chromeMemorySaver
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function installApps {
    param (
        [string]$computerType = ""
    )

    try {
        writeText -type "header" -text "Installing Applications" -lineBefore

        # Imaging and scanning machines don't get the office apps
        $imagingTypes = @(
            "IOS", "MM", "MM1", "MM2", "SED1", "SED2", "SED3", "CAM",
            "iCAM", "iCAM1", "iCAM2", "iCAM3", "SCAN", "SCAN1", "SCAN2", "PANO"
        )
        $hasType = $computerType -ne ""
        $isOfficeType = $hasType -and $computerType -notin $imagingTypes

        $appsToInstall = [System.Collections.Generic.List[hashtable]]::new()

        $appsToInstall.Add(@{
                Name   = "Google Chrome"
                Url    = "https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi"
                File   = "GoogleChromeStandaloneEnterprise64.msi"
                Params = "/qn /norestart"
            })

        <# $appsToInstall.Add(@{
                Name   = "Cliq"
                Url    = "https://downloads.zohocdn.com/chat-desktop/windows/Cliq-1.8.8-x64.msi"
                File   = "Cliq-x64.msi"
                Params = "/qn /norestart"
            }) #>

        if ($isOfficeType) {
            $appsToInstall.Add(@{
                    Name   = "Dropbox"
                    Url    = "https://client.dropbox.com/desktop/desktop-dropbox/requestdownload?install_type=enterprise_install&platform=win&arch=x86_64"
                    File   = "DropboxEnterprise.msi"
                    Params = "/qn /norestart"
                })

            # Resolving the Adobe URL is a web call, so skip it when Adobe is already installed
            if ((appInstalled -appName "Adobe Acrobat" | Select-Object -Last 1) -ne $true) {
                $appsToInstall.Add(@{
                        Name   = "Adobe Acrobat"
                        Url    = (getAdobeReaderUrl)
                        File   = "AcroRdrDCx64_MUI.exe"
                        Params = "/sAll /rs /msi EULA_ACCEPT=YES ALLUSERS=1"
                    })
            }
        }

        if ($computerType -in @("FD1", "FD2", "FD3", "OM")) {
            $appsToInstall.Add(@{
                    Name   = "Sonos"
                    Url    = "https://www.sonos.com/redir/controller_software_pc2"
                    File   = "SonosSetup.exe"
                    Params = "/S"
                })
        }

        foreach ($app in $appsToInstall) {
            if (-not $app.Url) {
                writeText -type "error" -text "No installer URL for $($app.Name). Skipping."
                addError -source "installApps-$($app.Name)" -message "No installer URL resolved"
                continue
            }

            $null = installApp -url $app.Url -appName $app.Name -fileName $app.File -params $app.Params -outputPath "C:\Nuvia\Temp"
        }

        setDefaultBrowser

        if ((installNinja | Select-Object -Last 1) -ne $true) {
            addError -source "installApps-NinjaOne" -message "NinjaOne agent did not install or start"
        }
        pinAppsToTaskbar
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function normalizeEnvironment {
    param (
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$location,
        [Parameter(Mandatory = $true)][string]$locationType,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$computerType
    )

    try {
        if ($locationType -notin @("OTHER")) {
            editHostname -location $location -locationType $locationType -computerType $computerType
        }

        getBGInfo
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
   
}
function writeSummary {
    writeText -type "header" -text "Summary"
    writeText -type "plain" -text "Computer     : $env:COMPUTERNAME"
    writeText -type "plain" -text "started      : $script:scriptStarted"
    writeText -type "plain" -text "completed    : $(Get-Date)"
    writeText -type "plain" -text "Log          : $script:logPath"
    writeText -type "plain" -text "Errors       :"
    writeText -type "list" -list $script:errors
}

# --- Helpers ------------------------------------------------
function uninstallOneDrive {
    try {
        writeText -type "plain" -text "Searching for OneDrive" -lineBefore

        $onedriveInstalled = $false
        $onedriveProcess = Get-Process -Name "OneDrive" -ErrorAction SilentlyContinue

        $users = getUserProfiles | Where-Object { $_.Name -ne 'Default' }

        foreach ($u in $users) {
            $odBase = "$($u.Path)\AppData\Local\Microsoft\OneDrive"
            if (Test-Path $odBase) {
                $onedriveExe = Get-ChildItem $odBase -Filter "OneDrive.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($onedriveExe) {
                    $onedriveInstalled = $true
                    writeText -type "plain" -text "Found OneDrive installation for user: $($u.Name)"
                    break
                }
            }
        }

        if (-not $onedriveInstalled) {
            $regPaths = @(
                "HKLM:\SOFTWARE\Microsoft\OneDrive",
                "HKLM:\SOFTWARE\WOW6432Node\Microsoft\OneDrive"
            )
            foreach ($regPath in $regPaths) {
                if (Test-Path $regPath) {
                    $onedriveInstalled = $true
                    writeText -type "plain" -text "Found OneDrive registry entries at: $regPath"
                    break
                }
            }
        }

        if (-not $onedriveInstalled) {
            writeText -type "plain" -text "OneDrive not found."
            return
        }

        if ($onedriveProcess) {
            writeText -type "plain" -text "Stopping OneDrive processes"
            $onedriveProcess | Stop-Process -Force
            Start-Sleep -Seconds 3
        } else {
            writeText -type "plain" -text "OneDrive is not running, skipping process termination"
        }

        $uninstalled = $false

        foreach ($u in $users) {
            $odBase = "$($u.Path)\AppData\Local\Microsoft\OneDrive"
            if (-not (Test-Path $odBase)) { 
                writeText -type "plain" -text "No OneDrive folder found for user: $($u.Name)"
                continue 
            }

            $odSetupExe = Get-ChildItem $odBase -Filter "OneDriveSetup.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $odSetupExe) {
                writeText -type "plain" -text "No OneDriveSetup.exe found for user: $($u.Name)"
                continue
            }

            writeText -type "plain" -text "Processing OneDrive for user: $($u.Name)"

            try {
                writeText -type "plain" -text "Attempting direct uninstall for user: $($u.Name)"
                $proc = Start-Process -FilePath $odSetupExe.FullName -ArgumentList "/uninstall" -Wait -WindowStyle Hidden -PassThru
                Start-Sleep -Seconds 3
                if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq 1603) {
                    writeText -type "success" -text "OneDrive uninstalled for user: $($u.Name)"
                    $uninstalled = $true
                    continue
                }
            } catch {
                writeText -type "notice" -text "Direct uninstall failed for user $($u.Name): $($_.Exception.Message)"
            }

            $safeName = $u.Name -replace '[^a-zA-Z0-9]', '_'
            $taskName = "NuviaODRemove_$safeName"

            $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
            if ($existingTask) {
                writeText -type "plain" -text "Removing existing scheduled task: $taskName"
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
            }

            try {
                $action = New-ScheduledTaskAction -Execute $odSetupExe.FullName -Argument "/uninstall"
                $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest -LogonType ServiceAccount

                writeText -type "plain" -text "Creating scheduled task for user uninstall: $taskName"
                Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Force -ErrorAction Stop | Out-Null

                $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
                if ($task) {
                    writeText -type "plain" -text "Starting scheduled task: $taskName"
                    Start-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
                    Start-Sleep -Seconds 30
                    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
                    writeText -type "success" -text "OneDrive uninstalled for user: $($u.Name) via scheduled task"
                    $uninstalled = $true
                } else {
                    writeText -type "notice" -text "Failed to register scheduled task for user: $($u.Name)"
                }
            } catch {
                writeText -type "notice" -text "Failed to uninstall OneDrive for user $($u.Name): $($_.Exception.Message)"
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
            }
        }

        if ($uninstalled) {
            writeText -type "success" -text "OneDrive uninstalled successfully"
        } else {
            writeText -type "error" -text "OneDrive failed to uninstall"
        }

        writeText -type "plain" -text "Cleaning up OneDrive folders and registry entries"

        # Machine-wide paths, then per-profile app data. The old version used
        # $env:LOCALAPPDATA and $env:USERPROFILE, which under SYSTEM resolved to
        # the systemprofile and Default folders instead of real users.
        # The user's synced "OneDrive" folder is deliberately left alone: it can
        # hold the only local copy of their files.
        $oneDrivePaths = @(
            "$env:SystemDrive\Microsoft OneDrive",
            "$env:SYSTEMDRIVE\OneDriveTemp"
        )
        foreach ($u in (getUserProfiles)) {
            $oneDrivePaths += "$($u.Path)\AppData\Local\Microsoft\OneDrive"
        }

        $removedCount = 0
        foreach ($folder in $oneDrivePaths) {
            if (Test-Path $folder) { 
                writeText -type "plain" -text "Removing folder: $folder"
                Remove-Item -Path $folder -Recurse -Force -ErrorAction SilentlyContinue
                if (-not (Test-Path $folder)) { $removedCount++ }
            }
        }
        writeText -type "plain" -text "Removed $removedCount OneDrive folders"

        if (-not (Get-PSDrive -Name HKCR -ErrorAction SilentlyContinue)) {
            New-PSDrive -Name HKCR -PSProvider Registry -Root HKEY_CLASSES_ROOT -Scope Global | Out-Null
        }

        $machineRegPaths = @(
            "HKCR:\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}",
            "HKCR:\Wow6432Node\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}",
            "HKLM:\SOFTWARE\Microsoft\OneDrive",
            "HKLM:\SOFTWARE\WOW6432Node\Microsoft\OneDrive"
        )

        $regRemovedCount = 0
        foreach ($regPath in $machineRegPaths) {
            if (Test-Path $regPath) {
                writeText -type "plain" -text "Removing registry entry: $regPath"
                Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
                if (-not (Test-Path $regPath)) { $regRemovedCount++ }
            }
        }

        # Per-user OneDrive key
        invokeForEachUserHive {
            param($root, $user)
            $p = "$root\Software\Microsoft\OneDrive"
            if (Test-Path $p) {
                Remove-Item -Path $p -Recurse -Force -ErrorAction SilentlyContinue
                writeText -type "plain" -text "Removed OneDrive registry key for user: $user"
            }
        }

        writeText -type "plain" -text "Removed $regRemovedCount machine registry entries"

    } catch {
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function uninstallTeams {
    try {
        writeText -type "plain" -text "Searching for Microsoft Teams"
        foreach ($proc in @("Teams", "ms-teams", "msteams")) {
            Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force
        }

        Start-Sleep -Seconds 3

        uninstallAppXApp -PackageName "MSTeams"        -FriendlyName "Microsoft Teams (New)"
        uninstallAppXApp -PackageName "MicrosoftTeams" -FriendlyName "Microsoft Teams (AppX)"

        foreach ($prof in (getUserProfiles)) {
            $teamsPath = "$($prof.Path)\AppData\Local\Microsoft\Teams\Update.exe"
            if (Test-Path $teamsPath) {
                try {
                    Start-Process -FilePath $teamsPath -ArgumentList "--uninstall /s" -Wait -WindowStyle Hidden
                    writeText -type "plain" -text "Teams Classic uninstalled for $($prof.Name)."
                } catch {
                    writeText -type "error" -text "$($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber)"
                    log -msg "$($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber):$($_.Exception.Message)" -lvl "ERROR"
                }
            }
            foreach ($folder in @(
                    "$($prof.Path)\AppData\Local\Microsoft\Teams",
                    "$($prof.Path)\AppData\Roaming\Microsoft\Teams"
                )) {
                if (Test-Path $folder) { Remove-Item -Path $folder -Recurse -Force -ErrorAction SilentlyContinue }
            }
        }

        uninstallWin32App -AppName "Teams Machine-Wide Installer"
        uninstallWin32App -AppName "Microsoft Teams" 
    } catch {
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function disableBingSearch {
    try {
        writeText -type "plain" -text "Disabling Bing Search in Start Menu" -lineBefore

        invokeForEachUserHive {
            param($root, $user)
            $bingPath = "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Search"
            setRegValue -Path $bingPath -Name "BingSearchEnabled" -Value 0
            setRegValue -Path $bingPath -Name "CortanaConsent"    -Value 0
        }

        $policyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"
        setRegValue -Path $policyPath -Name "DisableWebSearch"      -Value 1
        setRegValue -Path $policyPath -Name "ConnectedSearchUseWeb" -Value 0

        writeText -type "success" -text "Bing search disabled."
    } catch {
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function disableTaskbarWidgets {
    try {
        writeText -type "plain" -text "Disabling Taskbar Widgets" -lineBefore

        setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" -Name "AllowNewsAndInterests" -Value 0
        setRegValue -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\NewsAndInterests\AllowNewsAndInterests" -Name "value" -Value 0

        writeText -type "success" -text "Taskbar widgets removed."
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function removeTaskbarPins {
    try {
        writeText -type "plain" -text "Removing Taskbar Pins"
        $appsToUnpin = @("Microsoft Edge", "Microsoft Store", "Dell Optimizer", "Dell Command Update", "Copilot", "Microsoft Store", "MSI Center")

        # The Shell.Application "Unpin from taskbar" verb only works inside an
        # interactive desktop session. Under SYSTEM it silently enumerates nothing,
        # so existing pins are left exactly as they are (clearing the Taskband
        # key would also remove wanted pins like Chrome and File Explorer).
        if (isSystemContext) {
            writeText -type "notice" -text "Running as SYSTEM: the taskbar can't be edited, so existing pins were left as is."
        } else {
            $shell = New-Object -Com Shell.Application
            $taskbarItems = $shell.NameSpace('shell:::{4234d49b-0245-4df3-b780-3893943456e1}').Items()

            foreach ($item in $taskbarItems) {
                $shouldUnpin = $false
                foreach ($appName in $appsToUnpin) {
                    if ($item.Name -like "*$appName*") { $shouldUnpin = $true; break }
                }
                if ($shouldUnpin) {
                    try {
                        $unpinVerb = $item.Verbs() | Where-Object { $_.Name -match "Unpin from taskbar" }
                        if ($unpinVerb) {
                            $unpinVerb.DoIt()
                            writeText -type "success" -text "$($item.Name) Unpinned successfully"
                        }
                    } catch {
                        writeText -type "error" -text "$($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber)"
                        log -msg "$($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber):$($_.Exception.Message)" -lvl "ERROR" 
                    }
                }
            }
        }

        # Do NOT delete the .lnk files in "User Pinned\TaskBar". The pin list
        # lives in the Taskband registry key, and a pin whose shortcut is gone
        # is drawn as a blank white page instead of disappearing.

        writeText -type "success" -text "Taskbar Pins removal completed"
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function removeUnwantedShortcuts {
    try {
        writeText -type "plain" -text "Removing Edge, Acrobat, T-Scan User Manual and T-Scan Help shortcuts"

        # Stop Edge's installer/updater from putting the desktop shortcut back
        setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate" -Name "CreateDesktopShortcutDefault" -Value 0
        setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate" -Name "CreateDesktopShortcut{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}" -Value 0

        # Desktop, Start Menu and Quick Launch locations, machine-wide and per profile
        # (including Default, so new users don't get them). Edge is removed from all of
        # them; Acrobat and the T-Scan manual and help from desktops only. Taskbar pins are
        # deliberately not touched here: deleting a pinned .lnk leaves a blank icon, so
        # Quick Launch is checked without its User Pinned\TaskBar subfolder.
        $roots = @(
            @{ Path = "$env:PUBLIC\Desktop"; IsDesktop = $true; Recurse = $false },
            @{ Path = "$env:ProgramData\Microsoft\Windows\Start Menu"; IsDesktop = $false; Recurse = $true }
        )
        foreach ($prof in (getUserProfiles)) {
            $roots += @{ Path = "$($prof.Path)\Desktop"; IsDesktop = $true; Recurse = $false }
            foreach ($odDesktop in (Get-ChildItem -Path $prof.Path -Directory -Filter "OneDrive*" -ErrorAction SilentlyContinue)) {
                $roots += @{ Path = "$($odDesktop.FullName)\Desktop"; IsDesktop = $true; Recurse = $false }
            }
            $roots += @{ Path = "$($prof.Path)\AppData\Roaming\Microsoft\Windows\Start Menu"; IsDesktop = $false; Recurse = $true }
            $quickLaunch = "$($prof.Path)\AppData\Roaming\Microsoft\Internet Explorer\Quick Launch"
            $roots += @{ Path = $quickLaunch; IsDesktop = $false; Recurse = $false }
            $roots += @{ Path = "$quickLaunch\User Pinned\StartMenu"; IsDesktop = $false; Recurse = $false }
        }

        $wsh = New-Object -ComObject WScript.Shell
        $removed = 0

        foreach ($root in $roots) {
            if (-not (Test-Path -LiteralPath $root.Path)) { continue }

            # Desktops and Quick Launch are flat; Start Menu shortcuts sit in subfolders
            $links = Get-ChildItem -LiteralPath $root.Path -File -Recurse:$root.Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in '.lnk', '.url' }

            foreach ($link in $links) {
                try {
                    $target = ""
                    $arguments = ""
                    if ($link.Extension -eq ".lnk") {
                        $shortcut = $wsh.CreateShortcut($link.FullName)
                        $target = $shortcut.TargetPath
                        $arguments = $shortcut.Arguments
                    }

                    # Edge itself only. Shortcuts with --app= are installed web apps, which are left alone.
                    $remove = $target -match '(?i)\\msedge(_proxy)?\.exe$' -and $arguments -notmatch '--app'

                    if ($root.IsDesktop -and -not $remove) {
                        # Acrobat by target, or by name for installer shortcuts that have no plain target
                        $isAcrobat = $link.Extension -eq ".lnk" -and
                        ($target -match '(?i)\\(Acrobat|AcroRd32)\.exe$' -or $link.BaseName -match '^(Adobe )?Acrobat\b')
                        $isTscanDoc = $link.BaseName -like "T-Scan*User Manual*" -or $link.BaseName -like "T-Scan*Help*"
                        $remove = $isAcrobat -or $isTscanDoc
                    }
                    if (-not $remove) { continue }

                    Remove-Item -LiteralPath $link.FullName -Force -ErrorAction Stop
                    writeText -type "plain" -text "Removed shortcut: $($link.FullName)"
                    $removed++
                } catch {
                    writeText -type "notice" -text "Could not remove $($link.FullName): $($_.Exception.Message)"
                }
            }
        }

        writeText -type "success" -text "Removed $removed shortcut(s)."
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function disableEdge {
    # Keeps Edge installed but out of the way: no background running or startup boost, and
    # unpinned from every user's taskbar. Edge Update is left running on purpose: it also keeps
    # the WebView2 Runtime that other apps use patched. Edge's shortcuts are removed by
    # removeUnwantedShortcuts, which also stops Edge updates from recreating the desktop one.
    try {
        writeText -type "plain" -text "Disabling Microsoft Edge"

        # Stops Windows Update from installing Edge on old Windows 10 builds that don't have it yet
        setRegValue -Path "HKLM:\SOFTWARE\Microsoft\EdgeUpdate" -Name "DoNotUpdateToEdgeWithChromium" -Value 1

        # No background running, and no preloading at sign-in
        setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "StartupBoostEnabled" -Value 0
        setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "BackgroundModeEnabled" -Value 0
        Get-Process -Name "msedge" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

        # Taskbar pins are per user, and Windows' "Unpin from taskbar" action only works as that
        # user. So a task runs this helper as each user: now for everyone signed in, and at every
        # sign-in after that (feature updates can put the Edge pin back). It also fixes the blank
        # pin left where Edge's pinned .lnk was deleted directly. The helper lives in Program Files,
        # where only admins can change it, because it runs as every user who signs in.
        $helperDir = "$env:ProgramFiles\Nuvia"
        $helperPath = "$helperDir\Unpin-Edge.ps1"
        $unpinScript = @'
# Unpins Microsoft Edge from the current user's taskbar.
$pinDir = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
$lnkPath = Join-Path $pinDir 'Microsoft Edge.lnk'

# Is Edge pinned? Check for the shortcut, or a leftover entry in the pin list
$favorites = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband' -ErrorAction SilentlyContinue).Favorites
$inPinList = $favorites -and ([System.Text.Encoding]::Unicode.GetString($favorites) -match 'Microsoft Edge')
if (-not (Test-Path $lnkPath) -and -not $inPinList) { return }

# Put the shortcut back if it was deleted, so Windows can unpin it cleanly
if (-not (Test-Path $lnkPath)) {
    New-Item -ItemType Directory -Path $pinDir -Force | Out-Null
    $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnkPath)
    $sc.TargetPath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
    $sc.Save()
}

# Use Windows' own "Unpin from taskbar" action (clears the pin list entry too). The shortcut is
# only deleted once that has worked: deleting a still-pinned .lnk leaves a blank icon.
$item = (New-Object -ComObject Shell.Application).Namespace($pinDir).ParseName('Microsoft Edge.lnk')
$unpin = $item.Verbs() | Where-Object { ($_.Name -replace '&', '') -match 'Unpin from taskbar' }
if ($unpin) {
    $unpin.DoIt()
    Start-Sleep -Seconds 2
    Remove-Item $lnkPath -Force -ErrorAction SilentlyContinue
}
'@
        New-Item -ItemType Directory -Path $helperDir -Force -ErrorAction Stop | Out-Null
        Set-Content -LiteralPath $helperPath -Value $unpinScript -Encoding UTF8 -Force -ErrorAction Stop

        $action = New-ScheduledTaskAction -Execute "powershell.exe" `
            -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$helperPath`""
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $principal = New-ScheduledTaskPrincipal -GroupId "S-1-5-32-545" -RunLevel Limited # BUILTIN\Users: runs as whoever signs in
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
            -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances Parallel
        Register-ScheduledTask -TaskName "Edge Taskbar Cleanup" -TaskPath "\Nuvia\" -Action $action -Trigger $trigger `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Start-ScheduledTask -TaskName "Edge Taskbar Cleanup" -TaskPath "\Nuvia\" -ErrorAction SilentlyContinue

        writeText -type "success" -text "Edge's background running and startup boost are off. The Edge Taskbar Cleanup task unpins it for each user."
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function disableTelemetry {
    writeText -type "plain" -text "Disabling Telemetry..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0
    # Disable-ScheduledTask -TaskName "Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser" | Out-Null
    # Disable-ScheduledTask -TaskName "Microsoft\Windows\Application Experience\ProgramDataUpdater" | Out-Null
    foreach ($t in @(
            "Microsoft\Windows\Autochk\Proxy",
            "Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
            "Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
            "Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector"
        )) {
        setTaskEnabled -Task $t -Enabled $false
    }
}
function disableWiFiSense {
    writeText -type "plain" -text "Disabling Wi-Fi Sense..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting" -Name "Value" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowAutoConnectToWiFiSenseHotspots" -Name "Value" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config" -Name "AutoConnectAllowedOEM" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config" -Name "WiFISenseAllowed" -Value 0
}
function disableAppSuggestions {
    writeText -type "plain" -text "Disabling Application suggestions..."

    invokeForEachUserHive {
        param($root, $user)
        $cdm = "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        foreach ($v in @(
                'ContentDeliveryAllowed', 'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled',
                'PreInstalledAppsEverEnabled', 'SilentInstalledAppsEnabled',
                'SubscribedContent-338389Enabled', 'SystemPaneSuggestionsEnabled',
                'SubscribedContent-338388Enabled'
            )) {
            setRegValue -Path $cdm -Name $v -Value 0
        }
    }

    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Value 1
}
function disableLockScreenSpotlight {
    writeText -type "plain" -text "Disabling Lock screen spotlight..."
    invokeForEachUserHive {
        param($root, $user)
        $cdm = "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        setRegValue -Path $cdm -Name "RotatingLockScreenEnabled"        -Value 0
        setRegValue -Path $cdm -Name "RotatingLockScreenOverlayEnabled" -Value 0
        setRegValue -Path $cdm -Name "SubscribedContent-338387Enabled"  -Value 0
    }
}
function disableFeedback {
    writeText -type "plain" -text "Disabling Feedback..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Siuf\Rules" -Name "NumberOfSIUFInPeriod" -Value 0
    }
    setTaskEnabled -Task "Microsoft\Windows\Feedback\Siuf\DmClient" -Enabled $false
    setTaskEnabled -Task "Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload" -Enabled $false
}
function disableAdvertisingID {
    writeText -type "plain" -text "Disabling Advertising ID..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Privacy" -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0
    }
}
function disableCortana {
    writeText -type "plain" -text "Disabling Cortana..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Personalization\Settings" -Name "AcceptedPrivacyPolicy" -Value 0
        setRegValue -Path "$root\SOFTWARE\Microsoft\InputPersonalization" -Name "RestrictImplicitTextCollection" -Value 1
        setRegValue -Path "$root\SOFTWARE\Microsoft\InputPersonalization" -Name "RestrictImplicitInkCollection" -Value 1
        setRegValue -Path "$root\SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore" -Name "HarvestContacts" -Value 0
    }
    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortana" -Value 0
}
function enableErrorReporting {
    writeText -type "plain" -text "Enabling Error reporting..."
    Remove-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting" -Name "Disabled" -ErrorAction SilentlyContinue
    setTaskEnabled -Task "Microsoft\Windows\Windows Error Reporting\QueueReporting" -Enabled $true
}
function disableAutoLogger {
    writeText -type "plain" -text "Removing AutoLogger file and restricting directory..."
    $autoLoggerDir = "$env:ProgramData\Microsoft\Diagnosis\ETLLogs\AutoLogger"
    if (Test-Path "$autoLoggerDir\AutoLogger-Diagtrack-Listener.etl") {
        Remove-Item -Path "$autoLoggerDir\AutoLogger-Diagtrack-Listener.etl" -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $autoLoggerDir) {
        icacls $autoLoggerDir /deny SYSTEM:`(OI`)`(CI`)F | Out-Null
    }
}
function disableDiagTrack {
    writeText -type "plain" -text "Stopping and disabling Diagnostics Tracking Service..."
    Stop-Service "DiagTrack" -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    Set-Service "DiagTrack" -StartupType Disabled -ErrorAction SilentlyContinue
}
function disableWAPPush {
    writeText -type "plain" -text "Stopping and disabling WAP Push Service..."
    Stop-Service "dmwappushservice" -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    Set-Service "dmwappushservice" -StartupType Disabled -ErrorAction SilentlyContinue
}
function disableSMB1 {
    writeText -type "plain" -text "Disabling SMB 1.0 protocol..."
    Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
}
function setCurrentNetworkPrivate {
    writeText -type "plain" -text "Setting current network profile to private..."
    try {
        Get-NetConnectionProfile -ErrorAction Stop |
        Set-NetConnectionProfile -NetworkCategory Private -ErrorAction Stop
    } catch {
        writeText -type "notice" -text "Could not set network profile to private: $($_.Exception.Message)"
    }
}
function disableUpdateRestart {
    writeText -type "plain" -text "Disabling Windows Update automatic restart..."
    $au = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
    setRegValue -Path $au -Name "NoAutoRebootWithLoggedOnUsers" -Value 1
    setRegValue -Path $au -Name "AUPowerManagement" -Value 0
}
function disableRemoteAssistance {
    writeText -type "plain" -text "Disabling Remote Assistance..."
    setRegValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance" -Name "fAllowToGetHelp" -Value 0
}
function disableRemoteDesktop {
    writeText -type "plain" -text "Disabling Remote Desktop..."
    setRegValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server" -Name "fDenyTSConnections" -Value 1
    setRegValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1
}
function disableAutoplay {
    writeText -type "plain" -text "Disabling Autoplay..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers" -Name "DisableAutoplay" -Value 1
    }
}
function disableAutorun {
    writeText -type "plain" -text "Disabling Autorun for all drives..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "NoDriveTypeAutoRun" -Value 255
}
function disableHibernation {
    writeText -type "plain" -text "Disabling Hibernation..."
    # powercfg is the reliable way; the registry value alone does not release
    # hiberfil.sys. (The old value name "HibernteEnabled" was also a typo.)
    & powercfg.exe /hibernate off 2>&1 | Out-Null
    setRegValue -Path "HKLM:\System\CurrentControlSet\Control\Session Manager\Power" -Name "HibernateEnabled" -Value 0
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings" -Name "ShowHibernateOption" -Value 0
}
function showShutdownOnLockScreen {
    writeText -type "plain" -text "Showing shutdown options on Lock Screen..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ShutdownWithoutLogon" -Value 1
}
function disableStickyKeys {
    writeText -type "plain" -text "Disabling Sticky keys prompt..."
    invokeForEachUserHive {
        param($root, $user)
        # Control Panel hangs off the hive root - no SOFTWARE prefix
        setRegValue -Path "$root\Control Panel\Accessibility\StickyKeys" -Name "Flags" -Value "506" -Type String
    }
}
function showFileOperationsDetails {
    writeText -type "plain" -text "Showing file operations details..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\OperationStatusManager" -Name "EnthusiastMode" -Value 1
    }
}
function hideTaskbarSearchBox {
    writeText -type "plain" -text "Hiding Taskbar Search box / button..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" -Name "SearchboxTaskbarMode" -Value 0
    }
}
function hideTaskView {
    writeText -type "plain" -text "Hiding Task View button..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "ShowTaskViewButton" -Value 0
    }
}
function hideTaskbarPeopleIcon {
    writeText -type "plain" -text "Hiding People icon..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People" -Name "PeopleBand" -Value 0
    }
}
function showTrayIcons {
    writeText -type "plain" -text "Showing all tray icons..."

    # Windows 10 uses EnableAutoTray. Windows 11 ignores it: there every tray icon has its own
    # entry under Control Panel\NotifyIconSettings, and IsPromoted = 1 shows it on the taskbar
    # instead of behind the ^ button.
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer" -Name "EnableAutoTray" -Value 0
        foreach ($icon in (Get-ChildItem -LiteralPath "$root\Control Panel\NotifyIconSettings" -ErrorAction SilentlyContinue)) {
            setRegValue -Path $icon.PSPath -Name "IsPromoted" -Value 1
        }
    }

    # Windows 11 adds an icon's entry (hidden) the first time its app shows it, so most icons only
    # appear after onboarding. This SYSTEM task promotes new ones for everyone signed in, a minute
    # after each sign-in and every 15 minutes. The command lives in the task itself, not in a
    # script file a user could swap out.
    $promote = "Get-ChildItem Registry::HKEY_USERS -ErrorAction SilentlyContinue | Where-Object { `$_.PSChildName -match '^S-1-(5-21|12-1)-[\d-]+$' } | ForEach-Object { Get-ChildItem ('Registry::HKEY_USERS\' + `$_.PSChildName + '\Control Panel\NotifyIconSettings') -ErrorAction SilentlyContinue | ForEach-Object { if ((Get-ItemProperty `$_.PSPath -ErrorAction SilentlyContinue).IsPromoted -ne 1) { Set-ItemProperty `$_.PSPath -Name IsPromoted -Value 1 -Type DWord } } }"
    try {
        $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command `"$promote`""
        $atLogon = New-ScheduledTaskTrigger -AtLogOn
        $atLogon.Delay = 'PT1M'
        $every15Minutes = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 15)
        $principal = New-ScheduledTaskPrincipal -UserId "S-1-5-18" -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
        Register-ScheduledTask -TaskName "Show all tray icons" -TaskPath "\Nuvia\" -Action $action -Trigger $atLogon, $every15Minutes `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
    } catch {
        writeText -type "notice" -text "Could not create the task that shows new tray icons: $($_.Exception.Message)"
    }
}
function showThisPCOnDesktop {
    writeText -type "plain" -text "Showing This PC shortcut on desktop..."
    invokeForEachUserHive {
        param($root, $user)
        $clsid = "{20D04FE0-3AEA-1069-A2D8-08002B30309D}"
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu" -Name $clsid -Value 0
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel" -Name $clsid -Value 0
    }
}
function showDesktopInThisPC {
    writeText -type "plain" -text "Showing Desktop icon in This PC..."
    $p = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}"
    if (!(Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
}
function showDesktopInExplorer {
    writeText -type "plain" -text "Showing Desktop icon in Explorer namespace..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
    setRegValue -Path "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
}
function showDocumentsInThisPC {
    writeText -type "plain" -text "Showing Documents icon in This PC..."
    foreach ($guid in @("{d3162b92-9365-467a-956b-92703aca08af}", "{A8CDFF1C-4878-43be-B5FD-F8091C1C60D0}")) {
        $p = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\$guid"
        if (!(Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    }
}
function showDocumentsInExplorer {
    writeText -type "plain" -text "Showing Documents icon in Explorer namespace..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
    setRegValue -Path "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{f42ee2d3-909f-4907-8871-4c22fc0bf756}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
}
function showDownloadsInThisPC {
    writeText -type "plain" -text "Showing Downloads icon in This PC..."
    foreach ($guid in @("{088e3905-0323-4b02-9826-5d99428e115f}", "{374DE290-123F-4565-9164-39C4925E467B}")) {
        $p = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\$guid"
        if (!(Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    }
}
function showDownloadsInExplorer {
    writeText -type "plain" -text "Showing Downloads icon in Explorer namespace..."
    setRegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
    setRegValue -Path "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{7d83ee9b-2244-4e70-b1f5-5393042af1e4}\PropertyBag" -Name "ThisPCPolicy" -Value "Show" -Type String
}
function disableXboxFeatures {
    writeText -type "plain" -text "Disabling Xbox features..."
    invokeForEachUserHive {
        param($root, $user)
        setRegValue -Path "$root\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 0
    }
    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" -Name "AllowGameDVR" -Value 0
}
function disableGameModeAndGameBar {
    writeText -type "plain" -text "Disabling Game Mode and Game Bar..."

    invokeForEachUserHive {
        param($root, $user)

        # Game Mode
        $gameBar = "$root\SOFTWARE\Microsoft\GameBar"
        setRegValue -Path $gameBar -Name "AllowAutoGameMode"        -Value 0
        setRegValue -Path $gameBar -Name "AutoGameModeEnabled"      -Value 0
        setRegValue -Path $gameBar -Name "UseNexusForGameBarEnabled" -Value 0
        setRegValue -Path $gameBar -Name "ShowStartupPanel"         -Value 0
        setRegValue -Path $gameBar -Name "GamePanelStartupTipIndex" -Value 3

        # Game Bar hotkeys and the "open Game Bar?" prompt
        $gcs = "$root\System\GameConfigStore"
        setRegValue -Path $gcs -Name "GameDVR_Enabled"                       -Value 0
        setRegValue -Path $gcs -Name "GameDVR_FSEBehaviorMode"               -Value 2
        setRegValue -Path $gcs -Name "GameDVR_HonorUserFSEBehaviorMode"      -Value 1
        setRegValue -Path $gcs -Name "GameDVR_DXGIHonorFSEWindowsCompatible" -Value 1
        setRegValue -Path $gcs -Name "GameDVR_EFSEFeatureFlags"              -Value 0

        # Background recording
        setRegValue -Path "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR" `
            -Name "AppCaptureEnabled" -Value 0
    }

    # Machine-wide policy - blocks Game DVR regardless of per-user settings
    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" `
        -Name "AllowGameDVR" -Value 0
}
function setVisualEffects {
    # Performance Options > Visual Effects, set to "Custom" with the boxes below.
    # These are per-user settings, so every profile is written (and Default, so
    # new users get them). They take effect the next time the user signs in.
    writeText -type "plain" -text "Setting visual effects..."

    invokeForEachUserHive {
        param($root, $user)

        # 3 = Custom. With 0 (Let Windows choose) Windows may replace the values below.
        setRegValue -Path "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 3

        $desktop = "$root\Control Panel\Desktop"

        # Most checkboxes are single bits in UserPreferencesMask. Only these bits
        # are changed; the rest of the profile's mask is kept. The Windows 10/11
        # default mask is the starting point for a profile that has none yet.
        $mask = [byte[]](0x9E, 0x1E, 0x07, 0x80, 0x12, 0x00, 0x00, 0x00)
        $current = (Get-ItemProperty -LiteralPath $desktop -Name "UserPreferencesMask" -ErrorAction SilentlyContinue).UserPreferencesMask
        if ($current -and $current.Length -ge $mask.Length) {
            $mask = [byte[]]$current.Clone()
        } elseif ($current) {
            [Array]::Copy($current, $mask, $current.Length)
        }

        $bits = @(
            @{ Byte = 0; Bit = 0x02; On = $false }, # Fade or slide menus into view
            @{ Byte = 0; Bit = 0x04; On = $false }, # Slide open combo boxes
            @{ Byte = 0; Bit = 0x08; On = $false }, # Smooth-scroll list boxes
            @{ Byte = 1; Bit = 0x04; On = $false }, # Fade out menu items after clicking
            @{ Byte = 1; Bit = 0x08; On = $false }, # Fade or slide ToolTips into view
            @{ Byte = 1; Bit = 0x20; On = $true },  # Show shadows under mouse pointer
            @{ Byte = 2; Bit = 0x04; On = $true },  # Show shadows under windows
            @{ Byte = 3; Bit = 0x80; On = $true },  # UI effects master switch; the shadows need it on
            @{ Byte = 4; Bit = 0x02; On = $false }  # Animate controls and elements inside windows
        )
        foreach ($b in $bits) {
            if ($b.On) {
                $mask[$b.Byte] = $mask[$b.Byte] -bor $b.Bit
            } else {
                $mask[$b.Byte] = $mask[$b.Byte] -band (-bnot $b.Bit)
            }
        }
        setRegValue -Path $desktop -Name "UserPreferencesMask" -Value $mask -Type Binary

        setRegValue -Path "$desktop\WindowMetrics" -Name "MinAnimate" -Value "0" -Type String # Animate windows when minimizing and maximizing
        setRegValue -Path $desktop -Name "DragFullWindows" -Value "1" -Type String           # Show window contents while dragging
        setRegValue -Path $desktop -Name "FontSmoothing" -Value "2" -Type String             # Smooth edges of screen fonts

        $advanced = "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
        setRegValue -Path $advanced -Name "TaskbarAnimations" -Value 0   # Animations in the taskbar
        setRegValue -Path $advanced -Name "IconsOnly" -Value 0           # Show thumbnails instead of icons (0 = thumbnails)
        setRegValue -Path $advanced -Name "ListviewAlphaSelect" -Value 0 # Show translucent selection rectangle
        setRegValue -Path $advanced -Name "ListviewShadow" -Value 1      # Use drop shadows for icon labels on the desktop

        $dwm = "$root\Software\Microsoft\Windows\DWM"
        setRegValue -Path $dwm -Name "EnableAeroPeek" -Value 0            # Enable Peek
        setRegValue -Path $dwm -Name "AlwaysHibernateThumbnails" -Value 0 # Save taskbar thumbnail previews
    }
}
function setFolderOptions {
    # File Explorer > Folder Options > General. These are per-user settings, so
    # every profile is written (and Default, so new users get them). Explorer is
    # restarted at the end of onboarding, which applies them for the signed-in user.
    writeText -type "plain" -text "Setting File Explorer folder options..."

    invokeForEachUserHive {
        param($root, $user)

        $explorer = "$root\Software\Microsoft\Windows\CurrentVersion\Explorer"

        # Open File Explorer to: Home (1 = This PC, 2 = Home)
        setRegValue -Path "$explorer\Advanced" -Name "LaunchTo" -Value 2

        # Privacy
        setRegValue -Path $explorer -Name "ShowRecent" -Value 1                  # Show recently used files
        setRegValue -Path $explorer -Name "ShowFrequent" -Value 0                # Show frequently used folders
        setRegValue -Path $explorer -Name "ShowRecommendations" -Value 0         # Show recommended section
        setRegValue -Path $explorer -Name "ShowCloudFilesInQuickAccess" -Value 0 # Include account-based insights, recent, favorite, and recommended files

        # "Open each folder in the same window" and "Double-click to open an item"
        # are single bits in two binary values. Both are the Windows defaults, so
        # the values are only edited when a profile already has them.
        $cabinetState = (Get-ItemProperty -LiteralPath "$explorer\CabinetState" -Name "Settings" -ErrorAction SilentlyContinue).Settings
        if ($cabinetState -and $cabinetState.Length -ge 5) {
            $cabinetState = [byte[]]$cabinetState.Clone()
            $cabinetState[4] = $cabinetState[4] -band (-bnot 0x20) # own-window flag off
            setRegValue -Path "$explorer\CabinetState" -Name "Settings" -Value $cabinetState -Type Binary
        }

        $shellState = (Get-ItemProperty -LiteralPath $explorer -Name "ShellState" -ErrorAction SilentlyContinue).ShellState
        if ($shellState -and $shellState.Length -ge 5) {
            $shellState = [byte[]]$shellState.Clone()
            $shellState[4] = $shellState[4] -bor 0x20 # double-click flag on
            setRegValue -Path $explorer -Name "ShellState" -Value $shellState -Type Binary
        }
    }
}
function disableSearchAppInStore {
    writeText -type "plain" -text "Disabling search for app in store for unknown extensions..."
    setRegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" -Name "NoUseStoreOpenWith" -Value 1
}
function pinAppsToTaskbar {
    try {
        $chromeExe = "C:\Program Files\Google\Chrome\Application\chrome.exe"
        if (-not (Test-Path $chromeExe)) {
            writeText -type "notice" -text "Chrome not found at expected path - pin may not work"
        }

        $layoutXml = @"
<?xml version="1.0" encoding="utf-8"?>
<LayoutModificationTemplate
    xmlns="http://schemas.microsoft.com/Start/2014/LayoutModification"
    xmlns:defaultlayout="http://schemas.microsoft.com/Start/2014/FullDefaultLayout"
    xmlns:start="http://schemas.microsoft.com/Start/2014/StartLayout"
    xmlns:taskbar="http://schemas.microsoft.com/Start/2014/TaskbarLayout"
    Version="1">
  <CustomTaskbarLayoutCollection PinListPlacement="Replace">
    <defaultlayout:TaskbarLayout>
      <taskbar:TaskbarPinList>
        <taskbar:DesktopApp DesktopApplicationID="Microsoft.Windows.Explorer"/>
        <taskbar:DesktopApp DesktopApplicationLinkPath="%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Google Chrome.lnk"/>
      </taskbar:TaskbarPinList>
    </defaultlayout:TaskbarLayout>
  </CustomTaskbarLayoutCollection>
</LayoutModificationTemplate>
"@

        # Windows applies LayoutModification.xml only when a profile is first
        # created, from the Default profile. Writing it into existing profiles
        # has no effect, so only Default is written (not $env:LOCALAPPDATA,
        # which is systemprofile under SYSTEM).
        $shellDir = Join-Path $env:SystemDrive 'Users\Default\AppData\Local\Microsoft\Windows\Shell'
        if (-not (Test-Path $shellDir)) {
            New-Item -Path $shellDir -ItemType Directory -Force | Out-Null
        }
        $layoutXml | Out-File -FilePath (Join-Path $shellDir 'LayoutModification.xml') -Encoding UTF8 -Force

        writeText -type "success" -text "Taskbar layout written to the Default profile (applies to users who sign in for the first time)."
    } catch {
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function editHostname {
    param (
        [Parameter(Mandatory = $true)][string]$location,
        [Parameter(Mandatory = $true)][string]$locationType,
        [Parameter(Mandatory = $true)][string]$computerType
    )

    try {
        writeText -type "header" -text "Editing Hostname" -lineBefore

        $currentHostname = $env:COMPUTERNAME
        writeText -type "plain" -text "Current Hostname: $currentHostname"

        $hostname = "$($location)-$($locationType)-$($computerType)"
        writeText -type "plain" -text "New Hostname:     $hostname"

        if ($location -notmatch '^[A-Za-z0-9]+$') {
            throw "Invalid location '$location'. Hostname not changed."
        }
        if ($hostname.Length -gt 15) {
            throw "Hostname '$hostname' is longer than the 15 character NetBIOS limit. Hostname not changed."
        }

        if ($hostname -ieq $currentHostname) {
            writeText -type "success" -text "Hostname unchanged."
        } else {
            Rename-Computer -NewName $hostname -Force -ErrorAction Stop
            Remove-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters" -name "Hostname" 
            Remove-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters" -name "NV Hostname" 
            Set-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Control\Computername\Computername" -name "Computername" -value $hostname
            Set-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Control\Computername\ActiveComputername" -name "Computername" -value $hostname
            Set-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters" -name "Hostname" -value $hostname
            Set-ItemProperty -path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters" -name "NV Hostname" -value  $hostname
            Set-ItemProperty -path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" -name "AltDefaultDomainName" -value $hostname
            Set-ItemProperty -path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" -name "DefaultDomainName" -value $hostname
            $env:COMPUTERNAME = $hostname
            writeText -type "success" -text "Hostname changed. It takes effect after a restart."
        }
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function getBGInfo {
    try {
        writeText -type "header" -text "Adding Nuvia Background" -lineBefore

        $url = "https://drive.google.com/uc?export=download&id=1XAP5hAgu3k9067NvoZb2YU6TiPr9I68H"

        # Set the wallpaper properties for every user (HKCU is systemprofile under SYSTEM)
        invokeForEachUserHive {
            param($root, $user)
            setRegValue -Path "$root\Control Panel\Desktop" -Name "WallPaper" -Value "" -Type String
            setRegValue -Path "$root\Control Panel\Colors" -Name "Background" -Value "0 0 0" -Type String
        }

        $download = getDownload -url $url -target "$env:SystemDrive\Nuvia\temp\BGInfo.zip"

        if ($download -ne $true) {
            addError -source "getBGInfo" -message "BGInfo download failed"
            writeText -type "error" -text "BGInfo download failed. Skipping background."
        } else {
            Expand-Archive -LiteralPath "$env:SystemDrive\Nuvia\temp\BGInfo.zip" -DestinationPath "$env:SystemDrive\Nuvia\temp\" -Force

            # Test if the extracted folder exists
            if (Test-Path "$env:SystemDrive\Nuvia\temp\BGInfo") {
                writeText -type "plain" -text "BGInfo unpacked."
            } else {
                writeText -type "error" -text "Failed to unpack BGInfo."
            }

            ROBOCOPY "$env:SystemDrive\Nuvia\temp\BGInfo" "$env:SystemDrive\Nuvia\tools\BGInfo" /E /NFL /NDL /NJH /NJS /nc /ns | Out-Null
            ROBOCOPY "$env:SystemDrive\Nuvia\temp\BGInfo" "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup" "Start BGInfo.bat" /NFL /NDL /NJH /NJS /nc /ns | Out-Null

            if (Test-Path "$env:SystemDrive\Nuvia\tools\BGInfo") {
                writeText -type "plain" -text "BGInfo installed."
            } else {
                writeText -type "error" -text "Failed to install BGInfo."
            }

            Remove-Item -Path "$env:SystemDrive\Nuvia\temp\BGInfo.zip" -Recurse
            Remove-Item -Path "$env:SystemDrive\Nuvia\temp\BGInfo" -Recurse 

            $filesDeleted = $true
            if (Test-Path "$env:SystemDrive\Nuvia\temp\BGInfo.zip") { 
                $filesDeleted = $false 
            }
            if (Test-Path "$env:SystemDrive\Nuvia\temp\BGInfo") { 
                $filesDeleted = $false 
            } 
            if (!$filesDeleted) {
                writeText -type "error" -text "Some temp files were not deleted. This is harmless."
            }

            Start-Process -FilePath "cmd.exe" `
                -ArgumentList '/c ""C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup\Start BGInfo.bat""' `
                -WorkingDirectory "$env:SystemDrive\Nuvia\tools\BGInfo" `
                -WindowStyle Hidden

            writeText -type "success" -text "BGInfo installed and should be applied."
        }
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($_.Exception.Message) ($($MyInvocation.MyCommand.Name)-$($_.InvocationInfo.ScriptLineNumber))"
    }
}
function installNinja {
    $ninjaLink = "https://us2.ninjarmm.com/agent/installer/ee23c1bd-75fe-4401-80d0-7ae96808dc93/15.0.9384/NinjaOne-Agent-Nuvia-SiteLaunch-Auto-x86-64.msi"
    $serviceName = "NinjaRMMAgent"

    try {
        $null = writeText -type "plain" -text "Installing NinjaOne Agent" -lineBefore
        $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($null -ne $service -and $service.Status -eq "Running") {
            $null = writeText -type "success" -text "$serviceName is already installed and running."
            return $true
        }

        # installApp skips the download if the agent is already registered,
        # so a stopped-but-installed agent falls straight through to the service loop
        $installed = installApp -url $ninjaLink -appName "NinjaRMMAgent" `
            -fileName "NinjaOne-Agent-Nuvia-Inventory-WINDOWSDESKTOP-x86-64.msi" `
            -params "/qn /norestart /l*v `"$env:SystemRoot\Temp\NinjaOne-Install.log`"" |
        Select-Object -Last 1

        # installApp already printed the reason
        if ($installed -ne $true) { return $false }

        $maxAttempts = 10
        $waitSeconds = 5
        $null = writeText -type "notice" -text "Waiting for $serviceName service to start..."

        for ($i = 1; $i -le $maxAttempts; $i++) {
            $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue

            if ($null -eq $service) {
                $null = writeText -type "notice" -text "Service not found yet. Attempt $i of $maxAttempts."
            } else {
                if ($service.Status -ne "Running") {
                    $null = writeText -type "notice" -text "Attempt $i of $maxAttempts`: Service found but not running. Starting service..."
                    Start-Service -Name $serviceName -ErrorAction SilentlyContinue
                    $service.Refresh()
                }
                if ($service.Status -eq "Running") {
                    $null = writeText -type "success" -text "NinjaOne is installed and the service is running." -lineAfter
                    return $true
                }
            }

            if ($i -lt $maxAttempts) { Start-Sleep -Seconds $waitSeconds }
        }

        throw "NinjaOne installed but the service failed to start after $($maxAttempts * $waitSeconds) seconds."
    } catch {
        $null = writeText -type "error" -text "$($MyInvocation.MyCommand.Name): $($_.InvocationInfo.ScriptLineNumber)-$($_.Exception.Message)"
        return $false
    }
}
function chromeMemorySaver {
    param(
        [switch]$Remove
    )

    try {
        writeText -type "plain" -text "Configuring Chrome Memory Saver Mode"

        $ErrorActionPreference = 'Stop'

        $keyPath = 'HKLM:\SOFTWARE\Policies\Google\Chrome'

        $policies = [ordered]@{
            'HighEfficiencyModeEnabled' = 1
            'MemorySaverModeSavings'    = 2
        }

        $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $isAdmin) {
            throw 'This script must run elevated (Run as Administrator) or as SYSTEM.'
        }

        if ($Remove) {
            foreach ($name in $policies.Keys) {
                if (Get-ItemProperty -Path $keyPath -Name $name -ErrorAction SilentlyContinue) {
                    Remove-ItemProperty -Path $keyPath -Name $name
                    writeText -type "plain" -text "Removed $name from $keyPath"
                } else {
                    writeText -type "plain" -text "$name is not set in $keyPath; nothing to remove"
                }
            }
        } else {
            # Keep this guard: on the registry provider, New-Item -Force against an existing
            # key deletes and recreates it, which would wipe every other Chrome policy here.
            if (-not (Test-Path -Path $keyPath)) {
                New-Item -Path $keyPath -Force | Out-Null
            }
            foreach ($name in $policies.Keys) {
                New-ItemProperty -Path $keyPath -Name $name -Value $policies[$name] -PropertyType DWord -Force | Out-Null
                writeText -type "plain" -text "Set $name = $($policies[$name]) in $keyPath"
            }
        }

        writeText -type "success" -text "Chrome applies this within 15 minutes without a restart. To apply now: chrome://policy > Reload policies."
    } catch {
        writeText -type "error" -text "$($MyInvocation.MyCommand.Name): $($_.InvocationInfo.ScriptLineNumber)-$($_.Exception.Message)"
    }
}
function setDefaultBrowser {
    # Windows protects each user's existing browser choice with a hash, so it
    # can't be set from a script. What does work is importing a default app
    # associations file: it applies to every profile on its first sign-in
    # (not to users who already picked a browser). The Chrome policy below also
    # makes Chrome offer itself as the default for users who already exist.
    try {
        writeText -type "plain" -text "Setting Google Chrome as the default browser" -lineBefore

        $chromeExe = "C:\Program Files\Google\Chrome\Application\chrome.exe"
        if (-not (Test-Path $chromeExe)) {
            throw "Chrome is not installed at $chromeExe"
        }

        $xmlDir = getConfigPath -name temp
        if (-not (Test-Path $xmlDir)) { New-Item -Path $xmlDir -ItemType Directory -Force | Out-Null }
        $xmlPath = Join-Path $xmlDir "DefaultBrowser.xml"

        @"
<?xml version="1.0" encoding="UTF-8"?>
<DefaultAssociations>
  <Association Identifier="http" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier="https" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier=".htm" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier=".html" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
</DefaultAssociations>
"@ | Out-File -FilePath $xmlPath -Encoding UTF8 -Force

        & dism.exe /Online /Import-DefaultAppAssociations:"$xmlPath" | Out-Null
        $exit = $LASTEXITCODE
        Remove-Item -Path $xmlPath -Force -ErrorAction SilentlyContinue
        if ($exit -ne 0) { throw "dism exited with code $exit" }

        setRegValue -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "DefaultBrowserSettingEnabled" -Value 1

        writeText -type "success" -text "Chrome set as the default browser for new users. Existing users may be prompted by Chrome."
    } catch {
        addError -source "$($MyInvocation.MyCommand.Name)" -message $_.Exception.Message
        writeText -type "error" -text "$($MyInvocation.MyCommand.Name): $($_.InvocationInfo.ScriptLineNumber)-$($_.Exception.Message)"
    }
}
function addError {
    param(
        [Parameter(Mandatory)][string]$source,
        [Parameter(Mandatory)][string]$message
    )
    $key = $source
    $i = 1
    while ($script:errors.Contains($key)) { $i++; $key = "$source ($i)" }
    $script:errors[$key] = $message
}
function getAdobeReaderUrl {
    $fallback = "https://ardownload3.adobe.com/pub/adobe/acrobat/win/AcrobatDC/2600221901/AcroRdrDCx642600221901_MUI.exe"
    try {
        [Net.ServicePointManager]::SecurityProtocol =
        [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

        $api = "https://rdc.adobe.io/reader/products?lang=mui&site=enterprise&os=Windows%2011&api_key=dc-get-adobereader-cdn"
        $v = ((Invoke-RestMethod -Uri $api -TimeoutSec 20 -ErrorAction Stop).products.reader |
            Where-Object { $_.displayName -match "64bit" }).version -replace '\.', ''

        if (-not $v) { return $fallback }
        return "https://ardownload3.adobe.com/pub/adobe/acrobat/win/AcrobatDC/$v/AcroRdrDCx64${v}_MUI.exe"
    } catch {
        writeText -type "notice" -text "Could not resolve current Adobe version, using pinned build."
        return $fallback
    }
}

# --- SYSTEM-context helpers ------------------------------------------------
# The ScheduledTasks cmdlets take the folder and the task name separately; a
# combined "Folder\Task" -TaskName silently matches nothing.
function setTaskEnabled {
    param(
        [Parameter(Mandatory)][string]$Task,
        [Parameter(Mandatory)][bool]$Enabled
    )
    $taskPath = "\" + (Split-Path $Task -Parent).Trim('\') + "\"
    $taskName = Split-Path $Task -Leaf
    try {
        if ($Enabled) {
            Enable-ScheduledTask -TaskPath $taskPath -TaskName $taskName -ErrorAction Stop | Out-Null
        } else {
            Disable-ScheduledTask -TaskPath $taskPath -TaskName $taskName -ErrorAction Stop | Out-Null
        }
    } catch {
        writeText -type "notice" -text "Scheduled task $taskPath$taskName not changed: $($_.Exception.Message)"
    }
}
function isSystemContext {
    return ([Security.Principal.WindowsIdentity]::GetCurrent()).User.Value -eq 'S-1-5-18'
}
# Creates the full key path before writing. New-Item WITHOUT -Force fails when
# the parent key is missing, which is what broke ...\Explorer\Advanced\People.
function setRegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Value,
        [ValidateSet('String', 'ExpandString', 'Binary', 'DWord', 'MultiString', 'QWord')]
        [string]$Type = 'DWord'
    )
    try {
        if (-not (Test-Path -LiteralPath $Path)) {
            New-Item -Path $Path -Force -ErrorAction Stop | Out-Null
        }
        New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value `
            -PropertyType $Type -Force -ErrorAction Stop | Out-Null
    } catch {
        if ($script:errors) { addError -source "setRegValue-$Name" -message "$Path - $($_.Exception.Message)" }
        writeText -type "error" -text "setRegValue failed: $Path\$Name - $($_.Exception.Message)"
    }
}
# Returns every real user profile directory, plus Default so future users
# inherit whatever we do. Use this instead of $env:USERPROFILE / $env:LOCALAPPDATA,
# which point at C:\Windows\system32\config\systemprofile under SYSTEM.
function getUserProfiles {
    $out = @()

    $defaultDir = Join-Path $env:SystemDrive 'Users\Default'
    if (Test-Path $defaultDir) {
        $out += [pscustomobject]@{ Name = 'Default'; Path = $defaultDir; Sid = $null }
    }

    $profileList = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
    Get-ChildItem $profileList -ErrorAction SilentlyContinue |
    Where-Object { $_.PSChildName -match '^S-1-5-21-' } |
    ForEach-Object {
        $img = (Get-ItemProperty $_.PSPath -Name ProfileImagePath -ErrorAction SilentlyContinue).ProfileImagePath
        if ($img -and (Test-Path $img)) {
            $out += [pscustomobject]@{
                Name = (Split-Path $img -Leaf)
                Path = $img
                Sid  = $_.PSChildName
            }
        }
    }

    return $out
}
# Runs a scriptblock once per user hive, handing it that user's registry root
# in place of HKCU:. Logged-on users are edited live via HKEY_USERS\<SID>;
# everyone else has NTUSER.DAT loaded and unloaded around the call.
#
#   invokeForEachUserHive {
#       param($root, $user)
#       setRegValue -Path "$root\SOFTWARE\..." -Name "Foo" -Value 0
#   }
#
# Do NOT reference variables from the calling function inside the scriptblock -
# PowerShell resolves them at the invocation scope, not the definition scope.
# Declare anything you need inside the block.
function invokeForEachUserHive {
    param([Parameter(Mandatory)][scriptblock]$ScriptBlock)

    if (-not (Get-PSDrive -Name HKU -ErrorAction SilentlyContinue)) {
        New-PSDrive -Name HKU -PSProvider Registry -Root HKEY_USERS -Scope Global | Out-Null
    }

    foreach ($p in (getUserProfiles)) {
        $tempKey = $null
        $root = $null

        if ($p.Sid -and (Test-Path "Registry::HKEY_USERS\$($p.Sid)")) {
            $root = "Registry::HKEY_USERS\$($p.Sid)"
        } else {
            $dat = Join-Path $p.Path 'NTUSER.DAT'
            if (-not (Test-Path $dat)) { continue }

            $tempKey = 'NuviaHive_' + ($p.Name -replace '[^A-Za-z0-9]', '_')
            & reg.exe load "HKU\$tempKey" "$dat" 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) {
                writeText -type "notice" -text "Could not load hive for $($p.Name) (in use?). Skipping."
                continue
            }
            $root = "Registry::HKEY_USERS\$tempKey"
        }

        try {
            & $ScriptBlock $root $p.Name
        } catch {
            writeText -type "error" -text "Hive edit failed for $($p.Name): $($_.Exception.Message)"
        } finally {
            if ($tempKey) {
                # These GC calls are required. Without them PowerShell still
                # holds handles and the unload fails with "Access is denied".
                [gc]::Collect()
                [gc]::WaitForPendingFinalizers()
                & reg.exe unload "HKU\$tempKey" 2>&1 | Out-Null
            }
        }
    }
}