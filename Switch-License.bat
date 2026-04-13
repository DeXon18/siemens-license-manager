@echo off
REM ============================================================================
REM   ATS GLOBAL SPAIN | SIEMENS LICENSE MANAGER
REM   Developer: Oskar Blazquez
REM   Email:     Oskar.Blazquez@ats-global.com | Soporte@ats-global.com
REM ============================================================================
TITLE ATS GLOBAL - SIEMENS LICENSE MANAGER
CLS

REM 1. Verificacion de Privilegios (Admin Check)
REM ----------------------------------------------------------------------------
openfiles >nul 2>&1
if %errorlevel% NEQ 0 (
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
    echo    2. Haga CLIC DERECHO en el archivo "Switch-License.bat".
    echo    3. Seleccione "EJECUTAR COMO ADMINISTRADOR".
    echo.
    echo  ======================================================================
    echo.
    pause
    exit /b
)

REM 2. Secuencia de Arranque
REM ----------------------------------------------------------------------------
color 0B
echo.
echo  ======================================================================
echo    SIEMENS LICENSE MANAGER  ::  Designcenter NX  ^|  Simcenter 3D
echo  ======================================================================
echo.

REM Situarse en la raiz
cd /d "%~dp0"
echo   [ OK ] Directorio Raiz Montado: %CD%

REM 3. Verificacion de Integridad
REM ----------------------------------------------------------------------------
if not exist "SiemensLicenseManager.ps1" (
    color 0C
    echo.
    echo   [FAIL] ERROR CRITICO: Archivo "SiemensLicenseManager.ps1" perdido.
    echo          Verifique que ambos archivos esten en la misma carpeta.
    echo.
    pause
    exit /b
)
echo   [ OK ] Integridad de Archivos Verificada.
echo.
echo   [ ^>^> ] INICIANDO UTILIDAD DE CONFIGURACION...
echo.

timeout /t 1 >nul

REM 4. Ejecucion del Motor
REM ----------------------------------------------------------------------------
start "Siemens License Manager" powershell.exe -NoLogo -NoExit -NoProfile -ExecutionPolicy Bypass -File ".\SiemensLicenseManager.ps1"
exit
