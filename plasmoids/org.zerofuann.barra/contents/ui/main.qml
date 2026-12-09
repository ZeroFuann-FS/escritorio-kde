import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Botón de la barra ZeroFuann (fase 2, 8 dic 2026).
// Cada copia del widget es UN botón (según `tipo`) con su propia ventana.
// El botón abierto se pone blanco y muestra su nombre; las ventanas tienen
// encabezado con ícono y nombre, listas con líneas finas e interruptores M3.
PlasmoidItem {
    id: root

    readonly property string tipo: Plasmoid.configuration.tipo || "accesos"
    readonly property var archivos: ({ wifi: "Wifi", bluetooth: "Bluetooth", sonido: "Sonido", brillo: "Brillo",
                                       notificaciones: "Notificaciones", accesos: "Accesos", reloj: "Reloj", bateria: "Bateria" })
    Estilo { id: e }

    // Datos del tipo (siempre cargados: el botón necesita ícono y estado)
    Loader { id: datos; source: "tipos/" + (root.archivos[root.tipo] || "Accesos") + ".qml" }
    readonly property var d: datos.item

    Plasmoid.icon: d ? d.icono : "view-app-grid-symbolic"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: d ? d.nombre : ""
    toolTipSubText: d ? d.subtitulo : ""
    preferredRepresentation: compactRepresentation

    // ---------------- botón ----------------
    compactRepresentation: MouseArea {
        id: boton
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        readonly property bool abierto: root.expanded
        readonly property real alto: Math.min(height, Kirigami.Units.gridUnit * 1.55)
        readonly property bool conTexto: !!(root.d && root.d.texto)
        readonly property real anchoEtiqueta: etiqueta.implicitWidth

        Layout.minimumWidth: contenido.width + alto * 0.7
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Layout.fillHeight: true

        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) { if (root.d && root.d.clicMedio) root.d.clicMedio(); return }
            root.expanded = !root.expanded
        }
        onWheel: wheel => { if (root.d && root.d.rueda) root.d.rueda(wheel.angleDelta.y > 0 ? 1 : -1) }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: boton.alto
            radius: height / 2
            color: boton.abierto ? e.fg : Qt.rgba(1, 1, 1, boton.containsMouse ? 0.10 : 0)
            Behavior on color { ColorAnimation { duration: 180 } }
        }

        Row {
            id: contenido
            anchors.centerIn: parent
            spacing: boton.abierto || boton.conTexto ? boton.alto * 0.3 : 0

            Kirigami.Icon {
                id: icono
                visible: !!(root.d && root.d.icono) && (!boton.conTexto || !!root.d.iconoYTexto)
                anchors.verticalCenter: parent.verticalCenter
                width: boton.alto * 0.62; height: width
                source: root.d ? root.d.icono : ""
                isMask: true
                color: boton.abierto ? "#0b0b0c" : e.fg
                Rectangle {   // puntito (notificaciones sin leer)
                    visible: !!(root.d && root.d.punto) && !boton.abierto
                    width: parent.width * 0.34; height: width; radius: width / 2
                    anchors.right: parent.right; anchors.top: parent.top
                    anchors.rightMargin: -width * 0.25; anchors.topMargin: -width * 0.15
                    color: e.fg
                }
            }
            Text {
                visible: boton.conTexto
                anchors.verticalCenter: parent.verticalCenter
                text: root.d ? root.d.texto : ""
                color: boton.abierto ? "#0b0b0c" : e.fg
                font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: boton.alto * 0.5
                font.features: { "tnum": 1 }
            }
            // nombre: aparece al abrir
            Item {
                anchors.verticalCenter: parent.verticalCenter
                height: etiqueta.height
                width: boton.abierto ? boton.anchoEtiqueta : 0
                clip: true
                Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Text {
                    id: etiqueta
                    text: root.d ? root.d.nombreBoton : ""
                    color: "#0b0b0c"
                    font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: boton.alto * 0.46
                }
            }
        }
    }

    // ---------------- ventana ----------------
    fullRepresentation: Item {
        id: ventana
        readonly property real ancho: Kirigami.Units.gridUnit * (root.d && root.d.ancho ? root.d.ancho : 18)
        Layout.preferredWidth: ancho
        Layout.minimumWidth: ancho
        Layout.maximumWidth: ancho
        Layout.preferredHeight: (vista.item ? vista.item.implicitHeight : 0) + relleno * 2
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumHeight: Layout.preferredHeight
        readonly property real relleno: Kirigami.Units.gridUnit * 0.55

        Loader {
            id: vista
            x: ventana.relleno; y: ventana.relleno
            width: ventana.width - ventana.relleno * 2
            sourceComponent: root.d ? root.d.vista : null
        }
    }
}
