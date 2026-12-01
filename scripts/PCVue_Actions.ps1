# PCVue_Actions.ps1 - Everything that touches PCVue and the HDS: test, stop, restart.
# File loaded by Watchdog.ps1 (dot-sourced). It uses:
#   $Script:Config   the settings read from the .psd1 file
#   $Script:State    the shared state (see Watchdog.ps1)
#   Write-Log, Resolve-ProjectPath, Update-Interface   (Log.ps1, Watchdog.ps1, Interface.ps1)

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes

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

# Looks among the open windows for one whose title contains $Title and that holds a button
# named $Button (UI Automation). Returns the button, or $null.
function Find-WindowButton {
    param([string]$Title, [string]$Button)
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $condition = New-Object System.Windows.Automation.AndCondition(
        (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $Button)),
        (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)))
    $windows = $root.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($window in $windows) {
        $name = $window.Current.Name
        if ($name -and $name.IndexOf($Title, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $found = $window.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)
            if ($found) { return $found }
        }
    }
    return $null
}

# After the launch: watches for VersionDialog.MaxWait_s seconds for the "higher / lower version"
# window and clicks its button. While waiting, the interface stays alive (DoEvents).
# Returns $true if the button was clicked.
function Confirm-VersionDialog {
    $vd = $Script:Config.VersionDialog
    Write-Log "Waiting for window '$($vd.Title)' (button '$($vd.Button)') for up to $($vd.MaxWait_s) s"
    $limit = (Get-Date).AddSeconds($vd.MaxWait_s)
    while ((Get-Date) -lt $limit -and -not $Script:StopRequested) {
        $button = Find-WindowButton $vd.Title $vd.Button
        if ($button) {
            try {
                $button.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
                Write-Log "Version window confirmed: button '$($vd.Button)' clicked"
                return $true
            } catch {
                Write-Log "Cannot click '$($vd.Button)': $($_.Exception.Message)" 'ERROR'
            }
        }
        Update-Interface
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 500
    }
    Write-Log 'No version window to confirm (normal if PCVue did not ask the question)'
    return $false
}

# Full restart: stop the processes, launch the shortcut, confirm the version window,
# then grace period.
function Restart-PCVue {
    param([string]$Reason)
    $pc = $Script:Config.PCVue
    $s  = $Script:State
    Write-Log "Restarting PCVue: $Reason" 'WARNING'

    $shortcut = Resolve-ProjectPath $pc.Shortcut
    $s.PCVueDownSince = $null
    $s.HDSDownSince   = $null
    # During the restart the watchdog is suspended (DoEvents lets the timer run).
    $s.GraceUntil = [datetime]::MaxValue
    $s.Countdown = 'Restart in progress'

    try {
        # Without a valid shortcut nothing is stopped: we do not want to kill PCVue without being able to restart it.
        if (-not (Test-Path -LiteralPath $shortcut)) {
            Write-Log "Shortcut not found: $shortcut. Nothing was stopped or restarted." 'ERROR'
            $s.Level = 'error'
            $s.Countdown = 'Restart impossible: shortcut not found'
            return
        }

        Stop-ProcessList $pc.ProcessesToStop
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
