@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0background-links.ps1" -Undo %*
pause
