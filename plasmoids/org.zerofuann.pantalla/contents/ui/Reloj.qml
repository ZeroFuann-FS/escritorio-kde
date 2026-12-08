import QtQuick

// Reloj estilo terminal: prompt, hora gigante con dos puntos que parpadean,
// cursor de bloque y la fecha abajo.
Item {
    id: reloj
    property real u: 19.2
    property date ahora: new Date()
    property bool tic: true
    Estilo { id: e }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { reloj.ahora = new Date(); reloj.tic = !reloj.tic }
    }

    Column {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.bottomMargin: reloj.u * 2.2

        Row {
            bottomPadding: reloj.u * 0.8
            Text { text: "zerofuann"; color: e.fg2; font.family: e.mono; font.pixelSize: reloj.u * 1.15 }
            Text { text: " ~ ❯ date +%H:%M"; color: e.fg3; font.family: e.mono; font.pixelSize: reloj.u * 1.15 }
        }

        Row {
            id: hora
            readonly property real tam: reloj.u * 11.5
            Text {
                text: Qt.formatTime(reloj.ahora, "HH")
                color: e.fg; font.family: e.mono; font.pixelSize: hora.tam; font.weight: Font.Medium
                font.letterSpacing: -hora.tam * 0.04
            }
            Text {
                text: ":"
                opacity: reloj.tic ? 1 : 0
                color: e.fg; font.family: e.mono; font.pixelSize: hora.tam; font.weight: Font.Medium
                font.letterSpacing: -hora.tam * 0.04
            }
            Text {
                id: minutos
                text: Qt.formatTime(reloj.ahora, "mm")
                color: e.fg; font.family: e.mono; font.pixelSize: hora.tam; font.weight: Font.Medium
                font.letterSpacing: -hora.tam * 0.04
            }
            Item {
                width: reloj.u * 6.6
                height: minutos.height
                // cursor tipo guion bajo, sobre la línea base (no se confunde con un «1»)
                Rectangle {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: minutos.height - minutos.baselineOffset
                    width: reloj.u * 5
                    height: reloj.u * 0.9
                    color: e.fg
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: 550 }
                        PropertyAction { value: 0 }
                        PauseAnimation { duration: 550 }
                    }
                }
            }
        }

        Text {
            topPadding: reloj.u * 0.6
            text: Qt.locale("es_MX").toString(reloj.ahora, "ddd dd MMM yyyy").replace(/\./g, "").toLowerCase()
            color: e.fg2; font.family: e.mono; font.pixelSize: reloj.u * 1.25
        }
    }
}
