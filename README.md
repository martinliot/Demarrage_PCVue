# Démarrage PCVue

Chien de garde PowerShell 5.1 pour un poste de supervision PCVue.

## À quoi ça sert

- Surveille PCVue : processus absent, ou « ne répond pas » (chaque critère se règle). Après une tempo, il relance le raccourci de PCVue.
- Surveille l'HDS, mais seulement quand PCVue tourne. PCVue présent et HDS absent (ou « No answer from HDS process » récent dans le journal de PCVue) pendant une tempo : PCVue et l'HDS sont arrêtés puis PCVue est relancé.
- Valide à la place de l'opérateur la fenêtre « version supérieure / antérieure » : il clique le bouton choisi dans la fenêtre dont le titre est réglé.
- Trois façons de le voir : en arrière-plan avec un journal, une icône près de l'horloge, une petite fenêtre d'état.

Aucune donnée de site n'est dans le dépôt : tout se règle dans `Reglages.psd1` (non versionné).

## Installation pas à pas

1. Copier le dossier du projet sur le PC de supervision.
2. Double-cliquer `Lancer_Surveillance.cmd` une première fois : il crée `Reglages.psd1` à partir de `Reglages.exemple.psd1`. Fermer ensuite la surveillance (icône > Quitter).
3. Ouvrir `Reglages.psd1` dans le Bloc-notes et renseigner au minimum : `PCVue.Raccourci` (chemin du raccourci .lnk de PCVue) et `HDS.Processus` (voir plus bas). Enregistrer.
4. Double-cliquer `Lancer_Surveillance.cmd`. Une icône apparaît près de l'horloge (éventuellement dans la flèche « Afficher les icônes cachées »).
5. Démarrage automatique à l'ouverture de session : double-cliquer `Installer_Demarrage_Auto.cmd` (crée un raccourci dans le dossier Démarrage de l'utilisateur). Pour l'enlever : `Installer_Demarrage_Auto.cmd supprimer`.

## Tâches courantes (fichier `Reglages.psd1`)

| Je veux changer | Réglage |
|---|---|
| La tempo avant relance si PCVue est absent | `PCVue.TempoArret_s` |
| La tempo avant relance si l'HDS est absent | `HDS.TempoArret_s` |
| Le raccourci qui relance PCVue | `PCVue.Raccourci` |
| Le nom du processus HDS | `HDS.Processus` (PcVue 15 : `HDS` ; si vaut `A_RENSEIGNER`, l'HDS n'est pas surveillé et le journal le dit) |
| Détecter un HDS présent mais qui ne répond plus à PCVue | `HDS.JournalPCVue` (journal `Trace.log` de PCVue ; vide = contrôle désactivé), `HDS.MessageSansReponse`, `HDS.MessageRecent_s` |
| Les processus tués avant une relance | `PCVue.ProcessusAArreter` (PCVue et l'HDS : un HDS resté seul ne se reconnecte pas) |
| Le texte du bouton de la fenêtre de version | `FenetreVersion.Bouton` (et `FenetreVersion.Titre` pour le titre de la fenêtre) |
| Le délai de grâce après relance | `PCVue.TempoDemarrage_s` |
| La durée de conservation des journaux | `Surveillance.JoursJournalGardes` |

Après modification : icône > Quitter, puis relancer `Lancer_Surveillance.cmd`.

### Trouver un nom de processus

Ouvrir le Gestionnaire des tâches (Ctrl+Maj+Échap), onglet « Détails ». La colonne « Nom » donne le nom du processus ; on écrit ce nom sans `.exe` dans les réglages.

## Les scripts

| Fichier | Rôle |
|---|---|
| `Lancer_Surveillance.cmd` | Lance la surveillance en arrière-plan ; crée `Reglages.psd1` s'il manque. |
| `Installer_Demarrage_Auto.cmd` | Ajoute (ou retire, avec `supprimer`) le démarrage automatique. |
| `Reglages.exemple.psd1` | Modèle de réglages commenté (versionné). |
| `scripts\Surveillance.ps1` | Programme principal : minuterie, décisions, instance unique. Option `-Reglages <chemin>`. |
| `scripts\Actions_PCVue.ps1` | Tester, arrêter et relancer PCVue ; cliquer la fenêtre de version (UI Automation). |
| `scripts\Interface.ps1` | Icône de notification, menu, fenêtre d'état. |
| `scripts\Journal.ps1` | Écriture du journal `Journal\AAAA-MM-JJ.log` et purge des anciens. |
| `Tests\Reglages.test.psd1` | Réglages à tempos courtes pour les essais. |
| `Tests\Preparer_Tests.ps1` | Crée faux processus (copies de powershell.exe) et raccourci de test. |
| `Tests\Faux_Processus.ps1` | Fausse fenêtre PCVue ; `-FigeApres_s` simule « ne répond pas ». |
| `Tests\Faux_Version.ps1` | Fausse question de version Oui / Non, puis faux PCVue. |

Documents : `SPECIFICATIONS.md`, `PLAN.md`, `CONVENTIONS.md`, `CHANGELOG.md`, `CLAUDE.md`.

## Essai sur ce PC (recette pas à pas, à lancer par Martin)

Ces essais ouvrent des fenêtres et pilotent des boutons : à faire quand le poste est libre. Ils n'utilisent pas le vrai PCVue.

1. Ouvrir PowerShell dans le dossier du projet et lancer `Tests\Preparer_Tests.ps1` (crée `FauxPCVue.exe`, `FauxHDS.exe`, `FauxPCVue_test.lnk`, non versionnés).
2. Lancer la surveillance de test : `powershell -ExecutionPolicy Bypass -File scripts\Surveillance.ps1 -Reglages Tests\Reglages.test.psd1`.
3. Lancer le faux PCVue : double-clic sur `Tests\FauxPCVue_test.lnk`. Répondre « Oui » à la question de version, ou la laisser (étape 6).
4. Relance après arrêt : fermer la fenêtre « Faux PCVue ». Attendre environ 8 s. Dans `Tests\Journal\`, le journal doit montrer « PCVue : Arrêté… », « Relance de PCVue », « Raccourci lancé ».
5. HDS : lancer `Tests\FauxHDS.exe -NoProfile -Command "Start-Sleep 600"`, puis le fermer pendant que PCVue tourne : « HDS absent alors que PCVue tourne », puis relance de PCVue.
6. Fenêtre de version : après une relance, la question « PcVue - choix de version » doit être validée seule. Journal : « Fenêtre de version validée : bouton 'Oui' cliqué ». Le fichier `%TEMP%\FauxVersion_reponse.txt` contient « Yes ».
7. Pause : icône > Pause, fermer le faux PCVue : aucune relance tant que la pause dure. « Reprendre » relance la surveillance.
8. Icône et fenêtre : double-clic sur l'icône ouvre la fenêtre d'état ; la fermer la masque ; icône > Quitter retire l'icône.
9. Instance unique : relancer la commande de l'étape 2 pendant que la première tourne : le journal note « Une surveillance tourne déjà ».
10. Nettoyage : Quitter, fermer les faux processus, supprimer `Tests\Journal`.

## Tests déjà réalisés (PC de développement)

Voir CHANGELOG.md et PLAN.md. Résultats tirés du journal : relance après arrêt, relance sur HDS absent, gel (« Ne répond pas »), validation de la fenêtre de version, pause sans relance, ouverture de la fenêtre d'état, instance unique, purge du journal, message « HDS non configuré ». Le menu contextuel a été essayé hors écran (code seulement, sans fenêtre).
