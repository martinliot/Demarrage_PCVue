# SIMULATION settings (without PCVue): FakePCVue plays PCVue, FakeHDS plays the HDS. Short delays.
# Run: powershell -File scripts\Watchdog.ps1 -Settings Tests\Settings.test.psd1
# Prepare the shortcuts first: powershell -File Tests\Prepare_Tests.ps1
@{
    PCVue = @{
        Shortcut = 'Tests\FakePCVue_test.lnk'
        Process = 'FakePCVue'
        ProcessesToStop = @('FakePCVue')
        StopDelay_s = 8
        WatchNotResponding = $true
        StartupGrace_s = 8
    }
    HDS = @{
        Enabled = $true
        Process = 'FakeHDS'
        StopDelay_s = 8
        PCVueLog = ''
        NoAnswerMessage = 'No answer from HDS process'
        MessageRecent_s = 90
    }
    VersionDialog = @{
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
