@echo off
rem Starts the Gym Coach bridge in a visible window. For hidden autostart at login use install-autostart.ps1.
cd /d "%~dp0"
title Gym Coach bridge
:loop
node bridge.mjs
echo Bridge stopped, restarting in 10 s (close this window to stop it for good)
timeout /t 10 /nobreak >nul
goto loop
