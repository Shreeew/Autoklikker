@echo off
rem Opens the Autoklikker window. -ExecutionPolicy Bypass only applies to this one run.
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0autoklikker.ps1"
