@echo off
chcp 65001 >nul
title VOIN Turkce Yama - Kaldirma
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0scripts\Uninstall.ps1"
echo.
pause
