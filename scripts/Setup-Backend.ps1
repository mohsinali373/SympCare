. "$PSScriptRoot\Runtime.ps1"
$PythonExe = Find-Python
# Existing workspace portable Python is already isolated. A regular Python gets a venv.
if (-not $RuntimeConfig) {
    & $PythonExe -m venv (Join-Path $ProjectRoot '.venv')
    if ($LASTEXITCODE -ne 0) { throw 'Could not create Python virtual environment.' }
    $PythonExe = Join-Path $ProjectRoot '.venv\Scripts\python.exe'
}
& $PythonExe -m pip install -r (Join-Path $ProjectRoot 'backend\requirements.txt')
if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
if ($env:SYMPC_STORAGE -eq 'firebase') {
    & $PythonExe -m pip install -r (Join-Path $ProjectRoot 'backend\requirements-firebase.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Firebase dependency installation failed.' }
    Write-Host 'Firebase mode selected. Run firebase/seed.py explicitly after configuring Auth and Firestore.'
    exit 0
}
& $PythonExe (Join-Path $ProjectRoot 'backend\manage.py') init
if ($LASTEXITCODE -ne 0) { throw 'Database setup failed.' }
