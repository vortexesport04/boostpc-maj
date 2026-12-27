@echo off
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Signer.ps1"
if errorlevel 1 pause
