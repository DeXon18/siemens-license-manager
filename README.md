# Siemens License Manager

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-blue?style=flat-square&logo=powershell" />
  <img src="https://img.shields.io/badge/Platform-Windows-lightgrey?style=flat-square&logo=windows" />
  <img src="https://img.shields.io/badge/Version-2.1-brightgreen?style=flat-square" />
  <img src="https://img.shields.io/badge/Maintained-Yes-success?style=flat-square" />
</p>

Utilidad de consola desarrollada por **ATS Global Spain** para gestionar la configuración de servidores de licencias de los productos Siemens **Designcenter NX** y **Simcenter 3D** en entornos Windows.

Permite cambiar entre licencia **Cloud** y **Local** de forma rápida, con detección automática de versiones instaladas, protección de versiones legacy y configuración persistente.

---

## Características

- Menú principal con selección de producto (Designcenter NX / Simcenter 3D)
- Detección automática de todas las versiones instaladas en el registro de Windows
- Soporte para claves `NX *` (hasta 2312) y `Designcenter *` (desde 2412)
- Cambio de variable de entorno `SPLM_LICENSE_SERVER` a nivel de sistema
- Actualización de clave `LICENSESERVER` en el registro para cada versión detectada
- Protección de versiones legacy NX ≤ 2312 al cambiar a Cloud
- Configuración de servidor local persistente en archivos JSON independientes por producto
- Panel de estado con visualización por colores del modo activo
- Verificación de privilegios de administrador antes de ejecutar

---

## Estructura

```
siemens-license-manager/
├── Switch-License.bat        # Lanzador principal (ejecutar como Administrador)
├── SiemensLicenseManager.ps1 # Motor de configuración (PowerShell)
├── config_nx.json            # Configuración persistente NX (generado automáticamente)
└── config_simcenter.json     # Configuración persistente Simcenter 3D (generado automáticamente)
```

---

## Uso

1. Descarga los archivos `Switch-License.bat` y `SiemensLicenseManager.ps1` en la misma carpeta.
2. Haz **clic derecho** sobre `Switch-License.bat` y selecciona **Ejecutar como administrador**.
3. Selecciona el producto en el menú principal.
4. Elige la acción deseada.

> Los archivos `config_nx.json` y `config_simcenter.json` se generan automáticamente en la primera ejecución para guardar el servidor local configurado.

---

## Registro de Windows

| Producto | Ruta |
|---|---|
| Designcenter NX | `HKLM\SOFTWARE\Siemens\NX *` / `HKLM\SOFTWARE\WOW6432Node\Siemens\NX *` |
| Designcenter NX (new) | `HKLM\SOFTWARE\WOW6432Node\Siemens\Designcenter *` |
| Simcenter 3D | `HKLM\SOFTWARE\Siemens\Simcenter 3D *` / `HKLM\SOFTWARE\WOW6432Node\Siemens\Simcenter 3D *` |
| Common Licensing | `HKCU\Software\Siemens_PLM_Software\Common_Licensing` |

---

## Requisitos

- Windows 10 / 11
- PowerShell 5.1 o superior
- Privilegios de Administrador

---

## Desarrollo

**ATS Global Spain**  
Developer: Oskar Blazquez  
Email: [Oskar.Blazquez@ats-global.com](mailto:Oskar.Blazquez@ats-global.com) | [Soporte@ats-global.com](mailto:Soporte@ats-global.com)

---

## Changelog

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
