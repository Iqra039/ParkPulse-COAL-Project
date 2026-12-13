@echo off
setlocal
cd /d "%~dp0"
if not exist asm\parking.exe (
  echo Build first by running build.bat
  pause
  exit /b 1
)
python -m pip install -r requirements.txt
python app.py
