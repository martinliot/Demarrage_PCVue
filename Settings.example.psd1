# Settings.example.psd1 - Settings template (tracked). The real site values go in
# Settings.psd1 (copy of this file, NOT tracked). Start_Watchdog.cmd makes this copy
# automatically if Settings.psd1 does not exist.
#
# Format: PowerShell data file. Text between apostrophes, numbers without quotes,
# $true / $false for yes / no. A relative path is read from the project folder.
# Standard install: nothing to change, the WAGABOX* shortcut of the desktop is found automatically.
@{
    # --- PCVue --------------------------------------------------------------
    PCVue = @{
        # Where to look for the shortcut that starts PCVue: Windows special folder names
        # ('Desktop' = desktop of the session, even redirected to OneDrive; 'CommonDesktopDirectory'
        # = public desktop) or folder paths. Exactly ONE shortcut must match ShortcutPattern:
        # none or several = error, nothing is restarted.
        ShortcutFolders = @('Desktop', 'CommonDesktopDirectory')
        # Shortcut name (* = any text). The project, the station number... are INSIDE the shortcut;
        # its target (sv32.exe of PcVue 15, 15.2, 16...) gives the PcVue folder, version and process.
        # Before a restart, the process of this target and the HDS process are stopped.
        ShortcutPattern = 'WAGABOX*.lnk'

        # Seconds PCVue must stay stopped before it is restarted.
        StopDelay_s = 60

        # $true: a PCVue that is "not responding" counts as stopped.
        WatchNotResponding = $true

        # Seconds without monitoring after a restart (the time PCVue takes to start).
        StartupGrace_s = 180

        # Anti-loop safeguard: at most this number of restarts in one hour. Beyond it, nothing is
        # restarted (red icon, ERROR in the log) until the oldest of them is one hour old.
        # 0 = no limit.
        MaxRestartsPerHour = 3

        # PCVue closed on purpose by an operator (menu, window close): just before it stops, PCVue
        # writes one of these messages in its log (HDS.PCVueLog). It is then NOT restarted: grey
        # icon, until PCVue runs again or icon > Resume (which restarts it). A crash or a kill
        # writes nothing: PCVue is restarted. Texts of PcVue 15.2 (msglib.resources), add your
        # language if needed. Empty list = PCVue is always restarted.
        ExitMessages = @('Exiting application', "Sortie de l'application")
    }

    # --- HDS (monitored only when PCVue is running) -------------------------
    HDS = @{
        Enabled = $true
        # HDS process name, without .exe (PcVue 15: HDS.exe in ...\PcVue 15\Bin).
        # 'TO_FILL_IN': the HDS is not monitored (a line in the log says so).
        Process = 'HDS'
        # Seconds the HDS must stay stopped (while PCVue is running) before PCVue is restarted.
        StopDelay_s = 120

        # The HDS also counts as stopped when PCVue writes this message in its log (HDS present
        # but no longer linked to PCVue). PCVueLog is relative to the folder of the PCVue executable
        # (its Bin folder, whatever the version). Empty PCVueLog = check disabled.
        PCVueLog = 'Log Files\Trace.log'
        NoAnswerMessage = 'No answer from HDS process'
        # The message counts if it is less than X s old (PCVue repeats it every minute).
        MessageRecent_s = 90
    }

    # --- "Higher / lower version" window when PCVue starts ------------------
    VersionDialog = @{
        # The title and the button are read in the language files of the installed PcVue (all
        # languages): ResourceFile in its Bin folder and <language>\svui.resources.dll, keys TitleKey
        # and ButtonKey (PcVue 15.2: "Open project" / "Ouvrir un projet", "&Start" / "&Démarrer").
        # Empty ResourceFile = only the Title / Button lists below are used.
        ResourceFile = 'svui.dll'
        TitleKey = 'OpenProjectTitle'
        ButtonKey = 'OpenProjectStartButton'
        # Texts added to those read in PcVue (in case a version stores them elsewhere).
        # A window matches if its title contains one of the Title texts.
        Title = @('Open project', 'Ouvrir un projet')
        # Button to click to start the project (the '&' is ignored). The other button,
        # "Exit = 89", counts down and closes PCVue if nobody clicks.
        Button = @('Start', 'Démarrer')
        # Seconds during which this window is watched for after the launch.
        MaxWait_s = 120
    }

    # --- Watchdog -----------------------------------------------------------
    Watchdog = @{
        # Seconds between two checks.
        Period_s = 5
        # Log folder (one YYYY-MM-DD.log file per day).
        LogFolder = 'Logs'
        # Number of days of logs kept.
        LogDaysKept = 30
    }
}
