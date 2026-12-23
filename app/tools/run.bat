@echo off
rem Imports the project, then runs it. Extra arguments go to Godot.
setlocal EnableExtensions
if not defined GODOT_BIN set "GODOT_BIN=godot"
cd /d "%~dp0.."

set "GODOT_EXE="
if exist "%GODOT_BIN%" (
    for %%I in ("%GODOT_BIN%") do set "GODOT_EXE=%%~fI"
) else (
    for /f "delims=" %%I in ('where "%GODOT_BIN%" 2^>nul') do (
        if not defined GODOT_EXE set "GODOT_EXE=%%~fI"
    )
)
if not defined GODOT_EXE set "GODOT_EXE=%GODOT_BIN%"

rem Default to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
set "GPU_PREF_REG=HKCU\Software\Microsoft\DirectX\UserGpuPreferences"
if "%FORAGER_USE_DGPU%"=="1" (
    set "SHIM_MCCOMPAT=0x800000001"
    set "GPU_PREF_VAL=GpuPreference=2;"
) else (
    set "SHIM_MCCOMPAT=0x800000000"
    set "GPU_PREF_VAL=GpuPreference=1;"
)
reg add "%GPU_PREF_REG%" /v "%GODOT_EXE%" /t REG_SZ /d "%GPU_PREF_VAL%" /f >nul 2>&1

set "HAS_DRIVER_ARG="
echo.%* | findstr /i /c:"--rendering-driver" >nul 2>&1 && set "HAS_DRIVER_ARG=1"
set "DRIVER_ARGS="
if not defined HAS_DRIVER_ARG (
    if defined FORAGER_RENDER_DRIVER (
        set "DRIVER_ARGS=--rendering-driver %FORAGER_RENDER_DRIVER%"
    ) else if not "%FORAGER_USE_DGPU%"=="1" (
        set "DRIVER_ARGS=--rendering-driver opengl3_angle"
    )
)

"%GODOT_EXE%" --headless --path . --import
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --path . %DRIVER_ARGS% %*
exit /b %errorlevel%
