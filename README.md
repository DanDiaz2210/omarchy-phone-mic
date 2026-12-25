# Omarchy Phone Mic (`dandiaz2210.phonemic`)

Plugin de barra para **Omarchy Linux (Quickshell)** que convierte tu celular Android en un micrófono inalámbrico de alta calidad en PipeWire usando `scrcpy` + cancelación de eco acústico WebRTC (`module-echo-cancel`), sin instalar aplicaciones de terceros ni anuncios en el teléfono.

## Características

- **Widget en la barra de Omarchy:** ícono de micrófono con estado activo/inactivo, clic izquierdo para abrir el panel y clic derecho para activar/detener rápido.
- **Sin retorno por parlantes:** enruta `scrcpy` hacia un sink silencioso (`PhoneMic_Sink` vía `PIPEWIRE_NODE`) y expone la fuente virtual `PhoneMic`.
- **Cancelación de eco (WebRTC AEC):** si `libpipewire-module-echo-cancel.so` está disponible, aplica supresión de eco y ruido antes de enviar el audio a llamadas (Teams, Meet, Zoom, WhatsApp, OBS).
- **Conexión y emparejamiento desde el panel:** campos independientes de **IP**, **Puerto** y modo opcional para **emparejar un dispositivo nuevo** (`adb pair` con código de 6 dígitos).
- **Auto-descubrimiento mDNS:** si el celular ya fue emparejado y tiene *Depuración inalámbrica* activa en el mismo Wi-Fi, se conecta automáticamente.
- **Servicio `systemd --user`:** mantiene estable el micrófono incluso si recargas la barra de Omarchy.

## Requisitos previos en Android

1. Android 11 o superior.
2. Activar **Opciones de desarrollador** y **Depuración inalámbrica** en el mismo Wi-Fi del PC.
3. Recomendado: asignar una **IP fija** al celular en tu red Wi-Fi de casa (por ejemplo `.30`).

## Instalación

```bash
git clone https://github.com/DanDiaz2210/omarchy-phone-mic.git
cd omarchy-phone-mic
./install.sh
```

El script `install.sh` valida el entorno, instala las dependencias faltantes en Arch/Omarchy (`scrcpy`, `android-tools`, `pipewire`, `pipewire-pulse`, `wireplumber`, `webrtc-audio-processing-1`, `python`), configura `phone-mic.service`, valida el plugin con `omarchy plugin validate` y lo agrega a la barra.

## Uso

- Haz clic en el ícono del micrófono en la barra:
  - **Activar micrófono / Detener micrófono:** inicia o detiene el servicio `phone-mic.service`. Si no detecta el celular, muestra un aviso para activar la *Depuración inalámbrica*.
  - **Conectar dispositivo:** ingresa **IP** y **Puerto** para ejecutar `adb connect`, o activa **Dispositivo nuevo (emparejar)** para ingresar el código de 6 dígitos (`adb pair`).
- Desde terminal también puedes usar `phone-mic` directamente o `phone-mic-ctl status|start|stop`.

## Desinstalación

```bash
./uninstall.sh
```
