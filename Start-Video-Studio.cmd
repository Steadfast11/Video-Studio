@echo off
cd /d "%~dp0"
where node.exe >nul 2>&1
if errorlevel 1 goto installnode
node -e "process.exit(Number(process.versions.node.split('.')[0])>=22?0:1)"
if errorlevel 1 goto installnode
goto launch
:installnode
where winget.exe >nul 2>&1
if errorlevel 1 (
  start "" "ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1"
  echo Install Microsoft App Installer, then rerun this launcher.
  goto failed
)
echo Installing Node.js LTS using Windows Package Manager...
winget install --id OpenJS.NodeJS.LTS --exact --source winget
if errorlevel 1 goto failed
set "PATH=%ProgramFiles%\nodejs;%PATH%"
:launch
node windows\bootstrap.mjs
if errorlevel 1 goto failed
exit /b 0
:failed
echo Video Studio setup did not finish. See the error above and rerun this launcher.
pause
exit /b 1
