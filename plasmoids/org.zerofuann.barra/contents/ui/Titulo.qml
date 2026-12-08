import QtQuick

// Etiqueta de sección: mayúsculas chiquitas en mono.
Text {
    Estilo { id: e }
    color: e.fg3
    font.family: e.mono
    font.pixelSize: e.u * 0.68
    font.letterSpacing: e.u * 0.1
    topPadding: e.u * 0.3
    bottomPadding: e.u * 0.2
}
