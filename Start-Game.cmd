@echo off
setlocal
"%~dp0vendor\python-win-x64\python.exe" "%~dp0serve-game.py" %*
set "result=%ERRORLEVEL%"
if not "%result%"=="0" pause
exit /b %result%
