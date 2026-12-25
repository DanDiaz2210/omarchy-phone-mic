#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="dandiaz2210.phonemic"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
BIN_DIR="$HOME/.local/bin"
SYSTEMD_DIR="$HOME/.config/systemd/user"

echo "==> Validando entorno y dependencias para $PLUGIN_ID..."

if ! command -v pacman >/dev/null 2>&1; then
  echo "Error: este instalador requiere Arch Linux / Omarchy (pacman)." >&2
  exit 1
fi

if ! command -v omarchy >/dev/null 2>&1; then
  echo "Error: no se encontró el comando 'omarchy'." >&2
  exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
  echo "Error: no se encontró systemd." >&2
  exit 1
fi

# Dependencias del sistema (app de micrófono, adb, pipewire, echo-cancel)
REQUIRED_PKGS=(
  scrcpy
  android-tools
  pipewire
  pipewire-pulse
  wireplumber
  webrtc-audio-processing-1
  python
)

MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
  if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
  echo "==> Instalando paquetes faltantes: ${MISSING_PKGS[*]}"
  sudo pacman -S --needed --noconfirm "${MISSING_PKGS[@]}"
else
  echo "==> Todas las dependencias del sistema ya están instaladas."
fi

# Verificar PipeWire activo en sesión de usuario
if ! pactl info >/dev/null 2>&1; then
  echo "Advertencia: PipeWire/PulseAudio no responde en esta sesión. Asegúrate de tener pipewire-pulse activo." >&2
fi

echo "==> Instalando scripts en $BIN_DIR..."
mkdir -p "$BIN_DIR"
install -m 0755 "$REPO_DIR/bin/phone-mic" "$BIN_DIR/phone-mic"
install -m 0755 "$REPO_DIR/bin/phone-mic-ctl" "$BIN_DIR/phone-mic-ctl"

echo "==> Instalando servicio systemd --user en $SYSTEMD_DIR..."
mkdir -p "$SYSTEMD_DIR"
install -m 0644 "$REPO_DIR/systemd/phone-mic.service" "$SYSTEMD_DIR/phone-mic.service"
systemctl --user daemon-reload

echo "==> Instalando plugin de barra en $PLUGIN_DIR..."
mkdir -p "$PLUGIN_DIR/i18n"
install -m 0644 "$REPO_DIR/bar-plugin/manifest.json" "$PLUGIN_DIR/manifest.json"
install -m 0644 "$REPO_DIR/bar-plugin/BarWidget.qml" "$PLUGIN_DIR/BarWidget.qml"
install -m 0644 "$REPO_DIR/bar-plugin/i18n/en.json" "$PLUGIN_DIR/i18n/en.json"
install -m 0644 "$REPO_DIR/bar-plugin/i18n/es.json" "$PLUGIN_DIR/i18n/es.json"

echo "==> Validando plugin..."
omarchy plugin validate "$PLUGIN_DIR"

echo "==> Recargando plugins y agregando a la barra de Omarchy..."
omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true
omarchy plugin enable "$PLUGIN_ID" >/dev/null 2>&1 || true
omarchy bar put "$PLUGIN_ID" --section right || true
omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true

echo ""
echo "Instalación completada."
echo "Si es la primera vez con tu celular, activa 'Depuración inalámbrica' y usa el botón 'Conectar dispositivo' en la barra."
