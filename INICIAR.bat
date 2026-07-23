@echo off
title MultiBrowser MVP
cd /d "%~dp0"

if not exist node_modules (
  echo As dependencias ainda nao foram instaladas.
  echo Execute primeiro o arquivo INSTALAR.bat
  pause
  exit /b 1
)

call npm start

pause
