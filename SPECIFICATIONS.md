# Spécifications — Démarrage PCVue (chien de garde)

## Besoin en une phrase
Une petite application locale qui surveille PCVue et l'HDS sur un PC de supervision et relance PCVue
(par son raccourci) quand il est arrêté, figé, ou quand l'HDS est tombé, en validant la fenêtre de version.

## Exigences vérifiables

| N° | Exigence | Comment on le vérifie |
|---|---|---|
| E1 | L'application tourne en local sur un PC Windows, en PowerShell 5.1, sans rien installer. | Lancer `Lancer_Surveillance.cmd` sur un PC neuf. |
| E2 | PCVue est « arrêté » si son processus est absent, ou s'il « ne répond pas » (chaque critère activable). | Fermer le processus ; figer sa fenêtre ; lire le journal. |
| E3 | PCVue arrêté pendant `PCVue.TempoArret_s` → relance. La tempo est un réglage. | Journal : « Relance de PCVue » après la tempo, pas avant. |
| E4 | Relancer = arrêt forcé des processus listés puis lancement du raccourci `.lnk` tel quel (nom du projet, n° de station… restent dans le raccourci). | Le raccourci de test est relancé, les anciens processus ont disparu. |
| E5 | L'HDS est surveillé seulement si PCVue tourne. PCVue présent et HDS absent pendant `HDS.TempoArret_s` → PCVue est arrêté puis relancé. | Fermer le faux HDS : le faux PCVue change de numéro de processus. |
| E5b | L'HDS compte aussi comme arrêté s'il est présent mais que PCVue écrit « No answer from HDS process » dans `Trace.log` (message récent et postérieur au démarrage de PCVue). Avant une relance, l'HDS est tué avec PCVue. | Test sans fenêtre de `Test-MessageRecent` sur un faux journal (5 cas) et sur le vrai `Trace.log`. |
| E6 | Tant que le nom du processus HDS n'est pas renseigné, le journal le dit clairement et rien n'est relancé pour l'HDS. | Ligne « HDS non configuré » dans le journal. |
| E7 | Au lancement, une fenêtre « version supérieure / antérieure » peut apparaître : on clique le bouton nommé (`FenetreVersion.Titre` + `Bouton`) par UI Automation. | Fausse fenêtre Oui/Non : bouton « Oui » cliqué et journalisé. |
| E8 | Après une relance, un délai de grâce `TempoDemarrage_s` évite de relancer pendant que PCVue démarre. | Aucune relance dans le journal pendant le délai. |
| E9 | Trois interfaces : arrière-plan + journal, icône près de l'horloge (menu : Ouvrir l'état, Pause/Reprendre, Ouvrir le journal, Ouvrir les réglages, Quitter), petite fenêtre d'état (fermer = masquer). | Icône visible ; la fenêtre s'ouvre et se masque. |
| E10 | Pause : aucune relance tant que la pause dure. | Pause, fermer le faux PCVue, rien ne se passe. |
| E11 | Une seule surveillance à la fois sur le PC. | Une 2e instance se ferme et le journal le dit. |
| E12 | Journal : un fichier `Journal\AAAA-MM-JJ.log` par jour, purgé au-delà de `JoursJournalGardes`. | Fichier du jour présent. |
| E13 | Aucun paramètre en dur dans les scripts : tout est dans `Reglages.psd1`. | Audit (README, « Contrôles »). |
| E14 | Démarrage automatique à l'ouverture de session : `Installer_Demarrage_Auto.cmd` (et `supprimer`). | Raccourci dans `shell:startup`. |
| E15 | Les vraies valeurs du site ne sont jamais dans le dépôt public. | `Reglages.psd1` et `Journal\` sont dans `.gitignore`. |

## Hors périmètre
- Garde-fou anti-boucle (nombre maximal de relances par heure) : proposition non validée, voir PLAN.md.
- Alertes par mail ou SMS.

## Demande d'origine (texte reçu de Martin, conservé tel quel)

> J'aimerais créer une petite application qui tourne en local sur un Pc, l'objectif est de regarder l'état du logiciel PCVue. S'il est arrêté, alors il faut le redémarrer (au bout d'une tempo). Redémarrer le logiciel = redémarrer un raccourci avec des indications à l'intérieur (nom du projet, numéro de la station etc...) il faut également une tempo paramétrable (au bout de combien de temps d'inactivité de l'application je redémmarre). Egalemen,t il faut vérifier si l'HDS tourne, si PCVue démarré et HDS tourne pas pendant une tempo paramétrable, alors on redémarre l'application. Et lors du redé"marrage de l'application, des fois on medemande si je veux démarrer pcvue dans la version supérieure ou antérieure (V15.1, V15.2 etc...), il faut alors valider le démarrage de l'appli

Réponses de Martin aux questions : PowerShell ; interface = les trois (arrière-plan + journal, icône dans la zone de notification, petite fenêtre d'état) ; « arrêté » = processus absent OU « ne répond pas » (chacun activable) ; fenêtre de version = clic sur un bouton nommé via UI Automation (titre + texte du bouton dans les réglages).
