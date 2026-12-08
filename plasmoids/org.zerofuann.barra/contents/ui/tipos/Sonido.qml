import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.private.volume
import ".."

// Sonido: número grande, slider M3, salida (bocinas/audífonos/HDMI), apps y micrófono.
Item {
    id: t
    readonly property var salida: PreferredDevice.sink
    readonly property var entrada: PreferredDevice.source
    readonly property real normal: PulseAudio.NormalVolume
    readonly property real nivel: salida ? salida.volume / normal : 0
    readonly property bool mudo: salida ? salida.muted : true

    readonly property string nombre: "Sonido"
    readonly property string nombreBoton: "Sonido"
    readonly property string icono: mudo || nivel <= 0 ? "audio-volume-muted-symbolic" : nivel < 0.34 ? "audio-volume-low-symbolic"
                                    : nivel < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
    readonly property string subtitulo: salida ? salida.description : "Sin salida de audio"
    readonly property string texto: ""
    readonly property bool punto: false
    readonly property real ancho: 18

    function poner(obj, v) {
        if (!obj) return;
        obj.volume = Math.round(Math.max(0, Math.min(1, v)) * normal);
        if (v > 0 && obj.muted) obj.muted = false;
    }
    function rueda(dir) { poner(salida, nivel + dir * 0.05) }
    function clicMedio() { if (salida) salida.muted = !salida.muted }

    PulseObjectFilterModel { id: salidas; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: SinkModel {} }
    PulseObjectFilterModel {
        id: flujos
        filters: [
            { role: "VirtualStream", value: false },
            { role: "Properties", value: p => !(p && (p["application.process.binary"] === "plasmashell" || p["application.name"] === "plasmashell")) }
        ]
        sourceModel: SinkInputModel {}
    }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera {
                icono: t.icono; titulo: "Sonido"; subtitulo: t.subtitulo
                Text {
                    text: t.mudo ? "Activar" : "Silenciar"; color: ms.containsMouse ? e.fg : e.fg2
                    font.family: e.sans; font.pixelSize: e.u * 0.8
                    MouseArea { id: ms; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.clicMedio() }
                }
            }
            Row {
                spacing: e.u * 0.3
                Text { text: t.mudo ? "—" : Math.round(t.nivel * 100); color: e.fg; font.family: e.sans; font.weight: Font.Medium; font.pixelSize: e.u * 3.4; font.features: { "tnum": 1 } }
                Text { text: t.mudo ? "silencio" : "%"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 1; anchors.baseline: parent.children[0].baseline }
            }
            Deslizador { valor: t.nivel; icono: t.icono; onMovido: v => t.poner(t.salida, v); onClicIcono: t.clicMedio() }

            Titulo { text: "SALIDA"; visible: salidas.count > 1 }
            Flow {
                visible: salidas.count > 1
                width: parent.width
                spacing: e.u * 0.25
                Repeater {
                    model: salidas
                    delegate: Rectangle {
                        id: chip
                        required property var model
                        required property int index
                        readonly property bool elegida: model.Default === true
                        width: Math.min(lbl.implicitWidth + e.u * 1.6, parent.width)
                        height: e.u * 2
                        radius: elegida ? height / 2 : e.u * 0.4
                        color: elegida ? e.fg : e.sup3
                        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        Text {
                            id: lbl
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, chip.width - e.u)
                            text: chip.model.Description; elide: Text.ElideRight
                            color: chip.elegida ? "#0b0b0c" : e.fg2
                            font.family: e.sans; font.pixelSize: e.u * 0.8; font.weight: chip.elegida ? Font.DemiBold : Font.Normal
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chip.model.PulseObject.default = true }
                    }
                }
            }

            Titulo { text: "APPS"; visible: apps.count > 0 }
            Column {
                width: parent.width
                spacing: e.u * 0.4
                Repeater {
                    id: apps
                    model: flujos
                    delegate: Item {
                        id: app
                        required property var model
                        readonly property var obj: model.PulseObject
                        readonly property var props: model.Properties || ({})
                        readonly property string nombreApp: props["application.name"] || (model.Client ? model.Client.name : "") || model.Name
                        width: parent.width
                        height: e.u * 1.7
                        Text { id: na; width: e.u * 6; anchors.verticalCenter: parent.verticalCenter; text: app.nombreApp; elide: Text.ElideRight; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.85 }
                        Rectangle {
                            anchors.left: na.right; anchors.leftMargin: e.u * 0.6; anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: e.u * 0.35; radius: height / 2; color: e.sup3
                            Rectangle { height: parent.height; radius: height / 2; color: app.obj && app.obj.muted ? e.fg3 : e.fg2
                                width: parent.width * Math.min(1, app.obj ? app.obj.volume / t.normal : 0) }
                            MouseArea {
                                anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8
                                cursorShape: Qt.PointingHandCursor
                                function mover(mx) { t.poner(app.obj, mx / width) }
                                onPressed: mouse => mover(mouse.x)
                                onPositionChanged: mouse => { if (pressed) mover(mouse.x) }
                            }
                        }
                    }
                }
            }

            Titulo { text: "MICRÓFONO"; visible: !!t.entrada }
            Deslizador {
                visible: !!t.entrada
                grosor: e.u * 1.6
                valor: t.entrada ? t.entrada.volume / t.normal : 0
                icono: t.entrada && t.entrada.muted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"
                onMovido: v => t.poner(t.entrada, v)
                onClicIcono: if (t.entrada) t.entrada.muted = !t.entrada.muted
            }
            Pie {
                izquierda: "Ajustes de audio"
                onClicIzquierda: { root.expanded = false; KCMUtils.KCMLauncher.openSystemSettings("kcm_pulseaudio") }
            }
        }
    }
}
