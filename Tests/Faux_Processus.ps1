# Faux_Processus.ps1 - Joue PCVue ou l'HDS pendant les tests : ouvre une petite fenêtre
# et reste en vie. Lancé par un raccourci de test, avec une copie renommée de powershell.exe
# (FauxPCVue.exe, FauxHDS.exe) pour que le processus ait son propre nom.
#   -Titre         titre de la fenêtre
#   -FigeApres_s   si > 0 : après ce nombre de secondes, bloque la fenêtre (simule « ne répond pas »)
param([string]$Titre = 'Faux processus', [int]$FigeApres_s = 0)

Add-Type -AssemblyName System.Windows.Forms
$fenetre = New-Object System.Windows.Forms.Form
$fenetre.Text = $Titre
$fenetre.Size = New-Object System.Drawing.Size(260, 90)
$fenetre.StartPosition = 'Manual'
$fenetre.Location = New-Object System.Drawing.Point(20, 20)

if ($FigeApres_s -gt 0) {
    $minuterie = New-Object System.Windows.Forms.Timer
    $minuterie.Interval = $FigeApres_s * 1000
    $minuterie.Add_Tick({ $minuterie.Stop(); [System.Threading.Thread]::Sleep(3600000) })
    $minuterie.Start()
}
[System.Windows.Forms.Application]::Run($fenetre)
