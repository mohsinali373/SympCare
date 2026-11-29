<#
.SYNOPSIS
  One-click SympCare setup: Python environment, dependencies, database,
  Flutter SDK (only when needed), web build, then starts the app.
.PARAMETER Rebuild
  Rebuild the Flutter web app even if a build already exists.
.PARAMETER NoRun
  Finish setup without starting the servers.
#>
param([switch]$Rebuild, [switch]$NoRun)

$ErrorActionPreference = 'Stop'
$Root = Split-Path $PSScriptRoot -Parent
$VenvPython = Join-Path $Root '.venv\Scripts\python.exe'
$WebIndex = Join-Path $Root 'mobile\build\web\index.html'
$FlutterHome = Join-Path $env:LOCALAPPDATA 'SympCare\flutter'
$MinPython = [Version]'3.11'

function Write-Step([string]$Text) {
    Write-Host ''
    Write-Host "==> $Text" -ForegroundColor Cyan
}

function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

function Test-PythonVersion([string]$Exe, [string[]]$Extra) {
    # Returns the interpreter path when it is >= $MinPython, else $null.
    # The probe has no double quotes: Windows PowerShell 5.1 strips them from
    # native arguments, which would break the Python code.
    $probe = 'import sys; print(sys.executable); print(sys.version_info[0]); print(sys.version_info[1])'
    try {
        $out = & $Exe @Extra -c $probe 2>$null
    } catch {
        return $null
    }
    if ($LASTEXITCODE -ne 0 -or $out.Count -lt 3) { return $null }
    if ([Version]"$($out[1]).$($out[2])" -ge $MinPython) { return $out[0] }
    return $null
}

function Get-PythonPath {
    $candidates = @(@('py', '-3'), @('python'), @('python3'))
    foreach ($candidate in $candidates) {
        $exe = $candidate[0]
        if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { continue }
        $found = Test-PythonVersion $exe @($candidate | Select-Object -Skip 1)
        if ($found) { return $found }
    }
    return $null
}

function Install-WithWinget([string]$Id, [string]$Name) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "$Name is missing and winget is not available. Install $Name manually, then run this setup again."
    }
    Write-Host "Installing $Name with winget (package $Id)..."
    winget install --id $Id -e --scope user --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { throw "winget could not install $Name. Install it manually, then run this setup again." }
    Update-SessionPath
}

function Get-FlutterPath {
    $onPath = Get-Command flutter -ErrorAction SilentlyContinue
    if ($onPath) { return $onPath.Source }
    foreach ($dir in @($FlutterHome, 'C:\tools\flutter')) {
        $bat = Join-Path $dir 'bin\flutter.bat'
        if (Test-Path -LiteralPath $bat) { return $bat }
    }
    return $null
}

function Install-Flutter {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Install-WithWinget 'Git.Git' 'Git' }
    Write-Host "Downloading Flutter stable into $FlutterHome (about 1.5 GB including tools)..."
    New-Item -ItemType Directory -Force -Path (Split-Path $FlutterHome -Parent) | Out-Null
    git clone --depth 1 -b stable https://github.com/flutter/flutter.git $FlutterHome
    if ($LASTEXITCODE -ne 0) { throw 'Flutter download failed. Check your internet connection and try again.' }
    return (Join-Path $FlutterHome 'bin\flutter.bat')
}

function Invoke-Checked([string]$Exe, [string[]]$Arguments, [string]$Failure) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw $Failure }
}

try {
    Write-Host 'SympCare setup' -ForegroundColor Green
    Write-Host "Project folder: $Root"

    Write-Step 'Checking the Python environment (.venv)'
    $venvReady = (Test-Path -LiteralPath $VenvPython) -and (Test-PythonVersion $VenvPython @())
    if ($venvReady) {
        Write-Host "Existing environment: $VenvPython"
    } else {
        $python = Get-PythonPath
        if (-not $python) {
            Install-WithWinget 'Python.Python.3.12' 'Python 3.12'
            $python = Get-PythonPath
            if (-not $python) { throw 'Python was installed but is not visible yet. Close this window and run setup again.' }
        }
        Write-Host "Creating .venv with $python"
        Invoke-Checked $python @('-m', 'venv', (Join-Path $Root '.venv')) 'Could not create the virtual environment.'
    }
    Invoke-Checked $VenvPython @('-m', 'pip', 'install', '--upgrade', 'pip', '--quiet') 'pip upgrade failed.'

    Write-Step 'Installing backend, ML and explainability dependencies'
    Invoke-Checked $VenvPython @('-m', 'pip', 'install', '--quiet',
        '-r', (Join-Path $Root 'backend\requirements.txt'),
        '-r', (Join-Path $Root 'ml\requirements-lime.txt')) 'Dependency installation failed.'

    Write-Step 'Preparing the SQLite database'
    Invoke-Checked $VenvPython @((Join-Path $Root 'backend\manage.py'), 'init') 'Database setup failed.'

    Write-Step 'Preparing the Flutter app'
    $needsBuild = $Rebuild -or -not (Test-Path -LiteralPath $WebIndex)
    $flutter = Get-FlutterPath
    if ($needsBuild -and -not $flutter) { $flutter = Install-Flutter }
    if ($needsBuild) {
        $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
        Push-Location (Join-Path $Root 'mobile')
        try {
            Invoke-Checked $flutter @('pub', 'get') 'flutter pub get failed.'
            Invoke-Checked $flutter @('build', 'web', '--release') 'Flutter web build failed.'
        } finally {
            Pop-Location
        }
    } else {
        Write-Host 'Web build already present (run Setup-SympCare.cmd -Rebuild to rebuild it).'
    }

    Write-Host ''
    Write-Host 'Setup complete.' -ForegroundColor Green
    if (-not $NoRun) { & (Join-Path $PSScriptRoot 'Run-SympCare.ps1') }
} catch {
    Write-Host ''
    Write-Host "Setup stopped: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
