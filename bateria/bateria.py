#!/usr/bin/env python3
"""Batería de periféricos de ZeroFuann (8 dic 2026). Sin dependencias.

Escribe $XDG_RUNTIME_DIR/zerofuann-bateria.json para el widget «Pantalla ZeroFuann».

- Mouse Attack Shark X11 (receptor 1d57:fa60, interfaz 2): el mouse manda solo, de vez
  en cuando, un evento de 5 bytes `03 <id> 40|41 <estado> <porcentaje>`; aquí solo se
  escucha. Protocolo: HarukaYamamoto0/attack-shark-x11-driver (docs/messages/battery-status.md).
- Teclado AULA F75 (receptor 3554:fa09, interfaz 1, reporte 0x13 de 20 bytes): se pide
  el comando 0x4A y contesta [porcentaje, banderas] (0x10 = cargando). Protocolo:
  ChesterFritz/AULA-F75-DRIVER-LINUX (aula_f75.py). Cada lectura reinicia el temporizador
  de sueño del teclado, por eso se lee solo cada 30 min (más que el sueño máximo, 20 min).
- Bluetooth (AirPods, control de Xbox…): `bluetoothctl info` de los conectados, si BlueZ
  reporta su batería.

Permisos: regla udev 70-zerofuann-perifericos.rules (solo esas dos interfaces).
Uso: bateria.py            → servicio (bucle)
     bateria.py --una-vez  → lee todo una vez e imprime el JSON
"""
import fcntl, glob, json, os, re, select, subprocess, sys, threading, time

RUNTIME = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
SALIDA = os.path.join(RUNTIME, "zerofuann-bateria.json")
LOCK_AULA = os.path.join(RUNTIME, "aula-f75.lock")   # mismo candado que el driver de ChesterFritz

estado = {"mouse": None, "teclado": None, "bluetooth": [], "actualizado": 0}
candado = threading.Lock()


def guardar():
    with candado:
        estado["actualizado"] = int(time.time())
        tmp = SALIDA + ".tmp"
        with open(tmp, "w") as f:
            json.dump(estado, f, ensure_ascii=False)
        os.replace(tmp, SALIDA)


def nodo(patron):
    """/dev/hidrawN cuya ruta en sysfs coincide (p. ej. ':1.2/0003:1D57:FA60.')."""
    for d in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        if patron in os.path.realpath(d):
            return "/dev/" + os.path.basename(d)
    return None


# ---------------- mouse ----------------
def escuchar_mouse(una_vez=False):
    while True:
        ruta = nodo(":1.2/0003:1D57:FA60.")
        if not ruta:
            time.sleep(10); continue
        try:
            fd = os.open(ruta, os.O_RDONLY | os.O_NONBLOCK)
        except OSError as e:
            print(f"mouse: no se pudo abrir {ruta}: {e}", file=sys.stderr, flush=True)
            if una_vez: return
            time.sleep(30); continue
        primero = True
        fin = time.time() + 8 if una_vez else None
        try:
            while fin is None or time.time() < fin:
                if not select.select([fd], [], [], 5)[0]:
                    continue
                d = os.read(fd, 64)
                if len(d) >= 5 and d[0] == 0x03 and d[2] in (0x40, 0x41):
                    pct, st = min(100, d[4]), d[3]
                    # el primer reporte tras conectar suele decir 100 % sin medir
                    if primero and pct == 100 and st == 0x01:
                        primero = False; continue
                    primero = False
                    with candado:
                        estado["mouse"] = {"pct": pct, "cargando": st in (0x02, 0x03),
                                           "lleno": st == 0x02, "t": int(time.time())}
                    guardar()
        except OSError:
            pass                      # se desconectó el receptor
        finally:
            os.close(fd)
        if una_vez: return
        time.sleep(5)


# ---------------- teclado ----------------
def pkt(b):
    p = bytearray(20); p[:len(b)] = bytes(b); p[19] = sum(p[:19]) & 0xFF
    return bytes(p)


def leer_teclado():
    ruta = nodo(":1.1/0003:3554:FA09.")
    if not ruta:
        return None
    fd = os.open(ruta, os.O_RDWR | os.O_NONBLOCK)
    lk = os.open(LOCK_AULA, os.O_RDWR | os.O_CREAT, 0o600)
    try:
        fcntl.flock(lk, fcntl.LOCK_EX)
        for _ in range(3):
            while select.select([fd], [], [], 0)[0]:
                os.read(fd, 64)
            os.write(fd, pkt([0x13, 0x4A, 1, 0, 0]))
            fin = time.time() + 1.0
            while time.time() < fin:
                if not select.select([fd], [], [], max(0, fin - time.time()))[0]:
                    break
                p = os.read(fd, 64)
                if len(p) >= 20 and p[0] == 0x13 and (p[1] & 0x7F) == 0x4A:
                    if p[1] & 0x80 or p[2] & 0x80:
                        break                      # error del teclado → reintenta
                    return {"pct": min(100, p[5]), "cargando": bool(p[6] & 0x10), "t": int(time.time())}
        return None                                # dormido o apagado
    finally:
        fcntl.flock(lk, fcntl.LOCK_UN); os.close(lk); os.close(fd)


def bucle_teclado():
    while True:
        try:
            r = leer_teclado()
            if r:
                with candado: estado["teclado"] = r
                guardar()
        except OSError as e:
            print(f"teclado: {e}", file=sys.stderr, flush=True)
        time.sleep(30 * 60)


# ---------------- bluetooth ----------------
def leer_bluetooth():
    try:
        sal = subprocess.run(["bluetoothctl", "devices", "Connected"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return []
    lista = []
    for mac, nombre in re.findall(r"Device ([0-9A-F:]{17}) (.+)", sal):
        info = subprocess.run(["bluetoothctl", "info", mac], capture_output=True, text=True, timeout=5).stdout
        m = re.search(r"Battery Percentage: 0x[0-9a-fA-F]+ \((\d+)\)", info)
        lista.append({"nombre": nombre.strip(), "pct": int(m.group(1)) if m else None})
    return lista


def bucle_bluetooth():
    while True:
        bt = leer_bluetooth()
        with candado:
            cambio = bt != estado["bluetooth"]
            estado["bluetooth"] = bt
        if cambio: guardar()
        time.sleep(60)


if __name__ == "__main__":
    if "--una-vez" in sys.argv:
        try:
            estado["teclado"] = leer_teclado()
        except OSError as e:
            print(f"teclado: {e}", file=sys.stderr)
        estado["bluetooth"] = leer_bluetooth()
        print("escuchando al mouse 8 s…", file=sys.stderr)
        escuchar_mouse(una_vez=True)
        print(json.dumps(estado, ensure_ascii=False, indent=2))
        sys.exit(0)
    guardar()
    threading.Thread(target=escuchar_mouse, daemon=True).start()
    threading.Thread(target=bucle_bluetooth, daemon=True).start()
    bucle_teclado()
