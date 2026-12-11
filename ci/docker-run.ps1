# Lab9: run container on 8888 and probe health.
$ErrorActionPreference = 'Continue'
$wsl = 'C:\Program Files\WSL\wsl.exe'

Write-Output '[INFO] restart container teedy-lab9 (-p 8888:8080)'
& $wsl -d Ubuntu22 -u root -- bash -lc "docker rm -f teedy-lab9 >/dev/null 2>&1; docker run -d --name teedy-lab9 -p 8888:8080 teedy:1.12"
if ($LASTEXITCODE -ne 0) { Write-Output '[ERROR] docker run failed'; exit 1 }

$probe = @"
ok=0
for i in `$(seq 1 20); do
  code=`$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://localhost:8888/src/index.html)
  echo "probe `$i: HTTP `$code"
  if [ "`$code" = "200" ]; then ok=1; break; fi
  sleep 2
done
if [ "`$ok" = "1" ]; then
  echo '--- docker ps ---'
  docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
  exit 0
fi
echo '[ERROR] no HTTP 200 after 20 probes'
docker logs --tail 30 teedy-lab9
exit 1
"@
$probeFile = Join-Path $PWD 'ci\probe.sh'
$probeText = ($probe -replace "`r`n", "`n")
[System.IO.File]::WriteAllText($probeFile, $probeText, (New-Object System.Text.UTF8Encoding($false)))

$probeWin = $probeFile -replace '\\', '/'
$linux = (& $wsl -d Ubuntu22 -u root -- wslpath -a $probeWin 2>&1 | Out-String).Trim()
& $wsl -d Ubuntu22 -u root -- bash $linux
exit $LASTEXITCODE