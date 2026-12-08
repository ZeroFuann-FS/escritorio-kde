import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

// Música en el centro de la barra (fase 2, 8 dic 2026): portada, barras con el audio
// real (relay de plainspectrum, 127.0.0.1:8788), canción · artista y avance ondulado M3.
// Solo ocupa lugar mientras suena algo. Clic = pausa/reproduce; rueda = siguiente/anterior.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Mpris.Mpris2Model { id: modelo }
    readonly property var jugador: modelo.currentPlayer
    readonly property bool hayCancion: !!(jugador && (jugador.track || jugador.artist))
    readonly property bool sonando: hayCancion && jugador.playbackStatus === Mpris.PlaybackStatus.Playing
    property real posicion: 0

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
        onTriggered: { root.elegirJugador(); if (root.jugador) { root.jugador.updatePosition(); root.posicion = root.jugador.position } }
    }

    // La bandeja del sistema sigue viva (da los avisos emergentes de notificaciones),
    // pero ya no se ve: los botones nuevos la reemplazan. La bandeja cambia su propio
    // estado cada que algo cambia, así que se vuelve a esconder en cuanto lo hace.
    function esconderBandeja() {
        const c = Plasmoid.containment;
        if (!c || !c.applets) return;
        for (const a of c.applets)
            if (a && a.pluginName === "org.kde.plasma.systemtray" && a.status !== PlasmaCore.Types.HiddenStatus)
                a.status = PlasmaCore.Types.HiddenStatus;
    }
    Timer { interval: 1500; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.esconderBandeja() }

    // espectro
    readonly property int nBarras: 9
    property var niveles: new Array(nBarras).fill(0)
    property bool esperando: false
    Timer {
        interval: 40; repeat: true; running: root.sonando
        onRunningChanged: if (!running) root.niveles = new Array(root.nBarras).fill(0)
        onTriggered: {
            if (root.esperando) return;
            root.esperando = true;
            const xhr = new XMLHttpRequest();
            xhr.onreadystatechange = () => {
                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                root.esperando = false;
                if (xhr.status !== 200) return;
                const crudo = xhr.responseText.trim().split(","), n = root.niveles.slice();
                for (let i = 0; i < root.nBarras; i++) {
                    const v = Math.min(1, Math.sqrt((Number(crudo[i]) || 0) / 1000) * 1.2);
                    n[i] = v > n[i] ? v : n[i] * 0.78 + v * 0.22;
                }
                root.niveles = n;
            };
            xhr.open("GET", "http://127.0.0.1:8788/?bars=" + root.nBarras + "&mono=1");
            xhr.send();
        }
    }

    fullRepresentation: MouseArea {
        id: area
        readonly property bool visible2: root.hayCancion   // visible también en pausa, para poder reanudar
        readonly property real alto: Math.min(height, Kirigami.Units.gridUnit * 1.55)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Layout.preferredWidth: visible2 ? fila.width + alto * 0.6 : 0
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.fillHeight: true
        opacity: visible2 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
        onClicked: if (root.jugador) root.jugador.PlayPause()
        onWheel: wheel => { if (!root.jugador) return; wheel.angleDelta.y < 0 ? root.jugador.Next() : root.jugador.Previous() }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width; height: area.alto
            radius: height / 2
            color: Qt.rgba(1, 1, 1, area.containsMouse ? 0.12 : 0.06)
        }

        Row {
            id: fila
            anchors.centerIn: parent
            spacing: area.alto * 0.35
            visible: area.visible2

            Item {
                width: area.alto * 0.78; height: width
                anchors.verticalCenter: parent.verticalCenter
                Image { id: arte; anchors.fill: parent; source: root.jugador ? root.jugador.artUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false; sourceSize: Qt.size(64, 64) }
                Rectangle { id: masc; anchors.fill: parent; radius: width * 0.25; visible: false }
                OpacityMask { anchors.fill: parent; source: arte; maskSource: masc; visible: arte.status === Image.Ready }
                Rectangle { anchors.fill: parent; radius: width * 0.25; color: "#2a2a2d"; visible: arte.status !== Image.Ready }
            }
            Kirigami.Icon {   // en pausa: triangulito de reproducir en lugar de las barras
                visible: !root.sonando
                anchors.verticalCenter: parent.verticalCenter
                width: area.alto * 0.55; height: width
                source: "media-playback-start-symbolic"; isMask: true; color: "#f2f2f2"
            }
            Row {   // barras
                visible: root.sonando
                anchors.verticalCenter: parent.verticalCenter
                spacing: area.alto * 0.07
                height: area.alto * 0.55
                Repeater {
                    model: root.nBarras
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: area.alto * 0.08
                        height: parent.height * Math.max(0.18, root.niveles[index])
                        radius: width / 2
                        color: "#f2f2f2"
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, area.alto * 11)
                elide: Text.ElideRight
                textFormat: Text.StyledText
                text: root.jugador ? (root.jugador.track + " <font color='#6c6c70'>· " + root.jugador.artist + "</font>") : ""
                color: "#f2f2f2"
                opacity: root.sonando ? 1 : 0.6
                font.family: "Inter"; font.pixelSize: area.alto * 0.46; font.weight: Font.Medium
            }
            Canvas {   // avance ondulado
                id: onda
                anchors.verticalCenter: parent.verticalCenter
                width: area.alto * 2.6; height: area.alto * 0.5
                property real fase: 0
                readonly property real progreso: root.jugador && root.jugador.length > 0 ? Math.min(1, root.posicion / root.jugador.length) : 0
                onProgresoChanged: requestPaint()
                Timer { interval: 50; repeat: true; running: root.sonando; onTriggered: { onda.fase += 0.25; onda.requestPaint() } }
                onPaint: {
                    const c = getContext("2d"); c.reset();
                    const w = width, h = height, m = h / 2, xp = w * progreso;
                    c.lineCap = "round"; c.lineWidth = h * 0.22;
                    c.strokeStyle = Qt.rgba(1, 1, 1, 0.2); c.beginPath(); c.moveTo(Math.min(w, xp + 3), m); c.lineTo(w, m); c.stroke();
                    c.strokeStyle = "#f2f2f2"; c.beginPath();
                    for (let x = 0; x <= xp; x += 1) { const y = m + Math.sin(x / (h * 0.55) + fase) * h * 0.28; if (x === 0) c.moveTo(x, y); else c.lineTo(x, y) }
                    c.stroke();
                }
            }
        }
    }
}
