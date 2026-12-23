@echo off
rem Root wrapper for app\tools\check.bat (import, tests, 60-frame boot).
setlocal
call "%~dp0app\tools\check.bat" %*
exit /b %errorlevel%
