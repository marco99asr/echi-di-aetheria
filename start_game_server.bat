@echo off
setlocal
title Echi di Aetheria - Server Autoritativo MMORPG (Node.js :8080)
cd /d "%~dp0"

where node >nul 2>&1
if errorlevel 1 (
    echo [ERRORE] Node.js non trovato nel PATH. Installa Node.js e riprova.
    pause
    exit /b 1
)

echo ==================================================================
echo   ECHI DI AETHERIA - Authoritative MMORPG Backend (20 Hz)
echo   WebSocket: ws://127.0.0.1:8080
echo   Health API: http://127.0.0.1:8080/health
echo   Il server resta attivo finche questa finestra e aperta.
echo   Apri game_client/ in Godot 4 e premi F5 per giocare!
echo   Premi CTRL+C o chiudi questa finestra per arrestare il server.
echo ==================================================================
echo.

node "%~dp0game_server\server.js"

echo.
echo [INFO] Game Server arrestato.
pause
endlocal
