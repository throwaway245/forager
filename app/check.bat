@echo off
rem Wrapper for tools\check.bat (import, tests, 60-frame boot).
setlocal
call "%~dp0tools\check.bat" %*
exit /b %errorlevel%
