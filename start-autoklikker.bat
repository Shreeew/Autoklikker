@echo off
title Autoklikker
rem Runs the script without changing PowerShell settings on this computer.
rem -ExecutionPolicy Bypass only applies to this one run.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0autoklikker.ps1" %*
pause
