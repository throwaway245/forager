@echo off
rem Imports the project, then runs it. Extra arguments go to Godot.
setlocal
if not defined GODOT_BIN set "GODOT_BIN=godot"
cd /d "%~dp0.."
rem Default to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
if "%FORAGER_USE_DGPU%"=="1" (
    set "SHIM_MCCOMPAT=0x800000001"
) else (
    set "SHIM_MCCOMPAT=0x800000000"
)

"%GODOT_BIN%" --headless --path . --import
if errorlevel 1 exit /b 1
"%GODOT_BIN%" --path . %*
exit /b %errorlevel%
