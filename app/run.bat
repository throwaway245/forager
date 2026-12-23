@echo off
rem Launches the game on Windows. Double-click or run from a terminal.
rem Extra arguments are forwarded to Godot.
setlocal EnableExtensions EnableDelayedExpansion

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "PROJECT_DIR=%ROOT%"
set "GODOT="

rem 1. Explicit override via GODOT_BIN
if defined GODOT_BIN (
    if exist "%GODOT_BIN%" (
        set "GODOT=%GODOT_BIN%"
    ) else (
        where "%GODOT_BIN%" >nul 2>&1 && set "GODOT=%GODOT_BIN%"
    )
)

rem 2. PATH lookup (godot / godot4 / console build)
if not defined GODOT (
    for %%C in (godot4 godot Godot_v4.8-stable_win64_console.exe Godot_v4.8-stable_win64.exe) do (
        if not defined GODOT (
            where %%C >nul 2>&1 && set "GODOT=%%C"
        )
    )
)

rem 3. Local repo folder or common Windows install locations
if not defined GODOT (
    for %%D in (
        "%ROOT%"
        "%ROOT%\.."
        "%ROOT%\tools"
        "C:\Tools"
        "C:\Godot"
        "%ProgramFiles%\Godot"
        "%ProgramFiles%\Godot Engine"
        "%LOCALAPPDATA%\Programs\Godot"
        "%LOCALAPPDATA%\Microsoft\WinGet\Links"
        "%USERPROFILE%\scoop\apps\godot\current"
        "%USERPROFILE%\Downloads"
    ) do (
        if not defined GODOT if exist "%%~D" (
            for %%F in ("%%~D\Godot_v4.*win64_console.exe" "%%~D\Godot_v4.*win64.exe" "%%~D\godot*.exe") do (
                if not defined GODOT if exist "%%~F" set "GODOT=%%~F"
            )
        )
    )
)

if not defined GODOT (
    echo.
    echo [ERROR] Could not find Godot 4.8 executable.
    echo.
    echo Install Godot 4.8 ^(standard build, not .NET^) from:
    echo   https://godotengine.org/download/archive/4.8-stable/
    echo.
    echo Then either add Godot to PATH, place it in this folder, or run:
    echo   set "GODOT_BIN=C:\path\to\Godot_v4.8-stable_win64_console.exe"
    echo   run.bat
    echo.
    pause
    exit /b 1
)

rem Resolve full path so Windows Graphics Preferences registry key matches the exact executable.
set "GODOT_EXE="
if exist "%GODOT%" (
    for %%I in ("%GODOT%") do set "GODOT_EXE=%%~fI"
) else (
    for /f "delims=" %%I in ('where "%GODOT%" 2^>nul') do (
        if not defined GODOT_EXE set "GODOT_EXE=%%~fI"
    )
)
if not defined GODOT_EXE set "GODOT_EXE=%GODOT%"

rem Default to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
rem Modern Windows 10/11 + NVIDIA 5xx drivers ignore SHIM_MCCOMPAT for native OpenGL,
rem so we also set UserGpuPreferences (GpuPreference=1;) and default to opengl3_angle
rem (OpenGL over D3D11/DXGI), which strictly honors the Windows GPU preference.
set "GPU_PREF_REG=HKCU\Software\Microsoft\DirectX\UserGpuPreferences"
if "%FORAGER_USE_DGPU%"=="1" (
    set "SHIM_MCCOMPAT=0x800000001"
    set "GPU_PREF_VAL=GpuPreference=2;"
    echo GPU preference: dedicated ^(FORAGER_USE_DGPU=1^)
) else (
    set "SHIM_MCCOMPAT=0x800000000"
    set "GPU_PREF_VAL=GpuPreference=1;"
    echo GPU preference: integrated / iGPU ^(set FORAGER_USE_DGPU=1 for NVIDIA/dGPU^)
)

reg add "%GPU_PREF_REG%" /v "%GODOT_EXE%" /t REG_SZ /d "%GPU_PREF_VAL%" /f >nul 2>&1
if errorlevel 1 (
    echo [WARN] Could not update Windows GPU preference for "%GODOT_EXE%".
) else (
    echo Windows GPU preference set: %GPU_PREF_VAL% for "%GODOT_EXE%"
)

rem Allow overriding the rendering driver via FORAGER_RENDER_DRIVER or CLI args.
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

echo Using Godot: %GODOT_EXE%
if defined DRIVER_ARGS echo Rendering driver: %DRIVER_ARGS%
echo Importing project assets...
"%GODOT_EXE%" --headless --path "%PROJECT_DIR%" --import
if errorlevel 1 (
    echo.
    echo [ERROR] Godot failed during import.
    pause
    exit /b 1
)

echo Launching Forager...
"%GODOT_EXE%" --path "%PROJECT_DIR%" %DRIVER_ARGS% %*
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ERROR] Game exited with code %EXIT_CODE%.
    pause
)
exit /b %EXIT_CODE%
