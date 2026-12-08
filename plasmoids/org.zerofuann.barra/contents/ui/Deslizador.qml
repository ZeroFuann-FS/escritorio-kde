import QtQuick
import org.kde.kirigami as Kirigami

// Slider M3 expressive: pista partida en dos con una rayita vertical como asa.
// valor: 0..1. Emite movido(v) mientras se arrastra o con la rueda.
Item {
    id: s
    property real valor: 0
    property string icono: ""
    property real grosor: e.u * 2.3
    signal movido(real v)
    signal clicIcono()
    Estilo { id: e }

    implicitHeight: grosor + e.u * 0.5
    width: parent ? parent.width : 0

    readonly property real hueco: e.u * 0.4
    readonly property real x0: Math.max(0, Math.min(1, valor)) * width

    Rectangle {   // parte llena
        y: (s.height - s.grosor) / 2
        width: Math.max(0, s.x0 - s.hueco); height: s.grosor
        radius: Math.min(s.grosor * 0.35, width / 2)
        color: e.fg
    }
    Rectangle {   // parte vacía
        y: (s.height - s.grosor) / 2
        x: Math.min(s.width, s.x0 + s.hueco)
        width: Math.max(0, s.width - x); height: s.grosor
        radius: Math.min(s.grosor * 0.35, width / 2)
        color: e.sup3
    }
    Rectangle {   // asa
        x: s.x0 - width / 2
        width: e.u * 0.28; height: s.height
        radius: width / 2
        color: e.fg
    }
    Kirigami.Icon {
        visible: s.icono.length > 0
        x: e.u * 0.7
        anchors.verticalCenter: parent.verticalCenter
        width: s.grosor * 0.5; height: width
        source: s.icono; isMask: true
        color: s.x0 > x + width + s.hueco ? "#0b0b0c" : e.fg
        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: s.clicIcono(); cursorShape: Qt.PointingHandCursor }
    }
    MouseArea {
        anchors.fill: parent
        anchors.leftMargin: s.icono.length > 0 ? e.u * 2.2 : 0
        cursorShape: Qt.PointingHandCursor
        function mover(mx) { s.movido(Math.max(0, Math.min(1, (mx + anchors.leftMargin) / s.width))) }
        onPressed: mouse => mover(mouse.x)
        onPositionChanged: mouse => { if (pressed) mover(mouse.x) }
        onWheel: wheel => s.movido(Math.max(0, Math.min(1, s.valor + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
