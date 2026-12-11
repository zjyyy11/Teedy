@echo off
rem 实验九：镜像发布。平时 push 到镜像仓库，本机没有仓库账号与可用网络，
rem 所以这里做 tag + save 打包归档；配置了 REGISTRY 环境变量时才真正 push。
setlocal
set "WSL=C:\Program Files\WSL\wsl.exe"

%WSL% -d Ubuntu22 -u root -- bash -lc "docker tag teedy:1.12 zjyyy11/teedy:1.12 && echo '[OK] 已打标签 zjyyy11/teedy:1.12'"

if not "%REGISTRY%"=="" (
  echo [INFO] 检测到 REGISTRY=%REGISTRY%，执行 push
  %WSL% -d Ubuntu22 -u root -- bash -lc "docker tag teedy:1.12 %REGISTRY%/zjyyy11/teedy:1.12 && docker push %REGISTRY%/zjyyy11/teedy:1.12"
  exit /b %ERRORLEVEL%
)

echo [INFO] 未配置 REGISTRY，跳过 push，改为 docker save 打包以便分发
set "OUTDIR=%CD%\target"
if not exist "%OUTDIR%" mkdir "%OUTDIR%"
%WSL% -d Ubuntu22 -u root -- bash -lc "docker save -o /tmp/teedy-1.12.tar zjyyy11/teedy:1.12 && ls -lh /tmp/teedy-1.12.tar" || exit /b 1
copy /y "\\wsl$\Ubuntu22\tmp\teedy-1.12.tar" "%OUTDIR%\teedy-1.12.tar" >nul || exit /b 1
for %%f in ("%OUTDIR%\teedy-1.12.tar") do echo [OK] 镜像已导出: %%~ff  (%%~zf 字节)
exit /b 0
