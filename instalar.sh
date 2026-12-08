#!/usr/bin/env bash
# Escritorio monocromo ZeroFuann para KDE Plasma 6.
# Copia widgets, fondo, cursor, colores, botones de ventana, herramienta de captura y el
# servicio de pilas. Respalda lo que reemplaza como *.antes-escritorio. No usa sudo (la regla
# udev de las pilas es opcional y te dice cómo ponerla).
#
#   ./instalar.sh            instala y aplica cursor, botones de ventana y colores de Dolphin
#   ./instalar.sh --atajos   además pone Imprimir y Meta+Shift+S en la herramienta de captura
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
REPO="$PWD"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
verde() { printf '\033[1;37m✓\033[0m %s\n' "$*"; }
nota()  { printf '\033[0;90m  %s\033[0m\n' "$*"; }

respaldar() { [ -e "$1" ] && [ ! -L "$1" ] && mv "$1" "$1.antes-escritorio" && nota "respaldé $1"; return 0; }
copiar() {  # copiar ORIGEN DESTINO (carpeta completa)
    respaldar "$2"; mkdir -p "$(dirname "$2")"; cp -r "$1" "$2"
    grep -rl "__HOME__" "$2" 2>/dev/null | xargs -r sed -i "s|__HOME__|$HOME|g"
}

# 1 · widgets y fondo animado
for w in plasmoids/*; do copiar "$w" "$DATA/plasma/plasmoids/$(basename "$w")"; done
copiar wallpapers/org.zerofuann.curvas "$DATA/plasma/wallpapers/org.zerofuann.curvas"
verde "widgets: pantalla, barra, música, buscador, dock, reloj del monitor y fondo con shader"

# 2 · íconos de trazo, colores y botones de ventana
copiar iconos "$DATA/zerofuann-iconos"
cp iconos/z-barra.svg "$DATA/icons/zerofuann-z.svg" 2>/dev/null || { mkdir -p "$DATA/icons"; cp iconos/z-barra.svg "$DATA/icons/zerofuann-z.svg"; }
mkdir -p "$DATA/color-schemes"; cp colores/ZeroFuannMonocromo.colors "$DATA/color-schemes/"
copiar decoracion/ZeroFuann-Gris "$DATA/aurorae/themes/ZeroFuann-Gris"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__ZeroFuann-Gris
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
kwriteconfig6 --file dolphinrc --group UiSettings --key ColorScheme ZeroFuannMonocromo
verde "botones de ventana grises (cerrar morado) y colores de Dolphin"

# 3 · fuente del logo (Unbounded, licencia OFL)
if ! fc-list | grep -qi unbounded; then
    mkdir -p "$DATA/fonts/unbounded"
    curl -fsSL -o "$DATA/fonts/unbounded/Unbounded[wght].ttf" "https://github.com/google/fonts/raw/main/ofl/unbounded/Unbounded%5Bwght%5D.ttf" \
        && fc-cache -f "$DATA/fonts" >/dev/null && verde "fuente Unbounded" || nota "no pude bajar Unbounded (el logo animado usará otra letra)"
fi

# 4 · fondo de la laptop y cursor
python3 fondos/generar-curvas.py >/dev/null && verde "fondo de curvas en ~/Imágenes/Fondos (ponlo con clic derecho > Configurar escritorio)"
python3 cursor/generar.py >/dev/null && plasma-apply-cursortheme --size 32 ZeroFuann-Pixel >/dev/null && verde "cursor ZeroFuann Pixel (32)"

# 5 · herramienta de captura
copiar captura "$DATA/zerofuann-captura"; chmod +x "$DATA/zerofuann-captura/captura.sh"
mkdir -p "$DATA/applications"
cat > "$DATA/applications/zerofuann-captura.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Captura ZeroFuann
Comment=Recortar la pantalla con el diseño monocromo
Exec=$DATA/zerofuann-captura/captura.sh
Icon=spectacle
Categories=Utility;
X-KDE-StartupNotify=false
EOF
verde "Captura ZeroFuann (también en el menú)"
if [ "${1:-}" = "--atajos" ]; then
    kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.spectacle.desktop --key _launch none
    kwriteconfig6 --file kglobalshortcutsrc --group services --group zerofuann-captura.desktop --key _launch "Print	Meta+Shift+S"
    S="['org.kde.spectacle.desktop','_launch','Spectacle','Iniciar']"; Z="['zerofuann-captura.desktop','_launch','Captura ZeroFuann','Captura ZeroFuann']"
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.setShortcut "$S" "@ai []" 6 >/dev/null
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.doRegister "$Z" >/dev/null
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.setShortcut "$Z" "[16777225, 301989971]" 6 >/dev/null
    verde "Imprimir y Meta+Shift+S abren la captura"
fi

# 6 · pilas del mouse, teclado y Bluetooth
copiar bateria "$DATA/zerofuann-bateria"
mkdir -p "$HOME/.config/systemd/user"
sed "s|%h/.local/share|$DATA|" bateria/zerofuann-bateria.service > "$HOME/.config/systemd/user/zerofuann-bateria.service"
systemctl --user daemon-reload && systemctl --user enable --now zerofuann-bateria.service >/dev/null 2>&1 && verde "servicio de pilas"
nota "para leer el mouse Attack Shark X11 y el teclado AULA F75 hace falta la regla udev:"
nota "  sudo cp $REPO/bateria/70-zerofuann-perifericos.rules /etc/udev/rules.d/ && sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=hidraw"

echo
echo "Listo. Falta acomodar los widgets (clic derecho en el panel o escritorio > Agregar widgets):"
nota "barra de arriba: Buscador ZeroFuann · espaciador · Música en la barra · espaciador · 7 × Botón de barra (cada uno con su tipo)"
nota "docks: Dock ZeroFuann · pantalla de la laptop: Pantalla ZeroFuann a pantalla completa · monitor: Reloj ZeroFuann"
nota "fondo del monitor: Configurar escritorio > Tipo de fondo > Curvas ZeroFuann"
nota "reinicia Plasma para que cargue todo: systemctl --user restart plasma-plasmashell"
