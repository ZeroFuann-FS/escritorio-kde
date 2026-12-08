#!/usr/bin/env bash
# Captura ZeroFuann (8 dic 2026). Tecla Imprimir y Meta+Shift+S.
# 1) Spectacle toma TODO el escritorio en silencio. 2) interfaz.qml deja recortar con el diseño
# monocromo. 3) Según el botón: copia al portapapeles, guarda en ~/Imágenes/Capturas de pantalla
# o abre el editor de Spectacle. Avisa con la miniatura.
set -uo pipefail
DIR="$(dirname "$(readlink -f "$0")")"
TMP="${XDG_RUNTIME_DIR:-/tmp}/zcaptura"
mkdir -p "$TMP"
# una sola a la vez
exec 9>"$TMP/candado"; flock -n 9 || exit 0

COMPLETA="$TMP/completa.bmp"      # BMP: Spectacle lo guarda en ~400 ms (PNG ~750 ms)
rm -f "$COMPLETA" "$TMP/completa.tmp.bmp"

LOG="$TMP/interfaz.log"
KW="gdbus call --session --dest org.kde.KWin"
# el script de KWin va primero: acomoda cada ventana en su monitor en cuanto aparece
# (en Wayland la app no puede elegir monitor; un script de KWin sí)
$KW --object-path /Scripting --method org.kde.kwin.Scripting.unloadScript "zerofuann-captura" >/dev/null 2>&1
ID=$($KW --object-path /Scripting --method org.kde.kwin.Scripting.loadScript "$DIR/acomodar.js" "zerofuann-captura" 2>/dev/null | grep -o '[0-9]\+' | head -1)
[ -n "$ID" ] && $KW --object-path "/Scripting/Script$ID" --method org.kde.kwin.Script.run >/dev/null 2>&1
# la interfaz arranca EN PARALELO con la foto: sus ventanas nacen invisibles (no salen en la foto),
# KWin las acomoda mientras tanto y aparecen en cuanto la foto está lista
QT_FORCE_STDERR_LOGGING=1 /usr/lib64/qt6/bin/qml "$DIR/interfaz.qml" -- "$COMPLETA" >"$LOG" 2>&1 &
PID=$!
spectacle -b -n -f -o "$TMP/completa.tmp.bmp" >/dev/null 2>&1
if [ -s "$TMP/completa.tmp.bmp" ]; then mv "$TMP/completa.tmp.bmp" "$COMPLETA"
else kill "$PID" 2>/dev/null; notify-send -a "Captura" "No se pudo tomar la captura"; fi
wait "$PID"
$KW --object-path /Scripting --method org.kde.kwin.Scripting.unloadScript "zerofuann-captura" >/dev/null 2>&1
SALIDA=$(grep -o 'RESULTADO {.*}' "$LOG" | tail -1)
JSON="${SALIDA#RESULTADO }"
[ -n "$JSON" ] || exit 0

python3 - "$COMPLETA" "$JSON" "$TMP" <<'EOF'
import json, os, subprocess, sys, time
from pathlib import Path
from PIL import Image
completa, datos, tmp = sys.argv[1], json.loads(sys.argv[2]), sys.argv[3]
acc = datos.get("accion")
if acc in (None, "cancelar"):
    sys.exit(0)
im = Image.open(completa)
x, y, w, h = datos["x"], datos["y"], datos["w"], datos["h"]
x, y = max(0, x), max(0, y)
# la ventana trabaja en pixeles lógicos; si la imagen viene escalada, se ajusta
esc = datos.get("escala", 1) or 1
x, y, w, h = round(x * esc), round(y * esc), round(w * esc), round(h * esc)
recorte = im.crop((x, y, min(im.width, x + w), min(im.height, y + h)))
nombre = time.strftime("Captura_%Y%m%d_%H%M%S.png")
carpeta = Path(subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip() or Path.home() / "Imágenes") / "Capturas de pantalla"
if acc == "guardar":
    carpeta.mkdir(parents=True, exist_ok=True)
    destino = carpeta / nombre
else:
    destino = Path(tmp) / nombre
recorte.save(destino)
miniatura = Path(tmp) / "miniatura.png"
m = recorte.copy(); m.thumbnail((256, 256)); m.save(miniatura)
tam = f"{recorte.width} × {recorte.height}"
if acc == "copiar":
    with open(destino, "rb") as f:
        subprocess.Popen(["wl-copy", "--type", "image/png"], stdin=f, start_new_session=True)
    subprocess.run(["notify-send", "-a", "Captura", "-i", str(miniatura), "Copiada al portapapeles", tam])
elif acc == "guardar":
    subprocess.run(["notify-send", "-a", "Captura", "-i", str(miniatura), "Guardada", f"{tam} · {destino.name}"])
elif acc == "editar":
    subprocess.Popen(["spectacle", "-E", str(destino)], start_new_session=True,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
EOF
