# PCVue Watchdog

PowerShell 5.1 watchdog for a PCVue supervision PC (project folder: "Démarrage PCVue").

## What it is for

- Monitors PCVue: process missing, or "not responding" (each criterion can be switched on or off). After a delay, it restarts PCVue's shortcut.
- Monitors the HDS, but only while PCVue is running. PCVue present and HDS missing (or a recent "No answer from HDS process" in PCVue's log) for a delay: PCVue and the HDS are stopped, then PCVue is restarted.
- Confirms, in place of the operator, the "higher / lower version" window: it clicks the chosen button in the window whose title is set in the settings.
- Three ways to see it: in the background with a log, an icon near the clock, a small status window.

No site data is in the repository: everything is set in `Settings.psd1` (not tracked).

## Step-by-step installation

1. Copy the project folder to the supervision PC.
2. Double-click `Start_Watchdog.cmd` once: it creates `Settings.psd1` from `Settings.example.psd1`. Then close the watchdog (icon > Quit).
3. Open `Settings.psd1` in Notepad and fill in at least: `PCVue.Shortcut` (path of PCVue's .lnk shortcut) and `HDS.Process` (see below). Save.
4. Double-click `Start_Watchdog.cmd`. An icon appears near the clock (possibly inside the "Show hidden icons" arrow).
5. Autostart at session logon: double-click `Install_Autostart.cmd` (creates a shortcut in the user's Startup folder). To remove it: `Install_Autostart.cmd remove`.

## Common tasks (file `Settings.psd1`)

| I want to change | Setting |
|---|---|
| The delay before restart if PCVue is missing | `PCVue.StopDelay_s` |
| The delay before restart if the HDS is missing | `HDS.StopDelay_s` |
| The shortcut that restarts PCVue | `PCVue.Shortcut` |
| The PCVue process name | `PCVue.Process` (PcVue 15: `sv32`) |
| The HDS process name | `HDS.Process` (PcVue 15: `HDS`; if it is `TO_FILL_IN`, the HDS is not monitored and the log says so) |
| Switch HDS monitoring on or off | `HDS.Enabled` |
| Detect an HDS that is present but no longer answers PCVue | `HDS.PCVueLog` (PCVue's `Trace.log`; empty = check disabled), `HDS.NoAnswerMessage`, `HDS.MessageRecent_s` |
| The processes killed before a restart | `PCVue.ProcessesToStop` (PCVue and the HDS: an HDS left alone does not reconnect) |
| Whether a "not responding" PCVue counts as stopped | `PCVue.WatchNotResponding` |
| The texts of the version window ("Open project" / "Ouvrir un projet", button "Start" / "Démarrer") | `VersionDialog.Title`, `VersionDialog.Button` (lists: one text per PCVue language); `VersionDialog.MaxWait_s` for how long it is watched |
| The grace delay after a restart | `PCVue.StartupGrace_s` |
| The time between two checks | `Watchdog.Period_s` |
| The log folder | `Watchdog.LogFolder` |
| How long logs are kept | `Watchdog.LogDaysKept` |

After a change: icon > Quit, then start `Start_Watchdog.cmd` again.

### Finding a process name

Open Task Manager (Ctrl+Shift+Esc), "Details" tab. The "Name" column gives the process name; write this name without `.exe` in the settings.

## The scripts

| File | Role |
|---|---|
| `Start_Watchdog.cmd` | Starts the watchdog in the background; creates `Settings.psd1` if missing. |
| `Install_Autostart.cmd` | Adds (or removes, with `remove`) the autostart. |
| `Settings.example.psd1` | Commented settings template (tracked). |
| `scripts\Watchdog.ps1` | Main program: timer, decisions, single instance. Option `-Settings <path>`. |
| `scripts\PCVue_Actions.ps1` | Test, stop and restart PCVue; click the version window (UI Automation). |
| `scripts\Interface.ps1` | Notification icon, menu, status window. |
| `scripts\Log.ps1` | Writing the log `Logs\YYYY-MM-DD.log` and purging old ones. |
| `Tests\Settings.test.psd1` | Settings with short delays for the tests. |
| `Tests\Prepare_Tests.ps1` | Creates fake processes (copies of powershell.exe) and the test shortcut. |
| `Tests\Fake_Process.ps1` | Fake PCVue window; `-FreezeAfter_s` simulates "not responding". |
| `Tests\Fake_Version_Dialog.ps1` | Copy of the "Open project" version window (Start / Exit), then fake PCVue. |

Documents: `SPECIFICATIONS.md`, `PLAN.md`, `CONVENTIONS.md`, `CHANGELOG.md`, `CLAUDE.md`.

## Test on this PC (step-by-step procedure, to be run by Martin)

These tests open windows and drive buttons: do them when the PC is free. They do not use the real PCVue.

1. Open PowerShell in the project folder and run `Tests\Prepare_Tests.ps1` (creates `FakePCVue.exe`, `FakeHDS.exe`, `FakePCVue_test.lnk`, not tracked).
2. Start the test watchdog: `powershell -ExecutionPolicy Bypass -File scripts\Watchdog.ps1 -Settings Tests\Settings.test.psd1`.
3. Start the fake PCVue: double-click `Tests\FakePCVue_test.lnk`. Click "Start" in the version window, or leave it (step 6).
4. Restart after a stop: close the "Fake PCVue" window. Wait about 8 s. In `Tests\Logs\`, the log must show "PCVue: Stopped...", "Restarting PCVue", "Shortcut launched".
5. HDS: run `Tests\FakeHDS.exe -NoProfile -Command "Start-Sleep 600"`, then close it while PCVue is running: "HDS missing while PCVue is running", then PCVue is restarted.
6. Version window: after a restart, the "Open project" window must be confirmed on its own. Log: "Version window confirmed: button 'Start' clicked". The file `%TEMP%\FakeVersion_answer.txt` contains "OK".
7. Pause: icon > Pause, close the fake PCVue: no restart while the pause lasts. "Resume" restarts the monitoring.
8. Icon and window: double-clicking the icon opens the status window; closing it hides it; icon > Quit removes the icon.
9. Single instance: run the command of step 2 again while the first one runs: the log notes "A watchdog is already running".
10. Cleanup: Quit, close the fake processes, delete `Tests\Logs`.

## Tests already done (development PC)

See CHANGELOG.md and PLAN.md. Results taken from the log: restart after a stop, restart on missing HDS, freeze ("Not responding"), version window confirmation, pause without restart, opening of the status window, single instance, log purge, "HDS not configured" message. The context menu was tried off-screen (code only, without a window).

These tests were done with the French version of the project; the translation to English (v005) was checked only invisibly (syntax, settings keys, functions on simulated values). Run the procedure above once to confirm the real behaviour.
