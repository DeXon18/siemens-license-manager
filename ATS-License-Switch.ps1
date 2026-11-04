# ============================================================
#   ATS LICENSE SWITCH
#   para Siemens Designcenter NX y Simcenter 3D
#   ATS Global Spain
#   Developer: Oskar Blazquez (Oskar.Blazquez@ats-global.com)
# ============================================================
# -Service: modo interno que usa la tarea programada (SYSTEM).
#           Lee la peticion del registro, aplica el cambio y sale.

param ([switch]$Service)

$global:AppName = "ATS LICENSE SWITCH"

# --- SERVICIO DE LICENCIAS (instalado desde el menu [I] como Administrador) ---
$global:ServiceTaskName = "ATS-License-Switch"
$global:InstallDir      = Join-Path $env:ProgramFiles "ATS\LicenseSwitch"
$global:RegServiceSubKey = "SOFTWARE\ATS\LicenseSwitch"
$global:RegServiceBase  = "HKLM:\$global:RegServiceSubKey"
$global:RegRequest      = "$global:RegServiceBase\Request"
$global:RegResult       = "$global:RegServiceBase\Result"

# Formato permitido: [puerto]@host, varios separados por ';'  (ej: 29000@10.34.16.25)
$global:ServerPattern = '^\d{0,5}@[A-Za-z0-9_][A-Za-z0-9_.\-]*(;\d{0,5}@[A-Za-z0-9_][A-Za-z0-9_.\-]*)*\z'

# Comprobar privilegios de Administrador
$global:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")
if (-not $Service -and -not $global:IsAdmin -and -not (Test-Path $global:RegRequest)) {
    Write-Warning 'Sin permisos de Administrador y el servicio de licencias no esta instalado. No se podran aplicar cambios.'
}

# --- PALETA DE COLORES CORPORATIVA ATS (www.ats-global.com) ---
# Colores en hexadecimal. Si la consola soporta color real (Windows 10+) se usan
# exactos; si no, se usa el ConsoleColor equivalente de $global:FallbackColors.
$global:colorFrame     = "#558ED5"   # Azul secundario (etiquetas)
$global:colorBrand     = "#5A5A5A"   # Separadores
$global:colorText      = "#FFFFFF"
$global:colorHeader    = "#BFBFBF"
$global:colorInfo      = "#558ED5"   # Titulos de seccion
$global:colorVersion   = "#4DA3F0"   # Teclas de menu / versiones
$global:colorPath      = "#8C8989"
$global:colorSuccess   = "#A0CE4E"   # Verde ATS
$global:colorWarning   = "#FFB200"   # Ambar ATS
$global:colorError     = "#E5484D"
$global:colorProtected = "#6E9A2E"

$global:FallbackColors = @{
    "#558ED5" = "Blue";      "#5A5A5A" = "DarkGray"
    "#FFFFFF" = "White";     "#BFBFBF" = "Gray";      "#4DA3F0" = "Cyan"
    "#8C8989" = "DarkGray";  "#A0CE4E" = "Green";     "#FFB200" = "Yellow"
    "#E5484D" = "Red";       "#6E9A2E" = "DarkGreen"
}
$global:UseTrueColor = $false

# Activa las secuencias de color de la consola (ENABLE_VIRTUAL_TERMINAL_PROCESSING)
function Enable-TrueColor {
    if ($env:WT_SESSION) { return $true }   # Windows Terminal siempre lo soporta
    try {
        if (-not ("Win32.ConsoleMode" -as [type])) {
            Add-Type -Namespace Win32 -Name ConsoleMode -MemberDefinition @"
[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int nStdHandle);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr hConsole, out uint mode);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr hConsole, uint mode);
"@
        }
        $handle = [Win32.ConsoleMode]::GetStdHandle(-11)   # STD_OUTPUT_HANDLE
        $mode = [uint32]0
        if (-not [Win32.ConsoleMode]::GetConsoleMode($handle, [ref]$mode)) { return $false }
        return [Win32.ConsoleMode]::SetConsoleMode($handle, ($mode -bor 0x4))
    } catch {
        return $false
    }
}

# Sustituye a Write-Host dentro de este script para aceptar colores "#RRGGBB".
# Con color real emite secuencias ANSI; si no, traduce al ConsoleColor equivalente.
function Write-Host {
    param (
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)] $Object,
        [switch]$NoNewline,
        [string]$ForegroundColor,
        [string]$BackgroundColor
    )
    $text = (@($Object) | ForEach-Object { "$_" }) -join " "

    if ($global:UseTrueColor) {
        $esc = [char]27
        $seq = ""
        if ($ForegroundColor -match '^#([0-9A-F]{2})([0-9A-F]{2})([0-9A-F]{2})$') {
            $seq += "$esc[38;2;$([Convert]::ToInt32($matches[1],16));$([Convert]::ToInt32($matches[2],16));$([Convert]::ToInt32($matches[3],16))m"
        }
        if ($BackgroundColor -match '^#([0-9A-F]{2})([0-9A-F]{2})([0-9A-F]{2})$') {
            $seq += "$esc[48;2;$([Convert]::ToInt32($matches[1],16));$([Convert]::ToInt32($matches[2],16));$([Convert]::ToInt32($matches[3],16))m"
        }
        if ($seq) { $text = "$seq$text$esc[0m" }
        Microsoft.PowerShell.Utility\Write-Host $text -NoNewline:$NoNewline
        return
    }

    $params = @{ Object = $text; NoNewline = $NoNewline }
    if ($ForegroundColor) { $params.ForegroundColor = if ($global:FallbackColors[$ForegroundColor]) { $global:FallbackColors[$ForegroundColor] } else { $ForegroundColor } }
    if ($BackgroundColor) { $params.BackgroundColor = if ($global:FallbackColors[$BackgroundColor]) { $global:FallbackColors[$BackgroundColor] } else { $BackgroundColor } }
    Microsoft.PowerShell.Utility\Write-Host @params
}

# --- ARCHIVOS DE CONFIGURACION ---
$configFileNX  = Join-Path $PSScriptRoot "config_nx.json"
$configFileSC  = Join-Path $PSScriptRoot "config_simcenter.json"

$global:LocalServerNX       = ""
$global:LocalServerSimcenter = ""

# ============================================================
# CONFIG SERVIDOR LOCAL (compartido NX / Simcenter 3D)
# ============================================================
function Read-ConfigServer {
    param ([string]$Path)
    if (Test-Path $Path) {
        try {
            $json = Get-Content $Path -Raw | ConvertFrom-Json
            $value = ([string]$json.LocalServer).Trim()
            if ($value -match $global:ServerPattern) { return $value }
            if ($value) { Write-Warning "Valor no valido en $(Split-Path $Path -Leaf): '$value'. Se volvera a pedir." }
        } catch {
            Write-Warning "Error leyendo $(Split-Path $Path -Leaf). Se regenerara."
        }
    }
    return ""
}

# Devuelve $false (y avisa) si no se puede escribir, p. ej. carpeta sin permisos
function Save-ConfigFile {
    param ([string]$Path, [string]$Server)
    try {
        @{ LocalServer = $Server } | ConvertTo-Json | Set-Content -Path $Path -ErrorAction Stop
        return $true
    } catch {
        Write-Host "   [ ERROR ] No se pudo guardar $(Split-Path $Path -Leaf) en $(Split-Path $Path)" -ForegroundColor $global:colorError
        Write-Host "             El valor se usara solo durante esta sesion. Copie la carpeta a una" -ForegroundColor $global:colorError
        Write-Host "             ubicacion con permiso de escritura (por ejemplo, el Escritorio)." -ForegroundColor $global:colorError
        return $false
    }
}

# Linea "Etiqueta   valor" alineada, para las pantallas de configuracion
function Write-Field {
    param ([string]$Label, [string]$Value, [string]$Color = $global:colorText)
    Write-Host ("     " + $Label.PadRight(14)) -NoNewline -ForegroundColor $global:colorFrame
    Write-Host $Value -ForegroundColor $Color
}

function Write-Separator {
    Write-Host '   ──────────────────────────────────────────────────────────────────────────' -ForegroundColor $global:colorBrand
}

function Write-ServerFormatHelp {
    Write-Host '   FORMATO ADMITIDO' -ForegroundColor $global:colorInfo
    Write-Field "Formato" "puerto@servidor"
    Write-Field "Ejemplo" "29000@10.34.16.25" $global:colorSuccess
    Write-Field "Varios" "28000@srv1;28000@srv2" $global:colorHeader
}

# Pide un servidor hasta que tenga formato valido. Devuelve "" si se deja vacio.
function Read-LocalServer {
    param ([string]$Prompt)
    while ($true) {
        Write-Host "   ► $($Prompt): " -NoNewline -ForegroundColor $global:colorSuccess
        $inputVal = Read-Host
        if ([string]::IsNullOrWhiteSpace($inputVal)) { return "" }
        $inputVal = $inputVal.Trim()
        if ($inputVal -match $global:ServerPattern) { return $inputVal }
        Write-Host "   [ ERROR ] Formato no valido. Ejemplo: 29000@10.34.16.25" -ForegroundColor $global:colorError
        Write-Host ''
    }
}

# Pantalla para cambiar el servidor local de un producto. Devuelve "" si se cancela.
function Read-LocalServerChange {
    param ([string]$Product, [string]$Current)
    Write-Header -Product $Product
    Write-Host '   MODIFICAR SERVIDOR LOCAL' -ForegroundColor $global:colorInfo
    Write-Field "Valor actual" $Current $global:colorSuccess
    Write-Host ''
    Write-ServerFormatHelp
    Write-Field "Cancelar" "ENTER sin escribir nada" $global:colorPath
    Write-Host ''
    Write-Separator
    Write-Host ''
    return Read-LocalServer "Nuevo servidor local"
}

function Write-ChangeResult {
    param ([string]$NewServer, [bool]$Saved = $true)
    Write-Host ''
    if (-not $Saved) {
        Read-Host "   Presione ENTER para continuar" | Out-Null
    } elseif ($NewServer) {
        Write-Host "   [ OK ] Servidor local actualizado a $NewServer" -ForegroundColor $global:colorSuccess
        Start-Sleep -Seconds 2
    } else {
        Write-Host "   [ CANCELADO ] No se realizaron cambios." -ForegroundColor $global:colorWarning
        Start-Sleep -Seconds 1
    }
}

# Se pregunta UNA sola vez y se usa para ambos productos.
# Cada producto puede modificarse luego por separado desde su menu.
function Initialize-LocalServers {
    $nx = Read-ConfigServer $configFileNX
    $sc = Read-ConfigServer $configFileSC

    if (-not $nx -or -not $sc) {
        $currentEnv = ([string][Environment]::GetEnvironmentVariable("SPLM_LICENSE_SERVER", "Machine")).Trim()
        $prompted = $false

        if ($nx) {
            $shared = $nx
        } elseif ($sc) {
            $shared = $sc
        } elseif ($currentEnv -match $global:ServerPattern) {
            $shared = $currentEnv
        } else {
            $prompted = $true
            Write-Header -Product "CONFIGURACION INICIAL"
            Write-Host '   SERVIDOR DE LICENCIAS LOCAL' -ForegroundColor $global:colorInfo
            Write-Host ''
            Write-Host '   No se ha detectado ningun servidor de licencias local en este equipo.' -ForegroundColor $global:colorText
            Write-Host '   Introduzcalo una sola vez. Se usara para:' -ForegroundColor $global:colorHeader
            Write-Host '     • ' -NoNewline -ForegroundColor $global:colorSuccess
            Write-Host 'Designcenter NX' -ForegroundColor $global:colorText
            Write-Host '     • ' -NoNewline -ForegroundColor $global:colorSuccess
            Write-Host 'Simcenter 3D' -ForegroundColor $global:colorText
            Write-Host ''
            Write-ServerFormatHelp
            Write-Field "Por defecto" "ENTER = 28000@localhost" $global:colorPath
            Write-Host ''
            Write-Separator
            Write-Host ''
            $shared = Read-LocalServer "Servidor local"
            if (-not $shared) { $shared = "28000@localhost" }
            Write-Host ''
        }

        $saved = $true
        if (-not $nx) { $saved = (Save-NXConfig $shared) -and $saved; $nx = $shared }
        if (-not $sc) { $saved = (Save-SimcenterConfig $shared) -and $saved; $sc = $shared }

        if (-not $saved) {
            Write-Host ''
            Read-Host "   Presione ENTER para continuar" | Out-Null
        } elseif ($prompted) {
            Write-Host "   [ OK ] Servidor local guardado: $shared" -ForegroundColor $global:colorSuccess
            Write-Host '          Puede cambiarlo despues desde el menu de cada producto.' -ForegroundColor $global:colorPath
            Start-Sleep -Seconds 2
        }
    }

    $global:LocalServerNX        = $nx
    $global:LocalServerSimcenter = $sc
}

# ============================================================
# CONFIG NX
# ============================================================

function Save-NXConfig {
    param ([string]$NewServer)
    $global:LocalServerNX = $NewServer
    return Save-ConfigFile $configFileNX $NewServer
}

function Set-NXLocalConfiguration {
    $newServer = Read-LocalServerChange -Product "DESIGNCENTER NX" -Current $global:LocalServerNX
    $saved = (-not $newServer) -or (Save-NXConfig $newServer)
    Write-ChangeResult $newServer $saved
}

# ============================================================
# CONFIG SIMCENTER 3D
# ============================================================
function Save-SimcenterConfig {
    param ([string]$NewServer)
    $global:LocalServerSimcenter = $NewServer
    return Save-ConfigFile $configFileSC $NewServer
}

function Set-SimcenterLocalConfiguration {
    $newServer = Read-LocalServerChange -Product "SIMCENTER 3D" -Current $global:LocalServerSimcenter
    $saved = (-not $newServer) -or (Save-SimcenterConfig $newServer)
    Write-ChangeResult $newServer $saved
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

# ============================================================
# CAMBIOS PRIVILEGIADOS (HKLM + VARIABLE DE MAQUINA)
# ============================================================
function New-Message {
    param ([string]$Level, [string]$Text)
    [pscustomobject]@{ Level = $Level; Text = $Text }
}

# Aplica variable de entorno + LICENSESERVER en HKLM. Requiere Admin o SYSTEM.
function Invoke-LicenseSwitch {
    param ([string]$Product, [string]$Mode, [string]$Server)

    # --- VALIDACION DE LA PETICION ---
    if ($Product -ne "NX" -and $Product -ne "Simcenter") {
        return New-Message "ERROR" "Producto no valido: '$Product'"
    }
    if ($Mode -eq "cloud" -and $Product -eq "NX") {
        $targetVal = "cloud"
    } elseif ($Mode -eq "local" -and $Server.Length -le 256 -and $Server -match $global:ServerPattern) {
        $targetVal = $Server
    } else {
        return New-Message "ERROR" "Peticion no valida (modo '$Mode', servidor '$Server'). Formato esperado: 29000@servidor"
    }

    # --- 1. VARIABLE DE ENTORNO ---
    try {
        [Environment]::SetEnvironmentVariable("SPLM_LICENSE_SERVER", $targetVal, "Machine")
        New-Message "SISTEMA" "Variable de entorno actualizada a: $targetVal"
    } catch {
        New-Message "ERROR" "No se pudo cambiar variable de entorno (Permisos?)"
    }

    # --- 2. REGISTRO (ambas arquitecturas) ---
    if ($Product -eq "NX") {
        $filter = { $_.PSChildName -like "NX *" -or ($_.PSChildName -like "Designcenter *" -and $_.PSChildName -notlike "Designcenter 3D*") }
    } else {
        $filter = { $_.PSChildName -like "Simcenter 3D *" }
    }

    $siemensRoots = @("HKLM:\SOFTWARE\Siemens", "HKLM:\SOFTWARE\WOW6432Node\Siemens")
    foreach ($root in $siemensRoots) {
        if (Test-Path $root) {
            $versions = Get-ChildItem -Path $root | Where-Object $filter
            foreach ($key in $versions) {
                $vName = $key.PSChildName
                $vNum = Get-NXVersionNumber -Name $vName
                if ($Product -eq "NX" -and $vNum -gt 0 -and $vNum -le 2312 -and $Mode -eq "cloud") {
                    New-Message "PROTEGIDO" "$vName es version legacy (<= 2312). Se mantiene en LOCAL."
                    continue
                }
                try {
                    Set-ItemProperty -Path $key.PSPath -Name "LICENSESERVER" -Value $targetVal -ErrorAction Stop
                    New-Message "OK" "$vName actualizado a $targetVal"
                } catch {
                    New-Message "ERROR" "$vName fallo al actualizar."
                }
            }
        }
    }
}

# Modo -Service: lo ejecuta la tarea programada como SYSTEM
function Invoke-ServiceTask {
    $request = Get-ItemProperty -Path $global:RegRequest -ErrorAction SilentlyContinue
    if (-not $request -or -not $request.RequestId) { return }

    $requestId = [string]$request.RequestId
    # Consumir la peticion antes de procesarla para que no se repita
    Set-ItemProperty -Path $global:RegRequest -Name "RequestId" -Value ""

    try {
        $messages = @(Invoke-LicenseSwitch -Product ([string]$request.Product) -Mode ([string]$request.Mode) -Server ([string]$request.Server))
    } catch {
        $messages = @(New-Message "ERROR" "Error inesperado en el servicio: $($_.Exception.Message)")
    }

    if (-not (Test-Path $global:RegResult)) { New-Item -Path $global:RegResult -Force | Out-Null }
    Set-ItemProperty -Path $global:RegResult -Name "Messages"  -Value (ConvertTo-Json -InputObject $messages -Compress)
    Set-ItemProperty -Path $global:RegResult -Name "Timestamp" -Value (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    Set-ItemProperty -Path $global:RegResult -Name "User"      -Value ([string]$request.User)
    # RequestId se escribe al final: indica al cliente que el resultado esta listo
    Set-ItemProperty -Path $global:RegResult -Name "RequestId" -Value $requestId
}

# ============================================================
# INSTALACION DEL SERVICIO (solo Administrador)
# ============================================================
# No se guarda ninguna contrasena: una tarea programada como SYSTEM aplica
# los cambios y solo acepta "cloud" o un servidor con formato puerto@host.
function Install-LicenseService {
    Write-Header -Product "INSTALAR SERVICIO"
    try {
        # 1. Copia del script en Program Files (los usuarios solo tienen lectura)
        $installedScript = Join-Path $global:InstallDir "ATS-License-Switch.ps1"
        New-Item -ItemType Directory -Path $global:InstallDir -Force | Out-Null
        # Si se esta ejecutando la propia copia instalada no hay nada que copiar
        if ([IO.Path]::GetFullPath($PSCommandPath) -ne [IO.Path]::GetFullPath($installedScript)) {
            Copy-Item -Path $PSCommandPath -Destination $installedScript -Force -ErrorAction Stop
        }
        Write-Host "   [ OK ] Script instalado en $installedScript" -ForegroundColor $global:colorSuccess

        # 2. Claves de registro. BUILTIN\Users (por SID, independiente del idioma)
        #    puede escribir valores en Request; Result hereda solo lectura.
        New-Item -Path $global:RegRequest -Force | Out-Null
        New-Item -Path $global:RegResult  -Force | Out-Null
        $usersSid = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-32-545")
        $acl = Get-Acl -Path $global:RegRequest
        $rule = New-Object System.Security.AccessControl.RegistryAccessRule($usersSid, "ReadKey, SetValue", "None", "None", "Allow")
        $acl.AddAccessRule($rule)
        Set-Acl -Path $global:RegRequest -AclObject $acl
        Write-Host "   [ OK ] Claves de registro creadas en $global:RegServiceBase" -ForegroundColor $global:colorSuccess

        # 3. Tarea programada como SYSTEM
        $action    = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$installedScript`" -Service"
        $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances Queue
        Register-ScheduledTask -TaskPath "\" -TaskName $global:ServiceTaskName -Action $action -Principal $principal -Settings $settings `
            -Description "ATS Global - Cambia el servidor de licencias Siemens (NX / Simcenter 3D) a peticion del usuario." -Force -ErrorAction Stop | Out-Null

        # Usuarios autenticados pueden leer y ejecutar la tarea (no modificarla)
        $scheduler = New-Object -ComObject "Schedule.Service"
        $scheduler.Connect()
        $task = $scheduler.GetFolder("\").GetTask($global:ServiceTaskName)
        $sd = $task.GetSecurityDescriptor(0x7)
        if ($sd -notmatch "\(A;;GRGX;;;AU\)") {
            $task.SetSecurityDescriptor($sd + "(A;;GRGX;;;AU)", 0)
        }
        Write-Host "   [ OK ] Tarea programada '$global:ServiceTaskName' registrada (SYSTEM)." -ForegroundColor $global:colorSuccess
        Write-Host ""
        Write-Host "   Instalacion completada. Los usuarios ya pueden usar ATS-License-Switch.bat sin ser Administrador." -ForegroundColor $global:colorInfo
    } catch {
        Write-Host "   [ ERROR ] $($_.Exception.Message)" -ForegroundColor $global:colorError
    }
    Write-Host ""
    Read-Host "   Presione ENTER para continuar" | Out-Null
}

function Uninstall-LicenseService {
    Write-Header -Product "DESINSTALAR SERVICIO"
    Unregister-ScheduledTask -TaskPath "\" -TaskName $global:ServiceTaskName -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item -Path $global:RegServiceBase -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path $global:InstallDir -Recurse -Force -ErrorAction SilentlyContinue

    # Comprobar que no ha quedado nada
    $pending = @()
    if (Get-ScheduledTask -TaskPath "\" -TaskName $global:ServiceTaskName -ErrorAction SilentlyContinue) { $pending += "tarea programada $global:ServiceTaskName" }
    if (Test-Path $global:RegServiceBase) { $pending += "registro $global:RegServiceBase" }
    if (Test-Path $global:InstallDir) { $pending += "carpeta $global:InstallDir" }
    if ($pending.Count -eq 0) {
        Write-Host "   [ OK ] Servicio de licencias desinstalado." -ForegroundColor $global:colorSuccess
    } else {
        Write-Host "   [ ERROR ] No se pudo eliminar:" -ForegroundColor $global:colorError
        $pending | ForEach-Object { Write-Host "             - $_" -ForegroundColor $global:colorError }
    }
    Write-Host ""
    Read-Host "   Presione ENTER para continuar" | Out-Null
}

function Send-EnvironmentChange {
    # La tarea corre como SYSTEM (sesion 0) y su aviso no llega al escritorio del usuario.
    # Se notifica desde aqui para que los programas nuevos vean SPLM_LICENSE_SERVER sin reiniciar sesion.
    if (-not ("Win32.EnvNotify" -as [type])) {
        Add-Type -Namespace Win32 -Name EnvNotify -MemberDefinition @"
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
"@
    }
    $result = [UIntPtr]::Zero
    # HWND_BROADCAST, WM_SETTINGCHANGE, SMTO_ABORTIFHUNG
    [Win32.EnvNotify]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, "Environment", 2, 5000, [ref]$result) | Out-Null
}

function Invoke-ServiceRequest {
    param ([string]$Product, [string]$Mode, [string]$Server)
    $requestId = [guid]::NewGuid().ToString()

    try {
        # Se abre Request pidiendo SOLO permiso para escribir valores, que es lo que concede
        # el instalador. Set-ItemProperty pide tambien crear subclaves y daria "Acceso denegado".
        $hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry64)
        $key = $hklm.OpenSubKey("$global:RegServiceSubKey\Request", [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::SetValue)
        if (-not $key) { throw "No existe la clave de peticiones del servicio." }
        try {
            $key.SetValue("Product", $Product)
            $key.SetValue("Mode", $Mode)
            $key.SetValue("Server", $Server)
            $key.SetValue("User", "$env:USERDOMAIN\$env:USERNAME")
            # RequestId al final: marca la peticion como completa
            $key.SetValue("RequestId", $requestId)
        } finally {
            $key.Close()
            $hklm.Close()
        }

        $scheduler = New-Object -ComObject "Schedule.Service"
        $scheduler.Connect()
        $scheduler.GetFolder("\").GetTask($global:ServiceTaskName).Run($null) | Out-Null
    } catch {
        return [pscustomobject]@{ Level = "ERROR"; Text = "No se pudo contactar con el servicio de licencias: $($_.Exception.Message)" }
    }

    Write-Host "   Esperando al servicio de licencias..." -ForegroundColor $global:colorPath
    $deadline = (Get-Date).AddSeconds(30)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        $res = Get-ItemProperty -Path $global:RegResult -ErrorAction SilentlyContinue
        if ($res -and $res.RequestId -eq $requestId) {
            Send-EnvironmentChange
            return (ConvertFrom-Json -InputObject $res.Messages)
        }
    }
    return [pscustomobject]@{ Level = "ERROR"; Text = "El servicio de licencias no respondio a tiempo (30 s). El cambio podria aplicarse en unos segundos: use Recargar para comprobarlo." }
}

function Invoke-PrivilegedSwitch {
    param ([string]$Product, [string]$Mode, [string]$Server)

    if ($global:IsAdmin) {
        return Invoke-LicenseSwitch -Product $Product -Mode $Mode -Server $Server
    }
    if (Test-Path $global:RegRequest) {
        return Invoke-ServiceRequest -Product $Product -Mode $Mode -Server $Server
    }
    return New-Message "ERROR" "Sin permisos de Administrador. Pida a IT que instale el servicio (opcion [I] del menu)."
}

# Si hubo errores se espera a ENTER para que el usuario pueda leerlos antes de que se redibuje la pantalla
function Wait-AfterResult {
    param ($Messages)
    Write-Host ''
    if ($Messages | Where-Object { $_.Level -eq "ERROR" }) {
        Read-Host "   Hubo errores. Presione ENTER para continuar" | Out-Null
    } else {
        Start-Sleep -Seconds 2
    }
}

function Write-SwitchResult {
    param ($Messages)
    foreach ($m in $Messages) {
        $color = switch ($m.Level) {
            "OK"        { $global:colorSuccess }
            "SISTEMA"   { $global:colorSuccess }
            "PROTEGIDO" { $global:colorPath }
            default     { $global:colorError }
        }
        Write-Host "   [ $($m.Level) ] $($m.Text)" -ForegroundColor $color
    }
}

function Write-Header {
    param ([string]$Product)
    $title = if ($Product) { "$global:AppName :: $Product" } else { $global:AppName }
    if ($title.Length -gt 62) { $title = $title.Substring(0, 62) }
    Clear-Host
    Write-Host ""
    # --- HEADER (marco original, colores corporativos ATS) ---
    Write-Host ' █▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host 'DX-CORE ' -NoNewline -ForegroundColor $global:colorText
    Write-Host ':: ' -NoNewline -ForegroundColor $global:colorFrame
    Write-Host $title.PadRight(62) -NoNewline -ForegroundColor $global:colorFrame
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █  ' -NoNewline -ForegroundColor $global:colorFrame
    # Barra verde ATS bajo el titulo, como en www.ats-global.com
    Write-Host '▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀' -NoNewline -ForegroundColor $global:colorSuccess
    Write-Host '                           ' -NoNewline
    Write-Host '█' -ForegroundColor $global:colorFrame
    Write-Host ' █▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█' -ForegroundColor $global:colorFrame
    Write-Host ''

    Write-Host '   ATS GLOBAL SPAIN' -ForegroundColor $global:colorHeader
    # User requested change: colorFrame for Developer
    Write-Host '   Developer: Oskar Blazquez (Oskar.Blazquez@ats-global.com)' -ForegroundColor $global:colorFrame
    Write-Separator
    Write-Host ''
}

# ============================================================
# MENU PRINCIPAL
# ============================================================
function Show-MainMenu {
    Write-Header
    Write-Host ' SELECCIONA EL PRODUCTO:' -ForegroundColor $global:colorInfo
    Write-Host ''
    Write-Host ' [1] ' -NoNewline -ForegroundColor $global:colorVersion
    Write-Host 'Designcenter NX' -ForegroundColor $global:colorText
    Write-Host ' [2] ' -NoNewline -ForegroundColor $global:colorVersion
    Write-Host 'Simcenter 3D' -ForegroundColor $global:colorText
    Write-Host ''
    if ($global:IsAdmin) {
        Write-Host ' SERVICIO PARA USUARIOS SIN PERMISOS (IT): ' -NoNewline -ForegroundColor $global:colorInfo
        if (Test-Path $global:RegRequest) {
            Write-Host 'INSTALADO' -ForegroundColor $global:colorSuccess
        } else {
            Write-Host 'NO INSTALADO' -ForegroundColor $global:colorWarning
        }
        Write-Host ' [I] ' -NoNewline -ForegroundColor $global:colorWarning
        Write-Host 'Instalar / Actualizar servicio' -ForegroundColor $global:colorText
        Write-Host ' [U] ' -NoNewline -ForegroundColor $global:colorError
        Write-Host 'Desinstalar servicio' -ForegroundColor $global:colorText
        Write-Host ''
    }
    Write-Host ' [Q] ' -NoNewline -ForegroundColor $global:colorPath
    Write-Host 'Salir' -ForegroundColor $global:colorText
    Write-Host ''
    Write-Host '   ──────────────────────────────────────────────────────────────────────────' -ForegroundColor $global:colorBrand
    Write-Host ''
}

# ============================================================
# MENU NX - STATUS
# ============================================================
function Get-NXLicenseStatus {
    Write-Header -Product "DESIGNCENTER NX"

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
    Write-Host '   ──────────────────────────────────────────────────────────────────────────' -ForegroundColor $global:colorBrand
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

    # 1-2. Variable de entorno + registro HKLM (como Admin o via servicio)
    $results = @(Invoke-PrivilegedSwitch -Product "NX" -Mode $Mode -Server $global:LocalServerNX)
    Write-SwitchResult $results

    # 3. Common Licensing (HKCU) - con el usuario actual, solo si el cambio principal
    #    se aplico; si no, quedaria una configuracion mitad nube / mitad local.
    $commonLicPath = "HKCU:\Software\Siemens_PLM_Software\Common_Licensing"
    $mainApplied = [bool]($results | Where-Object { $_.Level -eq "SISTEMA" })
    if (-not $mainApplied) {
        Write-Host "   [ OMITIDO ] Common Licensing (HKCU) no se modifica porque el cambio principal fallo." -ForegroundColor $global:colorWarning
    } elseif (Test-Path $commonLicPath) {
        try {
            Set-ItemProperty -Path $commonLicPath -Name "NX_SERVER" -Value $targetVal -ErrorAction Stop
            Write-Host "   [ OK ] Common Licensing (HKCU) actualizado a $targetVal" -ForegroundColor $global:colorSuccess
        } catch {
            Write-Host "   [ ERROR ] Common Licensing (HKCU) fallo al actualizar." -ForegroundColor $global:colorError
            $results += New-Message "ERROR" "Common Licensing"
        }
    }

    Wait-AfterResult $results
}

# ============================================================
# MENU SIMCENTER 3D - STATUS
# ============================================================
function Get-SimcenterLicenseStatus {
    Write-Header -Product "SIMCENTER 3D"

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
    Write-Host '   ──────────────────────────────────────────────────────────────────────────' -ForegroundColor $global:colorBrand
    Write-Host "   TOTAL: $totalFound Entradas Encontradas." -ForegroundColor $global:colorInfo
}

# ============================================================
# MENU SIMCENTER 3D - SWITCH
# ============================================================
function Invoke-SimcenterLicenseSwitch {
    Write-Host ""
    Write-Host " [ PROCESANDO CAMBIOS... ]" -ForegroundColor $global:colorWarning
    Write-Host ""

    # Variable de entorno + registro Simcenter 3D (como Admin o via servicio)
    $results = @(Invoke-PrivilegedSwitch -Product "Simcenter" -Mode "local" -Server $global:LocalServerSimcenter)
    Write-SwitchResult $results

    Wait-AfterResult $results
}

# ============================================================
# MODO SERVICIO (tarea programada) - sin interfaz
# ============================================================
if ($Service) {
    Invoke-ServiceTask
    return
}

# ============================================================
# INICIALIZACION
# ============================================================
$Host.UI.RawUI.WindowTitle = "ATS License Switch"
$global:UseTrueColor = Enable-TrueColor
Initialize-LocalServers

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

    # --- SERVICIO (solo Administrador) ---
    if ($global:IsAdmin -and $mainSel -eq "I") { Install-LicenseService }
    if ($global:IsAdmin -and $mainSel -eq "U") { Uninstall-LicenseService }

    if ($mainSel -eq "Q" -or $mainSel -eq "q") { break }

} while ($true)
