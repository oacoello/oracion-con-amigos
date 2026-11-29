# Oración con amigos

<p align="center">
  <img src="assets/icon.png" alt="Oración con amigos" width="128" height="128" />
</p>

Aplicación de escritorio hecha en **Rust** (`tao` + `wry`) con interfaz **Material 3 Expressive** para guiar tiempos de oración en videollamadas (Google Meet, Zoom, etc.).

## Características
- **Aplicación de escritorio nativa** (sin servidor local ni ventana de terminal) para **Windows** y **Linux**.
- **Ícono Material Expressive** integrado en ventana, barra de tareas, accesos directos e instaladores.
- **Escenarios visuales por punto**: 6 paletas Material Expressive (*Índigo Sereno*, *Amanecer Cálido*, *Bosque de Paz*, *Lavanda Suave*, *Océano Claro* y *Ámbar Dorado*) que cambian suavemente al pasar de segmento.
- **Animación sutil en el fondo y cronómetro**: Orbes ambientales suaves y anillo circular continuo con campana sintetizada opcional.
- **Persistencia automática**: Tu último programa de puntos se guarda automáticamente (`%APPDATA%\OracionConAmigos\oracion_config.json` en Windows y `~/.config/OracionConAmigos/oracion_config.json` en Linux).
- **Ocultar controles (`H`)**: Limpia la ventana al instante para compartirla en videollamadas.
- **Diseño responsive**: Se adapta a ventanas grandes, medias o compactas.

## Descarga e instalación

Descarga la última versión desde la sección [**Releases**](https://github.com/oacoello/oracion-con-amigos/releases):

### Windows
- **Instalador (`OracionConAmigos-Setup.exe`)**: Instala la aplicación y crea accesos directos con ícono en el Escritorio y Menú Inicio.
- **Portable (`OracionConAmigos-Portable-win64.zip`)**: Descomprime la carpeta y ejecuta `OracionConAmigos.exe` directamente sin instalar.

### Linux
- **AppImage universal (`OracionConAmigos-x86_64.AppImage`)**:
  ```bash
  chmod +x OracionConAmigos-x86_64.AppImage
  ./OracionConAmigos-x86_64.AppImage
  ```
- **Paquete Debian / Ubuntu / Linux Mint (`OracionConAmigos_0.2.0_amd64.deb`)**:
  ```bash
  sudo apt install ./OracionConAmigos_0.2.0_amd64.deb
  ```

## Compilar desde el código fuente

### Windows (PowerShell)
```powershell
./scripts/package-windows.ps1
```

### Linux (Bash)
```bash
./scripts/build-linux.sh 0.2.0
```
