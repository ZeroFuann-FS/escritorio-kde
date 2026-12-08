import QtQuick

// Paleta monocroma (gris, negro, blanco) y fuentes de la barra.
QtObject {
    readonly property color fg: "#f2f2f2"
    readonly property color fg2: "#a3a3a6"
    readonly property color fg3: "#6c6c70"
    readonly property color sup3: "#2a2a2d"      // superficies (mosaicos, pistas)
    readonly property color linea: Qt.rgba(1, 1, 1, 0.08)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.06)
    readonly property string sans: "Inter"
    readonly property string mono: "JetBrains Mono"
    readonly property real u: 15             // unidad base en px (≈ texto normal)
}
