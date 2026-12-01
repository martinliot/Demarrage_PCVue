# Preparer_Tests.ps1 - Prépare la simulation (sans PCVue) dans le dossier Tests.
# Crée (non versionnés : ils contiennent des chemins du PC) :
#   FauxPCVue.exe, FauxHDS.exe  copies renommées de powershell.exe, pour avoir un nom de processus à eux
#   FauxPCVue_test.lnk          raccourci qui lance le faux PCVue : question de version Oui / Non,
#                               puis une petite fenêtre qui reste en vie (Faux_Version.ps1)
# Pourquoi pas Notepad / Paint : sous Windows 11 ce sont des applications du Store qui rouvrent les
# onglets de l'utilisateur et ne se laissent pas piloter comme un simple processus.

$dossier = $PSScriptRoot
$shell = New-Object -ComObject WScript.Shell
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

foreach ($nom in 'FauxPCVue.exe', 'FauxHDS.exe') {
    Copy-Item -LiteralPath $powershell -Destination (Join-Path $dossier $nom) -Force
    Write-Host "Créé : $nom"
}

function Nouveau-Raccourci {
    param([string]$Nom, [string]$Cible, [string]$Arguments)
    $lnk = $shell.CreateShortcut((Join-Path $dossier $Nom))
    $lnk.TargetPath = $Cible
    $lnk.Arguments = $Arguments
    $lnk.WorkingDirectory = $dossier
    $lnk.Save()
    Write-Host "Créé : $Nom"
}

$faux = Join-Path $dossier 'Faux_Version.ps1'
Nouveau-Raccourci 'FauxPCVue_test.lnk' (Join-Path $dossier 'FauxPCVue.exe') `
    "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$faux`" -Titre `"Faux PCVue`""
