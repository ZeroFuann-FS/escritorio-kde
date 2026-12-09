import QtQuick
import QtQuick.Window
import QtQml
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

// Fondo animado «Curvas ZeroFuann» (8 dic 2026, v3 con shader). Las curvas de nivel se calculan
// en la tarjeta de video (../shaders/curvas.frag) y fluyen de forma continua; encima va la Z en
// contorno (../images/z.png). Se actualiza a 24 cuadros por segundo y se pausa sola si hay una
// ventana maximizada o en pantalla completa en esta pantalla. También sirve en la pantalla de
// bloqueo y en el login: ahí no hay ventanas que revisar y siempre se anima.
WallpaperItem {
    id: fondo

    // ¿hay algo tapando el fondo?
    TaskManager.VirtualDesktopInfo { id: escritorios }
    TaskManager.ActivityInfo { id: actividades }
    TaskManager.TasksModel {
        id: ventanas
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByScreen: true
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        screenGeometry: Qt.rect(fondo.Screen.virtualX, fondo.Screen.virtualY, fondo.Screen.width, fondo.Screen.height)
        virtualDesktop: escritorios.currentDesktop
        activity: actividades.currentActivity
    }
    property bool tapado: false
    Instantiator {
        id: lista
        model: ventanas
        delegate: QtObject { required property var model; readonly property bool tapa: model.IsMaximized === true || model.IsFullScreen === true }
        onObjectAdded: fondo.revisar()
        onObjectRemoved: fondo.revisar()
    }
    // en el bloqueo (kscreenlocker_greet) y el login no se revisan ventanas
    readonly property bool enEscritorio: Qt.application.name === "plasmashell"
    function revisar() {
        if (!enEscritorio) { tapado = false; return }
        let t = false;
        for (let i = 0; i < lista.count; i++) { const o = lista.objectAt(i); if (o && o.tapa) { t = true; break } }
        tapado = t;
    }
    Timer { interval: 2000; running: fondo.enEscritorio; repeat: true; onTriggered: fondo.revisar() }

    ShaderEffect {
        id: curvas
        anchors.fill: parent
        property real tiempo: 0
        property real ancho: width
        property real alto: height
        property real brillo: 1.0
        vertexShader: Qt.resolvedUrl("../shaders/curvas.vert.qsb")
        fragmentShader: Qt.resolvedUrl("../shaders/curvas.frag.qsb")
    }
    // 24 cuadros por segundo bastan: el movimiento es lento y así gasta menos
    Timer {
        interval: 42; repeat: true
        running: !fondo.tapado
        onTriggered: curvas.tiempo += 0.042
    }
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("../images/z.png")
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
}
