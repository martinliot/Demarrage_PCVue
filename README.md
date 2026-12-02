# PCVue Watchdog

PowerShell 5.1 watchdog for a PCVue supervision PC (project folder: "Démarrage PCVue").

## What it is for

- Finds PCVue on its own: the only shortcut whose name starts with `WAGABOX` on the desktop (session or public). Its target gives the PcVue folder, version (15, 15.2, 16...), process and log. No shortcut, or several: error, nothing is restarted.
- Monitors PCVue: process missing, or "not responding" (each criterion can be switched on or off). After a delay, it restarts PCVue's shortcut.
- Monitors the HDS, but only while PCVue is running. PCVue present and HDS missing (or a recent "No answer from HDS process" in PCVue's log) for a delay: PCVue and the HDS are stopped, then PCVue is restarted.
- Confirms, in place of the operator, the "Open project" window (project made with a higher / lower PcVue version): it clicks "Start". The title and button texts are read in the language files of the installed PcVue, plus the lists of the settings.
- PCVue closed on purpose by an operator (normal exit: PCVue writes "Exiting application" in its log): it is not restarted, the icon turns grey, monitoring resumes when PCVue runs again (or icon > Resume, which restarts it). A crash or a kill from the Task Manager writes nothing: PCVue is restarted.
- Anti-loop safeguard: at most `MaxRestartsPerHour` restarts per hour.
- Three ways to see it: in the background with a log, an icon near the clock, a small status window.

No site data is in the repository: the standard settings work on every machine; local changes go in `Settings.psd1` (not tracked).

## Step-by-step installation

1. Copy the project folder to the supervision PC.
2. Check that the desktop holds exactly ONE PCVue shortcut whose name starts with `WAGABOX` (e.g. `WAGABOXU11.lnk`).
3. Double-click `Start_Watchdog.cmd`: it creates `Settings.psd1` from `Settings.example.psd1` (nothing to fill in) and starts. An icon appears near the clock (possibly inside the "Show hidden icons" arrow).
4. Check the log `Logs\YYYY-MM-DD.log`: a line "PCVue found: shortcut ... (PcVue 15.2.11, project '...')". A red icon and "No shortcut" / "Several shortcuts" = fix the desktop (the watchdog re-reads it every few seconds).
5. Autostart at session logon: double-click `Install_Autostart.cmd` (creates a shortcut in the user's Startup folder). To remove it: `Install_Autostart.cmd remove`.
6. Tell the operators: closing PCVue normally (its menu or its window) puts the watchdog on hold (grey icon) until PCVue is started again. Icon > Pause is only needed for work where PCVue is killed or crashes on purpose.

## Common tasks (file `Settings.psd1`)

| I want to change | Setting |
|---|---|
| The delay before restart if PCVue is missing | `PCVue.StopDelay_s` |
| The delay before restart if the HDS is missing | `HDS.StopDelay_s` |
| Where the PCVue shortcut is searched, and its name | `PCVue.ShortcutFolders` (`Desktop`, `CommonDesktopDirectory` or folder paths), `PCVue.ShortcutPattern` (`WAGABOX*.lnk`) |
| The HDS process name | `HDS.Process` (PcVue 15: `HDS`; if it is `TO_FILL_IN`, the HDS is not monitored and the log says so) |
| Switch HDS monitoring on or off | `HDS.Enabled` |
| Detect an HDS that is present but no longer answers PCVue | `HDS.PCVueLog` (`Log Files\Trace.log`, relative to the PcVue Bin folder; empty = check disabled), `HDS.NoAnswerMessage`, `HDS.MessageRecent_s` |
| Whether a "not responding" PCVue counts as stopped | `PCVue.WatchNotResponding` |
| The PCVue log messages that mean "closed on purpose, do not restart" (empty list = always restart) | `PCVue.ExitMessages` |
| The maximum number of restarts per hour (anti-loop safeguard; beyond it: red icon, no restart until the oldest one is one hour old; 0 = no limit) | `PCVue.MaxRestartsPerHour` |
| The texts of the version window | Read in PcVue: `VersionDialog.ResourceFile` (`svui.dll`), `TitleKey`, `ButtonKey`; added texts: `VersionDialog.Title`, `VersionDialog.Button`; `VersionDialog.MaxWait_s` for how long it is watched |
| The grace delay after a restart | `PCVue.StartupGrace_s` |
| The time between two checks | `Watchdog.Period_s` |
| The log folder | `Watchdog.LogFolder` |
| How long logs are kept | `Watchdog.LogDaysKept` |

After a change: icon > Quit, then start `Start_Watchdog.cmd` again.

### Finding a process name

Only needed for the HDS (`HDS.Process`; the PCVue process comes from the shortcut). Open Task Manager (Ctrl+Shift+Esc), "Details" tab. The "Name" column gives the process name; write this name without `.exe` in the settings.

## The scripts

| File | Role |
|---|---|
| `Start_Watchdog.cmd` | Starts the watchdog in the background; creates `Settings.psd1` if missing. |
| `Install_Autostart.cmd` | Adds (or removes, with `remove`) the autostart. |
| `Settings.example.psd1` | Commented settings template (tracked). |
| `scripts\Watchdog.ps1` | Main program: timer, decisions, single instance. Option `-Settings <path>`. |
| `scripts\PCVue_Install.ps1` | Finds the WAGABOX* shortcut and deduces PcVue folder, version, process, log and version window texts. |
| `scripts\PCVue_Actions.ps1` | Test, stop and restart PCVue; click the version window (UI Automation). |
| `scripts\Interface.ps1` | Notification icon, menu, status window. |
| `scripts\Log.ps1` | Writing the log `Logs\YYYY-MM-DD.log` and purging old ones. |
| `Tests\Settings.test.psd1` | Settings with short delays for the tests. |
| `Tests\Run_Hidden_Simulation.ps1` | Runs `Hidden_Scenario.ps1` on a hidden Windows desktop: full test without any window on the screen. |
| `Tests\Hidden_Scenario.ps1` | The scenario: real watchdog, fake PCVue, fake HDS, version window, anti-loop, single instance; result in `Tests\Logs\Simulation_result.txt`. |
| `Tests\Prepare_Tests.ps1` | Creates fake processes (copies of powershell.exe) and the test shortcut. |
| `Tests\Fake_Process.ps1` | Fake PCVue window; `-FreezeAfter_s` simulates "not responding". |
| `Tests\Fake_Version_Dialog.ps1` | Copy of the "Open project" version window (Start / Exit), then fake PCVue. |

Documents: `SPECIFICATIONS.md`, `PLAN.md`, `CONVENTIONS.md`, `CHANGELOG.md`, `CLAUDE.md`.

## Invisible test (no window, the PC stays usable)

`powershell -ExecutionPolicy Bypass -File Tests\Run_Hidden_Simulation.ps1` (about 4 minutes). Everything runs on a second Windows desktop that is never shown: watchdog, fake PCVue, fake HDS, "Open project" window. It prints one OK / FAIL line per check (also in `Tests\Logs\Simulation_result.txt`). Checks: restart of a missing, killed or frozen PCVue, no restart of a PCVue closed on purpose and resume when it is started again, "Start" clicked in the version window, missing HDS, two WAGABOX shortcuts, anti-loop limit, single instance. Not covered: the icon and the status window (no taskbar on that desktop).

## Visible test on this PC (step-by-step procedure, to be run by Martin)

These tests open windows and drive buttons: do them when the PC is free. They do not use the real PCVue. Mostly useful for the icon, the status window and Pause.

1. Open PowerShell in the project folder and run `Tests\Prepare_Tests.ps1` (creates `FakePCVue.exe`, `FakeHDS.exe`, `WAGABOX_FakePCVue_test.lnk`, not tracked).
2. Start the test watchdog: `powershell -ExecutionPolicy Bypass -File scripts\Watchdog.ps1 -Settings Tests\Settings.test.psd1`.
3. Start the fake PCVue: double-click `Tests\WAGABOX_FakePCVue_test.lnk`. Click "Start" in the version window, or leave it (step 6).
4. Restart after a stop: close the "Fake PCVue" window. Wait about 8 s. In `Tests\Logs\`, the log must show "PCVue: Stopped...", "Restarting PCVue", "Shortcut launched".
5. HDS: run `Tests\FakeHDS.exe -NoProfile -Command "Start-Sleep 600"`, then close it while PCVue is running: "HDS missing while PCVue is running", then PCVue is restarted.
6. Version window: after a restart, the "Open project" window must be confirmed on its own. Log: "Version window confirmed: button 'Start' clicked". The file `%TEMP%\FakeVersion_answer.txt` contains "OK".
7. Pause: icon > Pause, close the fake PCVue: no restart while the pause lasts. "Resume" restarts the monitoring.
8. Closed on purpose: add the line `2026/12/02,12:00:00.000,0,T,,0,,155,SV,Exiting application ...` (with the current date and time) to `Tests\Logs\FakeTrace.txt`, then close the fake PCVue: grey icon, no restart. Icon > Resume: the fake PCVue is restarted.
8. Icon and window: double-clicking the icon opens the status window; closing it hides it; icon > Quit removes the icon.
9. Single instance: run the command of step 2 again while the first one runs: the log notes "A watchdog is already running".
10. Cleanup: Quit, close the fake processes, delete `Tests\Logs`.

## Tests already done (development PC)

See CHANGELOG.md and PLAN.md. Results taken from the log: restart after a stop, restart on missing HDS, freeze ("Not responding"), version window confirmation, pause without restart, opening of the status window, single instance, log purge, "HDS not configured" message. The context menu was tried off-screen (code only, without a window).

2026-12-02 (v009): the invisible test passes entirely (all the checks above). The voluntary-close detection was also checked on the real `Trace.log` of this PC (a real exit of PcVue 15.2). The standard settings find the real `WAGABOX13 V15.lnk` of this PC (PcVue 15.2.11, process sv32, version window texts read in 11 languages). Not tested on this PC: the icon and Pause since v005 (visible procedure above), PcVue 15.0 and 16 (not installed), the real PcVue "Open project" window (it only appears on a machine whose PcVue version differs from the project).
