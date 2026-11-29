param([Parameter(Mandatory=$true)][string]$ConfigPath)
. "$PSScriptRoot\Runtime.ps1"
$FirebaseConfig=Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
if (-not $FirebaseConfig.project_id -or -not $FirebaseConfig.web_api_key) { throw 'Firebase project ID and web API key are required.' }
if (-not (Test-Path -LiteralPath $FirebaseConfig.credentials_file)) { throw 'Authorized local service-account file was not found.' }
$env:SYMPC_STORAGE='firebase'
$env:SYMPC_FIREBASE_PROJECT_ID=$FirebaseConfig.project_id
$env:SYMPC_FIREBASE_WEB_API_KEY=$FirebaseConfig.web_api_key
$env:GOOGLE_APPLICATION_CREDENTIALS=$FirebaseConfig.credentials_file
Write-Host 'Firebase mode enabled in this terminal. No automatic SQLite fallback. Run Setup/Start-Backend.ps1 here.'
