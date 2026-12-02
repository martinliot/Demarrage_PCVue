# Instructions for the AI assistant

Project: PowerShell 5.1 watchdog for PCVue (see README.md). Language of code, user interface, logs, settings and docs: English. The assistant still talks to Martin in French.

1. Read first SPECIFICATIONS.md, PLAN.md, CONVENTIONS.md, then the rules: `REGLES_PROJET_LISIBLE.md` (Martin's file, outside the repository, in French: §1, §8–§11 and the "PowerShell" section).
2. Propose a plan before modifying; record dated decisions in PLAN.md. Do not invent a function that was not requested: a useful idea goes in PLAN.md as a proposal (e.g. anti-loop safeguard, not validated, not coded).
3. No hard-coded parameter in `scripts\`: everything comes from `Settings.psd1`. A new parameter = one commented line in `Settings.example.psd1` + one line in the README.
4. One script = one responsibility, 300 lines at most, commented in English. Update the README script list whenever one is added.
5. Encoding: `.ps1` / `.psd1` in UTF-8 with BOM; `.cmd` in ASCII CRLF. Check the BOM after each write.
6. Public repository: never commit `Settings.psd1`, `Reglages.psd1` (old name), `Logs\`, `Journal\` (old name), real site data, a personal path or an email address.
7. Test for real with the simulation (`Tests\`): fake PCVue, fake HDS, fake version window, without any window on Martin's screen: `Tests\Run_Hidden_Simulation.ps1` (hidden desktop). Only kill the test processes (`FakePCVue`, `FakeHDS`).
8. Each step: commit message in English (the history so far is in French) + annotated `vNNN` tag + CHANGELOG line + `git push origin main --tags`. Never force push.
9. Do not run `Install_Autostart.cmd` on the development PC without Martin's request.
