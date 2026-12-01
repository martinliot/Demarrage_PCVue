@echo off
rem Demarrage automatique : cree un raccourci vers Lancer_Surveillance.cmd dans le dossier
rem Demarrage de la session Windows (shell:startup).
rem   Installer_Demarrage_Auto.cmd             -> cree le raccourci
rem   Installer_Demarrage_Auto.cmd supprimer   -> le supprime
setlocal
cd /d "%~dp0"
set "RACCOURCI=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Surveillance PCVue.lnk"
set "LANCEUR=%~dp0Lancer_Surveillance.cmd"
set "DOSSIER=%~dp0"

if /i "%~1"=="supprimer" (
    if exist "%RACCOURCI%" del "%RACCOURCI%"
    echo Demarrage automatique supprime.
    goto :fin
)

if not exist Reglages.psd1 copy Reglages.exemple.psd1 Reglages.psd1 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = (New-Object -ComObject WScript.Shell).CreateShortcut($env:RACCOURCI); $s.TargetPath = $env:LANCEUR; $s.WorkingDirectory = $env:DOSSIER; $s.WindowStyle = 7; $s.Save()"
if exist "%RACCOURCI%" echo Demarrage automatique installe : %RACCOURCI%
if not exist "%RACCOURCI%" echo ECHEC : raccourci non cree.

:fin
pause
