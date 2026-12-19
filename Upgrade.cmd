@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Upgrade.ps1"
if errorlevel 1 echo Upgrade stopped. Check the message above.
pause
