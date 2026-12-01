@echo off
rem Starts the PCVue watchdog in the background (icon near the clock).
rem First launch: copies the settings template to Settings.psd1 (to be filled in).
cd /d "%~dp0"
if not exist Settings.psd1 copy Settings.example.psd1 Settings.psd1 >nul
start "" powershell -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Watchdog.ps1"
