import QtQuick
import QtQml
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.plasma5support as P5
import org.kde.kirigami as Kirigami
import "iconos.js" as Iconos

// Buscador ZeroFuann (fase 3, 8 dic 2026): tu «Z.» en la barra; al tocarla o con Meta sale
// una barra de búsqueda grande al centro. Sin escribir: apps fijadas y archivos recientes.
// Escribiendo: resultados por grupo (apps, archivos, comandos…). ↑↓ para moverte, Enter abre.
PlasmoidItem {
    id: root
    Plasmoid.icon: Qt.resolvedUrl("z.svg")
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color fg: "#f2f2f2"
    readonly property color fg2: "#a3a3a6"
    readonly property color fg3: "#6c6c70"
    readonly property color sup: "#161618"
    readonly property real u: 15

    // ---------------- modelos ----------------
    Kicker.KAStatsFavoritesModel {
        id: fijadas
        Component.onCompleted: initForClient("org.kde.plasma.kicker.favorites.instance-zerofuann-buscador")
    }
    readonly property var fijadasIniciales: ["applications:brave-origin.desktop", "applications:kitty.desktop", "applications:org.kde.dolphin.desktop",
                                            "applications:com.visualstudio.code.desktop", "applications:com.spotify.Client.desktop",
                                            "applications:brave-hnpfjngllnobngcgfapefoaidbinmjnm-Default.desktop"]
    // ids reales de las fijadas (la propiedad `favorites` del modelo llega tarde o vacía)
    Instantiator {
        id: idsFijadas
        model: fijadas
        delegate: QtObject { required property var model; readonly property string fid: model.favoriteId || "" }
    }
    // el modelo carga después de crearse: las fijadas iniciales se ponen con retraso y una sola vez
    Timer {
        interval: 3000; running: !Plasmoid.configuration.fijadasListas
        onTriggered: {
            const actuales = [];
            for (let i = 0; i < idsFijadas.count; i++) { const o = idsFijadas.objectAt(i); if (o && o.fid) actuales.push(o.fid); }
            for (const f of actuales) if (root.fijadasIniciales.indexOf(f) < 0) fijadas.removeFavorite(f);
            root.fijadasIniciales.forEach((f, i) => { if (actuales.indexOf(f) < 0) fijadas.addFavorite(f, i); });
            Plasmoid.configuration.fijadasListas = true;
        }
    }
    Kicker.RecentUsageModel { id: recientes; shownItems: Kicker.RecentUsageModel.OnlyDocs; ordering: Kicker.RecentUsageModel.Recent }
    // mergeResults: con false (un grupo por runner) el motor de Plasma 6.8 no devuelve nada
    Kicker.RunnerModel { id: buscador; appletInterface: root; mergeResults: true; favoritesModel: fijadas }
    P5.DataSource { id: ej; engine: "executable"; onNewData: (f, d) => disconnectSource(f) }

    // selección aplanada: [{modelo, fila}]
    property var planos: []
    property int sel: 0
    function reconstruir() {
        const p = [];
        if (buscador.query.length === 0) {
            for (let i = 0; i < Math.min(fijadas.count, 6); i++) p.push({ m: fijadas, f: i });
            for (let i = 0; i < Math.min(recientes.count, 4); i++) p.push({ m: recientes, f: i });
        } else {
            for (let g = 0; g < buscador.count; g++) {
                const m = buscador.modelForRow(g);
                if (!m) continue;
                for (let i = 0; i < Math.min(m.count, 8); i++) p.push({ m: m, f: i });
            }
        }
        planos = p;
        if (sel >= p.length) sel = 0;
    }
    function esSel(m, f) { const x = planos[sel]; return !!x && x.m === m && x.f === f }
    function abrir(m, f) { if (m) m.trigger(f, "", null); ventana.visible = false }
    function abrirSel() { const x = planos[sel]; if (x) abrir(x.m, x.f) }
    Timer { id: retraso; interval: 120; onTriggered: root.reconstruir() }
    Connections { target: buscador; function onCountChanged() { retraso.restart() } }
    // los resultados llegan poco a poco dentro del mismo grupo: se reacomoda mientras escribes
    Timer { interval: 200; repeat: true; running: ventana.visible && buscador.query.length > 0; onTriggered: root.reconstruir() }

    // resalta lo que coincide con lo escrito
    function marcar(texto) {
        const q = buscador.query;
        texto = String(texto || "").replace(/&/g, "&amp;").replace(/</g, "&lt;");
        if (!q) return texto;
        const i = texto.toLowerCase().indexOf(q.toLowerCase());
        if (i < 0) return texto;
        return texto.slice(0, i) + "<b><font color='#f2f2f2'>" + texto.slice(i, i + q.length) + "</font></b>" + texto.slice(i + q.length);
    }

    // ---------------- botón en la barra ----------------
    fullRepresentation: MouseArea {
        id: boton
        hoverEnabled: true
        Layout.minimumWidth: height
        Layout.preferredWidth: height
        Layout.fillHeight: true
        onClicked: ventana.visible = !ventana.visible
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.86; height: width; radius: width / 2
            color: Qt.rgba(1, 1, 1, ventana.visible ? 0.14 : boton.containsMouse ? 0.08 : 0)
        }
        Image {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.5; height: width
            source: Qt.resolvedUrl("z.svg"); sourceSize: Qt.size(width * 2, height * 2)
            scale: boton.pressed ? 0.88 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
        }
    }
    Connections { target: Plasmoid; function onActivated() { ventana.visible = !ventana.visible } }

    // ---------------- ventana central ----------------
    PlasmaCore.Dialog {
        id: ventana
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Dialog.NoBackground
        flags: Qt.WindowStaysOnTopHint
        hideOnWindowDeactivate: true
        visible: false

        function centrar() {
            const s = root.screenGeometry;
            x = s.x + (s.width - width) / 2;
            y = s.y + s.height * 0.14;
        }
        onWidthChanged: centrar()
        onHeightChanged: centrar()
        onVisibleChanged: {
            if (visible) { centrar(); entrada.text = ""; root.sel = 0; root.reconstruir(); entrada.forceActiveFocus(); requestActivate() }
        }

        mainItem: Item {
            id: cuerpo
            width: root.u * 42
            height: col.height
            Keys.forwardTo: [entrada]

            Column {
                id: col
                width: parent.width
                spacing: root.u * 0.8

                // barra de búsqueda
                Rectangle {
                    width: parent.width; height: root.u * 4.2
                    radius: height / 2
                    color: Qt.rgba(0.086, 0.086, 0.094, 0.97)
                    border.color: Qt.rgba(1, 1, 1, 0.1)
                    Kirigami.Icon {
                        id: lupa
                        x: root.u * 1.4; anchors.verticalCenter: parent.verticalCenter
                        width: root.u * 1.5; height: width
                        source: "search-symbolic"; isMask: true; color: root.fg2
                    }
                    TextInput {
                        id: entrada
                        anchors.left: lupa.right; anchors.leftMargin: root.u
                        anchors.right: tecla.left; anchors.rightMargin: root.u
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.fg; selectionColor: "#3a3a3d"; selectedTextColor: root.fg
                        font.family: "Inter"; font.pixelSize: root.u * 1.55
                        cursorDelegate: Rectangle { width: 2; color: root.fg
                            SequentialAnimation on opacity { loops: Animation.Infinite; PropertyAction { value: 1 } PauseAnimation { duration: 520 } PropertyAction { value: 0 } PauseAnimation { duration: 520 } } }
                        onTextChanged: { buscador.query = text; root.sel = 0; retraso.restart() }
                        Keys.onEscapePressed: ventana.visible = false
                        Keys.onReturnPressed: root.abrirSel()
                        Keys.onEnterPressed: root.abrirSel()
                        Keys.onDownPressed: root.sel = Math.min(root.planos.length - 1, root.sel + 1)
                        Keys.onUpPressed: root.sel = Math.max(0, root.sel - 1)
                        Keys.onTabPressed: root.sel = (root.sel + 1) % Math.max(1, root.planos.length)
                        Text {
                            visible: entrada.text.length === 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Buscar apps, archivos o comandos"
                            color: root.fg3; font: entrada.font
                        }
                    }
                    Rectangle {
                        id: tecla
                        anchors.right: parent.right; anchors.rightMargin: root.u * 1.4
                        anchors.verticalCenter: parent.verticalCenter
                        width: tt.implicitWidth + root.u * 0.8; height: root.u * 1.4; radius: root.u * 0.3
                        color: "transparent"; border.color: Qt.rgba(1, 1, 1, 0.15)
                        Text { id: tt; anchors.centerIn: parent; text: "Meta"; color: root.fg3; font.family: "JetBrains Mono"; font.pixelSize: root.u * 0.7 }
                    }
                }

                // resultados
                Rectangle {
                    width: parent.width
                    height: res.height + root.u * 2.4
                    radius: root.u * 1.8
                    color: Qt.rgba(0.086, 0.086, 0.094, 0.97)
                    border.color: Qt.rgba(1, 1, 1, 0.07)

                    Column {
                        id: res
                        x: root.u * 1.4; y: root.u * 1.2
                        width: parent.width - root.u * 2.8
                        spacing: root.u * 0.7

                        // ---- sin escribir ----
                        Seccion { visible: entrada.text.length === 0; texto: "FIJADAS" }
                        Grid {
                            visible: entrada.text.length === 0
                            columns: 6
                            width: parent.width
                            rowSpacing: root.u * 0.6
                            Repeater {
                                model: fijadas
                                delegate: Item {
                                    id: ap
                                    required property int index
                                    required property var model
                                    visible: index < 6
                                    readonly property bool marcado: root.esSel(fijadas, index)
                                    width: res.width / 6; height: root.u * 5.6
                                    Rectangle {
                                        id: caja
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: root.u * 3.4; height: width
                                        radius: ap.marcado || ma.containsMouse ? width / 2 : root.u
                                        color: ap.marcado ? root.fg : Qt.rgba(1, 1, 1, ma.containsMouse ? 0.08 : 0.04)
                                        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                                        scale: ma.containsMouse ? 1.06 : 1
                                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        Kirigami.Icon {
                                            readonly property string linea: Iconos.icono(ap.model.favoriteId || ap.model.url || "")
                                            anchors.centerIn: parent; width: linea ? root.u * 1.8 : root.u * 2.1; height: width
                                            source: linea || ap.model.decoration
                                            isMask: linea !== ""
                                            color: ap.marcado ? "#0b0b0c" : root.fg
                                        }
                                    }
                                    Text {
                                        anchors.top: caja.bottom; anchors.topMargin: root.u * 0.4
                                        width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                        text: ap.model.display; color: ap.marcado ? root.fg : root.fg2
                                        font.family: "Inter"; font.pixelSize: root.u * 0.78
                                    }
                                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.abrir(fijadas, ap.index) }
                                }
                            }
                        }
                        Seccion { visible: entrada.text.length === 0 && recientes.count > 0; texto: "RECIENTES" }
                        Repeater {
                            model: entrada.text.length === 0 ? recientes : null
                            delegate: Renglon { required property int index; required property var model
                                visible: index < 4; modelo: recientes; fila: index; titulo: model.display; detalle: model.description || ""; icono: model.decoration }
                        }

                        // ---- escribiendo ----
                        Repeater {
                            model: entrada.text.length > 0 ? buscador : null
                            delegate: Column {
                                id: grupo
                                required property int index
                                required property var model
                                readonly property var sub: buscador.modelForRow(index)
                                visible: !!sub && sub.count > 0
                                width: res.width
                                spacing: root.u * 0.2
                                Seccion { texto: "RESULTADOS" }
                                Repeater {
                                    model: grupo.sub
                                    delegate: Renglon { required property int index; required property var model
                                        visible: index < 8
                                        modelo: grupo.sub; fila: index; titulo: model.display; detalle: model.description || ""; icono: model.decoration }
                                }
                            }
                        }
                        Text {
                            visible: entrada.text.length > 0 && root.planos.length === 0 && !retraso.running
                            text: "Sin resultados para «" + entrada.text + "»"
                            color: root.fg3; font.family: "Inter"; font.pixelSize: root.u * 0.9
                            topPadding: root.u * 0.5; bottomPadding: root.u * 0.5
                        }

                        // pie
                        Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.07) }
                        Item {
                            width: parent.width; height: root.u * 1.8
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: root.u * 1.4
                                Repeater {
                                    model: ["↵ abrir", "↑↓ moverte", "Esc cerrar"]
                                    Text { required property string modelData; text: modelData; color: root.fg3; font.family: "JetBrains Mono"; font.pixelSize: root.u * 0.7 }
                                }
                            }
                            Row {
                                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                spacing: root.u * 0.4
                                Repeater {
                                    model: [["system-lock-screen-symbolic", "loginctl lock-session", "Bloquear"],
                                            ["configure-symbolic", "systemsettings", "Ajustes"],
                                            ["system-shutdown-symbolic", "qdbus-qt6 org.kde.LogoutPrompt /LogoutPrompt promptAll", "Apagar"]]
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: root.u * 2; height: width; radius: width / 2
                                        color: mb.containsMouse ? "#2a2a2d" : "transparent"
                                        Kirigami.Icon { anchors.centerIn: parent; width: root.u; height: width; source: parent.modelData[0]; isMask: true; color: root.fg2 }
                                        MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { ventana.visible = false; ej.connectSource(parent.modelData[1] + " #" + Date.now()) } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Seccion: Text {
        property string texto
        text: texto
        color: root.fg3; font.family: "JetBrains Mono"; font.pixelSize: root.u * 0.7; font.letterSpacing: root.u * 0.1
        topPadding: root.u * 0.2
    }

    component Renglon: Item {
        id: r
        property var modelo
        property int fila
        property string titulo
        property string detalle
        property var icono
        readonly property bool marcado: root.esSel(modelo, fila)
        width: parent ? parent.width : 0
        height: root.u * 2.5
        Rectangle {
            anchors.fill: parent; anchors.leftMargin: -root.u * 0.6; anchors.rightMargin: -root.u * 0.6
            radius: root.u * 0.8
            color: r.marcado ? Qt.rgba(1, 1, 1, 0.1) : mr.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
        }
        Kirigami.Icon { id: ic; anchors.verticalCenter: parent.verticalCenter; width: root.u * 1.4; height: width; source: r.icono }
        Text {
            anchors.left: ic.right; anchors.leftMargin: root.u * 0.8
            anchors.right: det.left; anchors.rightMargin: root.u * 0.6
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.StyledText; elide: Text.ElideRight
            text: root.marcar(r.titulo)
            color: r.marcado ? root.fg : "#cfcfd2"
            font.family: "Inter"; font.pixelSize: root.u * 0.95
        }
        Text {
            id: det
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.u * 12); elide: Text.ElideLeft
            text: r.detalle; color: root.fg3; font.family: "JetBrains Mono"; font.pixelSize: root.u * 0.68
        }
        MouseArea { id: mr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.abrir(r.modelo, r.fila) }
    }
}
