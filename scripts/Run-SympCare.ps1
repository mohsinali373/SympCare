<#
.SYNOPSIS
  Starts the SympCare API (port 8000) and web app (port 8080) in their own
  windows, waits until the API answers, then opens the browser.
#>
$ErrorActionPreference = 'Stop'
$Root = Split-Path $PSScriptRoot -Parent
$Python = Join-Path $Root '.venv\Scripts\python.exe'
$WebDir = Join-Path $Root 'mobile\build\web'
$ApiPort = 8000
$WebPort = 8080
$StartupSeconds = 90
$AppUrl = "http://127.0.0.1:$WebPort"

function Test-Port([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $client.Connect('127.0.0.1', $Port)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

function Start-ServerWindow([string]$Title, [string]$Command, [string]$WorkingDirectory) {
    $script = "`$Host.UI.RawUI.WindowTitle = '$Title'; $Command"
    Start-Process powershell.exe -WorkingDirectory $WorkingDirectory -ArgumentList @('-NoExit', '-NoProfile', '-Command', $script)
}

function Quote([string]$Path) { return "'" + $Path.Replace("'", "''") + "'" }

try {
    if (-not (Test-Path -LiteralPath $Python)) { throw 'The Python environment is missing. Run Setup-SympCare.cmd first.' }
    if (-not (Test-Path -LiteralPath (Join-Path $WebDir 'index.html'))) { throw 'The web build is missing. Run Setup-SympCare.cmd first.' }

    if (Test-Port $ApiPort) {
        Write-Host "API already running on port $ApiPort."
    } else {
        Write-Host "Starting API on http://127.0.0.1:$ApiPort ..."
        $backend = Join-Path $Root 'backend'
        Start-ServerWindow 'SympCare API' "& $(Quote $Python) -m uvicorn app:app --app-dir $(Quote $backend) --host 127.0.0.1 --port $ApiPort" $backend
    }

    $deadline = (Get-Date).AddSeconds($StartupSeconds)
    $ready = $false
    while ((Get-Date) -lt $deadline) {
        try {
            Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$ApiPort/health" -TimeoutSec 3 | Out-Null
            $ready = $true
            break
        } catch {
            Start-Sleep -Seconds 1
        }
    }
    if (-not $ready) { throw "The API did not start within $StartupSeconds seconds. Check the 'SympCare API' window for errors." }

    if (Test-Port $WebPort) {
        Write-Host "Web app already running on port $WebPort."
    } else {
        Write-Host "Starting web app on $AppUrl ..."
        Start-ServerWindow 'SympCare Web' "& $(Quote $Python) -m http.server $WebPort --bind 127.0.0.1 --directory $(Quote $WebDir)" $Root
        Start-Sleep -Seconds 1
    }

    Start-Process $AppUrl
    Write-Host ''
    Write-Host "SympCare is running: $AppUrl  (API docs: http://127.0.0.1:$ApiPort/docs)" -ForegroundColor Green
    Write-Host 'Close the two server windows to stop it.'
} catch {
    Write-Host "Could not start SympCare: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
