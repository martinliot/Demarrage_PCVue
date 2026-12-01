# Fake_Version_Dialog.ps1 - Plays the start of PCVue with its "higher / lower version" question.
# Launched by WAGABOX_FakePCVue_test.lnk (with FakePCVue.exe, a renamed copy of powershell.exe):
#   1. shows a copy of the real window (title "Open project", buttons "&Start" / "E&xit") and
#      waits for a click;
#   2. writes the answer in %TEMP%\FakeVersion_answer.txt (the proof that the button was clicked);
#   3. becomes the fake PCVue (small window that stays alive, see Fake_Process.ps1).
# Texts copied from PcVue 15.2 (svui.dll resources), English version of PCVue.
param([string]$Title = 'Fake PCVue')

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$dialog = New-Object System.Windows.Forms.Form
$dialog.Text = 'Open project'
$dialog.Size = New-Object System.Drawing.Size(560, 150)
$dialog.StartPosition = 'CenterScreen'
$dialog.FormBorderStyle = 'FixedDialog'
$dialog.MaximizeBox = $false
$dialog.MinimizeBox = $false

$question = New-Object System.Windows.Forms.Label
$question.Text = 'You are starting a project created with a more recent version'
$question.Location = New-Object System.Drawing.Point(12, 15)
$question.Size = New-Object System.Drawing.Size(520, 20)
$dialog.Controls.Add($question)

$yes = New-Object System.Windows.Forms.Button
$yes.Text = '&Start'
$yes.DialogResult = [System.Windows.Forms.DialogResult]::OK
$yes.Location = New-Object System.Drawing.Point(360, 60)
$dialog.Controls.Add($yes)

$no = New-Object System.Windows.Forms.Button
$no.Text = 'E&xit'
$no.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$no.Location = New-Object System.Drawing.Point(450, 60)
$dialog.Controls.Add($no)

$dialog.AcceptButton = $yes
$answer = $dialog.ShowDialog()
Add-Content -LiteralPath (Join-Path $env:TEMP 'FakeVersion_answer.txt') -Value ('{0} {1}' -f (Get-Date -Format 's'), $answer)

& (Join-Path $PSScriptRoot 'Fake_Process.ps1') -Title $Title
