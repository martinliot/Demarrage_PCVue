# PCVue_Install.ps1 - Finds the PCVue shortcut on the desktop and deduces everything else from it,
# so that the same settings work on every machine and every PcVue version (15, 15.2, 16...):
#   shortcut   the only file matching PCVue.ShortcutPattern in PCVue.ShortcutFolders
#   executable the shortcut target (e.g. C:\ARC Informatique\PcVue 15\Bin\sv32.exe)
#   process    the executable name without .exe (e.g. sv32)
#   version    read from the executable (e.g. 15.2.11)
#   PcVue log  HDS.PCVueLog, relative to the executable folder (e.g. Log Files\Trace.log)
#   texts      title and button of the "Open project" window, read in the language files of
#              this PcVue (all languages), plus the VersionDialog lists of the settings
# File loaded by Watchdog.ps1 (dot-sourced). Uses $Script:Config, Write-Log, Resolve-ProjectPath.

$Script:Shell = New-Object -ComObject WScript.Shell
$Script:DialogTextCache = @{}
$Script:Install = @{ Error = 'PCVue installation not read yet' }
$Script:InstallKey = ''

# A folder of PCVue.ShortcutFolders: a Windows special folder name ('Desktop' = desktop of the
# session, even when redirected to OneDrive; 'CommonDesktopDirectory' = public desktop) or a path.
function Get-ShortcutFolder {
    param([string]$Name)
    if ([Enum]::GetNames([Environment+SpecialFolder]) -contains $Name) { return [Environment]::GetFolderPath($Name) }
    return Resolve-ProjectPath $Name
}

# Returns the full paths of the shortcuts matching $Pattern in $Folders (no duplicates).
function Find-PCVueShortcut {
    param([string[]]$Folders, [string]$Pattern)
    $found = foreach ($name in $Folders) {
        $folder = Get-ShortcutFolder $name
        if ($folder -and (Test-Path -LiteralPath $folder)) {
            Get-ChildItem -LiteralPath $folder -Filter $Pattern -File -ErrorAction SilentlyContinue
        }
    }
    return @($found | ForEach-Object { $_.FullName } | Sort-Object -Unique)
}

# Reads the "Open project" title and start button in the language files of the PcVue installed in
# $BinFolder (VersionDialog.ResourceFile and its translations <language>\<name>.resources.dll),
# then adds the VersionDialog.Title / Button lists of the settings. Result cached per folder.
function Get-PCVueDialogText {
    param([string]$BinFolder)
    if ($Script:DialogTextCache.ContainsKey($BinFolder)) { return $Script:DialogTextCache[$BinFolder] }
    $vd = $Script:Config.VersionDialog
    $titles = New-Object System.Collections.ArrayList
    $buttons = New-Object System.Collections.ArrayList
    if ($vd.ResourceFile) {
        $satellite = [System.IO.Path]::ChangeExtension($vd.ResourceFile, 'resources.dll')
        $files = @(Join-Path $BinFolder $vd.ResourceFile) +
            @(Get-ChildItem -LiteralPath $BinFolder -Directory -ErrorAction SilentlyContinue |
              ForEach-Object { Join-Path $_.FullName $satellite })
        $failed = 0; $firstError = ''
        foreach ($file in $files) {
            if (-not (Test-Path -LiteralPath $file)) { continue }
            try {
                # Loaded from memory, for reading only: the PcVue file stays free (updates still possible).
                $asm = [System.Reflection.Assembly]::ReflectionOnlyLoad([System.IO.File]::ReadAllBytes($file))
                foreach ($res in @($asm.GetManifestResourceNames()) -like '*.resources') {
                    $reader = New-Object System.Resources.ResourceReader($asm.GetManifestResourceStream($res))
                    try {
                        $entry = $reader.GetEnumerator()
                        while ($entry.MoveNext()) {
                            if ($entry.Key -eq $vd.TitleKey)  { [void]$titles.Add([string]$entry.Value) }
                            if ($entry.Key -eq $vd.ButtonKey) { [void]$buttons.Add(([string]$entry.Value).Replace('&', '')) }
                        }
                    } finally { $reader.Close() }
                }
            } catch {
                $failed++
                $e = $_.Exception; if ($e.InnerException) { $e = $e.InnerException }
                if (-not $firstError) { $firstError = "$file : $($e.Message)" }
            }
        }
        # .NET cannot load twice files of the same name in one process: if the shortcut moves to
        # another PcVue version while the watchdog runs, restart the watchdog to read its texts.
        if ($failed) {
            Write-Log ("Cannot read the PcVue texts in $failed file(s) (first: $firstError). The settings " +
                'lists are used; if the PcVue version changed, restart the watchdog.') 'WARNING'
        }
    }
    $fromPcVue = $titles.Count
    foreach ($t in @($vd.Title))  { [void]$titles.Add($t) }
    foreach ($b in @($vd.Button)) { [void]$buttons.Add($b) }
    $texts = @{
        Titles    = @($titles | Where-Object { $_ } | Select-Object -Unique)
        Buttons   = @($buttons | Where-Object { $_ } | Select-Object -Unique)
        FromPcVue = $fromPcVue
    }
    $Script:DialogTextCache[$BinFolder] = $texts
    return $texts
}

# Returns the PCVue installation deduced from the shortcut, or @{ Error = '...' }.
# Zero or several shortcuts = error: nothing is restarted, a human must leave exactly one.
function Get-PCVueInstall {
    $pc = $Script:Config.PCVue
    $folders = @($pc.ShortcutFolders)
    # @(): a single result must stay a list ($found[0] = the path, not its first letter).
    $found = @(Find-PCVueShortcut $folders $pc.ShortcutPattern)
    if ($found.Count -eq 0) {
        return @{ Error = "No shortcut '$($pc.ShortcutPattern)' found in: $(($folders | ForEach-Object { Get-ShortcutFolder $_ }) -join ' ; ')" }
    }
    if ($found.Count -gt 1) {
        return @{ Error = "Several shortcuts '$($pc.ShortcutPattern)' found, keep only one: $($found -join ' ; ')" }
    }
    $shortcut = $found[0]
    $lnk = $Script:Shell.CreateShortcut($shortcut)
    $exe = $lnk.TargetPath
    if (-not $exe -or -not (Test-Path -LiteralPath $exe)) {
        return @{ Error = "The target of the shortcut $shortcut does not exist: '$exe'" }
    }
    $bin = Split-Path -Parent $exe
    $log = $Script:Config.HDS.PCVueLog
    if ($log -and -not [System.IO.Path]::IsPathRooted($log)) { $log = Join-Path $bin $log }
    $project = if ($lnk.Arguments -match '-p\s+"([^"]+)"') { $Matches[1] } else { '?' }
    $texts = Get-PCVueDialogText $bin
    return @{
        Error    = ''
        Shortcut = $shortcut
        Exe      = $exe
        Process  = [System.IO.Path]::GetFileNameWithoutExtension($exe)
        Version  = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion
        Project  = $project
        PCVueLog = $log
        Titles   = $texts.Titles
        Buttons  = $texts.Buttons
        TextsFromPcVue = $texts.FromPcVue
    }
}

# Re-reads the installation (called at each pass: a shortcut changed on the desktop is taken into
# account without restarting the watchdog) and writes in the log only what changed.
function Update-PCVueInstall {
    $i = Get-PCVueInstall
    $key = if ($i.Error) { $i.Error } else { "$($i.Shortcut)|$($i.Exe)|$($i.Version)" }
    if ($key -ne $Script:InstallKey) {
        $Script:InstallKey = $key
        if ($i.Error) {
            Write-Log "$($i.Error). Nothing is monitored or restarted." 'ERROR'
        } else {
            Write-Log ("PCVue found: shortcut $($i.Shortcut) -> $($i.Exe) (PcVue $($i.Version), project '$($i.Project)', process '$($i.Process)')")
            Write-Log ("Version window: title '$($i.Titles -join "' / '")', button '$($i.Buttons -join "' / '")' " +
                "($($i.TextsFromPcVue) title(s) read in this PcVue)")
        }
    }
    $Script:Install = $i
    $Script:State.Install = if ($i.Error) { 'shortcut problem' } else { "PcVue $($i.Version), $(Split-Path -Leaf $i.Shortcut)" }
}
