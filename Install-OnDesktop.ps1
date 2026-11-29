$ErrorActionPreference = 'Stop'
$DesktopDirectory = [Environment]::GetFolderPath('Desktop')
if (-not $DesktopDirectory) { throw 'Windows Desktop path is unavailable.' }
$DesktopProject = Join-Path $DesktopDirectory 'SympCare-FYP'
if (Test-Path -LiteralPath $DesktopProject) { throw 'Desktop/SympCare-FYP already exists. Nothing was overwritten.' }
New-Item -ItemType Directory -Path $DesktopProject | Out-Null
Get-ChildItem -LiteralPath $PSScriptRoot -Force | Where-Object { $_.Name -notin @('.local-cache','.pytest_cache','__pycache__') } | Copy-Item -Destination $DesktopProject -Recurse
Write-Host "Project copied to $DesktopProject"
Write-Host 'Open this folder in VS Code. Read README.md for setup and the verified status.'
