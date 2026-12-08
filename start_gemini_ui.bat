@echo off
setlocal
title Gemini Local (Ollama + Internet) - Server Attivo
cd /d "%~dp0"

where node >nul 2>&1
if errorlevel 1 (
    echo [ERRORE] Node.js non trovato nel PATH. Installa Node.js e riprova.
    pause
    exit /b 1
)

set "GEMINI_UI_HOST=127.0.0.1"
set "GEMINI_UI_PORT=3000"

echo ==============================================================
echo   Avvio Gemini Local (Ollama + Internet + Context)
echo   URL: http://%GEMINI_UI_HOST%:%GEMINI_UI_PORT%
echo   Il server resta attivo finche questa finestra e aperta.
echo   Chiudi la finestra o premi CTRL+C per arrestarlo.
echo ==============================================================
echo.

REM Apre il browser dopo 1 secondo in background
start "" /b cmd /c "timeout /t 1 /nobreak >nul & start http://%GEMINI_UI_HOST%:%GEMINI_UI_PORT%"

REM Avvia il server in foreground (termina automaticamente quando il .bat viene chiuso)
node "%~dp0gemini_ui_server.js"

echo.
echo [INFO] Server arrestato.
pause
endlocal
