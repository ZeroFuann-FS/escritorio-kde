#!/usr/bin/env bash
# Pone el fondo animado «Curvas ZeroFuann» en el login de arranque (Plasma Login Manager).
# El login corre como el usuario «plasmalogin», así que el fondo tiene que estar en /usr/share.
# Uso: sudo ./instalar-login.sh   (deshacer: sudo cp /etc/plasmalogin.conf.antes-curvas /etc/plasmalogin.conf)
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"
[ -f /etc/plasmalogin.conf.antes-curvas ] || cp /etc/plasmalogin.conf /etc/plasmalogin.conf.antes-curvas
rm -rf /usr/share/plasma/wallpapers/org.zerofuann.curvas
cp -r "$aqui/../wallpapers/org.zerofuann.curvas" /usr/share/plasma/wallpapers/
chmod -R a+rX /usr/share/plasma/wallpapers/org.zerofuann.curvas
cp "$aqui/plasmalogin.conf" /etc/plasmalogin.conf
echo "Listo: el login de arranque usará el fondo animado."
