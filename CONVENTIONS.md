# Conventions

Les règles de lisibilité de Martin s'appliquent : `REGLES_PROJET_LISIBLE.md`
(principes §1, scripts §8, budgets §9, check-list §10, travail avec l'IA §11 ; section « PowerShell » en fin de fichier).
Ce fichier appartient à Martin et n'est pas dans le dépôt public : l'essentiel est repris ci-dessous.

## Principes appliqués ici
- Outil natif d'abord : Windows (minuterie, icône, UI Automation, raccourcis `.lnk`), pas de module externe.
- Une chose, un endroit : tous les paramètres dans `Reglages.psd1`, rien en dur dans les scripts.
- Un script = une responsabilité, 300 lignes au plus, commenté en français, avec un en-tête qui dit son rôle.
- Noms qui disent ce que c'est ; fonctions en français (`Relancer-PCVue`, `Get-EtatProcessus`).
- Documentation courte : README (où et comment), PLAN (décisions datées), CHANGELOG (une ligne par version).
- Chaque étape = un commit + une étiquette `vNNN` + une ligne de CHANGELOG, poussés sur `main`.

## Particularités PowerShell 5.1
- Les fichiers `.ps1` et `.psd1` contenant des accents sont enregistrés en **UTF-8 avec BOM** : sans BOM, Windows PowerShell 5.1 les lit en ANSI et casse les accents. Les `.cmd` sont en **ASCII** (pas d'accent, fins de ligne CRLF) ; les `.md` en UTF-8 sans BOM.
- Les réglages sont lus par `Import-PowerShellDataFile` : données seulement (texte, nombres, `$true`, `$false`, tableaux, tables). Pas de variable ni de calcul.
- Un paramètre de script et une variable `$Script:` de même nom sont **la même variable** : le paramètre `-Reglages` (chemin) et les réglages lus (`$Script:Config`) ont donc des noms différents.
- Une boucle de surveillance avec icône = une minuterie WinForms (`System.Windows.Forms.Timer`) dans un seul fil : pas de tâche de fond à synchroniser.
- Données publiques : aucune vraie valeur de site, aucun chemin personnel, aucune adresse mail dans le dépôt.
