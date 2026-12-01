# Faux_Version.ps1 - Joue le démarrage de PCVue avec sa question « version supérieure / antérieure ».
# Lancé par FauxPCVue_test.lnk (avec FauxPCVue.exe, copie renommée de powershell.exe) :
#   1. affiche une fenêtre Oui / Non titrée « PcVue - choix de version » et attend un clic ;
#   2. note la réponse dans %TEMP%\FauxVersion_reponse.txt (la preuve que le bouton a été cliqué) ;
#   3. devient le faux PCVue (petite fenêtre qui reste en vie, voir Faux_Processus.ps1).
param([string]$Titre = 'Faux PCVue')

Add-Type -AssemblyName System.Windows.Forms
$reponse = [System.Windows.Forms.MessageBox]::Show(
    'Démarrer PCVue dans la version supérieure (V15.2) ?', 'PcVue - choix de version', 'YesNo', 'Question')
Add-Content -LiteralPath (Join-Path $env:TEMP 'FauxVersion_reponse.txt') -Value ('{0} {1}' -f (Get-Date -Format 's'), $reponse)

& (Join-Path $PSScriptRoot 'Faux_Processus.ps1') -Titre $Titre
