import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// Reloj del monitor (8 dic 2026, v2): la hora grande en Unbounded (la letra de tu logo), los
// dígitos ruedan hacia arriba al cambiar, los dos puntos son dos puntitos (el de abajo morado,
// como el punto de «Z.» y late cada segundo), arriba el día y abajo una línea que se llena con
// los segundos del minuto.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property date ahora: new Date()
    Timer { interval: 250; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.ahora = new Date() }
    readonly property string hh: Qt.formatTime(ahora, "HH")
    readonly property string mm: Qt.formatTime(ahora, "mm")
    readonly property int ss: ahora.getSeconds()
    readonly property color tinta: "#c2c2c6"   // dígitos en gris claro (no blanco puro); los puntos sí van blanco y morado

    fullRepresentation: Item {
        id: area
        Layout.minimumWidth: 360
        Layout.minimumHeight: 140
        Layout.preferredWidth: 720
        Layout.preferredHeight: 260
        readonly property real tam: height * 0.56          // alto de los dígitos

        FontMetrics { id: fm; font.family: "Unbounded"; font.weight: Font.ExtraBold; font.pixelSize: area.tam }
        TextMetrics { id: cero; font: fm.font; text: "0" }   // se recalcula cuando cambia el tamaño

        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: area.height * 0.05

            // día
            Row {
                spacing: area.height * 0.03
                Text {
                    text: Qt.locale("es_MX").toString(root.ahora, "dddd").toUpperCase()
                    color: "#f2f2f2"; font.family: "JetBrains Mono"; font.weight: Font.Medium
                    font.pixelSize: area.height * 0.06; font.letterSpacing: area.height * 0.018
                }
                Text {
                    text: "·  " + Qt.locale("es_MX").toString(root.ahora, "d 'de' MMMM").toUpperCase()
                    color: "#6c6c70"; font.family: "JetBrains Mono"
                    font.pixelSize: area.height * 0.06; font.letterSpacing: area.height * 0.018
                }
            }

            // hora
            Row {
                id: hora
                spacing: area.tam * 0.02
                Digito { valor: root.hh.charAt(0) }
                Digito { valor: root.hh.charAt(1) }
                Item {   // dos puntos de marca
                    width: area.tam * 0.36; height: area.tam
                    Rectangle {
                        width: area.tam * 0.13; height: width; radius: width / 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: area.tam * 0.3
                        color: "#f2f2f2"
                    }
                    Rectangle {
                        id: morado
                        width: area.tam * 0.13; height: width; radius: width / 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: area.tam * 0.62
                        color: "#a78bfa"
                        SequentialAnimation on scale {
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.35; duration: 180; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 1.0; duration: 820; easing.type: Easing.OutCubic }
                        }
                    }
                }
                Digito { valor: root.mm.charAt(0) }
                Digito { valor: root.mm.charAt(1) }
            }

            // segundos
            Item {
                width: hora.width
                height: area.height * 0.06
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - seg.width - area.height * 0.04
                    height: Math.max(2, area.height * 0.012); radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.12)
                    Rectangle {
                        height: parent.height; radius: height / 2
                        color: "#f2f2f2"
                        width: parent.width * (root.ss + 1) / 60
                        Behavior on width { enabled: root.ss !== 0; NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
                    }
                }
                Text {
                    id: seg
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: String(root.ss).padStart(2, "0")
                    color: "#6c6c70"; font.family: "JetBrains Mono"; font.pixelSize: area.height * 0.06
                    font.features: { "tnum": 1 }
                }
            }
        }

        // un dígito que rueda hacia arriba cuando cambia
        component Digito: Item {
            id: dg
            property string valor: "0"
            property string anterior: "0"
            property real avance: 1          // 0 → 1 durante el cambio
            width: cero.advanceWidth * 1.04
            height: area.tam * 1.25
            clip: true
            onValorChanged: { anim.stop(); avance = 0; anim.start() }
            NumberAnimation { id: anim; target: dg; property: "avance"; from: 0; to: 1; duration: 650; easing.type: Easing.OutBack; easing.overshoot: 1.2
                onFinished: dg.anterior = dg.valor }
            Text {   // el que se va
                visible: dg.avance < 1
                y: -dg.avance * dg.height + (dg.height - height) / 2
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                text: dg.anterior; color: root.tinta; font: fm.font
                opacity: 1 - dg.avance
            }
            Text {   // el que llega
                y: (1 - dg.avance) * dg.height + (dg.height - height) / 2
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                text: dg.valor; color: root.tinta; font: fm.font
            }
            Component.onCompleted: anterior = valor
        }
    }
}
