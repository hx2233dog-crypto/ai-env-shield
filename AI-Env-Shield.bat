@echo off
chcp 65001 >nul
title AI-Env-Shield
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1" -AppWindow
