param([string]$Archive, [switch]$SkipDownload, [switch]$InspectOnly)
. "$PSScriptRoot\Runtime.ps1"
$PythonExe = Find-Python
if (-not $SkipDownload) {
    if ($Archive) {
        & $PythonExe (Join-Path $ProjectRoot 'dataset\download.py') --archive $Archive
    } else {
        & $PythonExe (Join-Path $ProjectRoot 'dataset\download.py')
    }
    if ($LASTEXITCODE -ne 0) { throw 'Dataset download/import failed; no training attempted.' }
}
if ($InspectOnly) {
    & $PythonExe (Join-Path $ProjectRoot 'ml\train.py') --inspect-only
} else {
    & $PythonExe (Join-Path $ProjectRoot 'ml\train.py')
}
if ($LASTEXITCODE -ne 0) { throw 'Dataset validation/training failed; no successful real-dataset training is claimed.' }
Write-Host 'Review inspection/evaluation output. Restart the API to load a newly trained provisional model.'
