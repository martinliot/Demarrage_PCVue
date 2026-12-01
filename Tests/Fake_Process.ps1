# Fake_Process.ps1 - Plays PCVue or the HDS during the tests: opens a small window
# and stays alive. Launched by a test shortcut, with a renamed copy of powershell.exe
# (FakePCVue.exe, FakeHDS.exe) so that the process has its own name.
#   -Title          window title
#   -FreezeAfter_s  if > 0: after this number of seconds, blocks the window (simulates "not responding")
param([string]$Title = 'Fake process', [int]$FreezeAfter_s = 0)

Add-Type -AssemblyName System.Windows.Forms
$window = New-Object System.Windows.Forms.Form
$window.Text = $Title
$window.Size = New-Object System.Drawing.Size(260, 90)
$window.StartPosition = 'Manual'
$window.Location = New-Object System.Drawing.Point(20, 20)

if ($FreezeAfter_s -gt 0) {
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = $FreezeAfter_s * 1000
    $timer.Add_Tick({ $timer.Stop(); [System.Threading.Thread]::Sleep(3600000) })
    $timer.Start()
}
[System.Windows.Forms.Application]::Run($window)
