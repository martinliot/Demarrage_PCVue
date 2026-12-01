@echo off
rem Lance la surveillance PCVue en arriere-plan (icone pres de l'horloge).
rem Premier lancement : copie le modele de reglages en Reglages.psd1 (a completer).
cd /d "%~dp0"
if not exist Reglages.psd1 copy Reglages.exemple.psd1 Reglages.psd1 >nul
start "" powershell -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Surveillance.ps1"
