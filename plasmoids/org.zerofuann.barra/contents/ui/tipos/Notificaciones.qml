import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.notificationmanager as NotificationManager
import ".."

// Notificaciones: No molestar, historial con ícono, app, título y hora; borrar todo.
// (Los avisos emergentes los sigue mostrando el applet de Plasma, escondido en la bandeja.)
Item {
    id: t
    NotificationManager.Settings { id: ajustes }
    NotificationManager.Notifications {
        id: historial
        showExpired: true
        showDismissed: true
        showJobs: false
        showNotifications: true
        expandUnread: true
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        urgencies: NotificationManager.Notifications.LowUrgency | NotificationManager.Notifications.NormalUrgency | NotificationManager.Notifications.CriticalUrgency
    }
    readonly property bool noMolestar: {
        const h = ajustes.notificationsInhibitedUntil;
        return !!h && !isNaN(h.getTime()) && h > new Date();
    }
    readonly property int sinLeer: historial.unreadNotificationsCount
    function ponerNoMolestar(v) {
        if (v) { const d = new Date(); d.setFullYear(d.getFullYear() + 1); ajustes.notificationsInhibitedUntil = d }
        else { ajustes.notificationsInhibitedUntil = undefined; ajustes.revokeApplicationInhibitions() }
        ajustes.save();
    }
    Connections { target: root; function onExpandedChanged() { if (!root.expanded) historial.lastRead = new Date() } }

    readonly property string nombre: "Notificaciones"
    readonly property string nombreBoton: "Notificaciones"
    readonly property string icono: noMolestar ? "notifications-disabled-symbolic" : "notifications-symbolic"
    readonly property string subtitulo: noMolestar ? "No molestar activado" : sinLeer > 0 ? (sinLeer === 1 ? "1 nueva" : sinLeer + " nuevas") : "Todo al día"
    readonly property string texto: ""
    readonly property bool punto: sinLeer > 0 && !noMolestar
    readonly property real ancho: 20

    function hace(d) {
        if (!d) return "";
        const s = Math.floor((Date.now() - d.getTime()) / 1000);
        if (s < 60) return "ahora";
        if (s < 3600) return Math.floor(s / 60) + " min";
        if (s < 86400) return Qt.formatTime(d, "H:mm");
        return Qt.formatDate(d, "d MMM");
    }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.5

            Cabecera {
                icono: t.icono; titulo: "Notificaciones"; subtitulo: t.subtitulo
                Text {
                    visible: lista.count > 0
                    text: "Borrar todo"; color: mb.containsMouse ? e.fg : e.fg2
                    font.family: e.sans; font.pixelSize: e.u * 0.8
                    MouseArea { id: mb; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: historial.clear(NotificationManager.Notifications.ClearExpired) }
                }
            }
            Fila {
                icono: "notifications-disabled-symbolic"
                texto: "No molestar"
                onClic: t.ponerNoMolestar(!t.noMolestar)
                Interruptor { encendido: t.noMolestar; onCambiado: v => t.ponerNoMolestar(v) }
            }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Text {
                visible: lista.count === 0
                width: parent.width; topPadding: e.u * 1.5; bottomPadding: e.u * 1.5
                horizontalAlignment: Text.AlignHCenter
                text: "Todo al día"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.9
            }
            ListView {
                id: lista
                width: parent.width
                height: Math.min(contentHeight, e.u * 22)
                visible: count > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: historial
                remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 180 } }
                displaced: Transition { NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic } }
                delegate: Item {
                    id: n
                    required property var model
                    required property int index
                    width: lista.width
                    height: caja.height + e.u * 1.2
                    MouseArea {
                        id: hn; anchors.fill: parent; hoverEnabled: true
                        cursorShape: n.model.hasDefaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (n.model.hasDefaultAction) historial.invokeDefaultAction(historial.index(n.index, 0))
                    }
                    Rectangle { anchors.fill: parent; anchors.leftMargin: -e.u * 0.5; anchors.rightMargin: -e.u * 0.5; radius: e.u * 0.8; color: hn.containsMouse ? e.hover : "transparent" }
                    Rectangle { visible: n.index > 0; width: parent.width; height: 1; color: e.linea }
                    Rectangle {
                        id: av
                        y: e.u * 0.6
                        width: e.u * 2; height: width; radius: e.u * 0.6; color: e.sup3
                        Kirigami.Icon { anchors.centerIn: parent; width: e.u * 1.2; height: width; source: n.model.applicationIconName || n.model.iconName || "notifications-symbolic" }
                    }
                    Column {
                        id: caja
                        y: e.u * 0.6
                        anchors.left: av.right; anchors.leftMargin: e.u * 0.7
                        anchors.right: hora.left; anchors.rightMargin: e.u * 0.5
                        Text { width: parent.width; text: n.model.applicationName || ""; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.72; elide: Text.ElideRight }
                        Text { width: parent.width; visible: text.length > 0; text: n.model.summary || ""; color: e.fg; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 0.9; elide: Text.ElideRight }
                        Text { width: parent.width; visible: text.length > 0; text: n.model.body || ""; textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.82 }
                    }
                    Text {
                        id: hora
                        y: e.u * 0.6
                        anchors.right: cerrar.left; anchors.rightMargin: e.u * 0.3
                        text: t.hace(n.model.updated || n.model.created)
                        color: e.fg3; font.family: e.mono; font.pixelSize: e.u * 0.68
                    }
                    Text {
                        id: cerrar
                        y: e.u * 0.45
                        anchors.right: parent.right
                        text: "✕"; color: mc.containsMouse ? e.fg : e.fg3
                        opacity: hn.containsMouse || mc.containsMouse ? 1 : 0
                        font.pixelSize: e.u * 0.8
                        MouseArea { id: mc; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: historial.close(historial.index(n.index, 0)) }
                    }
                }
            }
            Pie {
                izquierda: "Ajustes de notificaciones"
                onClicIzquierda: { root.expanded = false; KCMUtils.KCMLauncher.openSystemSettings("kcm_notifications") }
            }
        }
    }
}
