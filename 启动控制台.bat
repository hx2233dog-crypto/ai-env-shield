@echo off
chcp 65001 >nul
title AI-Env-Shield Local Console
echo Starting AI-Env-Shield local console (http://127.0.0.1:18765)...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1"
pause
