. "$PSScriptRoot\Runtime.ps1"
$FlutterExe = Find-Flutter
Set-ProjectCaches
$PythonExe = Find-Python
& $PythonExe (Join-Path $ProjectRoot 'backend\preflight.py') --flutter-network
if ($LASTEXITCODE -ne 0) { throw 'Flutter artifact/package hosts cannot resolve. Setup stopped; use an authorized network-enabled runtime.' }
$MobileDir = Join-Path $ProjectRoot 'mobile'
$ScaffoldDir = Join-Path $ProjectRoot ('.local-cache\scaffold-' + [guid]::NewGuid().ToString('N'))
# Generate native platform scaffolding without replacing the application's Dart files.
& $FlutterExe create --no-pub --platforms=android,web --project-name sympcare --org edu.numl $ScaffoldDir
if ($LASTEXITCODE -ne 0) { throw 'Flutter platform setup failed. Check network access and Flutter doctor.' }
foreach ($Platform in @('android','web')) {
    $Destination = Join-Path $MobileDir $Platform
    if (-not (Test-Path -LiteralPath $Destination)) { Copy-Item -LiteralPath (Join-Path $ScaffoldDir $Platform) -Destination $Destination -Recurse }
}
# Offline-prepared platform sources may already exist. Copy missing wrapper
# support from the official scaffold without overwriting application sources.
foreach ($Relative in @('gradlew','gradlew.bat','gradle\wrapper\gradle-wrapper.jar')) {
    $WrapperSource=Join-Path (Join-Path $ScaffoldDir 'android') $Relative
    $WrapperTarget=Join-Path (Join-Path $MobileDir 'android') $Relative
    if ((Test-Path -LiteralPath $WrapperSource) -and -not (Test-Path -LiteralPath $WrapperTarget)) {
        New-Item -ItemType Directory -Path (Split-Path $WrapperTarget -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $WrapperSource -Destination $WrapperTarget
    }
}
# Development-only network permission. Release builds retain HTTPS defaults.
$DebugDir = Join-Path $MobileDir 'android\app\src\debug'
New-Item -ItemType Directory -Path $DebugDir -Force | Out-Null
'<manifest xmlns:android="http://schemas.android.com/apk/res/android"><uses-permission android:name="android.permission.INTERNET"/><application android:usesCleartextTraffic="true"/></manifest>' | Set-Content -LiteralPath (Join-Path $DebugDir 'AndroidManifest.xml')
$MainManifest = Join-Path $MobileDir 'android\app\src\main\AndroidManifest.xml'
$ManifestText = Get-Content -LiteralPath $MainManifest -Raw
if ($ManifestText -notmatch 'android.permission.INTERNET') { $ManifestText.Replace('<application', '<uses-permission android:name="android.permission.INTERNET"/><application') | Set-Content -LiteralPath $MainManifest }
Push-Location $MobileDir
try {
    & $FlutterExe pub get
    if ($LASTEXITCODE -ne 0) { throw 'Flutter package download failed.' }
    & $FlutterExe analyze
    if ($LASTEXITCODE -ne 0) { throw 'Flutter analyzer found issues. Review before running.' }
    & $FlutterExe test
    if ($LASTEXITCODE -ne 0) { throw 'Flutter tests failed.' }
} finally { Pop-Location }
