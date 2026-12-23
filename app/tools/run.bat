@echo off
rem Imports the project, then runs it. Extra arguments go to Godot.
setlocal
if not defined GODOT_BIN set "GODOT_BIN=godot"
cd /d "%~dp0.."

set "GPU_ARGS=--gpu-index 1"
echo.%* | findstr /i /c:"--gpu-index" >nul 2>&1 && set "GPU_ARGS="

"%GODOT_BIN%" --headless --path . --import
if errorlevel 1 exit /b 1
"%GODOT_BIN%" --path . %GPU_ARGS% %*
exit /b %errorlevel%
