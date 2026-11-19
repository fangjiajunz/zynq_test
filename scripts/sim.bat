@echo off
rem ============================================================
rem Run Vivado XSim behavioral simulations (tb_pwm & tb_breath_led)
rem - Pure ASCII to avoid cmd codepage issues
rem ============================================================
setlocal

set VIVADO_BIN=D:\amd_fpga\2025.2\Vivado\bin
set SCRIPTS_DIR=%~dp0
set TCL_SCRIPT=%SCRIPTS_DIR%run_sim.tcl

if not exist "%VIVADO_BIN%\vivado.bat" (
    echo [ERROR] Vivado not found: %VIVADO_BIN%
    exit /b 1
)

set LOG_DIR=%SCRIPTS_DIR%logs
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

pushd "%LOG_DIR%"
call "%VIVADO_BIN%\vivado.bat" -mode batch -notrace -source "%TCL_SCRIPT%"
set RET=%ERRORLEVEL%
popd

if %RET% NEQ 0 (
    echo [ERROR] Simulation FAILED, error code: %RET%
    exit /b %RET%
)

echo [OK] All simulations passed.
endlocal
