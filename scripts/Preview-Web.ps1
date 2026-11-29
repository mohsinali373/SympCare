. "$PSScriptRoot\Runtime.ps1"
$PythonExe = Find-Python
$WebDir = Join-Path $ProjectRoot 'mobile\build\web'
if (-not (Test-Path (Join-Path $WebDir 'index.html'))) {
    Write-Host 'Compiled web build not found. Running Start-Mobile.ps1 instead...'
    & (Join-Path $PSScriptRoot 'Start-Mobile.ps1')
    exit
}
Write-Host "Opening SympCare UI at http://127.0.0.1:8080 in your browser..."
Start-Process "http://127.0.0.1:8080"
Write-Host "Serving Flutter Web build from $WebDir. Press Ctrl+C to stop."
& $PythonExe -m http.server 8080 --directory $WebDir

