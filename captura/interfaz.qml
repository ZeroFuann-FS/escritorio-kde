import QtQuick
import QtQuick.Window
import QtQml

// Captura ZeroFuann (8 dic 2026): recorte con el diseño monocromo del escritorio.
// Recibe la captura de TODO el escritorio (spectacle -b -n -f) y abre una ventana por monitor con
// la imagen congelada y oscurecida (un script de KWin pone cada ventana en su monitor a pantalla
// completa; la ventana se titula «Captura ZeroFuann · <monitor>»). Arrastra para recortar (asas en las
// esquinas, mover arrastrando por dentro), clic sin arrastrar = ese monitor entero.
// Enter copia · Ctrl+S guarda · E editar en Spectacle · Esc cancela.
// Al terminar imprime «RESULTADO {json}» en la salida de errores; captura.sh hace el resto.
QtObject {
    id: app

    readonly property string imagen: {
        const a = Qt.application.arguments;
        for (let i = 0; i < a.length; i++) if (a[i].endsWith(".bmp") || a[i].endsWith(".png")) return a[i];
        return "";
    }
    // origen del escritorio virtual (la captura empieza ahí)
    readonly property real x0: { let m = 1e9; for (const s of Qt.application.screens) m = Math.min(m, s.virtualX); return m }
    readonly property real y0: { let m = 1e9; for (const s of Qt.application.screens) m = Math.min(m, s.virtualY); return m }
    readonly property real anchoTotal: { let m = 0; for (const s of Qt.application.screens) m = Math.max(m, s.virtualX + s.width); return m - x0 }

    // selección en coordenadas globales (lógicas)
    property bool hay: false
    property real sx: 0
    property real sy: 0
    property real sw: 0
    property real sh: 0
    property bool terminado: false
    property real escala: 1          // pixeles de la imagen por pixel de la ventana
    // las ventanas nacen invisibles y aparecen JUNTAS cuando KWin ya puso cada una en su monitor
    property int listas: 0
    // la foto se toma en paralelo: se revisa cada 40 ms hasta que exista
    property bool fotoLista: false
    property int intento: 0
    property var buscarFoto: Timer { interval: 40; repeat: true; running: !app.fotoLista; onTriggered: app.intento++ }
    readonly property string fuente: "file://" + imagen + "?" + intento
    readonly property bool mostrar: fotoLista && !cerrando && (listas >= Qt.application.screens.length || respaldo.disparado)
    property var respaldo: Timer { property bool disparado: false; interval: 500; running: app.fotoLista; onTriggered: disparado = true }
    property bool cerrando: false

    function terminar(accion) {
        if (terminado) return;
        terminado = true;
        cerrando = true;     // contenido invisible ANTES de cerrar: la animación de cierre no enseña nada
        if (accion === "cancelar" || !hay || sw < 2 || sh < 2) console.warn("RESULTADO " + JSON.stringify({ accion: "cancelar" }));
        else console.warn("RESULTADO " + JSON.stringify({ accion: accion, x: Math.round(sx - x0), y: Math.round(sy - y0), w: Math.round(sw), h: Math.round(sh), escala: escala }));
        salir.start();
    }
    property var salir: Timer { interval: 60; onTriggered: Qt.quit() }

    property var ventanas: Instantiator {
        model: Qt.application.screens
        delegate: Window {
            id: win
            required property var modelData
            title: "Captura ZeroFuann · " + modelData.name
            x: modelData.virtualX; y: modelData.virtualY
            width: modelData.width; height: modelData.height
            visible: true
            color: "transparent"
            property bool contada: false
            onVisibilityChanged: if (win.visibility === Window.FullScreen && !contada) { contada = true; app.listas++ }
            flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            readonly property real ox: modelData.virtualX
            readonly property real oy: modelData.virtualY

            // selección en coordenadas de esta pantalla
            readonly property real lx: app.sx - ox
            readonly property real ly: app.sy - oy
            readonly property bool aqui: app.hay && lx < width && ly < height && lx + app.sw > 0 && ly + app.sh > 0

            Item {
                id: raiz
                anchors.fill: parent
                focus: true
                opacity: app.mostrar ? 1 : 0
                Behavior on opacity { enabled: !app.cerrando; NumberAnimation { duration: 110 } }
                Keys.onEscapePressed: app.terminar("cancelar")
                Keys.onReturnPressed: app.terminar("copiar")
                Keys.onEnterPressed: app.terminar("copiar")
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) { app.terminar("guardar"); e.accepted = true }
                    else if (e.key === Qt.Key_E) { app.terminar("editar"); e.accepted = true }
                    else if (e.key === Qt.Key_C && (e.modifiers & Qt.ControlModifier)) { app.terminar("copiar"); e.accepted = true }
                }

                // pantalla congelada
                Image {
                    id: foto
                    x: app.x0 - win.ox; y: app.y0 - win.oy
                    width: sourceSize.width / app.escala; height: sourceSize.height / app.escala
                    onStatusChanged: if (status === Image.Ready && app.anchoTotal > 0) { app.escala = sourceSize.width / app.anchoTotal; app.fotoLista = true }
                    source: app.fuente      // deja de cambiar cuando la foto ya cargó
                    asynchronous: false
                    smooth: false
                    cache: false
                }

                // velo oscuro con hueco en la selección
                readonly property color velo: Qt.rgba(0, 0, 0, 0.55)
                Rectangle { color: raiz.velo; x: 0; y: 0; width: parent.width; height: win.aqui ? Math.max(0, win.ly) : parent.height }
                Rectangle { visible: win.aqui; color: raiz.velo; x: 0; y: Math.max(0, win.ly); width: Math.max(0, win.lx); height: Math.min(parent.height, win.ly + app.sh) - Math.max(0, win.ly) }
                Rectangle { visible: win.aqui; color: raiz.velo; x: win.lx + app.sw; y: Math.max(0, win.ly); width: Math.max(0, parent.width - x); height: Math.min(parent.height, win.ly + app.sh) - Math.max(0, win.ly) }
                Rectangle { visible: win.aqui; color: raiz.velo; x: 0; y: win.ly + app.sh; width: parent.width; height: Math.max(0, parent.height - y) }

                // guías del cursor (antes de seleccionar)
                Rectangle { visible: !app.hay && raton.containsMouse; x: raton.mouseX; y: 0; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.25) }
                Rectangle { visible: !app.hay && raton.containsMouse; x: 0; y: raton.mouseY; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.25) }

                // ---- ratón: nueva selección / mover / clic = pantalla entera ----
                MouseArea {
                    id: raton
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: dentro(mouseX, mouseY) ? Qt.SizeAllCursor : Qt.CrossCursor
                    property real px: 0
                    property real py: 0
                    property string modo: ""      // nueva | mover
                    property real ax: 0
                    property real ay: 0
                    property bool movido: false
                    function dentro(x, y) { return win.aqui && x > win.lx && x < win.lx + app.sw && y > win.ly && y < win.ly + app.sh }
                    onPressed: m => {
                        raiz.forceActiveFocus();
                        px = m.x; py = m.y; movido = false;
                        if (dentro(m.x, m.y)) { modo = "mover"; ax = app.sx; ay = app.sy }
                        else { modo = "nueva" }
                    }
                    onPositionChanged: m => {
                        if (!pressed) return;
                        if (Math.abs(m.x - px) + Math.abs(m.y - py) > 3) movido = true;
                        if (!movido) return;
                        if (modo === "mover") { app.sx = ax + (m.x - px); app.sy = ay + (m.y - py) }
                        else {
                            app.hay = true;
                            app.sx = Math.min(px, m.x) + win.ox; app.sy = Math.min(py, m.y) + win.oy;
                            app.sw = Math.abs(m.x - px); app.sh = Math.abs(m.y - py);
                        }
                    }
                    onReleased: m => {
                        if (!movido && modo === "nueva") {   // clic: este monitor entero
                            app.hay = true; app.sx = win.ox; app.sy = win.oy; app.sw = win.width; app.sh = win.height;
                        }
                        modo = "";
                    }
                    onDoubleClicked: if (win.aqui) app.terminar("copiar")
                }

                // ---- selección: borde, asas, punto morado, tamaño ----
                Item {
                    visible: win.aqui
                    x: win.lx; y: win.ly; width: app.sw; height: app.sh
                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: "#f2f2f2"; border.width: 1.5 }
                    Repeater {
                        model: [[0, 0], [1, 0], [0, 1], [1, 1]]
                        delegate: Rectangle {
                            id: asa
                            required property var modelData
                            width: 11; height: 11; radius: 3
                            x: modelData[0] * parent.width - width / 2
                            y: modelData[1] * parent.height - height / 2
                            color: "#f2f2f2"
                            MouseArea {
                                anchors.fill: parent; anchors.margins: -8
                                cursorShape: (asa.modelData[0] === asa.modelData[1]) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                                property real fx: 0
                                property real fy: 0
                                onPressed: { // esquina fija = la opuesta
                                    fx = asa.modelData[0] ? app.sx : app.sx + app.sw;
                                    fy = asa.modelData[1] ? app.sy : app.sy + app.sh;
                                }
                                onPositionChanged: m => {
                                    if (!pressed) return;
                                    const g = mapToItem(raiz, m.x, m.y);
                                    const gx = g.x + win.ox, gy = g.y + win.oy;
                                    app.sx = Math.min(fx, gx); app.sy = Math.min(fy, gy);
                                    app.sw = Math.abs(gx - fx); app.sh = Math.abs(gy - fy);
                                }
                            }
                        }
                    }
                    Rectangle {   // el punto de «Z.»
                        width: 9; height: 9; radius: 4.5
                        x: parent.width + 7; y: parent.height - 2
                        color: "#a78bfa"
                    }
                    Rectangle {   // tamaño
                        x: 0
                        y: parent.y > 34 ? -height - 8 : 8
                        width: medida.implicitWidth + 16; height: 24; radius: 12
                        color: Qt.rgba(0.086, 0.086, 0.094, 0.92)
                        border.color: Qt.rgba(1, 1, 1, 0.1)
                        Text {
                            id: medida
                            anchors.centerIn: parent
                            text: Math.round(app.sw) + " × " + Math.round(app.sh)
                            color: "#f2f2f2"; font.family: "JetBrains Mono"; font.pixelSize: 12
                        }
                    }
                }

                // ---- barra de acciones ----
                Rectangle {
                    id: barra
                    visible: win.aqui && raton.modo === ""
                    readonly property real bajo: win.ly + app.sh + 14
                    x: Math.max(12, Math.min(parent.width - width - 12, win.lx + app.sw / 2 - width / 2))
                    y: bajo + height + 12 < parent.height ? bajo : Math.max(12, win.ly + app.sh - height - 14)
                    width: fila.width + 12; height: 46; radius: 23
                    color: Qt.rgba(0.086, 0.086, 0.094, 0.96)
                    border.color: Qt.rgba(1, 1, 1, 0.1)
                    Row {
                        id: fila
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: [["Copiar", "↵", "copiar"], ["Guardar", "Ctrl S", "guardar"], ["Editar", "E", "editar"], ["Cerrar", "Esc", "cancelar"]]
                            delegate: Rectangle {
                                id: b
                                required property var modelData
                                required property int index
                                readonly property bool principal: index === 0
                                width: t1.implicitWidth + t2.implicitWidth + 30; height: 34; radius: 17
                                color: principal ? "#f2f2f2" : (mb.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Text { id: t1; text: b.modelData[0]; color: b.principal ? "#0b0b0c" : "#f2f2f2"; font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                    Text { id: t2; text: b.modelData[1]; color: b.principal ? Qt.rgba(0, 0, 0, 0.5) : "#6c6c70"; font.family: "JetBrains Mono"; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.terminar(b.modelData[2]) }
                            }
                        }
                    }
                }

                // ---- pista abajo ----
                Rectangle {
                    visible: !app.hay
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 40
                    width: pista.implicitWidth + 32; height: 36; radius: 18
                    color: Qt.rgba(0.086, 0.086, 0.094, 0.92)
                    border.color: Qt.rgba(1, 1, 1, 0.1)
                    Text {
                        id: pista
                        anchors.centerIn: parent
                        textFormat: Text.StyledText
                        text: "<font color='#a78bfa'>❯</font> arrastra para recortar  ·  clic = pantalla entera  ·  Esc salir"
                        color: "#a3a3a6"; font.family: "JetBrains Mono"; font.pixelSize: 12
                    }
                }
            }
            Component.onCompleted: {
                requestActivate();
                raiz.forceActiveFocus();
            }
            onActiveChanged: if (active) raiz.forceActiveFocus()
        }
    }
}
