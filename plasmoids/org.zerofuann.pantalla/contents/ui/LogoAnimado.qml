import QtQuick

// Logo animado «Z.» → «ZeroFuann.» → «Z.», copiado de Intro.tsx del portafolio:
// el cuadro cae y rebota, se aplasta, se estira mientras salen las letras y el
// punto viaja, se recoge y vuelve a empezar. Solo corre mientras está visible.
Item {
    id: logo
    property bool activo: true
    readonly property real tam: height * 0.78
    readonly property string palabra: "eroFuann"
    Estilo { id: e }

    // medidas (igual que el portafolio)
    readonly property real inicioTexto: tam * 0.74
    readonly property real anchoTexto: fila.implicitWidth
    readonly property real ancho: inicioTexto + anchoTexto + tam * 0.42
    readonly property real xPunto: inicioTexto + anchoTexto + tam * 0.06 - tam * (51.5 / 64) + tam * (4.5 / 64)

    FontMetrics { id: fm; font.family: "Unbounded"; font.weight: Font.ExtraBold; font.pixelSize: logo.tam * 0.62 }

    Rectangle {
        id: cuadro
        y: (logo.height - logo.tam) / 2
        width: logo.tam
        height: logo.tam
        radius: logo.tam * 15 / 64
        color: "#0b0a10"
        border.color: Qt.rgba(1, 1, 1, 0.11)
        clip: true
        opacity: 0
        property real caida: 0
        property real giro: 0
        property real sx: 1
        property real sy: 1
        transform: [
            Scale { origin.x: cuadro.width / 2; origin.y: cuadro.height; xScale: cuadro.sx; yScale: cuadro.sy },
            Rotation { origin.x: cuadro.width / 2; origin.y: cuadro.height / 2; angle: cuadro.giro },
            Translate { y: cuadro.caida }
        ]

        Image {
            id: zeta
            width: logo.tam; height: logo.tam
            source: Qt.resolvedUrl("z.svg")
            sourceSize: Qt.size(logo.tam * 2, logo.tam * 2)
            smooth: true
            transformOrigin: Item.Center
        }

        Row {
            id: fila
            x: logo.inicioTexto
            y: logo.tam * 49 / 64 - fm.ascent + logo.tam * 0.02
            spacing: -logo.tam * 0.62 * 0.04
            Repeater {
                id: letras
                model: logo.palabra.length
                Text {
                    id: letra
                    required property int index
                    text: logo.palabra.charAt(index)
                    color: "#f1eff8"
                    font: fm.font
                    opacity: 0
                    property real dy: 0
                    property real dx: 0
                    transform: Translate { x: letra.dx; y: letra.dy }
                    function entrar() { anEntrar.restart() }
                    function salir() { anSalir.restart() }
                    function limpiar() { anEntrar.stop(); anSalir.stop(); opacity = 0; dx = 0; dy = 0 }
                    SequentialAnimation {
                        id: anEntrar
                        PropertyAction { target: letra; property: "dx"; value: 0 }
                        PropertyAction { target: letra; property: "dy"; value: letra.height * 0.6 }
                        PauseAnimation { duration: 100 + letra.index * 40 }
                        ParallelAnimation {
                            NumberAnimation { target: letra; property: "dy"; to: 0; duration: 380; easing.type: Easing.OutQuint }
                            NumberAnimation { target: letra; property: "opacity"; to: 1; duration: 380; easing.type: Easing.OutQuint }
                        }
                    }
                    SequentialAnimation {
                        id: anSalir
                        PauseAnimation { duration: (logo.palabra.length - 1 - letra.index) * 35 }
                        ParallelAnimation {
                            NumberAnimation { target: letra; property: "dx"; to: -logo.tam * 0.29; duration: 320; easing.type: Easing.InCubic }
                            NumberAnimation { target: letra; property: "opacity"; to: 0; duration: 320; easing.type: Easing.InCubic }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: punto
            property real tx: 0
            property real s: 1
            x: logo.tam * 47 / 64 + tx
            y: logo.tam * 40.5 / 64
            width: logo.tam * 9 / 64; height: width
            radius: width / 2
            color: e.morado
            scale: s
        }
    }

    function todas(f) { for (let i = 0; i < letras.count; i++) { const l = letras.itemAt(i); if (l) l[f](); } }

    onActivoChanged: activo ? ciclo.restart() : detener()
    Component.onCompleted: if (activo) ciclo.restart()
    function detener() {
        ciclo.stop(); todas("limpiar");
        cuadro.opacity = 0; cuadro.width = logo.tam; punto.tx = 0
    }

    SequentialAnimation {
        id: ciclo
        loops: Animation.Infinite
        ScriptAction { script: {
            logo.todas("limpiar");
            cuadro.width = logo.tam; cuadro.opacity = 0; cuadro.sx = 1; cuadro.sy = 1;
            cuadro.caida = -logo.tam * 1.8; cuadro.giro = -14; punto.tx = 0; punto.s = 1; zeta.rotation = 0;
        } }
        // 1 · cae y rebota
        ParallelAnimation {
            NumberAnimation { target: cuadro; property: "opacity"; to: 1; duration: 220 }
            NumberAnimation { target: cuadro; property: "caida"; to: 0; duration: 750; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            NumberAnimation { target: cuadro; property: "giro"; to: 0; duration: 750; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
        // aplastón
        ParallelAnimation {
            SequentialAnimation {
                NumberAnimation { target: cuadro; property: "sx"; to: 1.1; duration: 100; easing.type: Easing.OutQuad }
                NumberAnimation { target: cuadro; property: "sx"; to: 0.98; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: cuadro; property: "sx"; to: 1; duration: 110; easing.type: Easing.OutQuad }
            }
            SequentialAnimation {
                NumberAnimation { target: cuadro; property: "sy"; to: 0.86; duration: 100; easing.type: Easing.OutQuad }
                NumberAnimation { target: cuadro; property: "sy"; to: 1.04; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: cuadro; property: "sy"; to: 1; duration: 110; easing.type: Easing.OutQuad }
            }
        }
        // 2 · se extiende, salen las letras y el punto viaja
        ScriptAction { script: logo.todas("entrar") }
        ParallelAnimation {
            NumberAnimation { target: cuadro; property: "width"; to: logo.ancho; duration: 650; easing.type: Easing.OutQuint }
            NumberAnimation { target: punto; property: "tx"; to: logo.xPunto; duration: 650; easing.type: Easing.OutQuint }
            PauseAnimation { duration: 100 + 7 * 40 + 380 }
        }
        SequentialAnimation {
            NumberAnimation { target: punto; property: "s"; to: 1.5; duration: 150 }
            NumberAnimation { target: punto; property: "s"; to: 1; duration: 150 }
        }
        PauseAnimation { duration: 1400 }
        // 3 · se compacta
        ScriptAction { script: logo.todas("salir") }
        PauseAnimation { duration: 120 }
        ParallelAnimation {
            NumberAnimation { target: cuadro; property: "width"; to: logo.tam; duration: 550; easing.type: Easing.OutQuint }
            NumberAnimation { target: punto; property: "tx"; to: 0; duration: 550; easing.type: Easing.OutQuint }
        }
        SequentialAnimation {
            NumberAnimation { target: zeta; property: "rotation"; to: -8; duration: 140 }
            NumberAnimation { target: zeta; property: "rotation"; to: 0; duration: 140 }
        }
        PauseAnimation { duration: 2600 }
        // 4 · se desvanece y vuelve a empezar
        ParallelAnimation {
            NumberAnimation { target: cuadro; property: "opacity"; to: 0; duration: 400 }
            NumberAnimation { target: cuadro; property: "caida"; to: logo.tam * 0.1; duration: 400 }
        }
        PauseAnimation { duration: 500 }
    }
}
