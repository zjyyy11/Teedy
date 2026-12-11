@echo off
rem 实验九：在 Jenkins 里启动容器并做一次健康探测（-p 8888:8080）
setlocal
set "WSL=C:\Program Files\WSL\wsl.exe"

%WSL% -d Ubuntu22 -u root -- bash -lc "docker rm -f teedy-lab9 >/dev/null 2>&1; docker run -d --name teedy-lab9 -p 8888:8080 teedy:1.12"
if errorlevel 1 exit /b 1

%WSL% -d Ubuntu22 -u root -- bash -lc "for i in $(seq 1 20); do code=$(curl -s -o /dev/null -w '%%{http_code}' --max-time 3 http://localhost:8888/src/index.html 2>/dev/null); if [ \"$code\" = \"200\" ]; then echo \"[OK] 容器内应用可访问: HTTP $code\"; docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'; exit 0; fi; sleep 2; done; echo '[ERROR] 20 次探测均未拿到 200'; docker logs --tail 30 teedy-lab9; exit 1"
exit /b %ERRORLEVEL%
