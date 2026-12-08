import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// Pantalla ZeroFuann (fase 1 del escritorio monocromo, 8 dic 2026).
// Un solo widget del tamaño de la pantalla: a la izquierda reloj estilo terminal
// y música (o el logo animado si no suena nada); a la derecha clima, sistema
// y commits de GitHub. Todo se mide en "u" = 1 % del ancho, como el boceto.
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        id: area
        Layout.minimumWidth: 960
        Layout.minimumHeight: 540
        Layout.preferredWidth: 1920
        Layout.preferredHeight: 1080

        readonly property real u: width / 100

        Item {
            id: escr
            x: area.u * 4.5
            y: area.u * 4.5
            width: area.width - area.u * 9
            height: area.height - area.u * 4.5 - area.u * 7.5
            readonly property real colIzq: (width - area.u * 5) * 1.6 / 2.6
            readonly property real colDer: (width - area.u * 5) - colIzq

            // ---- Columna izquierda ----
            Column {
                width: escr.colIzq
                height: escr.height
                Reloj { u: area.u; width: parent.width; height: parent.height * 1.2 / 2.2 }
                Linea {}
                Musica { u: area.u; width: parent.width; height: parent.height * 1 / 2.2 - 1 }
            }

            // ---- Pilas: a la derecha del reloj, alineadas con la fecha ----
            Pilas {
                u: area.u
                x: escr.colIzq - width
                y: escr.height * 1.2 / 2.2 - area.u * 2.2 - height
            }

            // ---- Columna derecha ----
            Column {
                x: escr.colIzq + area.u * 5
                width: escr.colDer
                height: escr.height
                readonly property real unidad: height / 3.35
                Clima   { u: area.u; width: parent.width; height: parent.unidad * 1.2 }
                Linea {}
                Sistema { u: area.u; width: parent.width; height: parent.unidad * 1 - 1 }
                Linea {}
                GitHub  { u: area.u; width: parent.width; height: parent.unidad * 1.15 - 1 }
            }
        }
    }

    component Linea: Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(1, 1, 1, 0.08)
    }
}
