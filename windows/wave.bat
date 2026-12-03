@echo off
rem 用 GTKWave 打开仿真波形。
setlocal EnableExtensions
call "%~dp0env.bat"
if errorlevel 1 exit /b 1
cd /d "%~dp0.."
if not exist build\blink.vcd (
    echo ERROR: build\blink.vcd not found, run windows\sim.bat first
    exit /b 1
)
start "" gtkwave build\blink.vcd
