@echo off
rem 实验九：在 Jenkins 里做 docker build。Jenkins 跑在 Windows 上，docker 在 WSL2 的 Ubuntu22 里，
rem 所以用 wsl 把当前工作区路径翻译成 /mnt/... 再执行。
setlocal
set "WSL=C:\Program Files\WSL\wsl.exe"

set "WLSPATH="
for /f "usebackq delims=" %%i in (`%WSL% -d Ubuntu22 -u root -- wslpath -a "%CD%"`) do set "WLSPATH=%%i"
if "%WLSPATH%"=="" (
  echo [ERROR] 无法把 %CD% 翻译成 WSL 路径
  exit /b 1
)
echo [INFO] 构建上下文: %CD%  ^-^>  %WLSPATH%

%WSL% -d Ubuntu22 -u root -- bash -lc "cd '%WLSPATH%' && docker build -f Dockerfile.lab9 -t teedy:1.12 . && docker images teedy:1.12"
exit /b %ERRORLEVEL%
