# Journal.ps1 - Écrit le journal du jour (Journal\AAAA-MM-JJ.log) et purge les vieux fichiers.
# Fichier chargé par Surveillance.ps1 (point-source) ; il lit les variables de ce script :
#   $Script:DossierJournal   dossier des journaux (chemin complet)
#   $Script:JoursGardes      nombre de jours de journaux conservés

# Renvoie le chemin du fichier du jour, en créant le dossier si besoin.
function Get-CheminJournal {
    if (-not (Test-Path -LiteralPath $Script:DossierJournal)) {
        New-Item -ItemType Directory -Path $Script:DossierJournal -Force | Out-Null
    }
    Join-Path $Script:DossierJournal ((Get-Date -Format 'yyyy-MM-dd') + '.log')
}

# Ajoute une ligne datée au journal du jour. Niveau : INFO, ATTENTION ou ERREUR.
# Une erreur d'écriture (fichier verrouillé...) ne doit jamais arrêter la surveillance.
function Ecrire-Journal {
    param([string]$Message, [string]$Niveau = 'INFO')
    $ligne = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Niveau, $Message
    try { Add-Content -LiteralPath (Get-CheminJournal) -Value $ligne -Encoding UTF8 } catch { }
}

# Supprime les journaux plus vieux que $Script:JoursGardes jours.
function Purger-Journal {
    if (-not (Test-Path -LiteralPath $Script:DossierJournal)) { return }
    $limite = (Get-Date).AddDays(-$Script:JoursGardes)
    Get-ChildItem -LiteralPath $Script:DossierJournal -Filter '*.log' |
        Where-Object { $_.LastWriteTime -lt $limite } |
        ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Force
            Ecrire-Journal "Journal purgé : $($_.Name)"
        }
}
