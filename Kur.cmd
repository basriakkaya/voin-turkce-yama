@echo off
chcp 65001 >nul
title VOIN Turkce Yama - Kurulum
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1"
echo.
pause
