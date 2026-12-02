# Hidden_Scenario.ps1 - Full simulation of the watchdog, started by Run_Hidden_Simulation.ps1 on a
# hidden desktop (never run it directly: its windows would appear on the screen).
# Real scripts\Watchdog.ps1 with Tests\Settings.test.psd1, fake PCVue (with the "Open project"
# window) and fake HDS. Each check writes OK / FAIL in Tests\Logs\Simulation_result.txt.
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$tests = $PSScriptRoot
$answerFile = Join-Path $env:TEMP 'FakeVersion_answer.txt'
$watchdogArgs = '-NoProfile -ExecutionPolicy Bypass -File scripts\Watchdog.ps1 -Settings Tests\Settings.test.psd1'

Remove-Item (Join-Path $tests 'Logs') -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $answerFile -ErrorAction SilentlyContinue
New-Item -ItemType Directory (Join-Path $tests 'Logs') | Out-Null
$out = Join-Path $tests 'Logs\Simulation_result.txt'
function Say($text) { Add-Content -LiteralPath $out -Value ('{0:HH:mm:ss} {1}' -f (Get-Date), $text) -Encoding UTF8 }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tests 'Prepare_Tests.ps1') *> $null

# One second of scenario; restarts the fake HDS when it must stay alive (PCVue starts it for real).
$Script:KeepHDS = $true
function Step {
    if ($Script:KeepHDS -and -not (Get-Process FakeHDS -ErrorAction SilentlyContinue)) {
        Start-Process (Join-Path $tests 'FakeHDS.exe') -ArgumentList '-NoProfile -Command Start-Sleep 900' -WindowStyle Hidden
    }
    Start-Sleep 1
}
# Number of lines of the watchdog log that contain $Text.
function Get-LogCount($Text) {
    $log = Get-ChildItem (Join-Path $tests 'Logs') -Filter *.log -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $log) { return 0 }
    return @(Get-Content -LiteralPath $log.FullName -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_.Contains($Text) }).Count
}
# Waits until $Text is in the log $Count times; writes OK or FAIL.
function Test-Log($Text, $Count, $Timeout_s, $Label) {
    $end = (Get-Date).AddSeconds($Timeout_s)
    while ((Get-Date) -lt $end) { if ((Get-LogCount $Text) -ge $Count) { Say "OK    $Label"; return }; Step }
    Say "FAIL  $Label (expected $Count x '$Text', found $(Get-LogCount $Text))"
}
function Wait-Seconds($n) { for ($i = 0; $i -lt $n; $i++) { Step } }

Step
$watchdog = Start-Process powershell -ArgumentList $watchdogArgs -PassThru

Say '--- 1. PCVue missing at start'
Test-Log 'PCVue found: shortcut' 1 20 'WAGABOX*_test.lnk shortcut found, version window texts read'
Test-Log 'Version window confirmed' 1 60 'PCVue restarted, "Start" clicked in the "Open project" window'
Test-Log 'Grace period of' 1 30 'grace period after the restart'
Wait-Seconds 12

Say '--- 2. PCVue closed'
Get-Process FakePCVue -ErrorAction SilentlyContinue | Stop-Process -Force
Test-Log 'Grace period of' 2 60 'PCVue restarted'
Wait-Seconds 12

Say '--- 3. HDS stopped while PCVue runs'
$Script:KeepHDS = $false
Get-Process FakeHDS -ErrorAction SilentlyContinue | Stop-Process -Force
Test-Log 'HDS missing while PCVue is running' 1 20 'missing HDS detected'
Test-Log 'Restarting PCVue: HDS' 1 40 'PCVue and HDS restarted'
$Script:KeepHDS = $true
Test-Log 'Grace period of' 3 60 'grace period after the restart'
Wait-Seconds 12

Say '--- 4. PCVue frozen ("not responding")'
Get-Process FakePCVue -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Process (Join-Path $tests 'FakePCVue.exe') -ArgumentList ("-NoProfile -ExecutionPolicy Bypass -File `"$tests\Fake_Process.ps1`" -Title `"Fake PCVue`" -FreezeAfter_s 4")
Test-Log 'PCVue: Not responding' 1 40 'frozen PCVue detected'
Test-Log 'Grace period of' 4 60 'frozen PCVue restarted'
Wait-Seconds 12

Say '--- 5. Two WAGABOX shortcuts, then one again'
Copy-Item (Join-Path $tests 'WAGABOX_FakePCVue_test.lnk') (Join-Path $tests 'WAGABOX_Copy_test.lnk')
Test-Log 'Several shortcuts' 1 15 'two shortcuts: error, nothing restarted'
Remove-Item (Join-Path $tests 'WAGABOX_Copy_test.lnk')
Test-Log 'PCVue found: shortcut' 2 15 'one shortcut again: found'
Wait-Seconds 3

Say '--- 5b. PCVue closed on purpose, then started again by hand'
# A normal exit of PCVue writes "Exiting application ..." in its log (here the fake log of the settings).
$before = Get-LogCount 'Restarting PCVue:'
$line = (Get-Date).ToString('yyyy\/MM\/dd,HH:mm:ss.fff', [Globalization.CultureInfo]::InvariantCulture) + ',0,T,,0,,155,SV,Exiting application ...'
Add-Content -LiteralPath (Join-Path $tests 'Logs\FakeTrace.txt') -Value $line
Get-Process FakePCVue -ErrorAction SilentlyContinue | Stop-Process -Force
Test-Log 'PCVue closed by an operator' 1 15 'voluntary close detected (exit message in the PCVue log)'
Wait-Seconds 20
$extra = (Get-LogCount 'Restarting PCVue:') - $before
Say $(if ($extra -eq 0) { 'OK    PCVue closed on purpose is not restarted' } else { "FAIL  $extra restart(s) after a voluntary close" })
Start-Process (Join-Path $tests 'FakePCVue.exe') -ArgumentList ("-NoProfile -ExecutionPolicy Bypass -File `"$tests\Fake_Process.ps1`" -Title `"Fake PCVue`"")
Test-Log 'PCVue started again: monitoring resumed' 1 15 'PCVue started by hand: monitoring resumed'
Wait-Seconds 3

Say '--- 6. Anti-loop safeguard (MaxRestartsPerHour = 6, HDS never comes back)'
$Script:KeepHDS = $false
Get-Process FakeHDS -ErrorAction SilentlyContinue | Stop-Process -Force
Test-Log 'Grace period of' 6 120 'restarts 5 and 6'
Test-Log '6 restarts in the last hour' 1 60 'limit reached: ERROR in the log'
Wait-Seconds 25
$extra = (Get-LogCount 'Restarting PCVue:') - 6
Say $(if ($extra -eq 0) { 'OK    no restart after the limit' } else { "FAIL  $extra restart(s) after the limit" })

Say '--- 7. Single instance'
Start-Process powershell -ArgumentList $watchdogArgs -Wait
Test-Log 'already running' 1 10 'second watchdog refused'

$answers = @(Get-Content -LiteralPath $answerFile -ErrorAction SilentlyContinue)
$okCount = @($answers | Where-Object { $_ -like '* OK' }).Count
Say $(if ($okCount -eq 6 -and $answers.Count -eq 6) { 'OK    6 version windows, 6 answered "Start"' } else { "FAIL  version windows: $($answers.Count), answered Start: $okCount (expected 6)" })

Stop-Process -Id $watchdog.Id -Force -ErrorAction SilentlyContinue
Get-Process FakePCVue, FakeHDS -ErrorAction SilentlyContinue | Stop-Process -Force
Say 'END'
