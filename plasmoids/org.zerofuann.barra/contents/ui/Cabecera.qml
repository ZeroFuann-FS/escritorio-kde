import QtQuick
import org.kde.kirigami as Kirigami

// Encabezado de ventana: cuadrito con ícono + título y subtítulo + algo a la derecha.
Item {
    id: cab
    property string icono
    property string titulo
    property string subtitulo
    default property alias derecha: lado.data
    Estilo { id: e }

    implicitHeight: e.u * 2.9
    width: parent ? parent.width : 0

    Rectangle {
        id: caja
        width: e.u * 2.5; height: width
        anchors.verticalCenter: parent.verticalCenter
        radius: e.u * 0.85
        color: e.sup3
        Kirigami.Icon {
            anchors.centerIn: parent
            width: e.u * 1.25; height: width
            source: cab.icono; isMask: true; color: e.fg
        }
    }
    Column {
        anchors.left: caja.right; anchors.leftMargin: e.u * 0.8
        anchors.right: lado.left; anchors.rightMargin: e.u * 0.5
        anchors.verticalCenter: parent.verticalCenter
        Text { text: cab.titulo; color: e.fg; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 1.3; elide: Text.ElideRight; width: parent.width }
        Text { visible: text.length > 0; text: cab.subtitulo; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.8; elide: Text.ElideRight; width: parent.width }
    }
    Row {
        id: lado
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: e.u * 0.6
    }
}
