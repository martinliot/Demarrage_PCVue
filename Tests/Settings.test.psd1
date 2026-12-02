# SIMULATION settings (without PCVue): FakePCVue plays PCVue, FakeHDS plays the HDS. Short delays.
# Run: powershell -File scripts\Watchdog.ps1 -Settings Tests\Settings.test.psd1
# Prepare the shortcuts first: powershell -File Tests\Prepare_Tests.ps1
@{
    PCVue = @{
        # The fake shortcut is searched in the Tests folder (its target Tests\FakePCVue.exe gives
        # the process 'FakePCVue'); the fake folder has no PcVue language file.
        ShortcutFolders = @('Tests')
        ShortcutPattern = 'WAGABOX*_test.lnk'
        StopDelay_s = 8
        WatchNotResponding = $true
        StartupGrace_s = 8
        # Hidden-desktop scenario: 4 restarts are tested first, then the limit is reached at 6.
        MaxRestartsPerHour = 6
        ExitMessages = @('Exiting application', "Sortie de l'application")
    }
    HDS = @{
        Enabled = $true
        Process = 'FakeHDS'
        StopDelay_s = 8
        # Fake PCVue log, relative to the Tests folder (folder of FakePCVue.exe); written by the scenario.
        PCVueLog = 'Logs\FakeTrace.txt'
        NoAnswerMessage = 'No answer from HDS process'
        MessageRecent_s = 90
    }
    VersionDialog = @{
        ResourceFile = 'svui.dll'
        TitleKey = 'OpenProjectTitle'
        ButtonKey = 'OpenProjectStartButton'
        Title = @('Open project', 'Ouvrir un projet')
        Button = @('Start', 'Démarrer')
        MaxWait_s = 20
    }
    Watchdog = @{
        Period_s = 2
        LogFolder = 'Tests\Logs'
        LogDaysKept = 30
    }
}
