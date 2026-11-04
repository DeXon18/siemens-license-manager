# ATS License Switch

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-blue?style=flat-square&logo=powershell" />
  <img src="https://img.shields.io/badge/Platform-Windows-lightgrey?style=flat-square&logo=windows" />
  <img src="https://img.shields.io/badge/Version-3.0-brightgreen?style=flat-square" />
  <img src="https://img.shields.io/badge/Maintained-Yes-success?style=flat-square" />
</p>

Utilidad de consola desarrollada por **ATS Global Spain** para cambiar el servidor de licencias de **Siemens Designcenter NX** y **Simcenter 3D** entre **Cloud** y **Local** en entornos Windows.

Desde la v3.0 puede usarla **un usuario sin permisos de Administrador**: IT instala una sola vez un servicio (tarea programada) y no se guarda ninguna contraseña.

> Las instrucciones para el cliente están en [`Instrucciones.html`](Instrucciones.html) (se abre con doble clic en cualquier navegador).

---

## Características

- Menú principal con selección de producto (Designcenter NX / Simcenter 3D)
- Detección automática de las versiones instaladas en el registro de Windows
- Soporte para claves `NX *` (hasta 2312) y `Designcenter *` (desde 2412)
- Cambio de la variable de entorno `SPLM_LICENSE_SERVER` a nivel de sistema
- Actualización de `LICENSESERVER` en el registro para cada versión detectada
- Protección de versiones legacy NX ≤ 2312 al cambiar a Cloud
- **Servicio para usuarios sin permisos** de Administrador (sin contraseñas guardadas)
- Configuración inicial del servidor local **una sola vez** para ambos productos, con validación de formato
- Interfaz con **colores corporativos ATS** (color real en Windows 10/11, compatible con consolas antiguas)
- Funciona también desde carpetas de red (`\\servidor\...`)

---

## Estructura

```
Siemens-License-Manager/
├── ATS-License-Switch.bat    # Lanzador (doble clic)
├── ATS-License-Switch.ps1    # Menú, cambio de licencias e instalación del servicio
├── Instrucciones.html        # Instrucciones para el cliente (IT y usuario)
├── config_nx.json            # Servidor local NX (se genera en la primera ejecución)
└── config_simcenter.json     # Servidor local Simcenter 3D (se genera en la primera ejecución)
```

---

## Uso

### Con permisos de Administrador
1. Copia `ATS-License-Switch.bat` y `ATS-License-Switch.ps1` en la misma carpeta.
2. **Clic derecho** en `ATS-License-Switch.bat` → **Ejecutar como administrador**.
3. Selecciona el producto y la acción.

### Sin permisos de Administrador (instalación por IT, una vez por equipo)
1. IT abre `ATS-License-Switch.bat` **como Administrador** y elige **`[I] Instalar / Actualizar servicio`**.
2. A partir de ahí, cualquier usuario abre el `.bat` con **doble clic** y cambia la licencia sin pedir ayuda.
3. Para quitarlo: abrir como Administrador y elegir **`[U] Desinstalar servicio`**.

Si se modifica el script, hay que volver a ejecutar `[I]` para actualizar la copia instalada.

---

## Cómo funciona el servicio

| Elemento | Ubicación |
|---|---|
| Copia del script (solo lectura para usuarios) | `C:\Program Files\ATS\LicenseSwitch\ATS-License-Switch.ps1` |
| Tarea programada (ejecuta como `SYSTEM`, modo `-Service`) | `ATS-License-Switch` |
| Petición del usuario (usuarios: solo escribir valores) | `HKLM\SOFTWARE\ATS\LicenseSwitch\Request` |
| Resultado del servicio (usuarios: solo lectura) | `HKLM\SOFTWARE\ATS\LicenseSwitch\Result` |

El usuario escribe la petición en el registro y lanza la tarea; la tarea aplica el cambio y deja el resultado. El servicio **solo acepta** `cloud` (NX) o un servidor con formato `puerto@host`; cualquier otro valor se rechaza sin tocar nada.

---

## Registro de Windows modificado

| Producto | Ruta |
|---|---|
| Designcenter NX | `HKLM\SOFTWARE\Siemens\NX *` / `HKLM\SOFTWARE\WOW6432Node\Siemens\NX *` |
| Designcenter NX (new) | `HKLM\SOFTWARE\Siemens\Designcenter *` / `HKLM\SOFTWARE\WOW6432Node\Siemens\Designcenter *` |
| Simcenter 3D | `HKLM\SOFTWARE\Siemens\Simcenter 3D *` / `HKLM\SOFTWARE\WOW6432Node\Siemens\Simcenter 3D *` |
| Common Licensing | `HKCU\Software\Siemens_PLM_Software\Common_Licensing` |

---

## Requisitos

- Windows 10 / 11
- PowerShell 5.1 o superior
- Privilegios de Administrador **o** el servicio instalado por IT

---

## Desarrollo

**ATS Global Spain**  
Developer: Oskar Blazquez  
Email: [Oskar.Blazquez@ats-global.com](mailto:Oskar.Blazquez@ats-global.com) | [Soporte@ats-global.com](mailto:Soporte@ats-global.com)

---

## Changelog

### v3.0
- Nuevo nombre: **ATS License Switch** (`ATS-License-Switch.bat` / `ATS-License-Switch.ps1`)
- Servicio para usuarios sin permisos de Administrador mediante tarea programada `SYSTEM` (opciones `[I]` / `[U]`), sin contraseñas guardadas
- Configuración inicial del servidor local unificada para NX y Simcenter 3D, con validación de formato
- Interfaz con colores corporativos ATS y pantallas de configuración rediseñadas
- La ventana se cierra al salir con `[Q]`
- Funciona desde carpetas de red (rutas UNC)
- Common Licensing (HKCU) no se modifica si el cambio principal falla
- Los errores esperan a ENTER para poder leerlos
- Aviso real si no se puede guardar la configuración (carpeta sin permisos)
- Corrección: la pantalla de Simcenter 3D mostraba el título de NX
- Instrucciones para el cliente en `Instrucciones.html`

### v2.1
- Soporte para claves de registro `Designcenter *` (NX 2412 en adelante)
- Corrección de alineación de columnas en la tabla de versiones instaladas

### v2.0
- Menú principal con selección de producto
- Incorporación de Simcenter 3D con submenú independiente
- Archivos de configuración JSON separados por producto (`config_nx.json` / `config_simcenter.json`)

### v1.0
- Versión inicial enfocada en Designcenter NX
- Cambio Cloud / Local con protección de versiones legacy
- Configuración persistente en `config.json`
