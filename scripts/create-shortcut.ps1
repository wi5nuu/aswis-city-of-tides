$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path (Join-Path $PSScriptRoot '../Release/ViceReality/ViceReality.exe')).Path
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $desktop 'Vice Reality.lnk'))
$shortcut.TargetPath = $exe
$shortcut.WorkingDirectory = Split-Path $exe
$shortcut.Description = 'Project Vice Reality - Tideglass Harbor'
$shortcut.Save()
