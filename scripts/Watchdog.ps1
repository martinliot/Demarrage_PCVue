# Watchdog.ps1 - PCVue watchdog: main loop and decisions.
#
# Every Period_s seconds:
#   1. PCVue missing (or frozen) for StopDelay_s      -> restart
#   2. PCVue present but HDS missing (or "No answer from HDS process" in the PCVue log)
#      for StopDelay_s -> stop PCVue (and the HDS), then restart
#   PCVue closed on purpose by an operator (PCVue.ExitMessages in its log): no restart until
#   PCVue runs again or icon > Resume.
# PCVue (shortcut, process, version, log, window texts) is found from the WAGABOX* shortcut on
# the desktop by PCVue_Install.ps1: zero or several shortcuts = error, nothing is restarted.
# The actions (test, stop, restart) are in PCVue_Actions.ps1, the log in Log.ps1.
# All parameters come from the settings file (.psd1); nothing is hard-coded here.
#
# Usage: Start_Watchdog.cmd (double-click), or
#   powershell -File scripts\Watchdog.ps1 [-Settings path\to\other_settings.psd1]

param([string]$Settings)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$Script:Root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Log.ps1')
. (Join-Path $PSScriptRoot 'PCVue_Install.ps1')
. (Join-Path $PSScriptRoot 'PCVue_Actions.ps1')
. (Join-Path $PSScriptRoot 'Interface.ps1')

# A relative path in the settings is read from the project folder.
function Resolve-ProjectPath {
    param([string]$Path)
    if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
    return Join-Path $Script:Root $Path
}

# Reads the settings file and checks that the 4 sections are present.
function Read-Settings {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { throw "Settings file not found: $Path" }
    $read = Import-PowerShellDataFile -LiteralPath $Path
    foreach ($section in 'PCVue', 'HDS', 'VersionDialog', 'Watchdog') {
        if (-not $read.ContainsKey($section)) { throw "Section '$section' missing from $Path" }
    }
    # Settings written for v006 or before (fixed shortcut path): ask for the new format.
    if (-not $read.PCVue.ContainsKey('ShortcutPattern') -or -not $read.VersionDialog.ContainsKey('TitleKey')) {
        throw "Settings in an old format (before v007): copy Settings.example.psd1 to $Path again and adapt it"
    }
    return $read
}

# Stops the watchdog cleanly (called by "Quit").
function Stop-Watchdog {
    $Script:StopRequested = $true
    $Script:Timer.Stop()
    Close-Interface
    [System.Windows.Forms.Application]::Exit()
}

# Shared state: read by the interface, modified by the decisions and the actions.
#   Level: 'ok' (all is well), 'waiting' (a delay is running), 'error' (restart failed),
#          'closed' (PCVue closed on purpose by an operator)
#   PCVueStart: start time of the PCVue seen running (to date its messages in its log)
$Script:State = @{
    Pause = $false; Level = 'ok'; ClosedByOperator = $false; PCVueStart = $null
    PCVue = 'Unknown'; HDS = 'Unknown'; Countdown = ''; LastRestart = 'None'; Install = ''
    GraceUntil = [datetime]::MinValue
    PCVueDownSince = $null; HDSDownSince = $null
    HDSNotConfiguredReported = $false
    PurgeDay = [datetime]::MinValue
}

# HDS monitoring (only if PCVue is running). Returns $true if a restart is needed.
function Test-HDS {
    $hds = $Script:Config.HDS
    $s = $Script:State
    if (-not $hds.Enabled) { $s.HDS = 'Not monitored (disabled)'; return $false }
    if ($hds.Process -eq 'TO_FILL_IN') {
        $s.HDS = 'HDS not configured'
        if (-not $s.HDSNotConfiguredReported) {
            Write-Log 'HDS not configured: fill in HDS.Process in the settings. The HDS is not monitored.' 'WARNING'
            $s.HDSNotConfiguredReported = $true
        }
        return $false
    }
    # HDS stopped = process missing, OR present but PCVue writes that it no longer answers
    # (an HDS restarted on its own runs without PCVue reconnecting to it: test of 2026-12-01).
    $present = (Get-ProcessState $hds.Process) -ne 'Missing'
    $noAnswer = $false
    if ($present -and $Script:Install.PCVueLog -and $s.PCVueStart) {
        $noAnswer = Test-RecentLogMessage $Script:Install.PCVueLog $hds.NoAnswerMessage $hds.MessageRecent_s $s.PCVueStart
    }
    if ($present -and -not $noAnswer) {
        if ($s.HDSDownSince) { Write-Log 'HDS back in service' }
        $s.HDSDownSince = $null
        $s.HDS = 'Running'
        return $false
    }
    $s.HDS = if ($noAnswer) { 'Not answering PCVue' } else { 'Missing' }
    if (-not $s.HDSDownSince) {
        $s.HDSDownSince = Get-Date
        Write-Log "HDS $([char]::ToLower($s.HDS[0]) + $s.HDS.Substring(1)) while PCVue is running: restarting PCVue in $($hds.StopDelay_s) s if it does not come back" 'WARNING'
    }
    $since = [int]((Get-Date) - $s.HDSDownSince).TotalSeconds
    if ($since -ge $hds.StopDelay_s) { return $true }
    $s.Countdown = "HDS $([char]::ToLower($s.HDS[0]) + $s.HDS.Substring(1)) for $since s (restart at $($hds.StopDelay_s) s)"
    $s.Level = 'waiting'
    return $false
}

# One monitoring pass (called by the timer).
function Invoke-WatchdogPass {
    $pc = $Script:Config.PCVue
    $s  = $Script:State
    $now = Get-Date

    # Purge old logs once a day (the watchdog may run for weeks).
    if ($s.PurgeDay -ne $now.Date) { $s.PurgeDay = $now.Date; Remove-OldLog }

    if ($s.Pause) { $s.Countdown = 'Monitoring paused'; $s.Level = 'waiting'; return }
    if ($now -lt $s.GraceUntil) {
        if ($s.GraceUntil -eq [datetime]::MaxValue) { return }   # restart in progress
        Update-PCVueStart
        $remaining = [int]($s.GraceUntil - $now).TotalSeconds
        $s.Countdown = "Grace period after restart: $remaining s left"
        return
    }

    # No usable shortcut (none, several, broken target): nothing is monitored or restarted.
    Update-PCVueInstall
    if ($Script:Install.Error) {
        $s.PCVue = 'Unknown'; $s.HDS = 'Not checked'
        $s.PCVueDownSince = $null; $s.HDSDownSince = $null
        $s.Countdown = $Script:Install.Error
        $s.Level = 'error'
        return
    }

    $pcvueState = Get-ProcessState $Script:Install.Process
    $s.PCVue = switch ($pcvueState) { 'Missing' { 'Stopped' } 'NotResponding' { 'Not responding' } default { 'Running' } }
    $stopped = ($pcvueState -eq 'Missing') -or ($pcvueState -eq 'NotResponding' -and $pc.WatchNotResponding)

    # PCVue closed on purpose: nothing is restarted until it runs again (or icon > Resume).
    if ($s.ClosedByOperator) {
        if ($pcvueState -eq 'Missing') {
            $s.PCVue = 'Closed by an operator'; $s.HDS = 'Not checked (PCVue stopped)'
            $s.Countdown = 'Not restarted (icon > Resume to restart it)'; $s.Level = 'closed'
            return
        }
        $s.ClosedByOperator = $false
        Write-Log 'PCVue started again: monitoring resumed'
    }

    if ($stopped) {
        $s.HDSDownSince = $null
        $s.HDS = 'Not checked (PCVue stopped)'
        if (-not $s.PCVueDownSince -and $pcvueState -eq 'Missing' -and (Test-ClosedByOperator)) {
            $s.ClosedByOperator = $true; $s.PCVueStart = $null
            Write-Log 'PCVue closed by an operator (exit message in its log): it is not restarted. Monitoring resumes when PCVue runs again, or with icon > Resume.' 'WARNING'
            return
        }
        if (-not $s.PCVueDownSince) {
            $s.PCVueDownSince = $now
            Write-Log "PCVue: $($s.PCVue). Restarting in $($pc.StopDelay_s) s if it does not come back." 'WARNING'
        }
        $since = [int]($now - $s.PCVueDownSince).TotalSeconds
        if ($since -ge $pc.StopDelay_s) { Restart-PCVue "PCVue '$($s.PCVue)' for $since s"; return }
        $s.Countdown = "PCVue: $($s.PCVue) for $since s (restart at $($pc.StopDelay_s) s)"
        $s.Level = 'waiting'
        return
    }

    if ($s.PCVueDownSince) { Write-Log 'PCVue active again' }
    $s.PCVueDownSince = $null
    Update-PCVueStart

    if (Test-HDS) { Restart-PCVue "HDS $([char]::ToLower($s.HDS[0]) + $s.HDS.Substring(1)) for $($Script:Config.HDS.StopDelay_s) s while PCVue is running"; return }
    if (-not $s.HDSDownSince) { $s.Countdown = 'All is well'; $s.Level = 'ok' }
}

# ----------------------------------------------------------------------------
# Startup
# ----------------------------------------------------------------------------
$Script:LogFolder = Join-Path $Script:Root 'Logs'   # replaced after the settings are read
$Script:DaysKept = 30

# Only one watchdog at a time on this PC (checked after reading the settings, so that the
# message goes to the log folder of the settings). The mutex name is kept in French so that
# old and new versions never run together.
$Script:Lock = New-Object System.Threading.Mutex($false, 'Local\Demarrage_PCVue_Surveillance')
$Script:LockOwned = $false

try {
    if (-not $Settings) { $Settings = Join-Path $Script:Root 'Settings.psd1' }
    $Script:SettingsPath = Resolve-ProjectPath $Settings
    $Script:Config = Read-Settings $Script:SettingsPath
    $Script:LogFolder = Resolve-ProjectPath $Script:Config.Watchdog.LogFolder
    $Script:DaysKept = $Script:Config.Watchdog.LogDaysKept
    if (-not $Script:Lock.WaitOne(0)) {
        Write-Log 'A watchdog is already running: this second instance exits.' 'WARNING'
        exit 1
    }
    $Script:LockOwned = $true
    Write-Log "Watchdog started (settings: $Settings)"
    if (-not $Script:Config.PCVue.ContainsKey('MaxRestartsPerHour')) {
        Write-Log 'PCVue.MaxRestartsPerHour missing from the settings: no restart limit (see Settings.example.psd1)' 'WARNING'
    }
    if (-not $Script:Config.PCVue.ContainsKey('ExitMessages')) {
        Write-Log 'PCVue.ExitMessages missing from the settings: a PCVue closed on purpose is restarted too (see Settings.example.psd1)' 'WARNING'
    }

    $Script:Timer = New-Object System.Windows.Forms.Timer
    $Script:Timer.Interval = [int]($Script:Config.Watchdog.Period_s * 1000)
    $Script:Timer.Add_Tick({
        try { Invoke-WatchdogPass; Update-Interface }
        catch { Write-Log "Error during monitoring: $($_.Exception.Message)" 'ERROR' }
    })
    Initialize-Interface
    $Script:Timer.Start()
    Invoke-WatchdogPass
    Update-Interface
    [System.Windows.Forms.Application]::Run()
}
catch {
    Write-Log "Stopped on error: $($_.Exception.Message)" 'ERROR'
    exit 2
}
finally {
    if ($Script:LockOwned) {
        Close-Interface
        Write-Log 'Watchdog stopped'
        $Script:Lock.ReleaseMutex()
    }
}
