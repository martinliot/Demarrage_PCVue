# Réglages de SIMULATION (sans PCVue) : FauxPCVue joue PCVue, FauxHDS joue l'HDS. Tempos courtes.
# Lancer : powershell -File scripts\Surveillance.ps1 -Reglages Tests\Reglages.test.psd1
# Préparer d'abord les raccourcis : powershell -File Tests\Preparer_Tests.ps1
@{
    PCVue = @{
        Raccourci = 'Tests\FauxPCVue_test.lnk'
        Processus = 'FauxPCVue'
        ProcessusAArreter = @('FauxPCVue')
        TempoArret_s = 8
        SurveillerNeRepondPas = $true
        TempoDemarrage_s = 8
    }
    HDS = @{
        Surveiller = $true
        Processus = 'FauxHDS'
        TempoArret_s = 8
    }
    FenetreVersion = @{
        Titre = 'PcVue - choix de version'
        Bouton = 'Oui'
        AttenteMax_s = 20
    }
    Surveillance = @{
        Periode_s = 2
        DossierJournal = 'Tests\Journal'
        JoursJournalGardes = 30
    }
}
