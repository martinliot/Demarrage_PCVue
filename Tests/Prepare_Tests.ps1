# Prepare_Tests.ps1 - Prepares the simulation (without PCVue) in the Tests folder.
# Creates (not tracked: they contain paths of the PC):
#   FakePCVue.exe, FakeHDS.exe  renamed copies of powershell.exe, to get a process name of their own
#   WAGABOX_FakePCVue_test.lnk  shortcut that starts the fake PCVue: "Open project" version window,
#                               then a small window that stays alive (Fake_Version_Dialog.ps1)
# Why not Notepad / Paint: on Windows 11 they are Store applications that reopen the user's
# tabs and cannot be driven like a plain process.

$folder = $PSScriptRoot
$shell = New-Object -ComObject WScript.Shell
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

foreach ($name in 'FakePCVue.exe', 'FakeHDS.exe') {
    Copy-Item -LiteralPath $powershell -Destination (Join-Path $folder $name) -Force
    Write-Host "Created: $name"
}

function New-TestShortcut {
    param([string]$Name, [string]$Target, [string]$Arguments)
    $lnk = $shell.CreateShortcut((Join-Path $folder $Name))
    $lnk.TargetPath = $Target
    $lnk.Arguments = $Arguments
    $lnk.WorkingDirectory = $folder
    $lnk.Save()
    Write-Host "Created: $Name"
}

$fake = Join-Path $folder 'Fake_Version_Dialog.ps1'
# Name starting with WAGABOX, like the real shortcuts (Settings.test.psd1: 'WAGABOX*_test.lnk').
New-TestShortcut 'WAGABOX_FakePCVue_test.lnk' (Join-Path $folder 'FakePCVue.exe') `
    "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$fake`" -Title `"Fake PCVue`""
