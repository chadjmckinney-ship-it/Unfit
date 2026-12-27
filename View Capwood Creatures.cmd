@echo off
setlocal
set "ENGINE=%~dp0..\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
  echo Godot 4.7 is required. Run art/view_capwood.gd from the project root.
  pause
  exit /b 1
)
start "" "%ENGINE%" --path "%~dp0." --windowed --resolution 1280x800 -s art/view_capwood.gd
