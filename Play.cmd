@echo off
setlocal
set "ENGINE=%~dp0..\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
  echo Please open project.godot in Godot 4.7.
  pause
  exit /b 1
)
start "" "%ENGINE%" --path "%~dp0." --windowed --resolution 1280x720

