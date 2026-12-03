@echo off
rem 定位 OSS CAD Suite 并设置 PATH。
rem 查找顺序: %OSS_CAD_SUITE% -> 仓库内 oss-cad-suite -> 仓库旁边 oss-cad-suite
rem           -> C:\oss-cad-suite -> %USERPROFILE%\oss-cad-suite -> %LOCALAPPDATA%\oss-cad-suite
rem 放在 D 盘等任意位置都可以, 用 setx OSS_CAD_SUITE 指定即可。
rem 输出一律用英文: Windows 控制台默认代码页可能是 936, 中文会乱码。
setlocal EnableExtensions

if defined OSS_CAD_SUITE if exist "%OSS_CAD_SUITE%\environment.bat" goto :found

for %%D in ("%~dp0..\oss-cad-suite" "%~dp0..\..\oss-cad-suite" "C:\oss-cad-suite" "%USERPROFILE%\oss-cad-suite" "%LOCALAPPDATA%\oss-cad-suite") do (
    if exist "%%~fD\environment.bat" (
        set "OSS_CAD_SUITE=%%~fD"
        goto :found
    )
)

echo.
echo ERROR: OSS CAD Suite not found.
echo.
echo Searched these locations:
for %%P in ("%~dp0..\oss-cad-suite" "%~dp0..\..\oss-cad-suite" "C:\oss-cad-suite" "%USERPROFILE%\oss-cad-suite" "%LOCALAPPDATA%\oss-cad-suite") do echo   %%~fP
echo.
echo Point to your copy, for example:
echo   set  OSS_CAD_SUITE=D:\fpga\oss-cad-suite     ^(this window only^)
echo   setx OSS_CAD_SUITE=D:\fpga\oss-cad-suite     ^(all new windows^)
echo.
echo See docs\WINDOWS.md for details.
echo.
exit /b 1

:found
call "%OSS_CAD_SUITE%\environment.bat" >nul 2>&1
where yosys >nul 2>&1
if errorlevel 1 (
    echo ERROR: found %OSS_CAD_SUITE% but yosys is still not on PATH.
    echo        Check that the archive was fully extracted.
    exit /b 1
)
endlocal & set "OSS_CAD_SUITE=%OSS_CAD_SUITE%" & set "PATH=%PATH%" & set "PYTHON_EXECUTABLE=%PYTHON_EXECUTABLE%"
exit /b 0
