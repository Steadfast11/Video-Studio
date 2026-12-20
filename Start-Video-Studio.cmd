@echo off
cd /d "%~dp0"
if exist "%~dp0.tools\node-v22.24.0-win-x64\node.exe" set "PATH=%~dp0.tools\node-v22.24.0-win-x64;%PATH%"
where node.exe >nul 2>&1
if errorlevel 1 goto installnode
node -e "process.exit(Number(process.versions.node.split('.')[0])>=22?0:1)"
if errorlevel 1 goto installnode
goto launch
:installnode
echo Node.js missing. Run the one-click installer to install it automatically.
goto failed
:launch
node windows\bootstrap.mjs
if errorlevel 1 goto failed
exit /b 0
:failed
echo Video Studio setup did not finish. See the error above and rerun this launcher.
if not "%STUDIO_SETUP_ONLY%"=="1" pause
exit /b 1
