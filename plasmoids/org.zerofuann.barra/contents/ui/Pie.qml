import QtQuick

// Pie de ventana: línea fina y dos acciones de texto (izquierda y derecha).
Item {
    id: p
    property string izquierda
    property string derecha
    signal clicIzquierda()
    signal clicDerecha()
    Estilo { id: e }
    width: parent ? parent.width : 0
    implicitHeight: e.u * 2.2

    Rectangle { width: parent.width; height: 1; color: e.linea }
    Text {
        anchors.left: parent.left; anchors.bottom: parent.bottom
        text: p.izquierda; color: mi.containsMouse ? e.fg : e.fg2
        font.family: e.sans; font.pixelSize: e.u * 0.8
        MouseArea { id: mi; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.clicIzquierda() }
    }
    Text {
        anchors.right: parent.right; anchors.bottom: parent.bottom
        text: p.derecha; color: md.containsMouse ? e.fg : e.fg2
        font.family: e.sans; font.pixelSize: e.u * 0.8
        MouseArea { id: md; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.clicDerecha() }
    }
}
