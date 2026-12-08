import QtQuick
import QtQml
import QtQuick.Layouts
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.networkmanagement as PlasmaNM
import ".."

// Wi-Fi: interruptor, red conectada grande y la lista de redes (con contraseña si hace falta).
Item {
    id: t
    readonly property string nombre: "Wi-Fi"
    readonly property string nombreBoton: "Wi-Fi"
    readonly property string icono: !enabledConnections.wirelessEnabled ? "network-wireless-offline-symbolic"
                                     : "network-wireless-signal-" + nivel(conectada ? conectada.Signal : 0) + "-symbolic"
    readonly property string subtitulo: !enabledConnections.wirelessEnabled ? "Apagado" : conectada ? "Conectada" : "Sin conexión"
    readonly property string texto: ""
    readonly property bool punto: false
    readonly property real ancho: 18

    PlasmaNM.NetworkStatus { id: networkStatus }
    PlasmaNM.Handler { id: handler }
    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.NetworkModel { id: connectionModel }
    PlasmaNM.AppletProxyModel { id: proxyModel; sourceModel: connectionModel }

    function nivel(g) { return g >= 80 ? "excellent" : g >= 55 ? "good" : g >= 30 ? "ok" : g > 5 ? "weak" : "none" }

    // red activa (se busca en el modelo con un Instantiator)
    property var conectada: null
    Instantiator {
        id: redes
        model: proxyModel
        delegate: QtObject {
            required property var model
            readonly property bool activa: model.Type === PlasmaNM.Enums.Wireless && model.ConnectionState === PlasmaNM.Enums.Activated
            readonly property var datos: ({ Name: model.ItemUniqueName, Signal: model.Signal,
                                            ConnectionPath: model.ConnectionPath, DevicePath: model.DevicePath })
        }
    }
    function buscar() {
        let c = null;
        for (let i = 0; i < redes.count; i++) { const o = redes.objectAt(i); if (o && o.activa) { c = o.datos; break; } }
        t.conectada = c;
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: t.buscar() }
    Connections { target: root; function onExpandedChanged() { if (root.expanded) { handler.requestScan(); t.buscar() } } }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera {
                icono: t.icono; titulo: "Wi-Fi"; subtitulo: t.subtitulo
                Interruptor { encendido: enabledConnections.wirelessEnabled; onCambiado: v => handler.enableWireless(v) }
            }
            Rectangle { width: parent.width; height: 1; color: e.linea; visible: !!t.conectada }
            Fila {
                visible: !!t.conectada
                icono: t.icono
                texto: t.conectada ? t.conectada.Name : ""
                detalle: "Conectada"
                resaltada: true
                Text {
                    text: "Desconectar"; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.8
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: handler.deactivateConnection(t.conectada.ConnectionPath, t.conectada.DevicePath) }
                }
            }
            Titulo { text: "OTRAS REDES"; visible: enabledConnections.wirelessEnabled }
            Flickable {
                id: lista
                visible: enabledConnections.wirelessEnabled
                width: parent.width
                height: Math.min(columnaRedes.height, e.u * 15)
                contentHeight: columnaRedes.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                  id: columnaRedes
                  width: lista.width
                  Repeater {
                    model: proxyModel
                    delegate: Item {
                    id: red
                    required property var model
                    readonly property bool esWifi: model.Type === PlasmaNM.Enums.Wireless
                    readonly property bool activa: model.ConnectionState === PlasmaNM.Enums.Activated
                    readonly property bool conectando: model.ConnectionState === PlasmaNM.Enums.Activating
                    readonly property bool segura: model.SecurityType > PlasmaNM.Enums.NoneSecurity
                    readonly property bool guardada: model.Uuid !== ""
                    property bool pidiendo: false
                    visible: esWifi && !activa
                    width: lista.width
                    height: visible ? col.height : 0
                    function unirse() { handler.addAndActivateConnection(model.DevicePath, model.SpecificPath, clave.text); pidiendo = false; clave.text = "" }
                    Column {
                        id: col
                        width: parent.width
                        Fila {
                            icono: "network-wireless-signal-" + t.nivel(red.model.Signal) + "-symbolic"
                            texto: red.model.ItemUniqueName
                            detalle: red.conectando ? "Conectando…" : red.guardada ? "Guardada" : ""
                            onClic: {
                                if (red.conectando) return;
                                if (red.guardada) handler.activateConnection(red.model.ConnectionPath, red.model.DevicePath, red.model.SpecificPath);
                                else if (red.segura) red.pidiendo = !red.pidiendo;
                                else handler.addAndActivateConnection(red.model.DevicePath, red.model.SpecificPath, "");
                            }
                            Text { visible: red.segura && !red.guardada; text: "🔒"; font.pixelSize: e.u * 0.7; opacity: 0.5 }
                        }
                        Row {
                            visible: red.pidiendo
                            width: parent.width
                            spacing: e.u * 0.5
                            bottomPadding: e.u * 0.5
                            PlasmaExtras.PasswordField { id: clave; width: parent.width - btn.width - parent.spacing; placeholderText: "Contraseña"; onAccepted: red.unirse() }
                            Rectangle {
                                id: btn
                                width: e.u * 4.4; height: clave.height; radius: height / 2
                                color: clave.text.length >= 8 ? e.fg : e.sup3
                                Text { anchors.centerIn: parent; text: "Unirse"; color: clave.text.length >= 8 ? "#0b0b0c" : e.fg3; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 0.85 }
                                MouseArea { anchors.fill: parent; enabled: clave.text.length >= 8; onClicked: red.unirse() }
                            }
                        }
                    }
                }
            }
                }
            }
            Pie {
                izquierda: "Ajustes de red"
                derecha: "Escanear de nuevo"
                onClicIzquierda: { root.expanded = false; KCMUtils.KCMLauncher.openSystemSettings("kcm_networkmanagement") }
                onClicDerecha: handler.requestScan()
            }
        }
    }
}
