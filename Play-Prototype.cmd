@echo off
setlocal
cd /d "%~dp0"
where g++ >nul 2>&1
if errorlevel 1 (
    echo MinGW g++ was not found on PATH. Install a C++ compiler or use CMake.
    exit /b 1
)
if not exist build mkdir build
g++ -std=c++14 -Wall -Wextra -Wpedantic -I src src/match.cpp src/opponent.cpp src/single_player.cpp src/cli.cpp -o build\minusone_cli.exe
if errorlevel 1 exit /b 1
build\minusone_cli.exe %*
exit /b %errorlevel%
