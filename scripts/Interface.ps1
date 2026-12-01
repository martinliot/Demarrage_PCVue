# Interface.ps1 - Icône près de l'horloge (zone de notification) et petite fenêtre d'état.
# Fichier chargé par Surveillance.ps1 (point-source). Il lit l'état partagé $Script:Etat et
# renvoie les actions de l'utilisateur vers Surveillance.ps1 (Arreter-Surveillance) :
#   icône : information = tout va bien, avertissement = une tempo court, erreur = échec de relance,
#           point d'interrogation = surveillance en pause
#   menu  : Ouvrir l'état, Pause / Reprendre, Ouvrir le journal, Ouvrir les réglages, Quitter
#   fenêtre : états PCVue et HDS, compte à rebours, dernière relance, 20 dernières lignes du
#             journal, bouton Pause. Fermer la fenêtre la masque (la surveillance continue).

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

# Ajoute une étiquette de texte à la fenêtre d'état.
function New-Etiquette {
    param([string]$Nom, [int]$Y)
    $etiquette = New-Object System.Windows.Forms.Label
    $etiquette.Name = $Nom
    $etiquette.Location = New-Object System.Drawing.Point(12, $Y)
    $etiquette.Size = New-Object System.Drawing.Size(480, 20)
    $etiquette.Anchor = 'Top, Left, Right'
    $Script:Fenetre.Controls.Add($etiquette)
    return $etiquette
}

# Crée la fenêtre d'état (cachée au départ).
function New-FenetreEtat {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Surveillance PCVue'
    $f.Size = New-Object System.Drawing.Size(520, 460)
    $f.StartPosition = 'CenterScreen'
    $Script:Fenetre = $f

    $Script:EtiquettePCVue    = New-Etiquette 'EtatPCVue' 12
    $Script:EtiquetteHDS      = New-Etiquette 'EtatHDS' 36
    $Script:EtiquetteCompte   = New-Etiquette 'CompteARebours' 60
    $Script:EtiquetteRelance  = New-Etiquette 'DerniereRelance' 84

    $Script:ZoneJournal = New-Object System.Windows.Forms.TextBox
    $Script:ZoneJournal.Name = 'DernieresLignes'
    $Script:ZoneJournal.Multiline = $true
    $Script:ZoneJournal.ReadOnly = $true
    $Script:ZoneJournal.ScrollBars = 'Both'
    $Script:ZoneJournal.WordWrap = $false
    $Script:ZoneJournal.Font = New-Object System.Drawing.Font('Consolas', 8)
    $Script:ZoneJournal.Location = New-Object System.Drawing.Point(12, 112)
    $Script:ZoneJournal.Size = New-Object System.Drawing.Size(480, 270)
    $Script:ZoneJournal.Anchor = 'Top, Bottom, Left, Right'
    $f.Controls.Add($Script:ZoneJournal)

    $Script:BoutonPause = New-Object System.Windows.Forms.Button
    $Script:BoutonPause.Name = 'BoutonPause'
    $Script:BoutonPause.Size = New-Object System.Drawing.Size(150, 28)
    $Script:BoutonPause.Location = New-Object System.Drawing.Point(12, 390)
    $Script:BoutonPause.Anchor = 'Bottom, Left'
    $Script:BoutonPause.Add_Click({ Basculer-Pause })
    $f.Controls.Add($Script:BoutonPause)

    # Fermer = masquer : la surveillance continue en arrière-plan.
    $f.Add_FormClosing({
        param($expediteur, $evenement)
        if ($evenement.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {
            $evenement.Cancel = $true
            $expediteur.Hide()
        }
    })
}

# Affiche la fenêtre d'état au premier plan.
function Ouvrir-Etat {
    Actualiser-Interface
    $Script:Fenetre.Show()
    $Script:Fenetre.WindowState = 'Normal'
    $Script:Fenetre.Activate()
}

# Met en pause ou reprend la surveillance.
function Basculer-Pause {
    $e = $Script:Etat
    $e.Pause = -not $e.Pause
    if ($e.Pause) {
        Ecrire-Journal 'Surveillance mise en pause : aucune relance tant que la pause dure' 'ATTENTION'
    } else {
        # Les compteurs repartent de zéro : on ne relance pas sur une absence datée d'avant la pause.
        $e.PCVueArretDepuis = $null
        $e.HDSArretDepuis = $null
        Ecrire-Journal 'Surveillance reprise'
    }
    Actualiser-Interface
}

# Ouvre un fichier dans le Bloc-notes.
function Ouvrir-Fichier {
    param([string]$Chemin)
    if (Test-Path -LiteralPath $Chemin) { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$Chemin`"" }
}

# Crée l'icône de notification et son menu, et la fenêtre d'état.
function Initialiser-Interface {
    New-FenetreEtat
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    [void]$menu.Items.Add("Ouvrir l'état", $null, { Ouvrir-Etat })
    $Script:MenuPause = $menu.Items.Add('Pause', $null, { Basculer-Pause })
    [void]$menu.Items.Add('Ouvrir le journal', $null, { Ouvrir-Fichier (Get-CheminJournal) })
    [void]$menu.Items.Add('Ouvrir les réglages', $null, { Ouvrir-Fichier $Script:CheminReglages })
    [void]$menu.Items.Add('-')
    [void]$menu.Items.Add('Quitter', $null, { Arreter-Surveillance })

    $Script:Icone = New-Object System.Windows.Forms.NotifyIcon
    $Script:Icone.ContextMenuStrip = $menu
    $Script:Icone.Icon = [System.Drawing.SystemIcons]::Information
    $Script:Icone.Text = 'Surveillance PCVue'
    $Script:Icone.Add_DoubleClick({ Ouvrir-Etat })
    $Script:Icone.Visible = $true
    $Script:NiveauAffiche = ''
    Actualiser-Interface
}

# Met à jour l'icône, son texte et la fenêtre d'état d'après $Script:Etat.
function Actualiser-Interface {
    if (-not $Script:Icone) { return }
    $e = $Script:Etat
    $niveau = if ($e.Pause) { 'pause' } else { $e.Niveau }
    if ($niveau -ne $Script:NiveauAffiche) {
        $Script:Icone.Icon = switch ($niveau) {
            'ok'      { [System.Drawing.SystemIcons]::Information }
            'attente' { [System.Drawing.SystemIcons]::Warning }
            'erreur'  { [System.Drawing.SystemIcons]::Error }
            default   { [System.Drawing.SystemIcons]::Question }
        }
        $Script:NiveauAffiche = $niveau
    }
    # Le texte d'une icône est limité à 63 caractères.
    $texte = 'PCVue : ' + $e.PCVue + ' - ' + $e.Compte
    $Script:Icone.Text = $texte.Substring(0, [Math]::Min(63, $texte.Length))
    $Script:MenuPause.Text = if ($e.Pause) { 'Reprendre' } else { 'Pause' }

    if (-not $Script:Fenetre.Visible) { return }
    $Script:EtiquettePCVue.Text   = 'PCVue : ' + $e.PCVue
    $Script:EtiquetteHDS.Text     = 'HDS : ' + $e.HDS
    $Script:EtiquetteCompte.Text  = 'Compte à rebours : ' + $e.Compte
    $Script:EtiquetteRelance.Text = 'Dernière relance : ' + $e.DerniereRelance
    $Script:BoutonPause.Text      = if ($e.Pause) { 'Reprendre' } else { 'Mettre en pause' }
    try {
        $lignes = Get-Content -LiteralPath (Get-CheminJournal) -Tail 20 -Encoding UTF8 -ErrorAction Stop
        $Script:ZoneJournal.Text = ($lignes -join "`r`n")
        $Script:ZoneJournal.SelectionStart = $Script:ZoneJournal.TextLength
        $Script:ZoneJournal.ScrollToCaret()
    } catch { }
}

# Retire l'icône (sinon elle reste affichée jusqu'au survol de la souris).
function Fermer-Interface {
    if (-not $Script:Icone) { return }
    $Script:Icone.Visible = $false
    $Script:Icone.Dispose()
    $Script:Fenetre.Dispose()
    $Script:Icone = $null
}
