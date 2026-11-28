#!/usr/bin/env bash
# 35-apps.sh — tus apps de trabajo que NO están en los repos de Kali.
#   · VS Code   → repo oficial de Microsoft (firmado; se actualiza con apt).
#                 El code-oss de Kali está muy atrasado y sin la tienda de extensiones.
#   · Obsidian  → Flathub (publicado y verificado por los propios autores).
#   bash scripts/35-apps.sh
source "$(dirname "$0")/lib.sh"
no_root; exigir_kali

# Clave "Microsoft (Release signing)". Compruébala tú también en
# https://code.visualstudio.com/docs/setup/linux
MS_FPR="BC528686B50D79E339D3721CEB3E94ADBE1229CF"
MS_KEY_URL="https://packages.microsoft.com/keys/microsoft.asc"
MS_KEYRING="/usr/share/keyrings/microsoft.gpg"
MS_SOURCES="/etc/apt/sources.list.d/vscode.sources"

# --- 1) VS Code --------------------------------------------------------------------
info "1/2 · VS Code (repo oficial de Microsoft)"
if dpkg-query -W -f='${Status}' code 2>/dev/null | grep -q 'install ok installed'; then
  ok "VS Code ya instalado (se actualiza con: sudo apt full-upgrade)"
elif ask "¿Añado el repo de Microsoft e instalo VS Code?"; then
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  curl -fsSL "$MS_KEY_URL" -o "$tmp/microsoft.asc" || morir "No pude descargar la clave de Microsoft."
  gpg --show-keys --with-colons "$tmp/microsoft.asc" 2>/dev/null | grep -q "^fpr:::::::::$MS_FPR:" \
    || morir "La clave descargada NO es la de Microsoft ($MS_FPR). Aborto."
  ok "Huella de la clave correcta: $MS_FPR"
  gpg --dearmor < "$tmp/microsoft.asc" > "$tmp/microsoft.gpg"
  sudo install -Dm644 "$tmp/microsoft.gpg" "$MS_KEYRING"
  printf '%s\n' 'Types: deb' 'URIs: https://packages.microsoft.com/repos/code' 'Suites: stable' \
    'Components: main' 'Architectures: amd64' "Signed-By: $MS_KEYRING" \
    | sudo tee "$MS_SOURCES" >/dev/null
  # Sin esto, el paquete 'code' añade su PROPIO vscode.list al instalarse y apt
  # protesta por el repo duplicado ("Conflicting values set for option Signed-By").
  echo "code code/add-microsoft-repo boolean false" | sudo debconf-set-selections
  sudo apt-get update
  instalar_auditado "VS Code" code
fi

# --- 2) Obsidian ---------------------------------------------------------------------
info "2/2 · Obsidian (Flathub)"
if ! command -v flatpak >/dev/null; then
  instalar_auditado "Flatpak (para instalar Obsidian)" flatpak
fi
if command -v flatpak >/dev/null; then
  if flatpak info md.obsidian.Obsidian >/dev/null 2>&1; then
    ok "Obsidian ya instalado (se actualiza con: flatpak update)"
  elif ask "¿Instalo Obsidian desde Flathub?"; then
    sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    sudo flatpak install -y flathub md.obsidian.Obsidian
    ok "Obsidian instalado. Tus notas (bóvedas) vuelven con la restauración de la copia."
  fi
fi
echo "   Actualizar en el futuro:  sudo apt full-upgrade  (VS Code)  ·  flatpak update  (Obsidian)"
info "Apps listas. Siguiente:  bash scripts/40-seguridad.sh"
