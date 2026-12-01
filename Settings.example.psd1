# Settings.example.psd1 - Settings template (tracked). The real site values go in
# Settings.psd1 (copy of this file, NOT tracked). Start_Watchdog.cmd makes this copy
# automatically if Settings.psd1 does not exist.
#
# Format: PowerShell data file. Text between apostrophes, numbers without quotes,
# $true / $false for yes / no. Values 'TO_FILL_IN' must be completed on the supervision PC.
# A relative path is read from the project folder.
@{
    # --- PCVue --------------------------------------------------------------
    PCVue = @{
        # Shortcut that starts PCVue (the project name, the station number... are INSIDE this shortcut).
        Shortcut = 'C:\TO_FILL_IN\PCVue.lnk'

        # PCVue process name, without .exe (PcVue 15: sv32.exe in ...\PcVue 15\Bin).
        Process = 'sv32'

        # Processes killed before restarting: PCVue and its HDS (an HDS left alone does not reconnect).
        ProcessesToStop = @('sv32', 'HDS')

        # Seconds PCVue must stay stopped before it is restarted.
        StopDelay_s = 60

        # $true: a PCVue that is "not responding" counts as stopped.
        WatchNotResponding = $true

        # Seconds without monitoring after a restart (the time PCVue takes to start).
        StartupGrace_s = 180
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
        # but no longer linked to PCVue). Empty PCVueLog = check disabled.
        PCVueLog = 'C:\ARC Informatique\PcVue 15\Bin\Log Files\Trace.log'
        NoAnswerMessage = 'No answer from HDS process'
        # The message counts if it is less than X s old (PCVue repeats it every minute).
        MessageRecent_s = 90
    }

    # --- "Higher / lower version" window when PCVue starts ------------------
    VersionDialog = @{
        # Part of the window title (to be confirmed with a screenshot on the supervision PC).
        Title = 'PcVue'
        # Exact text of the button to click to confirm the start. It depends on PCVue's language
        # (French PCVue: 'Oui'): confirm it with a screenshot on the supervision PC.
        Button = 'Yes'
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
