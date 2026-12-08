@echo off
:: ============================================================================
:: AETHERIA GAME SERVER - Start Script
:: ============================================================================

echo.
echo ╔══════════════════════════════════════════╗
echo ║     AETHERIA GAME SERVER - START        ║
echo ╚══════════════════════════════════════════╝
echo.

:: Check Node.js
where node >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Node.js not found! Please install Node.js 20+
    pause
    exit /b 1
)

echo ✅ Node.js found
echo.

:: Install dependencies
if not exist "node_modules" (
    echo ⏳ Installing dependencies...
    call npm install
)

:: Create .env if not exists
if not exist ".env" (
    echo Creating .env from defaults...
    copy .env.example .env >nul
)

echo.
echo 🚀 Starting AETHERIA Game Server...
echo.

:: Start server
npm run dev

pause