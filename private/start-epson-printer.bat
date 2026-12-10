@echo off
title Photobooth Epson A4 Print Bridge
echo.
echo Starting Photobooth Windows Epson A4 Print Bridge...
echo (Keep this window open while using the Print button in Photobooth.)
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\epson-print-bridge.ps1" %*
pause
