# Interface.ps1 - Icon near the clock (notification area) and small status window.
# File loaded by Watchdog.ps1 (dot-sourced). It reads the shared state $Script:State and
# sends the user's actions back to Watchdog.ps1 (Stop-Watchdog):
#   icon:   information = all is well, warning = a delay is running, error = restart failed,
#           question mark = monitoring paused, grey disc = PCVue closed on purpose by an operator
#   menu:   Open status, Pause / Resume, Open log, Open settings, Quit
#   window: PCVue and HDS states, countdown, last restart, last 20 log lines, Pause button.
#           Closing the window hides it (monitoring continues).

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

# Adds a text label to the status window.
function New-StatusLabel {
    param([string]$Name, [int]$Y)
    $label = New-Object System.Windows.Forms.Label
    $label.Name = $Name
    $label.Location = New-Object System.Drawing.Point(12, $Y)
    $label.Size = New-Object System.Drawing.Size(480, 20)
    $label.Anchor = 'Top, Left, Right'
    $Script:Window.Controls.Add($label)
    return $label
}

# Creates the status window (hidden at first).
function New-StatusWindow {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'PCVue Watchdog'
    $f.Size = New-Object System.Drawing.Size(520, 460)
    $f.StartPosition = 'CenterScreen'
    $Script:Window = $f

    $Script:PCVueLabel       = New-StatusLabel 'PCVueState' 12
    $Script:HDSLabel         = New-StatusLabel 'HDSState' 36
    $Script:CountdownLabel   = New-StatusLabel 'Countdown' 60
    $Script:LastRestartLabel = New-StatusLabel 'LastRestart' 84

    $Script:LogBox = New-Object System.Windows.Forms.TextBox
    $Script:LogBox.Name = 'LastLines'
    $Script:LogBox.Multiline = $true
    $Script:LogBox.ReadOnly = $true
    $Script:LogBox.ScrollBars = 'Both'
    $Script:LogBox.WordWrap = $false
    $Script:LogBox.Font = New-Object System.Drawing.Font('Consolas', 8)
    $Script:LogBox.Location = New-Object System.Drawing.Point(12, 112)
    $Script:LogBox.Size = New-Object System.Drawing.Size(480, 270)
    $Script:LogBox.Anchor = 'Top, Bottom, Left, Right'
    $f.Controls.Add($Script:LogBox)

    $Script:PauseButton = New-Object System.Windows.Forms.Button
    $Script:PauseButton.Name = 'PauseButton'
    $Script:PauseButton.Size = New-Object System.Drawing.Size(150, 28)
    $Script:PauseButton.Location = New-Object System.Drawing.Point(12, 390)
    $Script:PauseButton.Anchor = 'Bottom, Left'
    $Script:PauseButton.Add_Click({ Switch-Pause })
    $f.Controls.Add($Script:PauseButton)

    # Closing = hiding: monitoring continues in the background.
    $f.Add_FormClosing({
        param($sender, $closingEvent)
        if ($closingEvent.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {
            $closingEvent.Cancel = $true
            $sender.Hide()
        }
    })
}

# Shows the status window in the foreground.
function Show-StatusWindow {
    Update-Interface
    $Script:Window.Show()
    $Script:Window.WindowState = 'Normal'
    $Script:Window.Activate()
}

# Pauses or resumes monitoring. After a PCVue closed by an operator, "Resume" restarts it at once.
function Switch-Pause {
    $s = $Script:State
    if ($s.ClosedByOperator) {
        $s.ClosedByOperator = $false
        $s.PCVueDownSince = (Get-Date).AddSeconds(-$Script:Config.PCVue.StopDelay_s)
        Write-Log 'Resume asked after PCVue was closed by an operator: PCVue is restarted'
        Update-Interface
        return
    }
    $s.Pause = -not $s.Pause
    if ($s.Pause) {
        Write-Log 'Monitoring paused: no restart while the pause lasts' 'WARNING'
    } else {
        # Counters start again from zero: we do not restart on an absence dated from before the pause.
        $s.PCVueDownSince = $null
        $s.HDSDownSince = $null
        Write-Log 'Monitoring resumed'
    }
    Update-Interface
}

# Opens a file in Notepad.
function Open-InNotepad {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$Path`"" }
}

# Grey disc icon (Windows has no grey system icon), drawn once.
function New-GreyIcon {
    if (-not $Script:GreyIcon) {
        $bitmap = New-Object System.Drawing.Bitmap 16, 16
        $g = [System.Drawing.Graphics]::FromImage($bitmap)
        $g.SmoothingMode = 'AntiAlias'
        $g.FillEllipse([System.Drawing.Brushes]::Gray, 1, 1, 14, 14)
        $g.Dispose()
        $Script:GreyIcon = [System.Drawing.Icon]::FromHandle($bitmap.GetHicon())
    }
    return $Script:GreyIcon
}

# Creates the notification icon and its menu, and the status window.
function Initialize-Interface {
    New-StatusWindow
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    [void]$menu.Items.Add('Open status', $null, { Show-StatusWindow })
    $Script:PauseMenuItem = $menu.Items.Add('Pause', $null, { Switch-Pause })
    [void]$menu.Items.Add('Open log', $null, { Open-InNotepad (Get-LogPath) })
    [void]$menu.Items.Add('Open settings', $null, { Open-InNotepad $Script:SettingsPath })
    [void]$menu.Items.Add('-')
    [void]$menu.Items.Add('Quit', $null, { Stop-Watchdog })

    $Script:TrayIcon = New-Object System.Windows.Forms.NotifyIcon
    $Script:TrayIcon.ContextMenuStrip = $menu
    $Script:TrayIcon.Icon = [System.Drawing.SystemIcons]::Information
    $Script:TrayIcon.Text = 'PCVue Watchdog'
    $Script:TrayIcon.Add_DoubleClick({ Show-StatusWindow })
    $Script:TrayIcon.Visible = $true
    $Script:ShownLevel = ''
    Update-Interface
}

# Updates the icon, its text and the status window from $Script:State.
function Update-Interface {
    if (-not $Script:TrayIcon) { return }
    $s = $Script:State
    $level = if ($s.Pause) { 'pause' } else { $s.Level }
    if ($level -ne $Script:ShownLevel) {
        $Script:TrayIcon.Icon = switch ($level) {
            'ok'      { [System.Drawing.SystemIcons]::Information }
            'waiting' { [System.Drawing.SystemIcons]::Warning }
            'error'   { [System.Drawing.SystemIcons]::Error }
            'closed'  { New-GreyIcon }
            default   { [System.Drawing.SystemIcons]::Question }
        }
        $Script:ShownLevel = $level
    }
    # An icon's text is limited to 63 characters.
    $text = 'PCVue: ' + $s.PCVue + ' - ' + $s.Countdown
    $Script:TrayIcon.Text = $text.Substring(0, [Math]::Min(63, $text.Length))
    $resume = $s.Pause -or $s.ClosedByOperator
    $Script:PauseMenuItem.Text = if ($resume) { 'Resume' } else { 'Pause' }

    if (-not $Script:Window.Visible) { return }
    $Script:PCVueLabel.Text       = 'PCVue: ' + $s.PCVue + $(if ($s.Install) { '   (' + $s.Install + ')' })
    $Script:HDSLabel.Text         = 'HDS: ' + $s.HDS
    $Script:CountdownLabel.Text   = 'Countdown: ' + $s.Countdown
    $Script:LastRestartLabel.Text = 'Last restart: ' + $s.LastRestart
    $Script:PauseButton.Text      = if ($resume) { 'Resume' } else { 'Pause monitoring' }
    try {
        $lines = Get-Content -LiteralPath (Get-LogPath) -Tail 20 -Encoding UTF8 -ErrorAction Stop
        $Script:LogBox.Text = ($lines -join "`r`n")
        $Script:LogBox.SelectionStart = $Script:LogBox.TextLength
        $Script:LogBox.ScrollToCaret()
    } catch { }
}

# Removes the icon (otherwise it stays displayed until the mouse hovers over it).
function Close-Interface {
    if (-not $Script:TrayIcon) { return }
    $Script:TrayIcon.Visible = $false
    $Script:TrayIcon.Dispose()
    $Script:Window.Dispose()
    $Script:TrayIcon = $null
}
