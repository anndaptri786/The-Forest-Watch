@echo off
cd /d "%~dp0"
echo Mengizinkan server The Forest Watch di Windows Firewall...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\allow_firewall.ps1"
pause
