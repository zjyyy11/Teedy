# Lab9: docker build inside Jenkins. Jenkins runs on Windows; docker lives in WSL2 Ubuntu22.
$ErrorActionPreference = 'Continue'
$wsl = 'C:\Program Files\WSL\wsl.exe'

$ctx = $PWD.Path -replace '\\', '/'
$linux = (& $wsl -d Ubuntu22 -u root -- wslpath -a $ctx 2>&1 | Out-String).Trim()
Write-Output "[INFO] build context: $ctx -> $linux"
if (-not $linux) { Write-Output '[ERROR] path translation failed'; exit 1 }

& $wsl -d Ubuntu22 -u root -- bash -lc "cd '$linux' && docker build -f Dockerfile.lab9 -t teedy:1.12 . && echo '--- images ---' && docker images teedy:1.12"
$code = $LASTEXITCODE
Write-Output "[INFO] docker build exit code: $code"
exit $code