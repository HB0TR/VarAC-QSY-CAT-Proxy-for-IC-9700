@echo off
rem Starts the graphical interface of the VarAC QSY-CAT Proxy for IC-9700 by HB0TR.
cd /d "%~dp0"
if not exist "gui\Gui.ps1" (
  echo Please unzip the whole folder first, then start this file again.
  echo Bitte zuerst den ganzen Ordner entpacken, dann diese Datei nochmals starten.
  pause
  exit /b 1
)
start "" powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0gui\Gui.ps1"
exit /b 0
