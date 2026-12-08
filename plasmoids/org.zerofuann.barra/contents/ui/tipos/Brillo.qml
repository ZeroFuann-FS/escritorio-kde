import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.brightnesscontrolplugin
import ".."

// Brillo: un slider por pantalla (la laptop con número grande) y luz nocturna.
Item {
    id: t
    readonly property string nombre: "Brillo"
    readonly property string nombreBoton: "Brillo"
    readonly property string icono: "brightness-high-symbolic"
    readonly property string subtitulo: luzNocturna ? "Luz nocturna prendida" : "Laptop y monitor"
    readonly property string texto: ""
    readonly property bool punto: false
    readonly property real ancho: 18

    ScreenBrightnessControl { id: control; isSilent: false }

    // primera pantalla interna, para la rueda del mouse
    property string interna: ""
    property int valorInterna: 0
    property int maxInterna: 100
    function rueda(dir) {
        if (!interna) return;
        control.setBrightness(interna, Math.max(1, Math.min(maxInterna, valorInterna + dir * Math.round(maxInterna * 0.05))));
    }

    // luz nocturna: kwinrc [NightLight] Active + que KWin recargue
    property bool luzNocturna: false
    P5.DataSource {
        id: ej
        engine: "executable"
        onNewData: (f, datos) => { disconnectSource(f); if (f.indexOf("kreadconfig6") === 0) t.luzNocturna = datos["stdout"].trim() === "true" }
    }
    function leerLuz() { ej.connectSource("kreadconfig6 --file kwinrc --group NightLight --key Active --default false") }
    function ponerLuz(v) {
        t.luzNocturna = v;
        ej.connectSource("kwriteconfig6 --file kwinrc --group NightLight --key Active " + (v ? "true" : "false")
                         + " && dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure #" + Date.now());
    }
    Component.onCompleted: leerLuz()
    Connections { target: root; function onExpandedChanged() { if (root.expanded) t.leerLuz() } }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera { icono: t.icono; titulo: "Brillo"; subtitulo: t.subtitulo }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Repeater {
                model: control.displays
                delegate: Column {
                    id: pant
                    required property var model
                    required property int index
                    readonly property real valor: model.maxBrightness > 0 ? model.brightness / model.maxBrightness : 0
                    Component.onCompleted: if (model.isInternal && !t.interna) { t.interna = model.displayName }
                    onValorChanged: if (model.displayName === t.interna) { t.valorInterna = model.brightness; t.maxInterna = model.maxBrightness }
                    width: parent.width
                    spacing: e.u * 0.3
                    Titulo { text: pant.model.isInternal ? "LAPTOP" : ("MONITOR · " + (pant.model.label || "")).toUpperCase() }
                    Row {
                        visible: pant.model.isInternal
                        spacing: e.u * 0.3
                        Text { id: num; text: Math.round(pant.valor * 100); color: e.fg; font.family: e.sans; font.weight: Font.Medium; font.pixelSize: e.u * 3.4; font.features: { "tnum": 1 } }
                        Text { text: "%"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u; anchors.baseline: num.baseline }
                    }
                    Deslizador {
                        valor: pant.valor
                        grosor: pant.model.isInternal ? e.u * 2.3 : e.u * 1.7
                        icono: pant.model.isInternal ? "brightness-high-symbolic" : "video-display-symbolic"
                        onMovido: v => control.setBrightness(pant.model.displayName, Math.max(1, Math.round(v * pant.model.maxBrightness)))
                    }
                }
            }
            Text {
                visible: !control.isBrightnessAvailable
                text: "Esta pantalla no deja cambiar el brillo"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.85
            }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Fila {
                icono: "redshift-status-on"
                texto: "Luz nocturna"
                detalle: "Pantalla más cálida en la noche"
                onClic: t.ponerLuz(!t.luzNocturna)
                Interruptor { encendido: t.luzNocturna; onCambiado: v => t.ponerLuz(v) }
            }
        }
    }
}
