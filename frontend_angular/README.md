# Guía de Instalación y Actualización: winget y Dart SDK en Windows

Esta guía documenta cómo instalar, verificar y actualizar tanto **Windows Package Manager (`winget`)** como el **Dart SDK** desde PowerShell.

---

## 1. Instalación y Actualización de `winget`

`winget` viene preinstalado en Windows 11 y en las versiones modernas de Windows 10 (a través del paquete **Instalador de aplicación** / *App Installer*).

### Verificar si `winget` está instalado
Abre PowerShell y ejecuta:
```powershell
winget -v
```

### Instalar o actualizar `winget`
Si el comando no se reconoce o necesitas actualizarlo a la última versión estable:

1. **Opción recomendada (Microsoft Store):**
   Busca **Instalador de aplicación** (*App Installer*) en la Microsoft Store y haz clic en **Obtener** o **Actualizar**.

2. **Opción desde PowerShell (vía GitHub oficial):**
   ```powershell
   $progressPreference = 'silentlyContinue'
   Invoke-WebRequest -Uri https://aka.ms/getwinget -OutFile Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle
   Add-AppxPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle
   Remove-Item Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle
   ```

### Actualizar las fuentes (catálogo) de `winget`
Antes de instalar o actualizar cualquier programa, sincroniza los repositorios locales de `winget`:
```powershell
winget source update
```

---

## 2. Instalación de Dart SDK con `winget`

Para instalar la versión estable oficial del Dart SDK:

```powershell
winget install --id=Google.DartSDK -e
```

> **Nota:** Tras finalizar la instalación, cierra y vuelve a abrir PowerShell (y Visual Studio Code) para que se cargue la variable de entorno `PATH`.

### Verificar la instalación
Comprueba que Dart esté disponible globalmente y revisa su versión y ruta:
```powershell
dart --version
where.exe dart
```

---

## 3. Actualización de Dart SDK

### Método 1: Actualización estándar con `winget`
1. Actualiza el catálogo de paquetes y ejecuta la actualización:
   ```powershell
   winget source update
   winget upgrade --id=Google.DartSDK -e
   ```

2. Si `winget` indica *"No se encontró ningún paquete que coincida con los criterios de entrada"* (común porque el SDK se extrae como `.zip` portátil o porque el catálogo aún no se ha sincronizado), fuerza la reinstalación sobre la ruta existente:
   ```powershell
   winget install --id=Google.DartSDK -e --force
   ```

### Método 2: Actualización manual (cuando sale un parche nuevo antes que en `winget`)
Si Visual Studio Code te avisa de una versión nueva que aún no aparece en `winget`:

1. Descarga el archivo `.zip` correspondiente a **Windows x64** desde el archivo oficial de Dart: [dart.dev/get-dart/archive](https://dart.dev/get-dart/archive).
2. Ubica la ruta actual de tu SDK ejecutando `where.exe dart` en PowerShell (por ejemplo, `C:\dart-sdk\bin\dart.exe`).
3. Reemplaza el contenido de la carpeta raíz (`C:\dart-sdk`) con los archivos extraídos del nuevo `.zip`.
4. Reinicia Visual Studio Code y confirma la versión con `dart --version`.