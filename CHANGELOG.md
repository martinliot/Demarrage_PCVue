# Version log

One line per version. A version = one commit + one git tag `vNNN`, pushed to `main`.

| Version | Date | Content |
|---|---|---|
| v000 | 2026-12-01 | Repository initialized and linked to GitHub, remote README retrieved, `.gitignore` (Reglages.psd1, Journal/). |
| v001 | 2026-12-01 | Documents (specifications, plan, conventions, AI instructions), settings (tracked template), PCVue and HDS monitoring, restart, log, launcher, autostart, test set with fake processes. |
| v002 | 2026-12-01 | Automatic confirmation of the version window (UI Automation, click on the named button); monitoring suspended during the restart; fake Yes/No window for the tests. |
| v003 | 2026-12-01 | Interface: notification icon (4 states), menu, status window, Pause / Resume; complete README with test procedure. |
| v003b | 2026-12-01 | HDS process known (`HDS.exe` of PcVue 15.2): default value `HDS` in the settings template; PLAN and README updated. |
| v004 | 2026-12-01 | HDS present but "No answer from HDS process" in the PCVue log = HDS stopped; the HDS is killed with PCVue before the restart (an HDS restarted alone does not reconnect, real test). |
| v005 | 2026-12-01 | Whole project translated to English: interface, log messages, settings keys, file and function names, docs. |
| v006 | 2026-12-01 | Real version window: "Open project" / "Ouvrir un projet", button "Start" / "Démarrer" (texts read in PcVue resources); Title and Button accept several texts, '&' ignored, dialog also searched under the PCVue windows; fake test window copies the real one. |
| v007 | 2026-12-01 | Standard install: the only `WAGABOX*.lnk` of the desktop (session or public) is used, none or several = error; PcVue version, process, log and version window texts deduced from the shortcut target (PcVue 15, 15.2, 16), texts read in all PcVue languages; new script `PCVue_Install.ps1`; settings `ShortcutFolders` / `ShortcutPattern` replace `Shortcut` / `Process` / `ProcessesToStop`. |
| v008 | 2026-12-02 | Anti-loop safeguard `PCVue.MaxRestartsPerHour`; invisible full simulation on a hidden desktop (`Tests\Run_Hidden_Simulation.ps1`, `Tests\Hidden_Scenario.ps1`); fixes found by it: version window button seen as a pane (BM_CLICK fallback), "already running" message written in the log folder of the settings. |
| v009 | 2026-12-02 | PCVue closed on purpose (exit message in its log, `PCVue.ExitMessages`) is no longer restarted: grey icon until PCVue runs again or icon > Resume; tested in the hidden simulation and on the real `Trace.log`. |
| v010 | 2026-12-02 | Project renamed "PCVue Watchdog" (repository `PCVue_Watchdog`, formerly `Demarrage_PCVue`); deployment and update procedure in the README. |
