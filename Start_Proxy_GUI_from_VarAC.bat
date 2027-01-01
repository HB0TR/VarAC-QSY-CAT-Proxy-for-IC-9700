@echo off
rem For the "Applications launcher" of VarAC: opens the window and starts the proxy without a click.
cd /d "%~dp0"
if not exist "gui\Gui.ps1" (
  echo Please unzip the whole folder first, then start this file again.
  echo Bitte zuerst den ganzen Ordner entpacken, dann diese Datei nochmals starten.
  pause
  exit /b 1
)
start "" powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0gui\Gui.ps1" -FromVarAC
exit /b 0
