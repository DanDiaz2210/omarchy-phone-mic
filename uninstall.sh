#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="dandiaz2210.phonemic"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
BIN_DIR="$HOME/.local/bin"
SYSTEMD_DIR="$HOME/.config/systemd/user"

echo "==> Deteniendo servicio phone-mic..."
systemctl --user stop phone-mic.service >/dev/null 2>&1 || true
systemctl --user disable phone-mic.service >/dev/null 2>&1 || true

echo "==> Eliminando archivos instalados..."
rm -f "$SYSTEMD_DIR/phone-mic.service"
systemctl --user daemon-reload >/dev/null 2>&1 || true

rm -f "$BIN_DIR/phone-mic" "$BIN_DIR/phone-mic-ctl"
rm -rf "$PLUGIN_DIR"

if command -v omarchy >/dev/null 2>&1; then
  omarchy bar remove "$PLUGIN_ID" >/dev/null 2>&1 || true
  omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true
fi

echo "Desinstalación completada."
