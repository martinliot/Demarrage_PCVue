# Log.ps1 - Writes the daily log (Logs\YYYY-MM-DD.log) and purges old files.
# File loaded by Watchdog.ps1 (dot-sourced); it reads variables of that script:
#   $Script:LogFolder   log folder (full path)
#   $Script:DaysKept    number of days of logs kept

# Returns the path of today's file, creating the folder if needed.
function Get-LogPath {
    if (-not (Test-Path -LiteralPath $Script:LogFolder)) {
        New-Item -ItemType Directory -Path $Script:LogFolder -Force | Out-Null
    }
    Join-Path $Script:LogFolder ((Get-Date -Format 'yyyy-MM-dd') + '.log')
}

# Appends a dated line to today's log. Level: INFO, WARNING or ERROR.
# A write error (locked file...) must never stop the watchdog.
function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    try { Add-Content -LiteralPath (Get-LogPath) -Value $line -Encoding UTF8 } catch { }
}

# Deletes logs older than $Script:DaysKept days.
function Remove-OldLog {
    if (-not (Test-Path -LiteralPath $Script:LogFolder)) { return }
    $limit = (Get-Date).AddDays(-$Script:DaysKept)
    Get-ChildItem -LiteralPath $Script:LogFolder -Filter '*.log' |
        Where-Object { $_.LastWriteTime -lt $limit } |
        ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Force
            Write-Log "Log purged: $($_.Name)"
        }
}
