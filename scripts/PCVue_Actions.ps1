# PCVue_Actions.ps1 - Everything that touches PCVue and the HDS: test, stop, restart.
# File loaded by Watchdog.ps1 (dot-sourced). It uses:
#   $Script:Config   the settings read from the .psd1 file
#   $Script:Install  the PCVue installation found from the desktop shortcut (PCVue_Install.ps1)
#   $Script:State    the shared state (see Watchdog.ps1)
#   Write-Log, Resolve-ProjectPath, Update-Interface   (Log.ps1, Watchdog.ps1, Interface.ps1)

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
# Windows message sent to a button that UI Automation cannot click (see Invoke-Button).
Add-Type -Namespace Watchdog -Name Native -MemberDefinition '[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, int message, IntPtr w, IntPtr l);'

# Times of the restarts of the last hour (anti-loop safeguard, see Test-RestartAllowed).
$Script:RestartTimes = New-Object System.Collections.ArrayList
$Script:LimitReported = $false

# Returns 'Missing', 'NotResponding' or 'Ok' for a process name (without .exe).
function Get-ProcessState {
    param([string]$Name)
    $processes = @(Get-Process -Name $Name -ErrorAction SilentlyContinue)
    if ($processes.Count -eq 0) { return 'Missing' }
    if ($processes | Where-Object { -not $_.Responding }) { return 'NotResponding' }
    return 'Ok'
}

# Returns $true if PCVue wrote $Message in its log $LogPath less than $Recent_s seconds ago,
# and after $After (PCVue start time: an old message from before the restart does not count).
# PCVue lines look like: "2026/12/01,12:02:31.560,8,F,,8000,,155,No answer from HDS process".
function Test-RecentLogMessage {
    param([string]$LogPath, [string]$Message, [int]$Recent_s, [datetime]$After)
    if (-not $LogPath -or -not (Test-Path -LiteralPath $LogPath)) { return $false }
    $line = Get-Content -LiteralPath $LogPath -Tail 300 -ErrorAction SilentlyContinue |
        Where-Object { $_.Contains($Message) } | Select-Object -Last 1
    if (-not $line) { return $false }
    $when = [datetime]::MinValue
    $dateText = ($line -split ',')[0..1] -join ' '
    if (-not [datetime]::TryParseExact($dateText, 'yyyy/MM/dd HH:mm:ss.fff', $null, 'None', [ref]$when)) { return $false }
    return ($when -gt $After) -and (((Get-Date) - $when).TotalSeconds -le $Recent_s)
}

# Remembers the start time of the running PCVue (oldest process), to date its log messages.
function Update-PCVueStart {
    if (-not $Script:Install -or -not $Script:Install.Process) { return }
    $first = Get-Process -Name $Script:Install.Process -ErrorAction SilentlyContinue | Sort-Object StartTime | Select-Object -First 1
    if ($first) { $Script:State.PCVueStart = $first.StartTime }
}

# $true if the PCVue that just disappeared was closed on purpose: on a normal exit (menu, window
# close) PCVue writes one of PCVue.ExitMessages in its log ("Exiting application ..."); a crash or
# a kill writes nothing. Only a message written after the start of the PCVue seen running by this
# watchdog counts: the exit of a previous session never blocks the start of PCVue at logon.
function Test-ClosedByOperator {
    $start = $Script:State.PCVueStart
    if (-not $start -or -not $Script:Install.PCVueLog) { return $false }
    foreach ($message in @($Script:Config.PCVue.ExitMessages)) {
        if ($message -and (Test-RecentLogMessage $Script:Install.PCVueLog $message ([int]::MaxValue) $start)) { return $true }
    }
    return $false
}

# Force-stops every process in the list, then waits for them to disappear.
function Stop-ProcessList {
    param([string[]]$Names)
    foreach ($name in $Names) {
        $targets = @(Get-Process -Name $name -ErrorAction SilentlyContinue)
        foreach ($p in $targets) {
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction Stop
                Write-Log "Process stopped: $name (PID $($p.Id))"
            } catch {
                Write-Log "Cannot stop $name (PID $($p.Id)): $($_.Exception.Message)" 'ERROR'
            }
        }
        if ($targets.Count -gt 0) { $targets | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue }
    }
}

# $true if $Name contains one of the $Texts (case ignored).
function Test-NameContains {
    param([string]$Name, [string[]]$Texts)
    if (-not $Name) { return $false }
    foreach ($t in $Texts) { if ($Name.IndexOf($t, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true } }
    return $false
}

# Looks for a window whose title contains one of $Titles and that holds a button named one of
# $Buttons (UI Automation). Button names are compared without '&' (keyboard shortcut mark) and
# from their start, so "Start" also matches "&Start". The window is searched among the desktop
# windows and, for the windows of the $ProcessName process, among their child windows (a dialog
# owned by PCVue may sit under its main window). Returns the button, or $null.
# A Win32 button may be seen by UI Automation as a plain "pane" (seen on a second desktop,
# 2026-12-02): its window class (...BUTTON...) is then used to recognise it.
function Find-WindowButton {
    param([string[]]$Titles, [string[]]$Buttons, [string]$ProcessName)
    $ae = [System.Windows.Automation.AutomationElement]
    $isWindow = New-Object System.Windows.Automation.PropertyCondition($ae::ControlTypeProperty, [System.Windows.Automation.ControlType]::Window)
    $pids = @(Get-Process -Name $ProcessName -ErrorAction SilentlyContinue | ForEach-Object Id)

    $candidates = New-Object System.Collections.ArrayList
    foreach ($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)) {
        [void]$candidates.Add($w)
        if ($pids -contains $w.Current.ProcessId) {
            foreach ($c in $w.FindAll([System.Windows.Automation.TreeScope]::Children, $isWindow)) { [void]$candidates.Add($c) }
        }
    }
    foreach ($window in $candidates) {
        if (-not (Test-NameContains $window.Current.Name $Titles)) { continue }
        foreach ($b in $window.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)) {
            $isButton = $b.Current.ControlType -eq [System.Windows.Automation.ControlType]::Button -or $b.Current.ClassName -match 'button'
            if ($isButton -and (Test-ButtonName $b.Current.Name $Buttons)) { return $b }
        }
    }
    return $null
}

# $true if the button name, without '&', starts with one of the $Buttons texts (case ignored).
function Test-ButtonName {
    param([string]$Name, [string[]]$Buttons)
    $clean = ([string]$Name).Replace('&', '').Trim()
    if (-not $clean) { return $false }
    foreach ($text in $Buttons) {
        if ($clean.StartsWith($text.Replace('&', ''), [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

# Clicks a button without mouse or keyboard: UI Automation "Invoke", or else the Windows
# message BM_CLICK posted to the button (when UI Automation offers no Invoke for it).
function Invoke-Button {
    param($Button)
    $pattern = $null
    if ($Button.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$pattern)) { $pattern.Invoke(); return }
    $handle = $Button.Current.NativeWindowHandle
    if (-not $handle) { throw 'the button can be neither invoked nor reached by its window' }
    if (-not [Watchdog.Native]::PostMessage([IntPtr]$handle, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)) { throw 'BM_CLICK not sent' }
}

# After the launch: watches for VersionDialog.MaxWait_s seconds for the "higher / lower version"
# window and clicks its button. While waiting, the interface stays alive (DoEvents).
# Returns $true if the button was clicked.
function Confirm-VersionDialog {
    $vd = $Script:Config.VersionDialog
    # Texts of the installed PcVue version + those of the settings (see PCVue_Install.ps1).
    $titles = @($Script:Install.Titles); $buttons = @($Script:Install.Buttons)
    Write-Log "Waiting for the 'Open project' version window for up to $($vd.MaxWait_s) s"
    $limit = (Get-Date).AddSeconds($vd.MaxWait_s)
    while ((Get-Date) -lt $limit -and -not $Script:StopRequested) {
        $button = Find-WindowButton $titles $buttons $Script:Install.Process
        if ($button) {
            $name = $button.Current.Name
            try {
                Invoke-Button $button
                Write-Log "Version window confirmed: button '$name' clicked"
                return $true
            } catch {
                Write-Log "Cannot click '$name': $($_.Exception.Message)" 'ERROR'
            }
        }
        Update-Interface
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 500
    }
    Write-Log 'No version window to confirm (normal if PCVue did not ask the question)'
    return $false
}

# $true if a restart is allowed now. After PCVue.MaxRestartsPerHour restarts in the last hour
# (0 or missing = no limit), nothing is restarted until the oldest of them is one hour old:
# a PCVue that crashes at each start is not restarted in a loop. Red icon while it lasts.
function Test-RestartAllowed {
    $max = [int]$Script:Config.PCVue.MaxRestartsPerHour
    $hourAgo = (Get-Date).AddHours(-1)
    while ($Script:RestartTimes.Count -gt 0 -and $Script:RestartTimes[0] -lt $hourAgo) { $Script:RestartTimes.RemoveAt(0) }
    if ($max -le 0 -or $Script:RestartTimes.Count -lt $max) { $Script:LimitReported = $false; return $true }
    $next = ([datetime]$Script:RestartTimes[0]).AddHours(1)
    $Script:State.Level = 'error'
    $Script:State.Countdown = "Restart limit reached ($max per hour): next attempt at $($next.ToString('HH:mm'))"
    if (-not $Script:LimitReported) {
        Write-Log "$max restarts in the last hour: no restart before $($next.ToString('HH:mm:ss')). Check PCVue." 'ERROR'
        $Script:LimitReported = $true
    }
    return $false
}

# Full restart: stop the processes, launch the shortcut, confirm the version window,
# then grace period.
function Restart-PCVue {
    param([string]$Reason)
    $pc = $Script:Config.PCVue
    $s  = $Script:State
    if (-not (Test-RestartAllowed)) { return }
    Write-Log "Restarting PCVue: $Reason" 'WARNING'

    # Shortcut and process found on the desktop (PCVue_Install.ps1); the HDS is stopped too
    # because an HDS left alone does not reconnect to the new PCVue.
    $shortcut = $Script:Install.Shortcut
    $toStop = @($Script:Install.Process)
    if ($Script:Config.HDS.Process -and $Script:Config.HDS.Process -ne 'TO_FILL_IN') { $toStop += $Script:Config.HDS.Process }
    $s.PCVueDownSince = $null
    $s.HDSDownSince   = $null
    $s.PCVueStart     = $null   # the new PCVue's start time is read during the grace period
    # During the restart the watchdog is suspended (DoEvents lets the timer run).
    $s.GraceUntil = [datetime]::MaxValue
    $s.Countdown = 'Restart in progress'

    try {
        # Without a valid shortcut nothing is stopped: we do not want to kill PCVue without being able to restart it.
        if (-not $shortcut -or -not (Test-Path -LiteralPath $shortcut)) {
            Write-Log "Shortcut not found: $shortcut. Nothing was stopped or restarted." 'ERROR'
            $s.Level = 'error'
            $s.Countdown = 'Restart impossible: shortcut not found'
            return
        }

        [void]$Script:RestartTimes.Add((Get-Date))
        Stop-ProcessList $toStop
        try {
            Start-Process -FilePath $shortcut -ErrorAction Stop
        } catch {
            Write-Log "Cannot launch the shortcut: $($_.Exception.Message)" 'ERROR'
            $s.Level = 'error'
            return
        }
        Write-Log "Shortcut launched: $shortcut"
        $s.LastRestart = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' - ' + $Reason
        $s.Level = 'waiting'

        Confirm-VersionDialog | Out-Null
    }
    finally {
        $s.GraceUntil = (Get-Date).AddSeconds($pc.StartupGrace_s)
        Write-Log "Grace period of $($pc.StartupGrace_s) s before monitoring resumes"
    }
}
