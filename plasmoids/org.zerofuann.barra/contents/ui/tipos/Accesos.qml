import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.volume
import ".."

// Accesos rápidos: mosaicos con ícono y nombre. Los que se prenden y apagan se ponen
// blancos y más redondos (M3). Abajo, los íconos de apps que antes estaban en la bandeja.
Item {
    id: t
    readonly property string nombre: "Accesos rápidos"
    readonly property string nombreBoton: "Accesos"
    readonly property string icono: "view-app-grid-symbolic"
    readonly property string subtitulo: "Toca para prender o apagar"
    readonly property string texto: ""
    readonly property bool punto: false
    readonly property real ancho: 20

    readonly property string ayudante: Qt.resolvedUrl("../../code/estado.sh").toString().replace("file://", "")

    // --- estados ---
    PlasmaNM.EnabledConnections { id: conexiones }
    PlasmaNM.Handler { id: red }
    readonly property var adaptador: BluezQt.Manager.usableAdapter
    readonly property bool bt: adaptador !== null && adaptador.powered && !BluezQt.Manager.bluetoothBlocked
    NotificationManager.Settings { id: ajustes }
    readonly property bool noMolestar: { const h = ajustes.notificationsInhibitedUntil; return !!h && !isNaN(h.getTime()) && h > new Date() }
    readonly property var micro: PreferredDevice.source
    property bool luz: false
    property string bateria: ""
    property var apps: []

    P5.DataSource {
        id: ej
        engine: "executable"
        onNewData: (f, d) => {
            disconnectSource(f);
            const out = (d["stdout"] || "").trim();
            if (f.indexOf("kreadconfig6") === 0) t.luz = out === "true";
            else if (f.indexOf("power_supply") >= 0) t.bateria = out;
            else if (f.endsWith(" sni")) t.apps = out.length === 0 ? [] : out.split("\n").map(l => { const c = l.split("\t"); return { svc: c[0], ruta: c[1], titulo: c[2], icono: c[3] } });
        }
    }
    function correr(c) { ej.connectSource(c + " #" + Date.now()) }
    function refrescar() {
        ej.connectSource("kreadconfig6 --file kwinrc --group NightLight --key Active --default false");
        ej.connectSource("cat /sys/class/power_supply/BAT1/capacity /sys/class/power_supply/BAT1/status | paste -sd ' '");
        ej.connectSource("'" + ayudante + "' sni");
    }
    Component.onCompleted: refrescar()
    Connections { target: root; function onExpandedChanged() { if (root.expanded) t.refrescar() } }

    function ponerNoMolestar(v) {
        if (v) { const d = new Date(); d.setFullYear(d.getFullYear() + 1); ajustes.notificationsInhibitedUntil = d }
        else { ajustes.notificationsInhibitedUntil = undefined; ajustes.revokeApplicationInhibitions() }
        ajustes.save();
    }
    function ponerLuz(v) {
        t.luz = v;
        correr("kwriteconfig6 --file kwinrc --group NightLight --key Active " + (v ? "true" : "false")
               + " && dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure");
    }
    function abrirApplet(id) { root.expanded = false; correr("'" + ayudante + "' applet " + id) }

    readonly property var mosaicos: [
        { n: "Wi-Fi",        i: "network-wireless-symbolic",       on: conexiones.wirelessEnabled, d: conexiones.wirelessEnabled ? "Prendido" : "Apagado", a: () => red.enableWireless(!conexiones.wirelessEnabled) },
        { n: "Bluetooth",    i: "network-bluetooth-symbolic",      on: bt, d: bt ? "Prendido" : "Apagado",
          a: () => { if (t.bt) { if (t.adaptador) t.adaptador.powered = false } else { BluezQt.Manager.bluetoothBlocked = false; if (t.adaptador) t.adaptador.powered = true } } },
        { n: "No molestar",  i: "notifications-disabled-symbolic", on: noMolestar, d: noMolestar ? "Activo" : "Apagado", a: () => t.ponerNoMolestar(!t.noMolestar) },
        { n: "Luz nocturna", i: "redshift-status-on",              on: luz, d: luz ? "Prendida" : "Apagada", a: () => t.ponerLuz(!t.luz) },
        { n: "Micrófono",    i: micro && micro.muted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic",
          on: !!micro && !micro.muted, d: micro && micro.muted ? "Silenciado" : "Activo", a: () => { if (t.micro) t.micro.muted = !t.micro.muted } },
        { n: "Captura",      i: "spectacle-symbolic",              on: false, d: "Región", a: () => { root.expanded = false; t.correr("sleep 0.3; spectacle -r") } },
        { n: "Portapapeles", i: "edit-paste-symbolic",             on: false, d: "Historial", a: () => t.abrirApplet(296) },
        { n: "Batería",      i: "battery-good-symbolic",           on: false, d: bateria.replace("Charging", "cargando").replace("Discharging", "").replace("Full", "llena").replace("Not charging", "en AC").replace(/^(\d+)/, "$1 %").trim(), a: () => t.abrirApplet(309) },
        { n: "Dispositivos", i: "drive-removable-media-symbolic",  on: false, d: "Discos y USB", a: () => t.abrirApplet(297) }
    ]

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera { icono: t.icono; titulo: "Accesos rápidos"; subtitulo: t.subtitulo }
            Grid {
                id: grid
                columns: 3
                spacing: e.u * 0.45
                width: parent.width
                readonly property real lado: (width - spacing * 2) / 3
                Repeater {
                    model: t.mosaicos
                    delegate: Rectangle {
                        id: m
                        required property var modelData
                        width: grid.lado; height: e.u * 4.6
                        radius: modelData.on ? e.u * 1.5 : e.u * 0.8
                        color: modelData.on ? e.fg : (ma.containsMouse ? "#333336" : e.sup3)
                        Behavior on radius { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        scale: ma.pressed ? 0.95 : 1
                        Behavior on scale { NumberAnimation { duration: 120 } }
                        Kirigami.Icon {
                            x: e.u * 0.8; y: e.u * 0.8
                            width: e.u * 1.3; height: width
                            source: m.modelData.i; isMask: true
                            color: m.modelData.on ? "#0b0b0c" : e.fg
                        }
                        Column {
                            x: e.u * 0.8; anchors.bottom: parent.bottom; anchors.bottomMargin: e.u * 0.65
                            width: parent.width - e.u * 1.2
                            Text { width: parent.width; text: m.modelData.n; elide: Text.ElideRight; color: m.modelData.on ? "#0b0b0c" : e.fg; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 0.8 }
                            Text { width: parent.width; text: m.modelData.d; elide: Text.ElideRight; color: m.modelData.on ? Qt.rgba(0, 0, 0, 0.6) : e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.68 }
                        }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m.modelData.a() }
                    }
                }
            }
            Titulo { text: "APPS ABIERTAS"; visible: t.apps.length > 0 }
            Flow {
                visible: t.apps.length > 0
                width: parent.width
                spacing: e.u * 0.4
                Repeater {
                    model: t.apps
                    delegate: Rectangle {
                        id: ap
                        required property var modelData
                        width: e.u * 2.6; height: width; radius: e.u * 0.8
                        color: mapp.containsMouse ? "#333336" : e.sup3
                        Kirigami.Icon { anchors.centerIn: parent; width: e.u * 1.4; height: width; source: ap.modelData.icono; fallback: "application-x-executable" }
                        MouseArea { id: mapp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.expanded = false; t.correr("'" + t.ayudante + "' activate '" + ap.modelData.svc + "' '" + ap.modelData.ruta + "'") } }
                        Text {
                            visible: mapp.containsMouse
                            anchors.top: parent.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter
                            text: ap.modelData.titulo; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.65
                        }
                    }
                }
            }
            Item { width: 1; height: e.u * 0.3 }
        }
    }
}
