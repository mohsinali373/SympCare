param([switch]$IncludeHttp)
. "$PSScriptRoot\Runtime.ps1"
$PythonExe = Find-Python
$env:RUN_HTTP_TESTS = if ($IncludeHttp) { '1' } else { '0' }
$TestTemp = Join-Path $ProjectRoot ('.local-cache\tests-' + [guid]::NewGuid().ToString('N'))
& $PythonExe -m pytest (Join-Path $ProjectRoot 'backend\tests') -q "--basetemp=$TestTemp"
if ($LASTEXITCODE -ne 0) { throw 'Tests failed.' }
