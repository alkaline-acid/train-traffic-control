@echo off
setlocal
where.exe python.exe >nul 2>nul
if errorlevel 1 (
    py.exe -3 "%~dp0serve-game.py"
) else (
    python.exe "%~dp0serve-game.py"
)
if errorlevel 1 pause
