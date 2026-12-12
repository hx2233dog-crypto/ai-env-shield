@echo off
REM AI-Env-Shield Open-Source Plain-Text Launcher (MIT License · Plainwork Lab)
REM 100% transparent 1-line launcher: runs local server.ps1 as Administrator without paid EV cert SmartScreen popup.
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""%~dp0server.ps1"" -AppWindow'"
