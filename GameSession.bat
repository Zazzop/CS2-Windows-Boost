@echo off
rem Do not run this one as administrator.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0GameSession.ps1"
pause
