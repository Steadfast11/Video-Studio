@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Video Studio - One click setup
set "VSROOT=%LOCALAPPDATA%\Video-Studio"
echo Video Studio: one-click install for Windows 10 and Windows 11 (64-bit).
echo Installs missing Node, Python, FFmpeg and Godot from Windows Package Manager; please approve normal OS prompts.
if exist "%VSROOT%\version.json" goto node
if exist "%VSROOT%" (echo An existing incomplete install exists at "%VSROOT%". Move it aside before trying again. & goto fail)
echo Downloading the verified base bundle (approximately 790 MB)...
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $t=Join-Path $env:LOCALAPPDATA ('vs-install-'+[guid]::NewGuid()); New-Item -ItemType Directory $t|Out-Null; try { $z=Join-Path $t 'studio.zip'; Invoke-WebRequest -UseBasicParsing 'https://github.com/Steadfast11/Video-Studio/releases/download/v1.0.0/Video-Studio-Universal.zip' -OutFile $z; if((Get-FileHash $z -Algorithm SHA256).Hash.ToLower() -ne 'e78ce0a9ad233f64f0440070a447424ea876befb3b71417602faa46c7a76b3c3') {throw 'Download checksum mismatch'}; Expand-Archive -LiteralPath $z -DestinationPath $t; Move-Item -LiteralPath (Join-Path $t 'Video-Studio') -Destination $env:VSROOT } finally { Remove-Item -LiteralPath $t -Recurse -Force }"
if errorlevel 1 goto fail
:node
where node.exe >nul 2>&1
if errorlevel 1 goto installnode
node -e "process.exit(Number(process.versions.node.split('.')[0])>=22?0:1)"
if errorlevel 1 goto installnode
goto update
:installnode
where winget.exe >nul 2>&1
if errorlevel 1 (
  echo Microsoft App Installer is needed on Windows 10 or 11 to install missing prerequisites.
  start "" "ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1"
  echo Install or update App Installer from the Microsoft Store, then run this setup again.
  goto fail
)
winget install --id OpenJS.NodeJS.LTS --exact --source winget
if errorlevel 1 goto fail
set "PATH=%ProgramFiles%\nodejs;%PATH%"
:update
cd /d "%VSROOT%"
echo Getting latest verified update...
node --input-type=module -e "import('./updates/update.mjs').then(async m=>{await m.stageRelease();m.applyStaged();})"
if errorlevel 1 goto fail
if not exist "%VSROOT%\windows\bootstrap.mjs" (echo Latest setup update could not be downloaded. Try again later. & goto fail)
if defined VS_BOOTSTRAP_EXE if not exist "%VSROOT%\VideoStudio.exe" copy /y "%VS_BOOTSTRAP_EXE%" "%VSROOT%\VideoStudio.exe" >nul
powershell.exe -NoProfile -Command "$p=Join-Path ([Environment]::GetFolderPath('Desktop')) 'Video Studio.lnk'; $target=Join-Path $env:VSROOT 'VideoStudio.exe'; if(-not(Test-Path $target)){$target=Join-Path $env:VSROOT 'Start-Video-Studio.cmd'}; $w=New-Object -ComObject WScript.Shell; if(-not(Test-Path $p) -or $w.CreateShortcut($p).TargetPath -eq (Join-Path $env:VSROOT 'Start-Video-Studio.cmd')){$s=$w.CreateShortcut($p);$s.TargetPath=$target;$s.WorkingDirectory=$env:VSROOT;$s.Save()}"
call "%VSROOT%\Start-Video-Studio.cmd"
exit /b %errorlevel%
:fail
echo Installation stopped; the message above explains what to fix. Run this installer again after correcting it.
pause
exit /b 1
