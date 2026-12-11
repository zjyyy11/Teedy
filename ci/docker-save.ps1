# Lab9: publish image. Push needs registry credentials; without REGISTRY we tag + docker save.
$ErrorActionPreference = 'Continue'
$wsl = 'C:\Program Files\WSL\wsl.exe'

& $wsl -d Ubuntu22 -u root -- bash -lc "docker tag teedy:1.12 zjyyy11/teedy:1.12 && echo '[OK] tagged zjyyy11/teedy:1.12'"
if ($LASTEXITCODE -ne 0) { Write-Output '[ERROR] docker tag failed'; exit 1 }

if ($env:REGISTRY) {
    Write-Output "[INFO] REGISTRY=$($env:REGISTRY), pushing"
    & $wsl -d Ubuntu22 -u root -- bash -lc "docker tag teedy:1.12 $($env:REGISTRY)/zjyyy11/teedy:1.12 && docker push $($env:REGISTRY)/zjyyy11/teedy:1.12"
    exit $LASTEXITCODE
}

Write-Output '[INFO] no REGISTRY configured, skip push; export image with docker save'
$outDir = Join-Path $PWD 'target'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

$outWin = $outDir -replace '\\', '/'
$linux = (& $wsl -d Ubuntu22 -u root -- wslpath -a $outWin 2>&1 | Out-String).Trim()
& $wsl -d Ubuntu22 -u root -- bash -lc "mkdir -p '$linux' && docker save -o '$linux/teedy-1.12.tar' zjyyy11/teedy:1.12 && ls -lh '$linux/teedy-1.12.tar'"
$code = $LASTEXITCODE
if ($code -eq 0) {
    $tar = Join-Path $outDir 'teedy-1.12.tar'
    if (Test-Path $tar) { Write-Output ("[OK] image archive: {0} ({1:N0} MB)" -f $tar, ((Get-Item $tar).Length / 1MB)) }
}
exit $code