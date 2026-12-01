# Reglages.exemple.psd1 - Modèle de réglages (versionné). Les vraies valeurs du site
# vont dans Reglages.psd1 (copie de ce fichier, NON versionnée). Lancer_Surveillance.cmd
# fait cette copie automatiquement si Reglages.psd1 n'existe pas.
#
# Format : fichier de données PowerShell. Texte entre apostrophes, nombres sans guillemets,
# $true / $false pour oui / non. Les valeurs 'A_RENSEIGNER' sont à compléter sur le PC de supervision.
# Un chemin relatif est lu à partir du dossier du projet.
@{
    # --- PCVue --------------------------------------------------------------
    PCVue = @{
        # Raccourci qui lance PCVue (le nom du projet, le n° de station... sont DANS ce raccourci).
        Raccourci = 'C:\A_RENSEIGNER\PCVue.lnk'

        # Nom du processus PCVue, sans .exe (PcVue 15 : sv32.exe dans ...\PcVue 15\Bin).
        Processus = 'sv32'

        # Processus tués avant de relancer : PCVue et son HDS (un HDS resté seul ne se reconnecte pas).
        ProcessusAArreter = @('sv32', 'HDS')

        # Secondes pendant lesquelles PCVue doit être arrêté avant de le relancer.
        TempoArret_s = 60

        # $true : un PCVue qui « ne répond pas » compte comme arrêté.
        SurveillerNeRepondPas = $true

        # Secondes sans surveillance après une relance (le temps que PCVue démarre).
        TempoDemarrage_s = 180
    }

    # --- HDS (surveillé seulement quand PCVue tourne) -----------------------
    HDS = @{
        Surveiller = $true
        # Nom du processus HDS, sans .exe (PcVue 15 : HDS.exe dans ...\PcVue 15\Bin).
        # 'A_RENSEIGNER' : l'HDS n'est pas surveillé (une ligne le rappelle dans le journal).
        Processus = 'HDS'
        # Secondes d'HDS arrêté (PCVue tournant) avant de relancer PCVue.
        TempoArret_s = 120

        # L'HDS compte aussi comme arrêté quand PCVue écrit ce message dans son journal (HDS présent
        # mais plus relié à PCVue). JournalPCVue vide = contrôle désactivé.
        JournalPCVue = 'C:\ARC Informatique\PcVue 15\Bin\Log Files\Trace.log'
        MessageSansReponse = 'No answer from HDS process'
        # Le message compte s'il date de moins de X s (PCVue le répète chaque minute).
        MessageRecent_s = 90
    }

    # --- Fenêtre « version supérieure / antérieure » au démarrage de PCVue --
    FenetreVersion = @{
        # Morceau du titre de la fenêtre (à confirmer avec une capture sur le PC de supervision).
        Titre = 'PcVue'
        # Texte exact du bouton à cliquer pour valider le démarrage.
        Bouton = 'Oui'
        # Secondes pendant lesquelles on guette cette fenêtre après le lancement.
        AttenteMax_s = 120
    }

    # --- Surveillance -------------------------------------------------------
    Surveillance = @{
        # Secondes entre deux contrôles.
        Periode_s = 5
        # Dossier des journaux (un fichier AAAA-MM-JJ.log par jour).
        DossierJournal = 'Journal'
        # Nombre de jours de journaux conservés.
        JoursJournalGardes = 30
    }
}
