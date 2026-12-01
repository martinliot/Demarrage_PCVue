@echo off
rem Autostart: creates a shortcut to Start_Watchdog.cmd in the Windows session
rem Startup folder (shell:startup).
rem   Install_Autostart.cmd          -> creates the shortcut
rem   Install_Autostart.cmd remove   -> deletes it
setlocal
cd /d "%~dp0"
set "SHORTCUT=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\PCVue Watchdog.lnk"
set "LAUNCHER=%~dp0Start_Watchdog.cmd"
set "FOLDER=%~dp0"

if /i "%~1"=="remove" (
    if exist "%SHORTCUT%" del "%SHORTCUT%"
    echo Autostart removed.
    goto :end
)

if not exist Settings.psd1 copy Settings.example.psd1 Settings.psd1 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = (New-Object -ComObject WScript.Shell).CreateShortcut($env:SHORTCUT); $s.TargetPath = $env:LAUNCHER; $s.WorkingDirectory = $env:FOLDER; $s.WindowStyle = 7; $s.Save()"
if exist "%SHORTCUT%" echo Autostart installed: %SHORTCUT%
if not exist "%SHORTCUT%" echo FAILED: shortcut not created.

:end
pause
