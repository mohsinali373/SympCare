. "$PSScriptRoot\Runtime.ps1"
$env:SYMPC_STORAGE='sqlite'
$PythonExe=Find-Python
& $PythonExe (Join-Path $ProjectRoot 'backend\preflight.py') --loopback --flutter-network
if ($LASTEXITCODE -ne 0) { throw 'Host permissions/network are still blocked. No successful setup is claimed. See the exact preflight failure above.' }
& "$PSScriptRoot\Setup-Backend.ps1"
& "$PSScriptRoot\Test-Backend.ps1" -IncludeHttp
& "$PSScriptRoot\Setup-Mobile.ps1"
$FlutterExe=Find-Flutter
Push-Location (Join-Path $ProjectRoot 'mobile')
try {
    & $FlutterExe build web --release --dart-define=API_URL=http://127.0.0.1:8000
    if ($LASTEXITCODE -ne 0) { throw 'Flutter web build failed; review output.' }
} finally { Pop-Location }
Write-Host 'Automated setup, HTTP tests, Flutter analyzer/widget tests and web build completed successfully.'
Write-Host 'Next: run Start-Backend.cmd and Start-Mobile.cmd in separate terminals, then complete the real UI walkthrough.'
Write-Host 'This script does not claim manual UI, Android-device or clinical validation.'
