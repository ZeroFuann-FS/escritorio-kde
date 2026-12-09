import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.batterymonitor
import ".."

// Batería: ícono + porcentaje siempre a la vista en la barra; la ventana
// muestra el número grande, estado, tiempo restante, salud y el perfil de energía.
Item {
    id: t
    P5.DataSource {
        id: pm
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter", "Battery0"]
        interval: 0
    }
    PowerProfilesControl { id: perfiles; isSilent: false }

    readonly property var bat: pm.data["Battery"] || ({})
    readonly property var bat0: pm.data["Battery0"] || ({})
    readonly property bool hay: !!bat["Has Battery"]
    readonly property int pct: Math.round(bat["Percent"] || 0)
    readonly property string estado: bat["State"] || ""
    readonly property bool enchufada: !!(pm.data["AC Adapter"] && pm.data["AC Adapter"]["Plugged in"])
    readonly property bool cargando: estado === "Charging"
    readonly property real restante: bat["Smoothed Remaining msec"] || bat["Remaining msec"] || 0
    readonly property int salud: Math.round(bat0["Capacity"] || 0)

    function tiempo(ms) {
        if (ms <= 0) return "";
        const min = Math.round(ms / 60000), h = Math.floor(min / 60), m = min % 60;
        return h > 0 ? h + " h " + m + " min" : m + " min";
    }
    readonly property string frase: cargando ? (restante > 0 ? "Llena en " + tiempo(restante) : "Cargando")
                                  : estado === "FullyCharged" ? "Cargada"
                                  : enchufada ? "Conectada, sin cargar"
                                  : restante > 0 ? "Quedan " + tiempo(restante) : "Con batería"

    readonly property string nombre: "Batería"
    readonly property string nombreBoton: "Batería"
    readonly property string icono: {
        const n = Math.min(100, Math.round(pct / 10) * 10);
        return "battery-" + String(n).padStart(3, "0") + (cargando || enchufada ? "-charging" : "") + "-symbolic";
    }
    readonly property string subtitulo: hay ? pct + " % · " + frase : "Sin batería"
    readonly property string texto: hay ? pct + "%" : ""
    readonly property bool iconoYTexto: true
    readonly property bool punto: false
    readonly property real ancho: 18

    readonly property var nombresPerfil: ({ "power-saver": "Ahorro", "balanced": "Equilibrado", "performance": "Rendimiento" })
    readonly property var iconosPerfil: ({ "power-saver": "battery-profile-powersave-symbolic", "balanced": "battery-profile-balanced-symbolic", "performance": "battery-profile-performance-symbolic" })

    function abrirAjustes() { ej.connectSource("kcmshell6 kcm_powerdevilprofilesconfig") }
    P5.DataSource { id: ej; engine: "executable"; onNewData: f => disconnectSource(f) }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera { icono: t.icono; titulo: "Batería"; subtitulo: t.frase }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Row {
                spacing: e.u * 0.3
                Text { id: num; text: t.pct; color: e.fg; font.family: e.sans; font.weight: Font.Medium; font.pixelSize: e.u * 3.4; font.features: { "tnum": 1 } }
                Text { text: "%"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u; anchors.baseline: num.baseline }
            }
            // barra de carga
            Rectangle {
                width: parent.width; height: e.u * 0.7; radius: height / 2
                color: e.sup3
                Rectangle {
                    width: parent.width * Math.max(0.02, t.pct / 100); height: parent.height; radius: parent.radius
                    color: e.fg
                    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                }
            }
            Row {
                spacing: e.u * 1.2
                Text { text: t.enchufada ? "Conectada a la corriente" : "Desconectada"; color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.8 }
                Text { visible: t.salud > 0; text: "Salud " + t.salud + " %"; color: e.fg3; font.family: e.sans; font.pixelSize: e.u * 0.8 }
            }

            Rectangle { visible: perfiles.profiles.length > 0; width: parent.width; height: 1; color: e.linea }
            Titulo { visible: perfiles.profiles.length > 0; text: "MODO DE ENERGÍA" }
            Repeater {
                model: perfiles.profiles
                delegate: Fila {
                    required property string modelData
                    icono: t.iconosPerfil[modelData] || "speedometer"
                    texto: t.nombresPerfil[modelData] || modelData
                    resaltada: perfiles.activeProfile === modelData
                    onClic: perfiles.setProfile(modelData)
                }
            }
            Pie { izquierda: ""; derecha: "Ajustes de energía"; onClicDerecha: { root.expanded = false; t.abrirAjustes() } }
        }
    }
}
