@echo off
rem 把 build\blink.bin 烧进板子, 等价于 make prog。
rem Windows 上 iceprog 需要 libusb 驱动, 用 Zadig 给 iCEstick 装一次即可。
setlocal EnableExtensions
call "%~dp0env.bat"
if errorlevel 1 exit /b 1
cd /d "%~dp0.."
if not exist build\blink.bin (
    echo ERROR: build\blink.bin not found, run windows\build.bat first
    exit /b 1
)
iceprog build\blink.bin
if errorlevel 1 (
    echo [FAIL] iceprog failed. Check the board is plugged in and the driver is installed.
    exit /b 1
)
