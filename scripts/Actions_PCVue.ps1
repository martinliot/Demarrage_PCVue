# Actions_PCVue.ps1 - Tout ce qui touche à PCVue et à l'HDS : tester, arrêter, relancer.
# Fichier chargé par Surveillance.ps1 (point-source). Il utilise :
#   $Script:Config   les réglages lus dans le fichier .psd1
#   $Script:Etat       l'état partagé (voir Surveillance.ps1)
#   Ecrire-Journal, Resoudre-Chemin   (Journal.ps1, Surveillance.ps1)

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes

# Renvoie 'Absent', 'NeRepondPas' ou 'Ok' pour un nom de processus (sans .exe).
function Get-EtatProcessus {
    param([string]$Nom)
    $processus = @(Get-Process -Name $Nom -ErrorAction SilentlyContinue)
    if ($processus.Count -eq 0) { return 'Absent' }
    if ($processus | Where-Object { -not $_.Responding }) { return 'NeRepondPas' }
    return 'Ok'
}

# Renvoie $true si PCVue a écrit $Message dans son journal $Journal depuis moins de $Recent_s
# secondes, et après $Apres (démarrage de PCVue : un vieux message d'avant la relance ne compte pas).
# Lignes de PCVue : « 2026/12/01,12:02:31.560,8,F,,8000,,155,No answer from HDS process ».
function Test-MessageRecent {
    param([string]$Journal, [string]$Message, [int]$Recent_s, [datetime]$Apres)
    if (-not $Journal -or -not (Test-Path -LiteralPath $Journal)) { return $false }
    $ligne = Get-Content -LiteralPath $Journal -Tail 300 -ErrorAction SilentlyContinue |
        Where-Object { $_.Contains($Message) } | Select-Object -Last 1
    if (-not $ligne) { return $false }
    $quand = [datetime]::MinValue
    $texteDate = ($ligne -split ',')[0..1] -join ' '
    if (-not [datetime]::TryParseExact($texteDate, 'yyyy/MM/dd HH:mm:ss.fff', $null, 'None', [ref]$quand)) { return $false }
    return ($quand -gt $Apres) -and (((Get-Date) - $quand).TotalSeconds -le $Recent_s)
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

# Cherche, parmi les fenêtres ouvertes, une fenêtre dont le titre contient $Titre et qui porte
# un bouton nommé $Bouton (UI Automation). Renvoie le bouton, ou $null.
function Find-BoutonFenetre {
    param([string]$Titre, [string]$Bouton)
    $racine = [System.Windows.Automation.AutomationElement]::RootElement
    $condition = New-Object System.Windows.Automation.AndCondition(
        (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $Bouton)),
        (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)))
    $fenetres = $racine.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($fenetre in $fenetres) {
        $nom = $fenetre.Current.Name
        if ($nom -and $nom.IndexOf($Titre, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $trouve = $fenetre.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)
            if ($trouve) { return $trouve }
        }
    }
    return $null
}

# Après le lancement : guette pendant FenetreVersion.AttenteMax_s la fenêtre « version supérieure /
# antérieure » et clique son bouton. Pendant l'attente l'interface reste vivante (DoEvents).
# Renvoie $true si le bouton a été cliqué.
function Valider-FenetreVersion {
    $fv = $Script:Config.FenetreVersion
    Ecrire-Journal "Attente de la fenêtre '$($fv.Titre)' (bouton '$($fv.Bouton)') pendant $($fv.AttenteMax_s) s au plus"
    $limite = (Get-Date).AddSeconds($fv.AttenteMax_s)
    while ((Get-Date) -lt $limite -and -not $Script:ArretDemande) {
        $bouton = Find-BoutonFenetre $fv.Titre $fv.Bouton
        if ($bouton) {
            try {
                $bouton.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
                Ecrire-Journal "Fenêtre de version validée : bouton '$($fv.Bouton)' cliqué"
                return $true
            } catch {
                Ecrire-Journal "Clic impossible sur '$($fv.Bouton)' : $($_.Exception.Message)" 'ERREUR'
            }
        }
        Actualiser-Interface
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 500
    }
    Ecrire-Journal "Aucune fenêtre de version à valider (normal si PCVue n'a pas posé la question)"
    return $false
}

# Relance complète : arrêt des processus, lancement du raccourci, validation de la fenêtre de
# version, puis délai de grâce.
function Relancer-PCVue {
    param([string]$Raison)
    $pc = $Script:Config.PCVue
    $e  = $Script:Etat
    Ecrire-Journal "Relance de PCVue : $Raison" 'ATTENTION'

    $raccourci = Resoudre-Chemin $pc.Raccourci
    $e.PCVueArretDepuis = $null
    $e.HDSArretDepuis   = $null
    # Pendant la relance la surveillance est suspendue (DoEvents laisse tourner la minuterie).
    $e.GraceJusqua = [datetime]::MaxValue
    $e.Compte = 'Relance en cours'

    try {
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
        } catch {
            Ecrire-Journal "Lancement du raccourci impossible : $($_.Exception.Message)" 'ERREUR'
            $e.Niveau = 'erreur'
            return
        }
        Ecrire-Journal "Raccourci lancé : $raccourci"
        $e.DerniereRelance = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' - ' + $Raison
        $e.Niveau = 'attente'

        Valider-FenetreVersion | Out-Null
    }
    finally {
        $e.GraceJusqua = (Get-Date).AddSeconds($pc.TempoDemarrage_s)
        Ecrire-Journal "Délai de grâce de $($pc.TempoDemarrage_s) s avant de reprendre la surveillance"
    }
}