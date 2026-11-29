param([ValidateSet('web','android')][string]$Target='web')
. "$PSScriptRoot\Runtime.ps1"
$FlutterExe = Find-Flutter
Set-ProjectCaches
Push-Location (Join-Path $ProjectRoot 'mobile')
try {
    if ($Target -eq 'web') {
        Write-Host 'Open http://127.0.0.1:8080 after Flutter finishes compiling. Keep the backend running.'
        & $FlutterExe run -d web-server --web-hostname 127.0.0.1 --web-port 8080 --dart-define=API_URL=http://127.0.0.1:8000
    } else {
        Write-Host 'Choose an Android emulator when prompted. API uses emulator host address 10.0.2.2.'
        & $FlutterExe run --dart-define=API_URL=http://10.0.2.2:8000
    }
    if ($LASTEXITCODE -ne 0) { throw 'Flutter launch failed.' }
} finally { Pop-Location }
