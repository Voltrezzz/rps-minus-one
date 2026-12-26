@echo off
setlocal
cd /d "%~dp0"
where g++ >nul 2>&1
if errorlevel 1 (
    echo MinGW g++ was not found on PATH.
    exit /b 1
)
where node >nul 2>&1
if errorlevel 1 (
    echo Node.js was not found on PATH.
    exit /b 1
)
if not exist build mkdir build
g++ -std=c++14 -Wall -Wextra -Wpedantic -I src src/match.cpp src/opponent.cpp src/single_player.cpp src/bridge.cpp -o build\minusone_bridge.exe
if errorlevel 1 exit /b 1
node web\server.mjs
