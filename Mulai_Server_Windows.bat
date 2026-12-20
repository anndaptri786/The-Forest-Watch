@echo off
cd /d "%~dp0"
echo Menyiapkan server The Forest Watch...
set "PY_CMD="
where py >nul 2>nul
if not errorlevel 1 (
  py -3 --version >nul 2>nul
  if not errorlevel 1 set "PY_CMD=py -3"
)
if not defined PY_CMD (
  where python >nul 2>nul
  if not errorlevel 1 (
    python --version >nul 2>nul
    if not errorlevel 1 set "PY_CMD=python"
  )
)
if not defined PY_CMD (
  echo.
  echo Python 3 belum terpasang di komputer ini.
  echo Silakan unduh dan install dari https://www.python.org/downloads/
  echo PENTING: saat install, centang "Add python.exe to PATH".
  start "" "https://www.python.org/downloads/"
  pause
  exit /b 1
)
%PY_CMD% scripts\start_server.py %*
pause
