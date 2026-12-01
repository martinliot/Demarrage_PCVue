# Conventions

Martin's readability rules apply: `REGLES_PROJET_LISIBLE.md`
(principles §1, scripts §8, budgets §9, checklist §10, working with the AI §11; "PowerShell" section at the end of the file).
This file belongs to Martin and is not in the public repository: the essentials are repeated below.

## Principles applied here
- Native tool first: Windows (timer, icon, UI Automation, `.lnk` shortcuts), no external module.
- One thing, one place: all parameters in `Settings.psd1`, nothing hard-coded in the scripts.
- One script = one responsibility, 300 lines at most, commented in English, with a header that states its role.
- Names that say what the thing is; functions with English Verb-Noun names (`Restart-PCVue`, `Get-ProcessState`).
- Short documentation: README (where and how), PLAN (dated decisions), CHANGELOG (one line per version).
- Each step = one commit + one `vNNN` tag + one CHANGELOG line, pushed to `main`.

## PowerShell 5.1 specifics
- `.ps1` and `.psd1` files containing accents are saved as **UTF-8 with BOM**: without a BOM, Windows PowerShell 5.1 reads them as ANSI and breaks the accents (the project's own files are now in English, but paths and user text may still contain accents). `.cmd` files are **ASCII** (no accents, CRLF line endings); `.md` files are UTF-8 without BOM.
- The settings are read by `Import-PowerShellDataFile`: data only (text, numbers, `$true`, `$false`, arrays, tables). No variable, no calculation.
- A script parameter and a `$Script:` variable of the same name are **the same variable**: the `-Settings` parameter (path) and the settings read (`$Script:Config`) therefore have different names.
- A monitoring loop with an icon = one WinForms timer (`System.Windows.Forms.Timer`) in a single thread: no background task to synchronize.
- Public data: no real site value, no personal path, no email address in the repository.
