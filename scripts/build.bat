@echo off
rem ============================================================
rem One-click build & download launcher (Windows)
rem - Synthesize / Implement / Generate bitstream / Program FPGA
rem - Actual flow is implemented in run_all.tcl in this directory
rem - NOTE: keep this file pure ASCII to avoid cmd codepage issues
rem ============================================================
setlocal

rem ---------- Vivado install path (modify if needed) ----------
set VIVADO_BIN=D:\amd_fpga\2025.2\Vivado\bin

rem ---------- auto-detect this script's directory ----------
set SCRIPTS_DIR=%~dp0
set TCL_SCRIPT=%SCRIPTS_DIR%run_all.tcl

if not exist "%VIVADO_BIN%\vivado.bat" (
    echo [ERROR] Vivado not found: %VIVADO_BIN%
    echo         Please check VIVADO_BIN at the top of this file.
    exit /b 1
)

if not exist "%TCL_SCRIPT%" (
    echo [ERROR] run_all.tcl not found: %TCL_SCRIPT%
    exit /b 1
)

echo ============================================
echo  Start one-click build and download ...
echo  Vivado: %VIVADO_BIN%
echo  TCL   : %TCL_SCRIPT%
echo ============================================

call "%VIVADO_BIN%\vivado.bat" -mode batch -source "%TCL_SCRIPT%"
set RET=%ERRORLEVEL%

if %RET% NEQ 0 (
    echo.
    echo [ERROR] Build FAILED, error code: %RET%
    echo         Please check the Vivado log above.
    exit /b %RET%
)

echo.
echo [OK] All done.
endlocal
