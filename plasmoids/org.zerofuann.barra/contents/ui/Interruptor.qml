import QtQuick

// Interruptor estilo M3: pista con borde; al prenderse se llena de blanco y la bolita crece.
Item {
    id: sw
    property bool encendido: false
    signal cambiado(bool valor)
    Estilo { id: e }

    implicitWidth: e.u * 3.1
    implicitHeight: e.u * 1.85
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: sw.encendido ? e.fg : e.sup3
        border.width: sw.encendido ? 0 : Math.max(1, e.u * 0.13)
        border.color: Qt.rgba(1, 1, 1, 0.3)
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    Rectangle {
        property real d: sw.encendido ? sw.height * 0.72 : sw.height * 0.5
        width: d; height: d; radius: d / 2
        anchors.verticalCenter: parent.verticalCenter
        x: sw.encendido ? sw.width - d - sw.height * 0.14 : sw.height * 0.25
        color: sw.encendido ? "#0b0b0c" : "#8a8a8e"
        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on d { NumberAnimation { duration: 220 } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.cambiado(!sw.encendido)
    }
}
