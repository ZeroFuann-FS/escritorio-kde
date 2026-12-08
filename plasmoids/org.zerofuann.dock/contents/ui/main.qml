import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQml.Models
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager
import org.kde.pipewire as PipeWire
import org.kde.kirigami as Kirigami
import "iconos.js" as Iconos

// Dock ZeroFuann (fase 3, 8 dic 2026): íconos sueltos sin fondo. Al pasar el mouse el ícono
// sube y crece con rebote; un punto gris marca las apps abiertas y una rayita blanca la que
// estás usando. Clic abre/activa/minimiza, clic medio abre otra ventana, clic derecho: fijar,
// quitar o cerrar.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    TaskManager.VirtualDesktopInfo { id: escritorios }
    TaskManager.ActivityInfo { id: actividades }
    TaskManager.TasksModel {
        id: tareas
        sortMode: TaskManager.TasksModel.SortManual
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        launchInPlace: true
        hideActivatedLaunchers: true
        filterByScreen: true
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: false
        screenGeometry: root.screenGeometry
        virtualDesktop: escritorios.currentDesktop
        activity: actividades.currentActivity
        launcherList: Plasmoid.configuration.launchers
        onLauncherListChanged: Plasmoid.configuration.launchers = launcherList
    }

    function indice(i) { return tareas.makeModelIndex(i) }
    function clic(i, m) {
        if (m.IsLauncher && !m.IsWindow && !m.IsStartup) { tareas.requestNewInstance(indice(i)); return }
        if (m.IsGroupParent) {
            // grupo: activa la primera ventana o minimiza si ya es la activa
            const hijo = tareas.makeModelIndex(i, 0);
            if (m.IsActive) tareas.requestToggleMinimized(hijo); else tareas.requestActivate(hijo);
            return;
        }
        if (m.IsActive) tareas.requestToggleMinimized(indice(i)); else tareas.requestActivate(indice(i));
    }

    fullRepresentation: Item {
        id: area
        readonly property real lado: height * 0.64
        readonly property real paso: height * 0.92
        Layout.minimumWidth: fila.width
        Layout.preferredWidth: fila.width
        Layout.fillHeight: true

        Row {
            id: fila
            anchors.centerIn: parent
            spacing: area.height * 0.08
            Repeater {
                model: tareas
                delegate: Item {
                    id: t
                    required property int index
                    required property var model
                    width: area.paso; height: area.height
                    readonly property bool abierta: model.IsWindow === true || (model.ChildCount || 0) > 0
                    readonly property bool activa: model.IsActive === true
                    // ícono de trazo blanco propio (si existe para esta app)
                    readonly property string linea: Iconos.icono((model.AppId || "") + " " + (model.LauncherUrlWithoutIcon || ""))

                    PlasmaCore.ToolTipArea {
                        anchors.fill: parent
                        mainText: t.model.display || ""
                        subText: (t.model.ChildCount || 0) > 1 ? t.model.ChildCount + " ventanas" : ""
                        location: Plasmoid.location
                    }

                    Kirigami.Icon {
                        id: icono
                        anchors.horizontalCenter: parent.horizontalCenter
                        property real brinco: 0
                        y: (parent.height - height) / 2 - (ma.containsMouse ? area.height * 0.09 : 0) - brinco
                        width: t.linea ? area.lado * 0.82 : area.lado; height: width
                        source: t.linea || t.model.decoration
                        isMask: t.linea !== ""
                        color: "#f2f2f2"
                        // apps sin ícono de trazo propio: en gris, para no romper el estilo
                        layer.enabled: t.linea === ""
                        layer.effect: MultiEffect { saturation: -1; brightness: 0.05 }
                        scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.16 : 1
                        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                        // rebote al abrir una app
                        SequentialAnimation on brinco {
                            running: t.model.IsStartup === true
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { to: area.height * 0.12; duration: 260; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 260; easing.type: Easing.InQuad }
                        }
                    }

                    // indicador: punto (abierta) o rayita (activa)
                    Rectangle {
                        visible: t.abierta
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: area.height * 0.03
                        height: area.height * 0.06
                        width: t.activa ? area.height * 0.26 : height
                        radius: height / 2
                        color: t.activa ? "#f2f2f2" : "#8a8a8e"
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                    }
                    Rectangle {   // aviso de atención
                        visible: t.model.IsDemandingAttention === true
                        width: area.height * 0.12; height: width; radius: width / 2
                        anchors.right: icono.right; anchors.top: icono.top
                        color: "#f2f2f2"
                    }

                    // cuántas ventanas tiene (si son varias)
                    Rectangle {
                        visible: (t.model.ChildCount || 0) > 1
                        anchors.left: icono.right; anchors.leftMargin: -width * 0.55
                        anchors.top: icono.top; anchors.topMargin: -height * 0.35
                        width: Math.max(height, num.implicitWidth + 6); height: area.height * 0.26
                        radius: height / 2
                        color: "#f2f2f2"
                        Text { id: num; anchors.centerIn: parent; text: t.model.ChildCount || ""; color: "#0b0b0c"; font.family: "Inter"; font.weight: Font.Bold; font.pixelSize: parent.height * 0.68 }
                    }

                    // ventanas de la app (clic en un ícono con varias): tarjetas con vista previa en vivo
                    PlasmaCore.Dialog {
                        id: lista
                        visualParent: icono
                        location: Plasmoid.location
                        type: PlasmaCore.Dialog.PopupMenu
                        backgroundHints: PlasmaCore.Dialog.NoBackground
                        flags: Qt.WindowStaysOnTopHint
                        hideOnWindowDeactivate: true
                        visible: false
                        onVisibleChanged: if (visible) { entrada.restart() }
                        property int paso: 0
                        property var animEntrada: NumberAnimation { id: entrada; target: lista; property: "paso"; from: 0; to: 12; duration: 600 }

                        mainItem: Rectangle {
                            id: tarjeta
                            readonly property int columnas: Math.min(3, Math.max(1, t.model.ChildCount || 1))
                            readonly property real anchoMini: 232
                            width: rejilla.width + 28
                            height: cab.height + rejilla.height + 40
                            radius: 20
                            color: Qt.rgba(0.07, 0.07, 0.078, 0.97)
                            border.color: Qt.rgba(1, 1, 1, 0.08)

                            // encabezado: ícono + nombre de la app + cuántas ventanas
                            Row {
                                id: cab
                                x: 16; y: 14
                                spacing: 10
                                Kirigami.Icon {
                                    width: 18; height: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: t.linea || t.model.decoration
                                    isMask: t.linea !== ""
                                    color: "#f2f2f2"
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: t.model.AppName || t.model.display || ""
                                    color: "#f2f2f2"; font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: 14
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (t.model.ChildCount || 0) + " ventanas"
                                    color: "#6c6c70"; font.family: "JetBrains Mono"; font.pixelSize: 11
                                }
                            }

                            Grid {
                                id: rejilla
                                x: 14; y: cab.y + cab.height + 12
                                columns: tarjeta.columnas
                                spacing: 10
                                Repeater {
                                    model: DelegateModel {
                                        model: tareas
                                        rootIndex: tareas.makeModelIndex(t.index)
                                        delegate: Item {
                                            id: v
                                            required property int index
                                            required property var model
                                            readonly property bool activa: model.IsActive === true
                                            readonly property bool encima: mv.containsMouse || mc.containsMouse
                                            width: tarjeta.anchoMini; height: mini.height + 32
                                            // entrada escalonada
                                            opacity: lista.paso > v.index * 2 ? 1 : 0
                                            transform: Translate { y: lista.paso > v.index * 2 ? 0 : 12; Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
                                            Behavior on opacity { NumberAnimation { duration: 220 } }

                                            Rectangle {
                                                id: mini
                                                width: parent.width; height: Math.round(width * 9 / 16)
                                                radius: 12
                                                color: "#1b1b1d"
                                                clip: true
                                                scale: v.encima ? 1.03 : 1
                                                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                                // vista previa en vivo de la ventana
                                                TaskManager.ScreencastingRequest {
                                                    id: pedir
                                                    uuid: lista.visible && v.model.WinIdList && v.model.WinIdList.length > 0 ? v.model.WinIdList[0] : ""
                                                }
                                                PipeWire.PipeWireSourceItem {
                                                    id: vivo
                                                    anchors.fill: parent
                                                    anchors.margins: 1
                                                    nodeId: pedir.nodeId
                                                    visible: nodeId > 0     // tiene que estar visible para recibir imagen
                                                }
                                                Kirigami.Icon {   // mientras carga la vista previa
                                                    visible: !vivo.ready
                                                    anchors.centerIn: parent
                                                    width: 40; height: 40
                                                    source: v.model.decoration
                                                    opacity: 0.6
                                                }
                                                Rectangle {   // borde: blanco si es la activa
                                                    anchors.fill: parent
                                                    radius: parent.radius
                                                    color: "transparent"
                                                    border.width: v.activa ? 2 : 1
                                                    border.color: v.activa ? "#f2f2f2" : Qt.rgba(1, 1, 1, v.encima ? 0.25 : 0.08)
                                                }
                                                // cerrar
                                                Rectangle {
                                                    id: cerrar
                                                    anchors.right: parent.right; anchors.top: parent.top
                                                    anchors.margins: 8
                                                    width: 24; height: 24; radius: 12
                                                    opacity: v.encima ? 1 : 0
                                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                                    color: mc.containsMouse ? "#a78bfa" : Qt.rgba(0, 0, 0, 0.65)
                                                    Text { anchors.centerIn: parent; text: "✕"; color: "#ffffff"; font.pixelSize: 11 }
                                                    MouseArea { id: mc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onClicked: tareas.requestClose(tareas.makeModelIndex(t.index, v.index)) }
                                                }
                                            }
                                            // título
                                            Row {
                                                anchors.top: mini.bottom; anchors.topMargin: 10
                                                x: 2
                                                spacing: 7
                                                Rectangle { visible: v.activa; width: 7; height: 7; radius: 3.5; color: "#a78bfa"; anchors.verticalCenter: parent.verticalCenter }
                                                Text {
                                                    width: v.width - (v.activa ? 18 : 4)
                                                    text: v.model.display || ""
                                                    elide: Text.ElideRight
                                                    color: v.activa ? "#f2f2f2" : (v.encima ? "#e2e2e4" : "#a3a3a6")
                                                    font.family: "Inter"; font.pixelSize: 12; font.weight: v.activa ? Font.DemiBold : Font.Normal
                                                }
                                            }
                                            MouseArea {
                                                id: mv; anchors.fill: parent; z: -1
                                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: { tareas.requestActivate(tareas.makeModelIndex(t.index, v.index)); lista.visible = false }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) tareas.requestNewInstance(root.indice(t.index));
                            else if (mouse.button === Qt.RightButton) { menu.visualParent = t; menu.openRelative() }
                            else if (t.model.IsGroupParent === true) lista.visible = !lista.visible;
                            else root.clic(t.index, t.model);
                        }
                        onWheel: wheel => { if (t.abierta) root.clic(t.index, t.model) }
                    }

                    PlasmaExtras.Menu {
                        id: menu
                        placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
                        PlasmaExtras.MenuItem {
                            text: "Nueva ventana"
                            icon: "window-new"
                            onClicked: tareas.requestNewInstance(root.indice(t.index))
                        }
                        PlasmaExtras.MenuItem {
                            readonly property bool fijada: t.model.HasLauncher === true || t.model.IsLauncher === true
                            text: fijada ? "Quitar del dock" : "Fijar en el dock"
                            icon: fijada ? "window-unpin" : "window-pin"
                            onClicked: fijada ? tareas.requestRemoveLauncher(t.model.LauncherUrlWithoutIcon) : tareas.requestAddLauncher(t.model.LauncherUrl)
                        }
                        PlasmaExtras.MenuItem {
                            visible: t.abierta
                            text: (t.model.ChildCount || 0) > 1 ? "Cerrar todas" : "Cerrar"
                            icon: "window-close"
                            onClicked: tareas.requestClose(root.indice(t.index))
                        }
                    }
                }
            }
        }
    }
}
