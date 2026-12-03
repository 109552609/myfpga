@echo off
rem 编译并运行 blink 的 testbench, 等价于 make sim。
rem 输出用英文, 避免 Windows 控制台中文乱码。
setlocal EnableExtensions
call "%~dp0env.bat"
if errorlevel 1 exit /b 1
cd /d "%~dp0.."
if not exist build mkdir build

echo [1/2] iverilog: compile testbench
iverilog -g2012 -Wall -o build\blink_sim.vvp src\blink.v sim\blink_tb.v
if errorlevel 1 (
    echo [FAIL] iverilog reported errors
    exit /b 1
)

echo [2/2] vvp: run simulation
vvp build\blink_sim.vvp
if errorlevel 1 (
    echo [FAIL] simulation self-check failed
    exit /b 1
)
exit /b 0
