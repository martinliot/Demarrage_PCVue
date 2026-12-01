# Fake_Version_Dialog.ps1 - Plays the start of PCVue with its "higher / lower version" question.
# Launched by FakePCVue_test.lnk (with FakePCVue.exe, a renamed copy of powershell.exe):
#   1. shows a Yes / No window titled "PcVue - version choice" and waits for a click;
#   2. writes the answer in %TEMP%\FakeVersion_answer.txt (the proof that the button was clicked);
#   3. becomes the fake PCVue (small window that stays alive, see Fake_Process.ps1).
# The window is a form with buttons literally named Yes / No (a standard MessageBox would show
# the buttons in the language of Windows, e.g. Oui / Non on a French PC).
param([string]$Title = 'Fake PCVue')

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$dialog = New-Object System.Windows.Forms.Form
$dialog.Text = 'PcVue - version choice'
$dialog.Size = New-Object System.Drawing.Size(380, 150)
$dialog.StartPosition = 'CenterScreen'
$dialog.FormBorderStyle = 'FixedDialog'
$dialog.MaximizeBox = $false
$dialog.MinimizeBox = $false

$question = New-Object System.Windows.Forms.Label
$question.Text = 'Start PCVue in the higher version (V15.2)?'
$question.Location = New-Object System.Drawing.Point(12, 15)
$question.Size = New-Object System.Drawing.Size(340, 20)
$dialog.Controls.Add($question)

$yes = New-Object System.Windows.Forms.Button
$yes.Text = 'Yes'
$yes.DialogResult = [System.Windows.Forms.DialogResult]::Yes
$yes.Location = New-Object System.Drawing.Point(100, 60)
$dialog.Controls.Add($yes)

$no = New-Object System.Windows.Forms.Button
$no.Text = 'No'
$no.DialogResult = [System.Windows.Forms.DialogResult]::No
$no.Location = New-Object System.Drawing.Point(190, 60)
$dialog.Controls.Add($no)

$dialog.AcceptButton = $yes
$answer = $dialog.ShowDialog()
Add-Content -LiteralPath (Join-Path $env:TEMP 'FakeVersion_answer.txt') -Value ('{0} {1}' -f (Get-Date -Format 's'), $answer)

& (Join-Path $PSScriptRoot 'Fake_Process.ps1') -Title $Title
