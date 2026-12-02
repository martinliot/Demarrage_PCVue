# Plan — PCVue Watchdog (formerly "Démarrage PCVue")

Adapted copy of the plan validated on 2026-12-01. The decisions are dated here; the deviations noticed during the work are noted further down.

## Context
On a supervision PC, PCVue may stop or freeze, and the HDS may go down while PCVue is running. The application monitors, waits for a configurable delay, then restarts PCVue through its shortcut (project, station number... in the shortcut) and confirms the "start in the higher / lower version" window that sometimes appears. PCVue is not installed on the development PC: we test with fake processes; operation takes place on the supervision PC.

## Decisions (2026-12-01, Martin's answers)
- Technology: PowerShell 5.1 (native Windows, nothing to install) + native .NET (WinForms, UI Automation).
- Interface: all three — background + log, icon near the clock, small status window.
- "Stopped" = process missing OR "not responding" (each criterion can be enabled in the settings).
- Version window: click on a named button (window title + button text in the settings).
- Versioning in the GitHub repository `martinliot/PCVue_Watchdog` (named `Demarrage_PCVue` until v009; public, branch `main`). The real site values stay in `Settings.psd1`, not tracked; `Settings.example.psd1` is tracked. `Logs\` is excluded too.
- One step = one commit + one `vNNN` tag + one CHANGELOG line, pushed to `main` (the repository replaces zip archives).

## How it works
Every `Period_s` seconds:
1. PCVue missing or frozen for `PCVue.StopDelay_s` → restart.
2. PCVue present but HDS missing for `HDS.StopDelay_s` → stop PCVue, then restart.
0. PCVue is found from the only `WAGABOX*.lnk` shortcut of the desktop (`PCVue_Install.ps1`, re-read at each pass): process, version, `Trace.log`, version window texts. None or several = error, nothing is monitored or restarted.
3. Restart = forced stop of the PCVue process and the HDS, launch of the `.lnk` shortcut as is, then for `VersionDialog.MaxWait_s`: if a window whose title contains one of the titles read in PcVue (or `Title`) appears, click on its start button (UI Automation, InvokePattern). Then a grace period `StartupGrace_s` without monitoring.
4. Each event → dated line in `Logs\YYYY-MM-DD.log` + icon / window updated.

Autostart: shortcut in the Startup folder of the Windows session (`shell:startup`): native, visible, no administrator rights, and in the operator's session (required to launch a graphical application).

## Folder layout
```
PCVue Watchdog\
  README.md  SPECIFICATIONS.md  PLAN.md  CONVENTIONS.md  CHANGELOG.md  CLAUDE.md
  .gitignore                    Settings.psd1, Logs/, Tests/*.lnk, Tests/*.exe (+ old names Reglages.psd1, Journal/)
  Settings.example.psd1         tracked, commented template
  Settings.psd1                 real site values, not tracked
  Start_Watchdog.cmd            double-click
  Install_Autostart.cmd         creates / removes the shortcut in shell:startup
  scripts\  Watchdog.ps1  PCVue_Install.ps1  PCVue_Actions.ps1  Interface.ps1  Log.ps1
  Logs\                         one file per day
  Tests\                        simulation (fake PCVue, fake HDS, fake version window)
```

## Steps
- v000: `git init`, link to `origin`, retrieval of the remote README, `.gitignore`.
- v001: documents, settings, PCVue + HDS monitoring + restart + log, launcher, autostart installation.
- v002: automatic confirmation of the version window.
- v003: notification icon, status window, Pause.
- End: complete README, audit (script length, no hard-coded parameter), "PowerShell" section in the readability rules.

## Deviations from the validated plan (noticed during the work)
| Deviation | Reason |
|---|---|
| Fake processes = copies of `powershell.exe` (FakePCVue.exe, FakeHDS.exe, formerly FauxPCVue.exe, FauxHDS.exe) instead of Notepad / Paint | On Windows 11, Notepad reopens the user's tabs (including personal files) and Paint is a Store application that closes by itself: unusable as test processes. |
| One more script: `scripts\Log.ps1` (formerly `Journal.ps1`) | One responsibility per script: the log is neither the loop nor the actions. |
| Relative settings | A relative path in the settings (e.g. `Tests\...`) is read from the project folder. |

## Dated decisions
- 2026-12-01 — Real test (PcVue 15.2, project WAGABOXU5): HDS killed → PCVue restarted after 120 s, OK.
  HDS restarted alone: it runs (DCOM server `HDS.exe -Embedding`) but PCVue does not reconnect to it
  (`Trace.log`: "No answer from HDS process" every minute). Therefore: PCVue is always restarted, the HDS is also killed
  beforehand (`ProcessesToStop = @('sv32','HDS')`), and a present HDS counts as stopped if this message is
  recent (`MessageRecent_s`) and later than the PCVue start (v004).
- 2026-12-01 — Project translated to English (UI, logs, settings keys, file names) at Martin's request; old Reglages.psd1 and Journal\ kept untracked on disk.
- 2026-12-01 — WAGABOXU11 test: no "Open project" window on this PC (project format `CurrentFormat` 15200 in `.svproject` = PcVue 15.2 installed); the window appears on a machine whose PcVue version differs from the project. The click on the real window is still to be checked there.
- 2026-12-01 — Standard install (v007), Martin's answers: the shortcut is the only `WAGABOX*.lnk` on the session desktop or the public desktop; several or none = error, nothing restarted (no guess). The PcVue version (15, 15.2, 16) is deduced from the shortcut target: process = exe name, log = `Bin\Log Files\Trace.log`, version read from the exe. The version window texts are read in the language files of that PcVue (`svui.dll` + `<language>\svui.resources.dll`, keys `OpenProjectTitle` / `OpenProjectStartButton`, all languages) and the settings lists are added. Limit: .NET cannot load two files with the same name in one process, so if the shortcut moves to another PcVue version while the watchdog runs, the settings lists are used until the watchdog is restarted (warning in the log). Only PcVue 15.2 is installed on the development PC: 15.0 and 16 are not tested.
- 2026-12-02 — v008, at Martin's request ("finish all the tests and apply the fixes"):
  - Anti-loop safeguard `PCVue.MaxRestartsPerHour` (default 3, sliding hour, 0 = no limit; missing in old settings = no limit + warning). It counts PCVue and HDS restarts alike.
  - Tests without any window: the full simulation runs on a second Windows desktop that is never shown (`Tests\Run_Hidden_Simulation.ps1`). Processes started there, even through a `.lnk`, stay there (checked with a window-less probe).
  - Found by these tests: on that desktop UI Automation sees the WinForms buttons as "panes" without Invoke. Fix: a descendant whose window class contains "button" is accepted, and it is clicked by the `BM_CLICK` message when Invoke is missing (still no mouse or keyboard).
  - Found by these tests: the "already running" message of a 2nd instance went to the default `Logs` folder, not to the folder of its settings. Fix: the settings are read before the single-instance check.
  - The development PC now has a real `WAGABOX13 V15.lnk` (PcVue 15.2.11): the standard settings find it.
- 2026-12-02 — v009, Martin's request: the watchdog goes on hold when PCVue is closed on purpose. Martin chose "wait" (not "quit the watchdog"): grey icon, monitoring resumes alone when PCVue runs again, icon > Resume restarts it. Detection: on a normal exit PcVue writes "Exiting application ..." / "Sortie de l'application ..." in `Trace.log` (texts found in `Bin\msglib.resources` and `Bin\fr\msglib.resources`; a real exit on this PC logged the English text although the start was logged in French). Only a message later than the start of the PCVue seen running by the watchdog counts, so the exit of the previous session never blocks the start at logon. Limits: the "Exit" button of the "Open project" window probably counts as a voluntary close (not checked); other PcVue languages are added in `PCVue.ExitMessages`.
- 2026-12-02 — v010, Martin's request: English name "PCVue Watchdog" (repository `PCVue_Watchdog`, development folder "PCVue Watchdog", renamed by Martin); deployment and update procedure in the README (zip of a tag, Unblock, `C:\PCVue_Watchdog`). The mutex keeps its French name `Demarrage_PCVue_Surveillance` on purpose: an old and a new version never run together.

## To be provided by Martin from the supervision PC (not blocking, values go in the settings)
1. ~~Process names~~ — 2026-12-01: read in PcVue 15.2 (`...\PcVue 15\Bin`): PCVue = `sv32`, HDS = `HDS`
   (processes, no Windows service). The shortcuts launch `sv32.exe -s -b <PcVue folder> -station_number N -p <project>`.
2. ~~Shortcut path~~ — 2026-12-01: filled in `Settings.psd1` (not tracked) for the first test.
3. ~~Screenshot of the version window~~ — 2026-12-01: Martin's screenshot ("Open project", buttons "Start" / "Exit = 89"); French texts read in PcVue 15.2 resources (`Bin\fr\svui.resources.dll`): "Ouvrir un projet", "&Démarrer" / "&Quitter". The Exit button counts down and closes PCVue if nobody clicks. Title and Button are now lists (v006).

## Proposal (to be validated, not requested, NOT implemented)
- None at the moment. (The anti-loop safeguard was implemented in v008, see the dated decisions.)

## Verification (on this PC, without PCVue)
See the "Tests already done" section of the README.
