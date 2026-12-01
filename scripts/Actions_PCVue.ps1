# Actions_PCVue.ps1 - Tout ce qui touche à PCVue et à l'HDS : tester, arrêter, relancer.
# Fichier chargé par Surveillance.ps1 (point-source). Il utilise :
#   $Script:Config   les réglages lus dans le fichier .psd1
#   $Script:Etat       l'état partagé (voir Surveillance.ps1)
#   Ecrire-Journal, Resoudre-Chemin   (Journal.ps1, Surveillance.ps1)

# Renvoie 'Absent', 'NeRepondPas' ou 'Ok' pour un nom de processus (sans .exe).
function Get-EtatProcessus {
    param([string]$Nom)
    $processus = @(Get-Process -Name $Nom -ErrorAction SilentlyContinue)
    if ($processus.Count -eq 0) { return 'Absent' }
    if ($processus | Where-Object { -not $_.Responding }) { return 'NeRepondPas' }
    return 'Ok'
}

# Arrête de force tous les processus de la liste, puis attend qu'ils aient disparu.
function Stop-Processus {
    param([string[]]$Noms)
    foreach ($nom in $Noms) {
        $cibles = @(Get-Process -Name $nom -ErrorAction SilentlyContinue)
        foreach ($p in $cibles) {
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction Stop
                Ecrire-Journal "Processus arrêté : $nom (PID $($p.Id))"
            } catch {
                Ecrire-Journal "Arrêt impossible de $nom (PID $($p.Id)) : $($_.Exception.Message)" 'ERREUR'
            }
        }
        if ($cibles.Count -gt 0) { $cibles | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue }
    }
}

# Relance complète : arrêt des processus, lancement du raccourci, délai de grâce.
function Relancer-PCVue {
    param([string]$Raison)
    $pc = $Script:Config.PCVue
    $e  = $Script:Etat
    Ecrire-Journal "Relance de PCVue : $Raison" 'ATTENTION'

    $raccourci = Resoudre-Chemin $pc.Raccourci
    $e.PCVueArretDepuis = $null
    $e.HDSArretDepuis   = $null
    $e.GraceJusqua = (Get-Date).AddSeconds($pc.TempoDemarrage_s)

    # Sans raccourci valide on n'arrête rien : on ne veut pas tuer PCVue sans pouvoir le relancer.
    if (-not (Test-Path -LiteralPath $raccourci)) {
        Ecrire-Journal "Raccourci introuvable : $raccourci. Rien n'a été arrêté ni relancé." 'ERREUR'
        $e.Niveau = 'erreur'
        $e.Compte = 'Relance impossible : raccourci introuvable'
        return
    }

    Stop-Processus $pc.ProcessusAArreter
    try {
        Start-Process -FilePath $raccourci -ErrorAction Stop
        Ecrire-Journal "Raccourci lancé : $raccourci"
        $e.DerniereRelance = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' - ' + $Raison
        $e.Niveau = 'attente'
    } catch {
        Ecrire-Journal "Lancement du raccourci impossible : $($_.Exception.Message)" 'ERREUR'
        $e.Niveau = 'erreur'
        return
    }
}
