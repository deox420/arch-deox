#!/usr/bin/env bash
# 25-login.sh — login GRÁFICO (LightDM, el de Kali) que arranca Hyprland.
# Al encender solo hay dos contraseñas: la del cifrado del disco y la de tu
# usuario. Si había otro gestor de login (greetd, sddm…), se desactiva (no se
# desinstala). Xfce sigue disponible en el menú de sesiones del login.
#   bash scripts/25-login.sh
source "$(dirname "$0")/lib.sh"
no_root; exigir_kali

CFG="$REPO/sistema/lightdm-kali-deox.conf"
[ -f "$CFG" ] || morir "No encuentro $CFG"
command -v lightdm >/dev/null || morir "Falta LightDM (sudo apt install lightdm lightdm-gtk-greeter)."
[ -f /usr/share/wayland-sessions/hyprland.desktop ] || morir "Falta la sesión de Hyprland (bash scripts/20-escritorio.sh)."

info "1/3 · Hyprland como sesión por defecto"
if ask "¿Instalo la config de LightDM (/etc/lightdm/lightdm.conf.d/50-kali-deox.conf)?"; then
  sudo install -Dm644 "$CFG" /etc/lightdm/lightdm.conf.d/50-kali-deox.conf
  ok "Config instalada"
fi
# LightDM recuerda la ÚLTIMA sesión de cada usuario: como el primer arranque
# fue en Xfce, sin esto volvería a abrir Xfce.
printf '[Desktop]\nSession=hyprland\n' > "$HOME/.dmrc"
AS="/var/lib/AccountsService/users/$USER"
if sudo test -f "$AS"; then
  if sudo grep -q '^XSession=' "$AS"; then
    sudo sed -i 's/^XSession=.*/XSession=hyprland/' "$AS"
  else
    sudo sed -i '/^\[User\]/a XSession=hyprland' "$AS"
  fi
fi
ok "Tu próxima sesión será Hyprland"

info "2/3 · Un solo gestor de login: LightDM"
actual=""
if [ -L /etc/systemd/system/display-manager.service ]; then
  actual="$(basename "$(readlink -f /etc/systemd/system/display-manager.service)" .service)"
fi
echo "   Gestor actual: ${actual:-ninguno}"
if [ "$actual" = lightdm ]; then
  ok "LightDM ya es el gestor de login"
elif ask "¿Cambio a LightDM? (${actual:-ninguno} quedará desactivado, no desinstalado)"; then
  if [ -n "$actual" ]; then sudo systemctl disable "$actual" 2>/dev/null || true; fi
  sudo systemctl enable lightdm.service
  ok "LightDM activado: se estrena en el próximo reinicio"
fi
# greetd no debe quedar activo a la vez (dos logins peleando por la pantalla).
if systemctl is-enabled greetd.service >/dev/null 2>&1; then
  sudo systemctl disable greetd.service && ok "greetd desactivado"
fi

info "3/3 · Llavero desbloqueado con tu contraseña de usuario"
if dpkg-query -W -f='${Status}' libpam-gnome-keyring 2>/dev/null | grep -q 'install ok installed'; then
  ok "libpam-gnome-keyring instalado: no te pedirá una tercera contraseña"
else
  aviso "Falta libpam-gnome-keyring (está en packages/escritorio.txt): sin él, el llavero pide contraseña aparte."
fi
echo "   ¿Algo falla? En otra consola (Ctrl+Alt+F2) entra y abre Xfce desde el login,"
echo "   o mira el registro:  journalctl -b -u lightdm"
