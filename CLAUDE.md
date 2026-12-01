# Consignes pour l'assistant IA

Projet : chien de garde PowerShell 5.1 pour PCVue (voir README.md). Langue de tout : français.

1. Lire d'abord SPECIFICATIONS.md, PLAN.md, CONVENTIONS.md, puis les règles : `REGLES_PROJET_LISIBLE.md` (fichier de Martin, hors dépôt : §1, §8–§11 et section « PowerShell »).
2. Proposer un plan avant de modifier ; noter les décisions datées dans PLAN.md. Ne pas inventer de fonction non demandée : une idée utile va dans PLAN.md comme proposition (ex. garde-fou anti-boucle, non validé, non codé).
3. Aucun paramètre en dur dans `scripts\` : tout vient de `Reglages.psd1`. Un nouveau paramètre = une ligne commentée dans `Reglages.exemple.psd1` + une ligne dans le README.
4. Un script = une responsabilité, 300 lignes au plus, commenté en français. Mettre à jour la liste des scripts du README à chaque ajout.
5. Encodage : `.ps1` / `.psd1` en UTF-8 avec BOM ; `.cmd` en ASCII CRLF. Vérifier le BOM après chaque écriture.
6. Dépôt public : ne jamais committer `Reglages.psd1`, `Journal\`, de vraies données de site, un chemin personnel ou une adresse mail.
7. Tester pour de vrai avec la simulation (`Tests\`) : faux PCVue, faux HDS, fausse fenêtre de version. Ne tuer que les processus de test (`FauxPCVue`, `FauxHDS`, `FauxVersion`).
8. Chaque étape : commit en français + étiquette annotée `vNNN` + ligne CHANGELOG + `git push origin main --tags`. Jamais de force push.
9. Ne pas lancer `Installer_Demarrage_Auto.cmd` sur le PC de développement sans demande de Martin.
