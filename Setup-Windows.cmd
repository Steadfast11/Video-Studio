@echo off
cd /d "%~dp0"
where node.exe >nul 2>&1 || (echo Install Node.js 22+ from nodejs.org first. & pause & exit /b 1)
node windows\setup.mjs
pause
