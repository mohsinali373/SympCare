param([switch]$Lan)
. "$PSScriptRoot\Runtime.ps1"
$PythonExe = Find-Python
& $PythonExe (Join-Path $ProjectRoot 'backend\preflight.py') --loopback
if ($LASTEXITCODE -ne 0) { throw 'Local TCP loopback is unavailable. Backend startup stopped before asyncio can hang; read preflight output.' }
Push-Location (Join-Path $ProjectRoot 'backend')
try {
    $bindAddress = if ($Lan) { '0.0.0.0' } else { '127.0.0.1' }
    Write-Host 'SympCare educational API: http://127.0.0.1:8000/docs'
    & $PythonExe -m uvicorn app:app --app-dir (Join-Path $ProjectRoot 'backend') --host $bindAddress --port 8000
    if ($LASTEXITCODE -ne 0) { throw 'Backend startup failed. Review the output above.' }
} finally { Pop-Location }

