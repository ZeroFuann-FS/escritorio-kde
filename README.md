<div align="center">

# Escritorio monocromo

**Mi escritorio KDE Plasma en gris, negro y blanco con un solo color: el punto morado de mi logo.<br>Widgets propios en QML, un fondo animado con shader, cursor en pixel art y una herramienta de captura hecha a la medida.**

![Fedora](https://img.shields.io/badge/Fedora-45-1e1e20?style=flat-square&logo=fedora&logoColor=e6e6e8)
![KDE Plasma](https://img.shields.io/badge/KDE_Plasma-6.8-1e1e20?style=flat-square&logo=kde&logoColor=e6e6e8)
![QML](https://img.shields.io/badge/QML-Qt_6-1e1e20?style=flat-square&logo=qt&logoColor=e6e6e8)
![Python](https://img.shields.io/badge/Python-3-1e1e20?style=flat-square&logo=python&logoColor=e6e6e8)
![Licencia MIT](https://img.shields.io/badge/licencia-MIT-1e1e20?style=flat-square)

[Instalar](#instalar) · [Laptop](#pantalla-de-la-laptop) · [Barra](#barra-de-arriba) · [Buscador y dock](#buscador-y-dock) · [Monitor](#monitor) · [Extras](#extras) · [Estructura](#estructura)

<br>

<img src="img/pantalla-laptop.jpg" width="820" alt="Pantalla de la laptop: reloj estilo terminal, música con barras y onda, clima, sistema, pilas y commits de GitHub sobre curvas de nivel">

</div>

## Instalar

```bash
git clone https://github.com/ZeroFuann-FS/escritorio-kde.git
cd escritorio-kde
./instalar.sh            # agrega --atajos para usar Imprimir y Meta+Shift+S con la captura
```

1. Copia widgets, fondo, íconos, colores y el tema de botones a `~/.local/share`, y el cursor a `~/.icons`.
2. Lo que ya tengas lo **respalda** como `carpeta.antes-escritorio`.
3. Aplica el cursor, los botones de ventana y los colores de Dolphin; los widgets se acomodan a mano (al final te dice dónde va cada uno).
4. No usa `sudo`. La regla udev de las pilas es opcional y el instalador te deja el comando.

> **Requisitos:** KDE Plasma 6 (probado en 6.8 con Wayland), Python 3 con Pillow, `gh` con sesión iniciada para el widget de GitHub y `wl-clipboard` para copiar capturas.

## Pantalla de la laptop

Un solo widget, **Pantalla ZeroFuann**, que ocupa toda la pantalla y se mide en «1 % del ancho», así se ve igual en cualquier resolución.

| Zona | Qué hace |
|---|---|
| **Reloj terminal** | `zerofuann ~ ❯ date +%H:%M`, la hora gigante en JetBrains Mono con los dos puntos y un guion bajo parpadeando |
| **Música** | Portada, barras que se mueven con el audio real y avance ondulado estilo Material 3; sin música, el **logo Z. animado** |
| **Clima** | Open-Meteo sin clave: grados, estado y 4 días |
| **Sistema** | CPU, GPU y RAM con gráfica de los últimos 45 s, temperatura y red |
| **Pilas** | Mouse, teclado y lo conectado por Bluetooth, en bloques estilo terminal; avisa «cárgalo» abajo del 15 % |
| **GitHub** | Mis contribuciones de las últimas 20 semanas y la racha, con `gh api graphql` |

El fondo son **curvas de nivel** generadas con `fondos/generar-curvas.py` (Python puro con Pillow) y la Z de mi logo en contorno fino.

## Barra de arriba

<p align="center"><img src="img/barra.jpg" width="820" alt="Barra: logo Z a la izquierda, canción al centro, botones y hora a la derecha"></p>

Una sola barra flotante: el logo **Z.** abre el buscador, al centro sale la canción (portada, barras y onda; en pausa un ▶ para reanudar) y a la derecha ocho botones del mismo widget, **Botón de barra ZeroFuann**, cada uno con su `tipo`. El botón abierto se pone blanco y muestra su nombre.

<p align="center"><img src="img/ventanas-barra.jpg" width="820" alt="Ventanas de Calendario, Sonido, Accesos rápidos y Notificaciones"></p>

| Ventana | Qué trae |
|---|---|
| **Accesos rápidos** | Mosaicos de Wi-Fi, Bluetooth, No molestar, Luz nocturna, Micrófono, Captura, Portapapeles, Batería y Dispositivos (prendidos = blancos y más redondos) y las apps abiertas |
| **Notificaciones** | No molestar, historial con hora y borrar todo |
| **Bluetooth** | Conectados con batería y guardados |
| **Brillo** | Laptop y monitor con el slider partido de M3 y luz nocturna |
| **Sonido** | Volumen grande, salidas, volumen por app y micrófono |
| **Wi-Fi** | Red conectada, otras redes y contraseña en línea |
| **Batería** | Ícono y porcentaje siempre a la vista; adentro el número grande, tiempo restante, salud y modo de energía (Ahorro, Equilibrado, Rendimiento) |
| **Calendario** | Fecha grande, mes con hoy marcado y festivos de México |

La bandeja del sistema se queda viva pero escondida: de ella dependen los avisos emergentes de notificaciones.

## Buscador y dock

<p align="center"><img src="img/buscador.jpg" width="520" alt="Buscador central con apps fijadas y archivos recientes"></p>

- **Buscador ZeroFuann:** con la Z o con Meta sale al centro una barra grande. Sin escribir muestra las apps fijadas y los archivos recientes; al escribir agrupa apps, archivos y comandos (los runners de KRunner). ↑↓, Enter y Esc.
- **Dock ZeroFuann:** íconos de trazo blanco propios que rebotan al pasar el mouse; punto gris en las apps abiertas y rayita blanca en la activa. Si una app tiene varias ventanas, muestra cuántas y al darle clic salen **tarjetas con la vista previa en vivo** de cada una (PipeWire), con su título y una ✕ morada para cerrarla.

## Monitor

<p align="center"><img src="img/reloj-monitor.jpg" width="520" alt="Reloj del monitor en Unbounded con punto blanco y punto morado"></p>

- **Curvas ZeroFuann:** fondo animado hecho con un **shader** (GLSL compilado con `qsb`): las curvas de nivel fluyen de forma continua a 24 cuadros por segundo y se pausan solas si hay una ventana maximizada.
- **Bloqueo y login:** el mismo fondo animado sale en la pantalla de bloqueo y en el inicio de sesión al prender la laptop. Ahí no se pausa nunca.
- **Reloj ZeroFuann:** la hora en Unbounded (la letra de mi logo), los dígitos ruedan al cambiar y los dos puntos son un punto blanco y uno morado que late.

### Fondo animado en el bloqueo y el login

```bash
# bloqueo (al suspender o con Meta+L)
kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.zerofuann.curvas
# login al prender: corre como el usuario plasmalogin, por eso el fondo va en /usr/share
sudo ./login/instalar-login.sh
```

Para regresar el login como estaba: `sudo cp /etc/plasmalogin.conf.antes-curvas /etc/plasmalogin.conf`.

## Extras

<p align="center"><img src="img/cursor.jpg" width="820" alt="Cursor ZeroFuann Pixel sobre fondo oscuro y claro, con la espera del logo Z"></p>

| | |
|---|---|
| **Cursor ZeroFuann Pixel** | Pixel art negro con borde blanco y un pixel morado; la espera es mi logo Z. girando. `cursor/generar.py` arma el tema completo: SVG para Plasma y Xcursor 24/32/48/64 para XWayland |
| **Captura ZeroFuann** | Recorte propio con el mismo diseño: congela los dos monitores, asas, tamaño en mono, copiar/guardar/editar. Spectacle toma la foto en BMP y un script de KWin pone cada ventana en su monitor |
| **Pilas** | `bateria/bateria.py` lee el mouse Attack Shark X11 y el teclado AULA F75 por hidraw (protocolos de la comunidad) y lo de Bluetooth con BlueZ; la regla udev da acceso solo a las interfaces de configuración, no a las de teclas |
| **Botones de ventana** | Tema Aurorae en grises con el botón de cerrar morado en la ventana activa |
| **Dolphin** | Esquema de colores «ZeroFuann Monocromo» solo para Dolphin |

> Para tus propios dispositivos, el clima de tu ciudad o tus apps fijadas, cambia las constantes al inicio de `Clima.qml`, `bateria.py` y el `main.qml` del buscador.

## Estructura

```
escritorio-kde/
├── plasmoids/    pantalla, barra (7 ventanas en tipos/), musicabarra, buscador, dock, relojmonitor
├── wallpapers/   curvas: QML + shader (curvas.frag/.vert y sus .qsb) + la Z en contorno
├── login/        instalar-login.sh y plasmalogin.conf (fondo animado en el login)
├── fondos/       generar-curvas.py (fondo fijo de la laptop)
├── cursor/       generar.py (tema ZeroFuann Pixel)
├── captura/      captura.sh, interfaz.qml y acomodar.js (script de KWin)
├── bateria/      servicio de pilas, unidad de systemd y regla udev
├── iconos/       íconos de trazo zf-*.svg y la Z de la barra
├── colores/      esquema ZeroFuann Monocromo
├── decoracion/   botones de ventana ZeroFuann Gris
└── instalar.sh
```

## Créditos

Los widgets, el shader, el cursor y las herramientas son propios. Los protocolos de batería vienen de [attack-shark-x11-driver](https://github.com/HarukaYamamoto0/attack-shark-x11-driver) y [AULA-F75-DRIVER-LINUX](https://github.com/ChesterFritz/AULA-F75-DRIVER-LINUX) (solo se leyó su documentación). Los botones de ventana parten de *Colorful-Dark-Color-Aurorae-6* de l4k1 (GPL v3, ver `decoracion/ZeroFuann-Gris/AVISO.md`). La terminal vive en su propio repo: [dotfiles](https://github.com/ZeroFuann-FS/dotfiles).

<div align="center">

<br>

[MIT](LICENSE) · hecho por **ZeroFuann**

</div>
