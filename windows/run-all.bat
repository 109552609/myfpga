@echo off
rem 一键跑完 Windows 上支持的全部流程。
rem 注意: vendor/ 里的工程依赖 bash 和 riscv 工具链, Windows 上不支持。
setlocal EnableExtensions
set "FAILED="

echo ============================================================
echo   1/2  simulation
echo ============================================================
call "%~dp0sim.bat"
if errorlevel 1 set "FAILED=1"

echo.
echo ============================================================
echo   2/2  bitstream
echo ============================================================
call "%~dp0build.bat"
if errorlevel 1 set "FAILED=1"

echo.
echo ============================================================
if defined FAILED (
    echo   RESULT: FAILED
    echo ============================================================
    exit /b 1
)
echo   RESULT: ALL PASSED
echo ============================================================
exit /b 0
