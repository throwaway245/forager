@echo off
rem Full headless validation: import, tests, boot. Fails on any error or warning.
rem Godot can exit with 0 after printing errors, so the output is checked too.
setlocal
if not defined GODOT_BIN set "GODOT_BIN=godot"
cd /d "%~dp0.."
set "LOG=%TEMP%\forager-check-%RANDOM%.log"

call :step "Import" --import || exit /b 1
call :step "Tests" --script res://tests/framework/test_runner.gd || exit /b 1
call :step "Boot main scene" --quit-after 60 || exit /b 1
echo.
echo All checks passed.
exit /b 0

:step
echo.
echo == %~1 ==
"%GODOT_BIN%" --headless --path . %2 %3 > "%LOG%" 2>&1
set "STATUS=%errorlevel%"
type "%LOG%"
findstr /c:"ERROR:" /c:"WARNING:" "%LOG%" >nul && set "STATUS=1"
del "%LOG%"
if "%STATUS%"=="0" exit /b 0
echo FAILED: %~1
exit /b 1
