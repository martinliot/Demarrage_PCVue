# Surveillance.ps1 - Chien de garde PCVue : boucle principale et décisions.
#
# Toutes les Periode_s secondes :
#   1. PCVue absent (ou figé) depuis TempoArret_s      -> relance
#   2. PCVue présent mais HDS absent (ou « No answer from HDS process » dans le journal de PCVue)
#      depuis TempoArret_s -> arrêt de PCVue (et de l'HDS) puis relance
# Les actions (tester, arrêter, relancer) sont dans Actions_PCVue.ps1, le journal dans Journal.ps1.
# Tous les paramètres viennent du fichier de réglages (.psd1), rien n'est écrit en dur ici.
#
# Utilisation : Lancer_Surveillance.cmd (double-clic), ou
#   powershell -File scripts\Surveillance.ps1 [-Reglages chemin\vers\autres_reglages.psd1]

param([string]$Reglages)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$Script:Racine = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Journal.ps1')
. (Join-Path $PSScriptRoot 'Actions_PCVue.ps1')
. (Join-Path $PSScriptRoot 'Interface.ps1')

# Un chemin relatif dans les réglages est lu à partir du dossier du projet.
function Resoudre-Chemin {
    param([string]$Chemin)
    if ([System.IO.Path]::IsPathRooted($Chemin)) { return $Chemin }
    return Join-Path $Script:Racine $Chemin
}

# Lit le fichier de réglages et vérifie que les 4 sections sont présentes.
function Lire-Reglages {
    param([string]$Chemin)
    if (-not (Test-Path -LiteralPath $Chemin)) { throw "Fichier de réglages introuvable : $Chemin" }
    $lus = Import-PowerShellDataFile -LiteralPath $Chemin
    foreach ($section in 'PCVue', 'HDS', 'FenetreVersion', 'Surveillance') {
        if (-not $lus.ContainsKey($section)) { throw "Section '$section' absente de $Chemin" }
    }
    return $lus
}

# Arrête proprement la surveillance (appelé par « Quitter »).
function Arreter-Surveillance {
    $Script:ArretDemande = $true
    $Script:Timer.Stop()
    Fermer-Interface
    [System.Windows.Forms.Application]::Exit()
}

# État partagé : lu par l'interface, modifié par les décisions et les actions.
#   Niveau : 'ok' (tout va bien), 'attente' (une tempo court), 'erreur' (échec de relance)
$Script:Etat = @{
    Pause = $false; Niveau = 'ok'
    PCVue = 'Inconnu'; HDS = 'Inconnu'; Compte = ''; DerniereRelance = 'Aucune'
    GraceJusqua = [datetime]::MinValue
    PCVueArretDepuis = $null; HDSArretDepuis = $null
    HDSNonConfigureDit = $false
    JourPurge = [datetime]::MinValue
}

# Surveillance du HDS (seulement si PCVue tourne). Renvoie $true s'il faut relancer.
function Verifier-HDS {
    $hds = $Script:Config.HDS
    $e = $Script:Etat
    if (-not $hds.Surveiller) { $e.HDS = 'Non surveillé (désactivé)'; return $false }
    if ($hds.Processus -eq 'A_RENSEIGNER') {
        $e.HDS = 'HDS non configuré'
        if (-not $e.HDSNonConfigureDit) {
            Ecrire-Journal "HDS non configuré : renseigner HDS.Processus dans les réglages. L'HDS n'est pas surveillé." 'ATTENTION'
            $e.HDSNonConfigureDit = $true
        }
        return $false
    }
    # HDS arrêté = processus absent, OU présent mais PCVue écrit qu'il ne lui répond plus
    # (un HDS relancé à part tourne sans que PCVue s'y reconnecte : essai du 2026-12-01).
    $present = (Get-EtatProcessus $hds.Processus) -ne 'Absent'
    $sansReponse = $false
    if ($present -and $hds.JournalPCVue) {
        $debutPCVue = (Get-Process -Name $Script:Config.PCVue.Processus -ErrorAction SilentlyContinue |
            Sort-Object StartTime | Select-Object -First 1).StartTime
        if ($debutPCVue) {
            $sansReponse = Test-MessageRecent (Resoudre-Chemin $hds.JournalPCVue) $hds.MessageSansReponse $hds.MessageRecent_s $debutPCVue
        }
    }
    if ($present -and -not $sansReponse) {
        if ($e.HDSArretDepuis) { Ecrire-Journal 'HDS de nouveau en service' }
        $e.HDSArretDepuis = $null
        $e.HDS = 'En marche'
        return $false
    }
    $e.HDS = if ($sansReponse) { 'Ne répond pas à PCVue' } else { 'Absent' }
    if (-not $e.HDSArretDepuis) {
        $e.HDSArretDepuis = Get-Date
        Ecrire-Journal "HDS $($e.HDS.ToLower()) alors que PCVue tourne : relance de PCVue dans $($hds.TempoArret_s) s s'il ne revient pas" 'ATTENTION'
    }
    $depuis = [int]((Get-Date) - $e.HDSArretDepuis).TotalSeconds
    if ($depuis -ge $hds.TempoArret_s) { return $true }
    $e.Compte = "HDS $($e.HDS.ToLower()) depuis $depuis s (relance à $($hds.TempoArret_s) s)"
    $e.Niveau = 'attente'
    return $false
}

# Une passe de surveillance (appelée par la minuterie).
function Surveiller-Une-Fois {
    $pc = $Script:Config.PCVue
    $e  = $Script:Etat
    $maintenant = Get-Date

    # Purge des vieux journaux une fois par jour (la surveillance peut tourner des semaines).
    if ($e.JourPurge -ne $maintenant.Date) { $e.JourPurge = $maintenant.Date; Purger-Journal }

    if ($e.Pause) { $e.Compte = 'Surveillance en pause'; $e.Niveau = 'attente'; return }
    if ($maintenant -lt $e.GraceJusqua) {
        if ($e.GraceJusqua -eq [datetime]::MaxValue) { return }   # relance en cours
        $reste = [int]($e.GraceJusqua - $maintenant).TotalSeconds
        $e.Compte = "Délai de grâce après relance : encore $reste s"
        return
    }

    $etatPCVue = Get-EtatProcessus $pc.Processus
    $e.PCVue = switch ($etatPCVue) { 'Absent' { 'Arrêté' } 'NeRepondPas' { 'Ne répond pas' } default { 'En marche' } }
    $arrete = ($etatPCVue -eq 'Absent') -or ($etatPCVue -eq 'NeRepondPas' -and $pc.SurveillerNeRepondPas)

    if ($arrete) {
        $e.HDSArretDepuis = $null
        $e.HDS = 'Non vérifié (PCVue arrêté)'
        if (-not $e.PCVueArretDepuis) {
            $e.PCVueArretDepuis = $maintenant
            Ecrire-Journal "PCVue : $($e.PCVue). Relance dans $($pc.TempoArret_s) s s'il ne revient pas." 'ATTENTION'
        }
        $depuis = [int]($maintenant - $e.PCVueArretDepuis).TotalSeconds
        if ($depuis -ge $pc.TempoArret_s) { Relancer-PCVue "PCVue '$($e.PCVue)' depuis $depuis s"; return }
        $e.Compte = "PCVue : $($e.PCVue) depuis $depuis s (relance à $($pc.TempoArret_s) s)"
        $e.Niveau = 'attente'
        return
    }

    if ($e.PCVueArretDepuis) { Ecrire-Journal 'PCVue de nouveau actif' }
    $e.PCVueArretDepuis = $null

    if (Verifier-HDS) { Relancer-PCVue "HDS $($e.HDS.ToLower()) depuis $($Script:Config.HDS.TempoArret_s) s alors que PCVue tourne"; return }
    if (-not $e.HDSArretDepuis) { $e.Compte = 'Tout va bien'; $e.Niveau = 'ok' }
}

# ----------------------------------------------------------------------------
# Démarrage
# ----------------------------------------------------------------------------
$Script:DossierJournal = Join-Path $Script:Racine 'Journal'   # remplacé après lecture des réglages
$Script:JoursGardes = 30

# Une seule surveillance à la fois sur ce PC.
$Script:Verrou = New-Object System.Threading.Mutex($false, 'Local\Demarrage_PCVue_Surveillance')
if (-not $Script:Verrou.WaitOne(0)) {
    Ecrire-Journal 'Une surveillance tourne déjà : cette seconde instance se ferme.' 'ATTENTION'
    exit 1
}

try {
    if (-not $Reglages) { $Reglages = Join-Path $Script:Racine 'Reglages.psd1' }
    $Script:CheminReglages = Resoudre-Chemin $Reglages
    $Script:Config = Lire-Reglages $Script:CheminReglages
    $Script:DossierJournal = Resoudre-Chemin $Script:Config.Surveillance.DossierJournal
    $Script:JoursGardes = $Script:Config.Surveillance.JoursJournalGardes
    Ecrire-Journal "Surveillance démarrée (réglages : $Reglages)"

    $Script:Timer = New-Object System.Windows.Forms.Timer
    $Script:Timer.Interval = [int]($Script:Config.Surveillance.Periode_s * 1000)
    $Script:Timer.Add_Tick({
        try { Surveiller-Une-Fois; Actualiser-Interface }
        catch { Ecrire-Journal "Erreur pendant la surveillance : $($_.Exception.Message)" 'ERREUR' }
    })
    Initialiser-Interface
    $Script:Timer.Start()
    Surveiller-Une-Fois
    Actualiser-Interface
    [System.Windows.Forms.Application]::Run()
}
catch {
    Ecrire-Journal "Arrêt sur erreur : $($_.Exception.Message)" 'ERREUR'
    exit 2
}
finally {
    Fermer-Interface
    Ecrire-Journal 'Surveillance arrêtée'
    $Script:Verrou.ReleaseMutex()
}
