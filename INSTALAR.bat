@echo off
title Instalacao MultiBrowser MVP
cd /d "%~dp0"

echo.
echo Instalando Electron, Playwright e Electron Builder...
echo.

call npm install electron playwright electron-builder

if errorlevel 1 goto erro

echo.
echo Instalando Chromium do Playwright...
echo.

call npx playwright install chromium

if errorlevel 1 goto erro

echo.
echo Instalacao concluida.
echo Agora execute INICIAR.bat
echo.

pause
exit /b 0

:erro

echo.
echo Ocorreu um erro durante a instalacao.
echo Confirme se o Node.js LTS esta instalado.
echo.

pause
exit /b 1
