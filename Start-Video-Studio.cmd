@echo off
cd /d "%~dp0"
where node.exe >nul 2>&1 || (echo Install Node.js and run Setup-Windows.cmd first. & pause & exit /b 1)
node windows\start.mjs
pause
