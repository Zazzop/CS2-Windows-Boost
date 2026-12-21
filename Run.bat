@echo off
rem Elevates itself, then opens the Optimize.ps1 menu.
rem fltmc needs admin rights but, unlike "net session", does not need the
rem Server (LanmanServer) service, which the service trim can turn off.
set "SELF=%~f0"
fltmc >nul 2>&1
if errorlevel 1 (
    if /i "%~1"=="elevated" (
        echo Could not get administrator rights. Right-click Run.bat and choose "Run as administrator".
        pause
        exit /b 1
    )
    powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -ArgumentList 'elevated' -Verb RunAs"
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Optimize.ps1"
pause
