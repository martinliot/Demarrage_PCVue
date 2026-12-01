# Plan — Chien de garde PCVue (« Démarrage PCVue »)

Copie adaptée du plan validé le 2026-12-01. Les décisions y sont datées ; les écarts constatés pendant la réalisation sont notés plus bas.

## Contexte
Sur un PC de supervision, PCVue peut s'arrêter ou se figer, et l'HDS peut tomber pendant que PCVue tourne. L'application surveille, attend une tempo paramétrable, puis relance PCVue par son raccourci (projet, n° de station… dans le raccourci) et valide la fenêtre « démarrer dans la version supérieure / antérieure » qui apparaît parfois. PCVue n'est pas installé sur le PC de développement : on teste avec de faux processus ; l'exploitation se fait sur le PC de supervision.

## Décisions (2026-12-01, réponses de Martin)
- Technologie : PowerShell 5.1 (natif Windows, rien à installer) + .NET natif (WinForms, UI Automation).
- Interface : les trois — arrière-plan + journal, icône près de l'horloge, petite fenêtre d'état.
- « Arrêté » = processus absent OU « ne répond pas » (chaque critère activable dans les réglages).
- Fenêtre de version : clic sur un bouton nommé (titre de fenêtre + texte du bouton dans les réglages).
- Versionnage dans le dépôt GitHub `martinliot/Demarrage_PCVue` (public, branche `main`). Les vraies valeurs du site restent dans `Reglages.psd1`, non versionné ; on versionne `Reglages.exemple.psd1`. `Journal\` exclu aussi.
- Une étape = un commit + une étiquette `vNNN` + une ligne de CHANGELOG, poussés sur `main` (le dépôt remplace les archives zip).

## Fonctionnement
Toutes les `Periode_s` secondes :
1. PCVue absent ou figé depuis `PCVue.TempoArret_s` → relance.
2. PCVue présent mais HDS absent depuis `HDS.TempoArret_s` → arrêt de PCVue puis relance.
3. Relance = arrêt forcé des `ProcessusAArreter`, lancement du raccourci `.lnk` tel quel, puis pendant `FenetreVersion.AttenteMax_s` : si une fenêtre dont le titre contient `Titre` apparaît, clic sur le bouton `Bouton` (UI Automation, InvokePattern). Ensuite délai de grâce `TempoDemarrage_s` sans surveillance.
4. Chaque événement → ligne datée dans `Journal\AAAA-MM-JJ.log` + icône / fenêtre mises à jour.

Démarrage automatique : raccourci dans le dossier Démarrage de la session Windows (`shell:startup`) : natif, visible, sans droits administrateur, et dans la session de l'opérateur (obligatoire pour lancer une application graphique).

## Arborescence
```
Démarrage PCVue\
  README.md  SPECIFICATIONS.md  PLAN.md  CONVENTIONS.md  CHANGELOG.md  CLAUDE.md
  .gitignore                    Reglages.psd1, Journal/, Tests/*.lnk, Tests/*.exe
  Reglages.exemple.psd1         modèle versionné, commenté
  Reglages.psd1                 vraies valeurs du site, non versionné
  Lancer_Surveillance.cmd       double-clic
  Installer_Demarrage_Auto.cmd  crée / supprime le raccourci dans shell:startup
  scripts\  Surveillance.ps1  Actions_PCVue.ps1  Interface.ps1  Journal.ps1
  Journal\                      un fichier par jour
  Tests\                        simulation (faux PCVue, faux HDS, fausse fenêtre de version)
```

## Étapes
- v000 : `git init`, liaison à `origin`, récupération du README distant, `.gitignore`.
- v001 : documents, réglages, surveillance PCVue + HDS + relance + journal, lanceur, installation au démarrage.
- v002 : validation automatique de la fenêtre de version.
- v003 : icône de notification, fenêtre d'état, Pause.
- Fin : README complet, audit (longueur des scripts, aucun paramètre en dur), section « PowerShell » dans les règles de lisibilité.

## Écarts au plan validé (constatés pendant la réalisation)
| Écart | Raison |
|---|---|
| Faux processus = copies de `powershell.exe` (FauxPCVue.exe, FauxHDS.exe) au lieu de Notepad / Paint | Sous Windows 11, Notepad rouvre les onglets de l'utilisateur (dont des fichiers personnels) et Paint est une application du Store qui se referme seule : inutilisables comme processus de test. |
| Un script de plus : `scripts\Journal.ps1` | Une responsabilité par script : le journal n'est ni la boucle ni les actions. |
| Réglages relatifs | Un chemin relatif dans les réglages (ex. `Tests\...`) est lu à partir du dossier du projet. |

## Décisions datées
- 2026-12-01 — Essai réel (PcVue 15.2, projet WAGABOXU5) : HDS tué → PCVue relancé après 120 s, OK.
  HDS relancé seul : il tourne (serveur DCOM `HDS.exe -Embedding`) mais PCVue ne s'y reconnecte pas
  (`Trace.log` : « No answer from HDS process » chaque minute). Donc : on relance toujours PCVue, on tue aussi
  l'HDS avant (`ProcessusAArreter = @('sv32','HDS')`), et un HDS présent compte comme arrêté si ce message est
  récent (`MessageRecent_s`) et postérieur au démarrage de PCVue (v004).

## À fournir par Martin depuis le PC de supervision (non bloquant, valeurs dans les réglages)
1. ~~Noms des processus~~ — 2026-12-01 : lus dans PcVue 15.2 (`...\PcVue 15\Bin`) : PCVue = `sv32`, HDS = `HDS`
   (processus, pas de service Windows). Les raccourcis lancent `sv32.exe -s -b <dossier PcVue> -station_number N -p <projet>`.
2. ~~Chemin du raccourci~~ — 2026-12-01 : renseigné dans `Reglages.psd1` (non versionné) pour le premier essai.
3. Capture de la fenêtre « version supérieure / antérieure » (titre + texte exact du bouton à cliquer).

## Proposition (à valider, non demandée, NON implémentée)
- Garde-fou anti-boucle : au-delà de `RelancesMaxParHeure` (ex. 3), on n'essaie plus et l'icône passe en erreur.

## Vérification (sur ce PC, sans PCVue)
Voir la section « Tests réalisés » du README.
