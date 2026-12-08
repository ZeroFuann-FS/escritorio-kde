import QtQuick
import Qt5Compat.GraphicalEffects
import org.kde.plasma.private.mpris as Mpris

// Música: portada, canción, artista, barras con el audio real (relay de
// plainspectrum en 127.0.0.1:8788) y barra de avance ondulada estilo M3.
// Si no hay canción, sale el logo animado.
Item {
    id: mus
    property real u: 19.2
    Estilo { id: e }

    Mpris.Mpris2Model { id: modelo }
    readonly property var jugador: modelo.currentPlayer
    readonly property bool hayCancion: !!(jugador && (jugador.track || jugador.artist))
    readonly property bool sonando: hayCancion && jugador.playbackStatus === Mpris.PlaybackStatus.Playing
    property real posicion: 0

    // Fila 0 es el multiplexor; se salta reproductores fantasma (Brave sin canción).
    function elegirJugador() {
        const ROL = Qt.UserRole + 1;
        let conCancion = -1, sonandoIdx = -1;
        for (let i = 1; i < modelo.rowCount(); i++) {
            const p = modelo.data(modelo.index(i, 0), ROL);
            if (!p || !(p.track || p.artist)) continue;
            if (conCancion < 0) conCancion = i;
            if (p.playbackStatus === Mpris.PlaybackStatus.Playing) { sonandoIdx = i; break; }
        }
        const elegido = sonandoIdx >= 0 ? sonandoIdx : (conCancion >= 0 ? conCancion : 0);
        if (modelo.currentIndex !== elegido) modelo.currentIndex = elegido;
    }
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            mus.elegirJugador();
            if (mus.jugador) { mus.jugador.updatePosition(); mus.posicion = mus.jugador.position; }
        }
    }
    function mmss(us) {
        const s = Math.max(0, Math.floor(us / 1000000));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // ---- espectro (solo pide datos mientras suena) ----
    readonly property int nBarras: 32
    property var niveles: new Array(nBarras).fill(0)
    property bool esperando: false
    Timer {
        interval: 33; repeat: true
        running: mus.sonando && mus.visible
        onRunningChanged: if (!running) mus.niveles = new Array(mus.nBarras).fill(0)
        onTriggered: {
            if (mus.esperando) return;
            mus.esperando = true;
            const xhr = new XMLHttpRequest();
            xhr.onreadystatechange = () => {
                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                mus.esperando = false;
                if (xhr.status !== 200) return;
                const crudo = xhr.responseText.trim().split(",");
                const nuevos = mus.niveles.slice();
                for (let i = 0; i < mus.nBarras; i++) {
                    const v = Math.min(1, Math.sqrt((Number(crudo[i]) || 0) / 1000) * 1.15);
                    nuevos[i] = v > nuevos[i] ? v : nuevos[i] * 0.82 + v * 0.18;
                }
                mus.niveles = nuevos;
            };
            xhr.open("GET", "http://127.0.0.1:8788/?bars=" + mus.nBarras + "&mono=1");
            xhr.send();
        }
    }

    // ---- con canción ----
    Item {
        anchors.fill: parent
        anchors.topMargin: mus.u * 2.4
        opacity: mus.hayCancion ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 450 } }

        Item {
            id: portada
            width: mus.u * 10.5; height: width
            Image {
                id: arte
                anchors.fill: parent
                source: mus.jugador ? mus.jugador.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            Rectangle { id: mascara; anchors.fill: parent; radius: mus.u * 1.2; visible: false }
            OpacityMask { anchors.fill: parent; source: arte; maskSource: mascara; visible: arte.status === Image.Ready }
            Rectangle {
                anchors.fill: parent; radius: mus.u * 1.2
                visible: arte.status !== Image.Ready
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#3a3a3c" }
                    GradientStop { position: 1; color: "#111112" }
                }
            }
        }

        Column {
            anchors.left: portada.right
            anchors.leftMargin: mus.u * 2
            anchors.right: parent.right
            spacing: 0

            Text {
                width: parent.width
                text: mus.jugador ? mus.jugador.track : ""
                elide: Text.ElideRight
                color: e.fg; font.family: e.mono; font.weight: Font.Medium; font.pixelSize: mus.u * 1.8
            }
            Text {
                width: parent.width
                text: mus.jugador ? (mus.jugador.artist + " · " + mus.jugador.identity) : ""
                elide: Text.ElideRight
                color: e.fg2; font.family: e.mono; font.pixelSize: mus.u * 1.15
            }

            // barras
            Item {
                width: parent.width
                height: mus.u * 4.2 + mus.u * 2.2
                Row {
                    id: filaBarras
                    y: mus.u * 1.2
                    height: mus.u * 4.2
                    width: parent.width
                    readonly property real paso: width / mus.nBarras
                    spacing: mus.u * 0.35
                    Repeater {
                        model: mus.nBarras
                        Rectangle {
                            required property int index
                            width: filaBarras.paso - filaBarras.spacing
                            height: Math.max(filaBarras.height * 0.08, filaBarras.height * mus.niveles[index])
                            anchors.bottom: parent ? parent.bottom : undefined
                            radius: mus.u * 0.2
                            color: e.fg
                            opacity: 0.85
                        }
                    }
                }
            }

            // avance ondulado
            Row {
                width: parent.width
                spacing: mus.u * 1
                Text { id: tIni; text: mus.mmss(mus.posicion); color: e.fg2; font.family: e.mono; font.pixelSize: mus.u * 1 ; anchors.verticalCenter: parent.verticalCenter }
                Onda {
                    width: parent.width - tIni.width - tFin.width - mus.u * 2
                    height: mus.u * 1.6
                    progreso: mus.jugador && mus.jugador.length > 0 ? Math.min(1, mus.posicion / mus.jugador.length) : 0
                    animando: mus.sonando && mus.visible
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text { id: tFin; text: mus.jugador && mus.jugador.length > 0 ? mus.mmss(mus.jugador.length) : ""; color: e.fg2; font.family: e.mono; font.pixelSize: mus.u * 1; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    // ---- sin canción: logo animado ----
    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: mus.u * 1.2
        spacing: mus.u * 1.4
        opacity: mus.hayCancion ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 450 } }

        LogoAnimado {
            width: parent.width
            height: mus.u * 9
            activo: !mus.hayCancion && mus.visible
        }
        Text { text: "❯ nada sonando"; color: e.fg3; font.family: e.mono; font.pixelSize: mus.u * 1.05 }
    }
}
