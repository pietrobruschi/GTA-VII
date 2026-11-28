$ErrorActionPreference = 'Stop'
if (-not $env:GODOT_BIN) { throw 'Set GODOT_BIN to the Godot 4.7.2 standard executable.' }
$TaskRoot = (Resolve-Path "$PSScriptRoot/../..").Path
$TaskTemplates = "$env:APPDATA/Godot/export_templates/4.7.2.stable"
if (-not (Test-Path "$TaskTemplates/windows_release_x86_64.exe")) { throw "Install matching 4.7.2.stable templates under $TaskTemplates" }
New-Item -ItemType Directory -Force "$TaskRoot/exports/windows" | Out-Null
& $env:GODOT_BIN --headless --path "$TaskRoot/game" --export-release Windows "$TaskRoot/exports/windows/GrandThesisAuto.exe"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item "$TaskRoot/tools/build/LAUNCH.txt" "$TaskRoot/exports/windows/LAUNCH.txt"
Copy-Item "$TaskRoot/docs/ASSET_LICENSES.md" "$TaskRoot/exports/windows/ASSET_LICENSES.md"
Copy-Item "$TaskRoot/geodata/README.md" "$TaskRoot/exports/windows/GEOGRAPHY.md"
Write-Host 'Export complete. Validate offline outside the repository before delivery.'
