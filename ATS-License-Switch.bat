@echo off
REM ============================================================================
REM   ATS GLOBAL SPAIN | ATS LICENSE SWITCH
REM   para Siemens Designcenter NX y Simcenter 3D
REM   Developer: Oskar Blazquez
REM   Email:     Oskar.Blazquez@ats-global.com | Soporte@ats-global.com
REM ============================================================================

TITLE ATS License Switch
CLS

REM 1. Verificacion de Privilegios (Admin Check)
REM    Sin Admin se permite continuar si IT instalo el servicio de licencias
REM ----------------------------------------------------------------------------
set "RUNMODE=Administrador"
openfiles >nul 2>&1
if %errorlevel% EQU 0 goto :PRIV_OK

set "RUNMODE=Servicio de licencias (usuario estandar)"
reg query "HKLM\SOFTWARE\ATS\LicenseSwitch\Request" >nul 2>&1
if %errorlevel% EQU 0 goto :PRIV_OK

color 4F
echo.
echo  ======================================================================
echo   [ ! ]  E R R O R   D E   P E R M I S O S
echo  ======================================================================
echo.
echo    El script requiere privilegios elevados para cambiar configuraciones.
echo.
echo    INSTRUCCIONES:
echo    1. Cierre esta ventana.
echo    2. Haga CLIC DERECHO en el archivo "ATS-License-Switch.bat".
echo    3. Seleccione "EJECUTAR COMO ADMINISTRADOR".
echo.
echo    O pida a IT que lo abra como Administrador y elija la opcion [I]
echo    una sola vez para no necesitar permisos de Administrador.
echo.
echo  ======================================================================
echo.
pause
exit /b

:PRIV_OK

REM 2. Secuencia de Arranque
REM ----------------------------------------------------------------------------
REM Color 1F = Fondo Azul, Letras Blancas (azul corporativo ATS)
color 1F

echo.
echo  ======================================================================
echo    ATS LICENSE SWITCH  ::  Designcenter NX / Simcenter 3D
echo  ======================================================================
echo.

REM Rutas completas con %~dp0 (en lugar de cd) para que funcione tambien
REM desde una carpeta de red \\servidor\... (cd no admite rutas UNC)
set "SCRIPT=%~dp0ATS-License-Switch.ps1"
echo   [ OK ] Directorio Raiz Montado: %~dp0
echo   [ OK ] Modo de Ejecucion: %RUNMODE%

REM 3. Verificacion de Integridad
REM ----------------------------------------------------------------------------
if not exist "%SCRIPT%" (
    color 0C
    echo.
    echo   [FAIL] ERROR CRITICO: Archivo "ATS-License-Switch.ps1" perdido.
    echo          Verifique que ambos archivos esten en la misma carpeta.
    pause
    exit /b
)

echo   [ OK ] Integridad de Archivos Verificada.
echo.
echo   [ ^>^> ] INICIANDO UTILIDAD DE CONFIGURACION...
echo.

REM Pequeña pausa dramática
timeout /t 1 >nul

REM 4. Ejecucion del Motor
REM ----------------------------------------------------------------------------
REM Lanzamos PowerShell en nueva ventana (start) pero NO maximizada (sin /MAX)
REM Sin -NoExit: la ventana se cierra al elegir [Q] Salir
start "ATS License Switch" powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"

exit
