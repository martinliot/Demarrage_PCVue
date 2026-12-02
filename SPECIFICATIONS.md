# Specifications — PCVue Startup (watchdog)

## Need in one sentence
A small local application that monitors PCVue and the HDS on a supervision PC and restarts PCVue
(through its shortcut) when it is stopped, frozen, or when the HDS has gone down, confirming the version window.

## Verifiable requirements

| No. | Requirement | How it is checked |
|---|---|---|
| E1 | The application runs locally on a Windows PC, in PowerShell 5.1, with nothing to install. | Run `Start_Watchdog.cmd` on a new PC. |
| E2 | PCVue is "stopped" if its process is missing, or if it is "not responding" (each criterion can be enabled). | Close the process; freeze its window; read the log. |
| E3 | PCVue stopped for `PCVue.StopDelay_s` → restart. The delay is a setting. | Log: "Restarting PCVue" after the delay, not before. |
| E3b | PCVue is found on its own: the only shortcut named `WAGABOX*.lnk` on the session or public desktop. Its target gives the PcVue folder, version (15, 15.2, 16...), process and `Trace.log`. No shortcut or several: error (red icon, log), nothing is restarted. | Windowless tests: one, none, several shortcuts, broken target, real PcVue 15.2. |
| E4 | Restarting = forced stop of the PCVue process and the HDS, then launch of the `.lnk` shortcut as is (project name, station number... stay in the shortcut). | The test shortcut is restarted, the old processes are gone. |
| E5 | The HDS is monitored only if PCVue is running. PCVue present and HDS missing for `HDS.StopDelay_s` → PCVue is stopped then restarted. | Close the fake HDS: the fake PCVue changes process number. |
| E5b | The HDS also counts as stopped if it is present but PCVue writes "No answer from HDS process" in `Trace.log` (message recent and later than the PCVue start). Before a restart, the HDS is killed together with PCVue. | Windowless test of `Test-RecentLogMessage` on a fake log (5 cases) and on the real `Trace.log`. |
| E6 | As long as the HDS process name is not filled in, the log says so clearly and nothing is restarted for the HDS. | "HDS not configured" line in the log. |
| E7 | At launch, PCVue may show the "Open project" window (project made with a more recent or a previous version; its "Exit" button counts down and closes PCVue). The "Start" button is clicked through UI Automation, in any language: the texts are read in the language files of the installed PcVue, plus `VersionDialog.Title` and `Button`. | Copy of the window on a hidden desktop: button "Start" clicked, answer recorded, logged. |
| E8 | After a restart, a grace period `StartupGrace_s` avoids restarting while PCVue starts. | No restart in the log during the delay. |
| E8b | Anti-loop safeguard: at most `PCVue.MaxRestartsPerHour` restarts in one hour; beyond it, no restart (red icon, ERROR in the log) until the oldest one is one hour old. 0 = no limit. | Hidden simulation: limit reached, no restart after it. |
| E9 | Three interfaces: background + log, icon near the clock (menu: Open status, Pause/Resume, Open log, Open settings, Quit), small status window (closing = hiding). | Icon visible; the window opens and hides. |
| E10 | Pause: no restart while the pause lasts. | Pause, close the fake PCVue, nothing happens. |
| E10b | Martin's request (2026-12-02): "J'aimerais que le programme se désactive lorsqu'on ferme volontairement le logiciel". A PCVue closed on purpose (it wrote one of `PCVue.ExitMessages` in its log after its start) is not restarted: grey icon, until PCVue runs again or icon > Resume (which restarts it). A crash or a kill (no message) is restarted. | Hidden simulation: exit message then close = no restart, manual start = monitoring resumed; real `Trace.log` read. |
| E11 | Only one watchdog at a time on the PC. | A 2nd instance exits and the log says so. |
| E12 | Log: one `Logs\YYYY-MM-DD.log` file per day, purged beyond `LogDaysKept`. | Today's file is present. |
| E13 | No hard-coded parameter in the scripts: everything is in `Settings.psd1`. | Audit (README, "Checks"). |
| E14 | Autostart at session logon: `Install_Autostart.cmd` (and `remove`). | Shortcut in `shell:startup`. |
| E15 | The real site values are never in the public repository. | `Settings.psd1` and `Logs\` are in `.gitignore`. |

## Out of scope
- Anti-loop safeguard (maximum number of restarts per hour): proposal not validated, see PLAN.md.
- Alerts by email or SMS.

## Original request (text received from Martin, kept as is, in French)

> J'aimerais créer une petite application qui tourne en local sur un Pc, l'objectif est de regarder l'état du logiciel PCVue. S'il est arrêté, alors il faut le redémarrer (au bout d'une tempo). Redémarrer le logiciel = redémarrer un raccourci avec des indications à l'intérieur (nom du projet, numéro de la station etc...) il faut également une tempo paramétrable (au bout de combien de temps d'inactivité de l'application je redémmarre). Egalemen,t il faut vérifier si l'HDS tourne, si PCVue démarré et HDS tourne pas pendant une tempo paramétrable, alors on redémarre l'application. Et lors du redé"marrage de l'application, des fois on medemande si je veux démarrer pcvue dans la version supérieure ou antérieure (V15.1, V15.2 etc...), il faut alors valider le démarrage de l'appli

English translation:

> I would like to create a small application that runs locally on a PC; the goal is to watch the state of the PCVue software. If it is stopped, it must be restarted (after a delay). Restarting the software = restarting a shortcut with settings inside it (project name, station number, etc.). There must also be a configurable delay (after how long the application has been inactive I restart it). Also, it must check whether the HDS is running: if PCVue is started and the HDS is not running for a configurable delay, then the application is restarted. And when the application is restarted, sometimes I am asked whether I want to start PCVue in the higher or lower version (V15.1, V15.2, etc.), and the start of the application must then be confirmed.

Martin's answers to the questions: PowerShell; interface = all three (background + log, notification-area icon, small status window); "stopped" = process missing OR "not responding" (each can be enabled); version window = click on a named button through UI Automation (title + button text in the settings).
