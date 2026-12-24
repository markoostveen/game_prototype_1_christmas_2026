@echo off
rem Start PLENTY on Windows: the exported build if there is one, otherwise the project through Godot 4.7+.
cd /d "%~dp0"
if exist "build\windows\plenty.exe" (
  start "" "build\windows\plenty.exe"
  exit /b 0
)
if not defined GODOT set "GODOT=godot"
where "%GODOT%" >nul 2>nul || if not exist "%GODOT%" (
  echo Godot 4.7 or newer is needed: https://godotengine.org/download
  echo Then run:  set GODOT=C:\path\to\Godot.exe  and start this file again.
  pause
  exit /b 1
)
if not exist ".godot\imported" "%GODOT%" --headless --path . --import
start "" "%GODOT%" --path .
