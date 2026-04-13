# ============================================================
#   SIEMENS LICENSE MANAGER
#   ATS Global Spain
#   Developer: Oskar Blazquez (Oskar.Blazquez@ats-global.com)
# ============================================================

# Comprobar privilegios de Administrador
if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning 'Se recomienda ejecutar como Administrador para asegurar acceso completo al registro.'
}

# --- PALETA DE COLORES ---
$global:colorFrame     = "DarkYellow"
$global:colorBrand     = "DarkGray"
$global:colorText      = "White"
$global:colorHeader    = "Gray"
$global:colorInfo      = "DarkCyan"
$global:colorVersion   = "Cyan"
$global:colorPath      = "DarkGray"
$global:colorSuccess   = "Green"
$global:colorWarning   = "Yellow"
$global:colorError     = "Red"
$global:colorProtected = "DarkGreen"

# --- ARCHIVOS DE CONFIGURACION ---
$configFileNX  = Join-Path $PSScriptRoot "config_nx.json"
$configFileSC  = Join-Path $PSScriptRoot "config_simcenter.json"

$global:LocalServerNX       = ""
$global:LocalServerSimcenter = ""

# ============================================================
# CONFIG NX
# ============================================================
function Initialize-NXConfig {
    if (Test-Path $configFileNX) {
        try {
            $json = Get-Content $configFileNX -Raw | ConvertFrom-Json
            if ($json.LocalServer) {
                $global:LocalServerNX = $json.LocalServer
                return
            }
        } catch {
            Write-Warning "Error leyendo config_nx.json. Se regenerara."
        }
    }

    $currentEnv = [Environment]::GetEnvironmentVariable("SPLM_LICENSE_SERVER", "Machine")
    $detectedLocal = ""

    if ($currentEnv -and $currentEnv -match "@" -and $currentEnv -notmatch "cloud") {
        $detectedLocal = $currentEnv
    } else {
        Clear-Host
        Write-Host " █ CONFIGURACION INICIAL - DESIGNCENTER NX" -ForegroundColor $global:colorWarning
        Write-Host ""
        Write-Host " No se detecto un servidor de licencias local configurado para NX."
        Write-Host " Por favor, introduzca el servidor de licencias LOCAL."
        Write-Host " Ejemplo: 29000@10.34.16.25" -ForegroundColor $global:colorHeader
        Write-Host ""
        $inputVal = Read-Host " Servidor Local > "
        $detectedLocal = if ([string]::IsNullOrWhiteSpace($inputVal)) { "28000@localhost" } else { $inputVal.Trim() }
    }

    Save-NXConfig $detectedLocal
}

function Save-NXConfig {
    param ([string]$NewServer)
    $global:LocalServerNX = $NewServer
    @{ LocalServer = $NewServer } | ConvertTo-Json | Set-Content $configFileNX
}

function Set-NXLocalConfiguration {
    Clear-Host
    Write-Host " █ MODIFICAR SERVIDOR LOCAL - NX" -ForegroundColor $global:colorWarning
    Write-Host ""
    Write-Host " Valor actual: $global:LocalServerNX" -ForegroundColor $global:colorHeader
    Write-Host ""
    Write-Host " Introduzca el nuevo valor del servidor local."
    Write-Host " (Presione ENTER sin escribir nada para cancelar)" -ForegroundColor $global:colorPath
    Write-Host ""
    $inputVal = Read-Host " Nuevo Servidor Local > "

    if (-not [string]::IsNullOrWhiteSpace($inputVal)) {
        Save-NXConfig $inputVal.Trim()
        Write-Host ""
        Write-Host " [ OK ] Configuracion actualizada exitosamente." -ForegroundColor $global:colorSuccess
        Start-Sleep -Seconds 2
    } else {
        Write-Host " [ CANCELADO ] No se realizaron cambios." -ForegroundColor $global:colorWarning
        Start-Sleep -Seconds 1
    }
}

# ============================================================
# CONFIG SIMCENTER 3D
# ============================================================
function Initialize-SimcenterConfig {
    if (Test-Path $configFileSC) {
        try {
            $json = Get-Content $configFileSC -Raw | ConvertFrom-Json
            if ($json.LocalServer) {
                $global:LocalServerSimcenter = $json.LocalServer
                return
            }
        } catch {
            Write-Warning "Error leyendo config_simcenter.json. Se regenerara."
        }
    }

    $currentEnv = [Environment]::GetEnvironmentVariable("SPLM_LICENSE_SERVER", "Machine")
    $detectedLocal = ""

    if ($currentEnv -and $currentEnv -match "@" -and $currentEnv -notmatch "cloud") {
        $detectedLocal = $currentEnv
    } else {
        Clear-Host
        Write-Host " █ CONFIGURACION INICIAL - SIMCENTER 3D" -ForegroundColor $global:colorWarning
        Write-Host ""
        Write-Host " No se detecto un servidor de licencias local configurado para Simcenter 3D."
        Write-Host " Por favor, introduzca el servidor de licencias LOCAL."
        Write-Host " Ejemplo: 29000@10.34.16.25" -ForegroundColor $global:colorHeader
        Write-Host ""
        $inputVal = Read-Host " Servidor Local > "
        $detectedLocal = if ([string]::IsNullOrWhiteSpace($inputVal)) { "28000@localhost" } else { $inputVal.Trim() }
    }

    Save-SimcenterConfig $detectedLocal
}

function Save-SimcenterConfig {
    param ([string]$NewServer)
    $global:LocalServerSimcenter = $NewServer
    @{ LocalServer = $NewServer } | ConvertTo-Json | Set-Content $configFileSC
}

function Set-SimcenterLocalConfiguration {
    Clear-Host
    Write-Host " █ MODIFICAR SERVIDOR LOCAL - SIMCENTER 3D" -ForegroundColor $global:colorWarning
    Write-Host ""
    Write-Host " Valor actual: $global:LocalServerSimcenter" -ForegroundColor $global:colorHeader
    Write-Host ""
    Write-Host " Introduzca el nuevo valor del servidor local."
    Write-Host " (Presione ENTER sin escribir nada para cancelar)" -ForegroundColor $global:colorPath
    Write-Host ""
    $inputVal = Read-Host " Nuevo Servidor Local > "

    if (-not [string]::IsNullOrWhiteSpace($inputVal)) {
        Save-SimcenterConfig $inputVal.Trim()
        Write-Host ""
        Write-Host " [ OK ] Configuracion actualizada exitosamente." -ForegroundColor $global:colorSuccess
        Start-Sleep -Seconds 2
    } else {
        Write-Host " [ CANCELADO ] No se realizaron cambios." -ForegroundColor $global:colorWarning
        Start-Sleep -Seconds 1
    }
}

# ============================================================
# FUNCIONES AUXILIARES
# ============================================================
function Get-NXVersionNumber {
    param ([string]$Name)
    # Soporta "NX 2312" y "Designcenter 2512"
    if ($Name -match "(?:NX|Designcenter)\s*(\d+)") { return [int]$matches[1] }
    return 0
}

function Write-Header {
    param ([string]$Product, [string]$SubTitle)
    Clear-Host
    Write-Host ""
    Write-Host ' █▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host 'DX-CORE ' -NoNewline -ForegroundColor $global:colorText
    Write-Host ':: ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host "$Product" -NoNewline -ForegroundColor $global:colorFrame
    $pad = 72 - $Product.Length
    Write-Host (' ' * $pad) -NoNewline
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host '▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀' -NoNewline -ForegroundColor $global:colorBrand
    Write-Host '                           ' -NoNewline
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█' -ForegroundColor $global:colorFrame
    Write-Host ''
    Write-Host '   ATS GLOBAL SPAIN' -ForegroundColor $global:colorHeader
    Write-Host '   Developer: Oskar Blazquez (Oskar.Blazquez@ats-global.com)' -ForegroundColor $global:colorFrame
    Write-Host '   --------------------------------------------------------------------------' -ForegroundColor $global:colorBrand
    Write-Host ''
}

# ============================================================
# MENU PRINCIPAL
# ============================================================
function Show-MainMenu {
    Clear-Host
    Write-Host ""
    Write-Host ' █▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host 'DX-CORE ' -NoNewline -ForegroundColor $global:colorText
    Write-Host ':: ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host 'SIEMENS LICENSE MANAGER' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host '                                         ' -NoNewline
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host '▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀' -NoNewline -ForegroundColor $global:colorBrand
    Write-Host '                           ' -NoNewline
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█' -ForegroundColor $global:colorFrame
    Write-Host ''
    Write-Host '   ATS GLOBAL SPAIN' -ForegroundColor $global:colorHeader
    Write-Host '   Developer: Oskar Blazquez (Oskar.Blazquez@ats-global.com)' -ForegroundColor $global:colorFrame
    Write-Host '   --------------------------------------------------------------------------' -ForegroundColor $global:colorBrand
    Write-Host ''
    Write-Host ' SELECCIONA EL PRODUCTO:' -ForegroundColor $global:colorInfo
    Write-Host ''
    Write-Host ' [1] ' -NoNewline -ForegroundColor $global:colorVersion
    Write-Host 'Designcenter NX' -ForegroundColor $global:colorText
    Write-Host ' [2] ' -NoNewline -ForegroundColor $global:colorVersion
    Write-Host 'Simcenter 3D' -ForegroundColor $global:colorText
    Write-Host ''
    Write-Host ' [Q] ' -NoNewline -ForegroundColor $global:colorPath
    Write-Host 'Salir' -ForegroundColor $global:colorText
    Write-Host ''
    Write-Host '   --------------------------------------------------------------------------' -ForegroundColor $global:colorBrand
    Write-Host ''
}

# ============================================================
# MENU NX - STATUS
# ============================================================
function Get-NXLicenseStatus {
    Write-Header -Product "SIEMENS NX LICENSE AUDITOR" -SubTitle ""

    $envLicense = [Environment]::GetEnvironmentVariable("SPLM_LICENSE_SERVER", "Machine")
    Write-Host ' [ SISTEMA ] ' -NoNewline -ForegroundColor $global:colorInfo
    Write-Host 'SPLM_LICENSE_SERVER : ' -NoNewline -ForegroundColor $global:colorFrame
    if ($envLicense) {
        Write-Host "$envLicense" -ForegroundColor $global:colorSuccess
    } else {
        Write-Host '( NO DEFINIDA )' -ForegroundColor $global:colorWarning
    }

    Write-Host ' [ CONFIG  ] ' -NoNewline -ForegroundColor $global:colorInfo
    Write-Host 'Servidor Local (Saved)  : ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host "$global:LocalServerNX" -ForegroundColor $global:colorInfo
    Write-Host ''

    Write-Host ' [ VERSIONES INSTALADAS ]' -ForegroundColor $global:colorInfo
    Write-Host ''
    Write-Host '   VERSION                  ARQ.    ESTADO        CONFIGURACION LICENCIA' -ForegroundColor $global:colorHeader
    Write-Host '   ======================   ====    ============  =========================================' -ForegroundColor $global:colorBrand

    $siemensRoots = @(
        @{ Path = "HKLM:\SOFTWARE\Siemens"; Arch = "x64" },
        @{ Path = "HKLM:\SOFTWARE\WOW6432Node\Siemens"; Arch = "x86" }
    )
    $totalFound = 0

    foreach ($rootObj in $siemensRoots) {
        $root = $rootObj.Path
        $arch = $rootObj.Arch
        if (Test-Path $root) {
            $nxVersions = Get-ChildItem -Path $root | Where-Object { $_.PSChildName -like "NX *" -or ($_.PSChildName -like "Designcenter *" -and $_.PSChildName -notlike "Designcenter 3D*") }
            if ($nxVersions) {
                foreach ($versionKey in $nxVersions) {
                    $totalFound++
                    $versionName = $versionKey.PSChildName
                    Write-Host "   > $versionName".PadRight(28) -NoNewline -ForegroundColor $global:colorVersion
                    Write-Host "$arch".PadRight(8) -NoNewline -ForegroundColor $global:colorPath
                    try {
                        $prop = Get-ItemProperty -Path $versionKey.PSPath -Name "LICENSESERVER" -ErrorAction SilentlyContinue
                        if ($prop -and $prop.LICENSESERVER) {
                            $val = $prop.LICENSESERVER
                            $vNum = Get-NXVersionNumber -Name $versionName
                            $isLegacy = ($vNum -gt 0 -and $vNum -le 2312)
                            if ($val -match "cloud") {
                                Write-Host '[ NUBE ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorVersion
                            } elseif ($isLegacy) {
                                Write-Host '[ PROTEGIDO ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorProtected
                            } else {
                                Write-Host '[ OK ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorSuccess
                            }
                            Write-Host "$val" -ForegroundColor $global:colorText
                        } else {
                            Write-Host '[ VACIO ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorError
                            Write-Host '(No definida)' -ForegroundColor $global:colorPath
                        }
                    } catch {
                        Write-Host '[ ERROR ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorError
                        Write-Host 'Acceso Denegado' -ForegroundColor $global:colorError
                    }
                }
            }
        }
    }

    $commonLicPath = "HKCU:\Software\Siemens_PLM_Software\Common_Licensing"
    if (Test-Path $commonLicPath) {
        $totalFound++
        Write-Host "   > Common Lic.".PadRight(28) -NoNewline -ForegroundColor $global:colorVersion
        Write-Host "HKCU".PadRight(8) -NoNewline -ForegroundColor $global:colorPath
        try {
            $prop = Get-ItemProperty -Path $commonLicPath -Name "NX_SERVER" -ErrorAction SilentlyContinue
            if ($prop -and $prop.NX_SERVER) {
                $val = $prop.NX_SERVER
                if ($val -match "cloud") {
                    Write-Host '[ NUBE ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorVersion
                } else {
                    Write-Host '[ OK ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorSuccess
                }
                Write-Host "$val" -ForegroundColor $global:colorText
            } else {
                Write-Host '[ VACIO ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorError
                Write-Host '(No definida)' -ForegroundColor $global:colorPath
            }
        } catch {
            Write-Host '[ ERROR ]'.PadRight(14) -NoNewline -ForegroundColor $global:colorError
            Write-Host 'Acceso Denegado' -ForegroundColor $global:colorError
        }
    }

    if ($totalFound -eq 0) {
        Write-Host ''
        Write-Host '   ( ! ) No se encontraron instalaciones de NX.' -ForegroundColor $global:colorWarning
    }

    Write-Host ''
    Write-Host '   --------------------------------------------------------------------------' -ForegroundColor $global:colorBrand
    Write-Host "   TOTAL: $totalFound Entradas Encontradas." -ForegroundColor $global:colorInfo
}

# ============================================================
# MENU NX - SWITCH
# ============================================================
function Invoke-NXLicenseSwitch {
    param ([string]$Mode)
    $targetVal = if ($Mode -eq "cloud") { "cloud" } else { $global:LocalServerNX }

    Write-Host ""
    Write-Host " [ PROCESANDO CAMBIOS... ]" -ForegroundColor $global:colorWarning
    Write-Host ""

    try {
        [Environment]::SetEnvironmentVariable("SPLM_LICENSE_SERVER", $targetVal, "Machine")
        Write-Host "   [ SISTEMA ] Variable de entorno actualizada a: $targetVal" -ForegroundColor $global:colorSuccess
    } catch {
        Write-Host "   [ ERROR ] No se pudo cambiar variable de entorno (¿Permisos?)" -ForegroundColor $global:colorError
    }

    $siemensRoots = @("HKLM:\SOFTWARE\Siemens", "HKLM:\SOFTWARE\WOW6432Node\Siemens")
    foreach ($root in $siemensRoots) {
        if (Test-Path $root) {
            $nxVersions = Get-ChildItem -Path $root | Where-Object { $_.PSChildName -like "NX *" -or ($_.PSChildName -like "Designcenter *" -and $_.PSChildName -notlike "Designcenter 3D*") }
            foreach ($key in $nxVersions) {
                $vName = $key.PSChildName
                $vNum = Get-NXVersionNumber -Name $vName
                if ($vNum -gt 0 -and $vNum -le 2312 -and $Mode -eq "cloud") {
                    Write-Host "   [ PROTEGIDO ] $vName es version legacy (<= 2312). Se mantiene en LOCAL." -ForegroundColor $global:colorPath
                    continue
                }
                try {
                    Set-ItemProperty -Path $key.PSPath -Name "LICENSESERVER" -Value $targetVal -ErrorAction Stop
                    Write-Host "   [ OK ] $vName actualizado a $targetVal" -ForegroundColor $global:colorSuccess
                } catch {
                    Write-Host "   [ ERROR ] $vName fallo al actualizar." -ForegroundColor $global:colorError
                }
            }
        }
    }

    $commonLicPath = "HKCU:\Software\Siemens_PLM_Software\Common_Licensing"
    if (Test-Path $commonLicPath) {
        try {
            Set-ItemProperty -Path $commonLicPath -Name "NX_SERVER" -Value $targetVal -ErrorAction Stop
            Write-Host "   [ OK ] Common Licensing (HKCU) actualizado a $targetVal" -ForegroundColor $global:colorSuccess
        } catch {
            Write-Host "   [ ERROR ] Common Licensing (HKCU) fallo al actualizar." -ForegroundColor $global:colorError
        }
    }

    Start-Sleep -Seconds 2
}

# ============================================================
# MENU SIMCENTER 3D - STATUS
# ============================================================
function Get-SimcenterLicenseStatus {
    Write-Header -Product "SIMCENTER 3D LICENSE AUDITOR" -SubTitle ""

    $envLicense = [Environment]::GetEnvironmentVariable("SPLM_LICENSE_SERVER", "Machine")
    Write-Host ' [ SISTEMA ] ' -NoNewline -ForegroundColor $global:colorInfo
    Write-Host 'SPLM_LICENSE_SERVER : ' -NoNewline -ForegroundColor $global:colorFrame
    if ($envLicense) {
        Write-Host "$envLicense" -ForegroundColor $global:colorSuccess
    } else {
        Write-Host '( NO DEFINIDA )' -ForegroundColor $global:colorWarning
    }

    Write-Host ' [ CONFIG  ] ' -NoNewline -ForegroundColor $global:colorInfo
    Write-Host 'Servidor Local (Saved)  : ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host "$global:LocalServerSimcenter" -ForegroundColor $global:colorInfo
    Write-Host ''

    Write-Host ' [ VERSIONES INSTALADAS ]' -ForegroundColor $global:colorInfo
    Write-Host ''
    Write-Host '   VERSION               ARQ.    ESTADO      CONFIGURACION LICENCIA' -ForegroundColor $global:colorHeader
    Write-Host '   ===================   ====    ======      =========================================' -ForegroundColor $global:colorBrand

    $siemensRoots = @(
        @{ Path = "HKLM:\SOFTWARE\Siemens"; Arch = "x64" },
        @{ Path = "HKLM:\SOFTWARE\WOW6432Node\Siemens"; Arch = "x86" }
    )
    $totalFound = 0

    foreach ($rootObj in $siemensRoots) {
        $root = $rootObj.Path
        $arch = $rootObj.Arch
        if (Test-Path $root) {
            $scVersions = Get-ChildItem -Path $root | Where-Object { $_.PSChildName -like "Simcenter 3D *" }
            if ($scVersions) {
                foreach ($versionKey in $scVersions) {
                    $totalFound++
                    $versionName = $versionKey.PSChildName
                    Write-Host "   > $versionName".PadRight(24) -NoNewline -ForegroundColor $global:colorVersion
                    Write-Host "$arch".PadRight(8) -NoNewline -ForegroundColor $global:colorPath
                    try {
                        $prop = Get-ItemProperty -Path $versionKey.PSPath -Name "LICENSESERVER" -ErrorAction SilentlyContinue
                        if ($prop -and $prop.LICENSESERVER) {
                            $val = $prop.LICENSESERVER
                            Write-Host '[ OK ]'.PadRight(12) -NoNewline -ForegroundColor $global:colorSuccess
                            Write-Host "$val" -ForegroundColor $global:colorText
                        } else {
                            Write-Host '[ VACIO ]'.PadRight(12) -NoNewline -ForegroundColor $global:colorError
                            Write-Host '(No definida)' -ForegroundColor $global:colorPath
                        }
                    } catch {
                        Write-Host '[ ERROR ]'.PadRight(12) -NoNewline -ForegroundColor $global:colorError
                        Write-Host 'Acceso Denegado' -ForegroundColor $global:colorError
                    }
                }
            }
        }
    }

    if ($totalFound -eq 0) {
        Write-Host ''
        Write-Host '   ( ! ) No se encontraron instalaciones de Simcenter 3D.' -ForegroundColor $global:colorWarning
    }

    Write-Host ''
    Write-Host '   --------------------------------------------------------------------------' -ForegroundColor $global:colorBrand
    Write-Host "   TOTAL: $totalFound Entradas Encontradas." -ForegroundColor $global:colorInfo
}

# ============================================================
# MENU SIMCENTER 3D - SWITCH
# ============================================================
function Invoke-SimcenterLicenseSwitch {
    $targetVal = $global:LocalServerSimcenter

    Write-Host ""
    Write-Host " [ PROCESANDO CAMBIOS... ]" -ForegroundColor $global:colorWarning
    Write-Host ""

    # 1. Variable de entorno
    try {
        [Environment]::SetEnvironmentVariable("SPLM_LICENSE_SERVER", $targetVal, "Machine")
        Write-Host "   [ SISTEMA ] Variable de entorno actualizada a: $targetVal" -ForegroundColor $global:colorSuccess
    } catch {
        Write-Host "   [ ERROR ] No se pudo cambiar variable de entorno (¿Permisos?)" -ForegroundColor $global:colorError
    }

    # 2. Registro Simcenter 3D (ambas arquitecturas)
    $siemensRoots = @("HKLM:\SOFTWARE\Siemens", "HKLM:\SOFTWARE\WOW6432Node\Siemens")
    foreach ($root in $siemensRoots) {
        if (Test-Path $root) {
            $scVersions = Get-ChildItem -Path $root | Where-Object { $_.PSChildName -like "Simcenter 3D *" }
            foreach ($key in $scVersions) {
                $vName = $key.PSChildName
                try {
                    Set-ItemProperty -Path $key.PSPath -Name "LICENSESERVER" -Value $targetVal -ErrorAction Stop
                    Write-Host "   [ OK ] $vName actualizado a $targetVal" -ForegroundColor $global:colorSuccess
                } catch {
                    Write-Host "   [ ERROR ] $vName fallo al actualizar." -ForegroundColor $global:colorError
                }
            }
        }
    }

    Start-Sleep -Seconds 2
}

# ============================================================
# INICIALIZACION
# ============================================================
Initialize-NXConfig
Initialize-SimcenterConfig

# ============================================================
# BUCLE PRINCIPAL
# ============================================================
do {
    Show-MainMenu
    $mainSel = Read-Host " Seleccione una opcion"

    # --- SUBMENU NX ---
    if ($mainSel -eq "1") {
        do {
            Get-NXLicenseStatus
            Write-Host ""
            Write-Host " ACCIONES DISPONIBLES:" -ForegroundColor $global:colorInfo
            Write-Host " [1] " -NoNewline -ForegroundColor $global:colorVersion
            Write-Host "Cambiar a NUBE (Cloud)" -NoNewline -ForegroundColor $global:colorText
            Write-Host " (Versiones <= 2312 se omiten)" -ForegroundColor $global:colorPath
            Write-Host " [2] " -NoNewline -ForegroundColor $global:colorSuccess
            Write-Host "Cambiar a LOCAL ($global:LocalServerNX)" -ForegroundColor $global:colorText
            Write-Host " [3] " -NoNewline -ForegroundColor $global:colorWarning
            Write-Host "Modificar Servidor Local" -ForegroundColor $global:colorText
            Write-Host " [4] " -NoNewline -ForegroundColor $global:colorError
            Write-Host "Recargar / Re-escanear" -ForegroundColor $global:colorText
            Write-Host " [9] " -NoNewline -ForegroundColor $global:colorPath
            Write-Host "Volver al menu principal" -ForegroundColor $global:colorText
            Write-Host " [Q] " -NoNewline -ForegroundColor $global:colorPath
            Write-Host "Salir" -ForegroundColor $global:colorText
            Write-Host ""
            $nxSel = Read-Host " Seleccione una opcion"

            if ($nxSel -eq "1") { Invoke-NXLicenseSwitch -Mode "cloud" }
            if ($nxSel -eq "2") { Invoke-NXLicenseSwitch -Mode "local" }
            if ($nxSel -eq "3") { Set-NXLocalConfiguration }
            if ($nxSel -eq "4") { continue }
            if ($nxSel -eq "9") { break }
            if ($nxSel -eq "Q" -or $nxSel -eq "q") { exit }

        } while ($true)
    }

    # --- SUBMENU SIMCENTER 3D ---
    if ($mainSel -eq "2") {
        do {
            Get-SimcenterLicenseStatus
            Write-Host ""
            Write-Host " ACCIONES DISPONIBLES:" -ForegroundColor $global:colorInfo
            Write-Host " [1] " -NoNewline -ForegroundColor $global:colorSuccess
            Write-Host "Cambiar a LOCAL ($global:LocalServerSimcenter)" -ForegroundColor $global:colorText
            Write-Host " [2] " -NoNewline -ForegroundColor $global:colorWarning
            Write-Host "Modificar Servidor Local" -ForegroundColor $global:colorText
            Write-Host " [3] " -NoNewline -ForegroundColor $global:colorError
            Write-Host "Recargar / Re-escanear" -ForegroundColor $global:colorText
            Write-Host " [9] " -NoNewline -ForegroundColor $global:colorPath
            Write-Host "Volver al menu principal" -ForegroundColor $global:colorText
            Write-Host " [Q] " -NoNewline -ForegroundColor $global:colorPath
            Write-Host "Salir" -ForegroundColor $global:colorText
            Write-Host ""
            $scSel = Read-Host " Seleccione una opcion"

            if ($scSel -eq "1") { Invoke-SimcenterLicenseSwitch }
            if ($scSel -eq "2") { Set-SimcenterLocalConfiguration }
            if ($scSel -eq "3") { continue }
            if ($scSel -eq "9") { break }
            if ($scSel -eq "Q" -or $scSel -eq "q") { exit }

        } while ($true)
    }

    if ($mainSel -eq "Q" -or $mainSel -eq "q") { break }

} while ($true)
