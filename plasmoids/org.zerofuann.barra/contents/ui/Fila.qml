import QtQuick
import org.kde.kirigami as Kirigami

// Fila de lista: ícono, texto principal + secundario, algo a la derecha. Se ilumina al pasar.
Item {
    id: f
    property string icono
    property string texto
    property string detalle
    property bool resaltada: false
    property bool negrita: resaltada
    default property alias derecha: lado.data
    signal clic()
    Estilo { id: e }

    width: parent ? parent.width : 0
    implicitHeight: e.u * 2.6

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -e.u * 0.5; anchors.rightMargin: -e.u * 0.5
        radius: e.u * 0.8
        color: f.resaltada ? Qt.rgba(1, 1, 1, 0.08) : (area.containsMouse ? e.hover : "transparent")
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.clic() }

    Kirigami.Icon {
        id: ic
        visible: f.icono.length > 0
        anchors.verticalCenter: parent.verticalCenter
        width: e.u * 1.2; height: width
        source: f.icono; isMask: true
        color: f.resaltada ? e.fg : e.fg2
    }
    Column {
        anchors.left: ic.visible ? ic.right : parent.left
        anchors.leftMargin: ic.visible ? e.u * 0.8 : 0
        anchors.right: lado.left; anchors.rightMargin: e.u * 0.5
        anchors.verticalCenter: parent.verticalCenter
        Text { width: parent.width; text: f.texto; elide: Text.ElideRight; color: e.fg; font.family: e.sans; font.pixelSize: e.u * 0.95; font.weight: f.negrita ? Font.DemiBold : Font.Normal }
        Text { width: parent.width; visible: text.length > 0; text: f.detalle; elide: Text.ElideRight; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.78 }
    }
    Row {
        id: lado
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: e.u * 0.5
    }
}
