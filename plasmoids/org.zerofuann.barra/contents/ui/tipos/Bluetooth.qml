import QtQuick
import org.kde.kcmutils as KCMUtils
import org.kde.kitemmodels as KItemModels
import org.kde.bluezqt as BluezQt
import org.kde.plasma.private.bluetooth as PlasmaBt
import ".."

// Bluetooth: interruptor, conectados (con batería si la reporta) y guardados.
Item {
    id: t
    readonly property var adaptador: BluezQt.Manager.usableAdapter
    readonly property bool prendido: adaptador !== null && adaptador.powered && !BluezQt.Manager.bluetoothBlocked
    readonly property int conectados: BluezQt.Manager.connectedDevices ? BluezQt.Manager.connectedDevices.length : 0

    readonly property string nombre: "Bluetooth"
    readonly property string nombreBoton: "Bluetooth"
    readonly property string icono: !prendido ? "network-bluetooth-inactive-symbolic"
                                    : conectados > 0 ? "network-bluetooth-activated-symbolic" : "network-bluetooth-symbolic"
    readonly property string subtitulo: !prendido ? "Apagado" : conectados === 0 ? "Sin dispositivos conectados"
                                        : conectados === 1 ? "1 conectado" : conectados + " conectados"
    readonly property string texto: ""
    readonly property bool punto: false
    readonly property real ancho: 18

    function encender(v) {
        if (v) { BluezQt.Manager.bluetoothBlocked = false; if (adaptador) adaptador.powered = true }
        else if (adaptador) adaptador.powered = false
    }

    KItemModels.KSortFilterProxyModel {
        id: emparejados
        sourceModel: BluezQt.DevicesModel { }
        filterRowCallback: function(row, parent) {
            return sourceModel.data(sourceModel.index(row, 0, parent), KItemModels.KRoleNames.role("Paired")) === true
        }
        sortRoleName: "Connected"
        sortOrder: Qt.DescendingOrder
    }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera {
                icono: t.icono; titulo: "Bluetooth"; subtitulo: t.subtitulo
                Interruptor { encendido: t.prendido; onCambiado: v => t.encender(v) }
            }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Text {
                visible: !t.prendido
                width: parent.width; topPadding: e.u; bottomPadding: e.u
                horizontalAlignment: Text.AlignHCenter
                text: "Bluetooth apagado"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.9
            }
            ListView {
                id: lista
                visible: t.prendido
                width: parent.width
                height: Math.min(contentHeight, e.u * 16)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: t.prendido ? emparejados : null
                section.property: "Connected"
                section.delegate: Titulo { required property string section; text: section === "true" ? "CONECTADOS" : "GUARDADOS" }
                delegate: Fila {
                    id: disp
                    required property var model
                    readonly property var aparato: model.Device
                    readonly property bool conectado: model.Connected === true
                    readonly property int bateria: aparato && aparato.battery ? aparato.battery.percentage : -1
                    property bool ocupado: false
                    onConectadoChanged: ocupado = false
                    width: lista.width
                    icono: (model.Icon || "bluetooth") + "-symbolic"
                    texto: model.Name
                    detalle: ocupado ? (conectado ? "Desconectando…" : "Conectando…") : conectado ? "Conectado" : ""
                    resaltada: conectado
                    function alternar() {
                        if (!aparato) return;
                        ocupado = true;
                        const op = conectado ? aparato.disconnectFromDevice() : aparato.connectToDevice();
                        if (op) op.finished.connect(function() { disp.ocupado = false });
                    }
                    onClic: if (!ocupado) alternar()
                    Text { visible: disp.bateria >= 0; text: disp.bateria + " %"; color: e.fg2; font.family: e.mono; font.pixelSize: e.u * 0.75 }
                    Rectangle {
                        visible: disp.bateria >= 0
                        width: e.u * 1.6; height: e.u * 0.75; radius: e.u * 0.15
                        color: "transparent"; border.color: Qt.rgba(1, 1, 1, 0.4)
                        Rectangle { x: 2; y: 2; height: parent.height - 4; width: (parent.width - 4) * disp.bateria / 100; radius: 1; color: e.fg }
                    }
                    Text { visible: disp.bateria < 0; text: disp.conectado ? "desconectar" : "conectar"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.75 }
                }
            }
            Pie {
                izquierda: "Agregar dispositivo"
                derecha: "Ajustes"
                onClicIzquierda: { root.expanded = false; PlasmaBt.LaunchApp.launchWizard() }
                onClicDerecha: { root.expanded = false; KCMUtils.KCMLauncher.openSystemSettings("kcm_bluetooth") }
            }
        }
    }
}
