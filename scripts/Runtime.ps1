$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path $PSScriptRoot -Parent
$LocalRuntime = Join-Path $ProjectRoot 'local-runtime.json'
$RuntimeConfig = if (Test-Path -LiteralPath $LocalRuntime) { Get-Content -LiteralPath $LocalRuntime -Raw | ConvertFrom-Json } else { $null }

function Find-Python {
    $EmbeddedPython = Join-Path $ProjectRoot '.tools\python\python.exe'
    if (Test-Path -LiteralPath $EmbeddedPython) { return $EmbeddedPython }
    if ($RuntimeConfig -and $RuntimeConfig.python -and (Test-Path -LiteralPath $RuntimeConfig.python)) { return $RuntimeConfig.python }
    $VenvPython = Join-Path $ProjectRoot '.venv\Scripts\python.exe'
    if (Test-Path -LiteralPath $VenvPython) { return $VenvPython }
    $PythonCommand = Get-Command python -ErrorAction SilentlyContinue
    if ($PythonCommand) { return $PythonCommand.Source }
    throw 'Install Python 3.12, then run Setup-Backend.ps1.'
}

function Find-Flutter {
    $EmbeddedFlutter = Join-Path $ProjectRoot '.tools\flutter\bin\flutter.bat'
    if (Test-Path -LiteralPath $EmbeddedFlutter) { return $EmbeddedFlutter }
    if ($RuntimeConfig -and $RuntimeConfig.flutter -and (Test-Path -LiteralPath $RuntimeConfig.flutter)) { return $RuntimeConfig.flutter }
    $FlutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    if ($FlutterCommand) { return $FlutterCommand.Source }
    throw 'Install Flutter stable and add flutter/bin to PATH, then run Setup-Mobile.ps1.'
}

function Set-ProjectCaches {
    $CacheDir = Join-Path $ProjectRoot '.local-cache'
    New-Item -ItemType Directory -Path $CacheDir -Force | Out-Null
    $env:APPDATA = Join-Path $CacheDir 'appdata'
    $env:PUB_CACHE = Join-Path $CacheDir 'pub'
    $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
    $env:DART_SUPPRESS_ANALYTICS = 'true'
}
