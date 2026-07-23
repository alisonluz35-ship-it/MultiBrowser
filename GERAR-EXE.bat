@echo off
title Gerar instalador MultiBrowser MVP
cd /d "%~dp0"

call npm run build:win

echo.
echo Verifique o resultado dentro da pasta dist.
echo.

pause
