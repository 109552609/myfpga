@echo off
rem 综合 -> 布局布线 -> 打包 bitstream, 等价于 make bit。
rem 输出用英文, 避免 Windows 控制台中文乱码。
setlocal EnableExtensions
call "%~dp0env.bat"
if errorlevel 1 exit /b 1
cd /d "%~dp0.."
if not exist build mkdir build

echo [1/3] yosys: synthesize
yosys -q -p "read_verilog src\blink.v src\icestick_top.v; synth_ice40 -top icestick_top -json build\blink.json"
if errorlevel 1 (
    echo [FAIL] yosys synthesis failed
    exit /b 1
)

echo [2/3] nextpnr-ice40: place and route
nextpnr-ice40 --hx1k --package tq144 --freq 12 --json build\blink.json --pcf constraints\icestick.pcf --asc build\blink.asc --report build\blink.rpt
if errorlevel 1 (
    echo [FAIL] nextpnr failed
    exit /b 1
)

echo [3/3] icepack: build bitstream
icepack build\blink.asc build\blink.bin
if errorlevel 1 (
    echo [FAIL] icepack failed
    exit /b 1
)

echo.
echo Done: build\blink.bin
exit /b 0
