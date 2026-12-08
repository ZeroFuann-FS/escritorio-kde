import QtQuick
import ".."

// Reloj: la hora en la barra (al abrir agrega la fecha) y un calendario con fecha grande,
// el mes con hoy marcado, festivos de México con puntito y los próximos abajo.
Item {
    id: t
    property date ahora: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: t.ahora = new Date() }
    readonly property var loc: Qt.locale("es_MX")

    readonly property string nombre: "Calendario"
    readonly property string nombreBoton: "· " + loc.toString(ahora, "ddd d MMM").replace(/\./g, "")
    readonly property string icono: "office-calendar-symbolic"
    readonly property string subtitulo: loc.toString(ahora, "dddd d 'de' MMMM")
    readonly property string texto: Qt.formatTime(ahora, "H:mm")
    readonly property bool punto: false
    readonly property real ancho: 18

    // mes que se está viendo
    property int anio: ahora.getFullYear()
    property int mes: ahora.getMonth()
    Connections { target: root; function onExpandedChanged() { if (root.expanded) { t.anio = t.ahora.getFullYear(); t.mes = t.ahora.getMonth() } } }
    function moverMes(d) { let m = mes + d, a = anio; if (m < 0) { m = 11; a-- } if (m > 11) { m = 0; a++ } mes = m; anio = a }

    // festivos de México (oficiales + 12 dic)
    function enesimoLunes(a, m, n) { const d = new Date(a, m, 1); const off = (8 - d.getDay()) % 7; return 1 + off + (n - 1) * 7 }
    function festivos(a) {
        return [
            { m: 0, d: 1, n: "Año Nuevo" },
            { m: 1, d: enesimoLunes(a, 1, 1), n: "Día de la Constitución" },
            { m: 2, d: enesimoLunes(a, 2, 3), n: "Natalicio de Benito Juárez" },
            { m: 4, d: 1, n: "Día del Trabajo" },
            { m: 8, d: 16, n: "Día de la Independencia" },
            { m: 10, d: enesimoLunes(a, 10, 3), n: "Día de la Revolución" },
            { m: 11, d: 12, n: "Día de la Virgen de Guadalupe" },
            { m: 11, d: 25, n: "Navidad" }
        ];
    }
    function esFestivo(a, m, d) { return festivos(a).some(f => f.m === m && f.d === d) }
    function proximos() {
        const hoy = new Date(ahora.getFullYear(), ahora.getMonth(), ahora.getDate());
        const lista = [];
        for (const a of [hoy.getFullYear(), hoy.getFullYear() + 1])
            for (const f of festivos(a)) { const fecha = new Date(a, f.m, f.d); if (fecha >= hoy) lista.push({ fecha: fecha, n: f.n }) }
        return lista.sort((x, y) => x.fecha - y.fecha).slice(0, 3);
    }
    function semana(d) {
        const x = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const dia = x.getUTCDay() || 7; x.setUTCDate(x.getUTCDate() + 4 - dia);
        const ini = new Date(Date.UTC(x.getUTCFullYear(), 0, 1));
        return Math.ceil(((x - ini) / 86400000 + 1) / 7);
    }

    property Component vista: Component {
        Column {
            Estilo { id: e }
            spacing: e.u * 0.6

            Cabecera { icono: t.icono; titulo: "Calendario"; subtitulo: "semana " + t.semana(t.ahora) }
            Column {
                Text {
                    text: { const s = t.loc.toString(t.ahora, "dddd d"); return s.charAt(0).toUpperCase() + s.slice(1) }
                    color: e.fg; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 2.5
                }
                Text { text: t.loc.toString(t.ahora, "MMMM yyyy"); color: e.fg2; font.family: e.sans; font.pixelSize: e.u * 0.9 }
            }
            Item {
                width: parent.width; height: e.u * 1.8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: { const s = t.loc.standaloneMonthName(t.mes); return s.charAt(0).toUpperCase() + s.slice(1) + (t.anio !== t.ahora.getFullYear() ? " " + t.anio : "") }
                    color: e.fg; font.family: e.sans; font.weight: Font.DemiBold; font.pixelSize: e.u * 0.95
                }
                Row {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    spacing: e.u * 0.3
                    Repeater {
                        model: [["‹", -1], ["›", 1]]
                        delegate: Rectangle {
                            required property var modelData
                            width: e.u * 1.7; height: width; radius: width / 2
                            color: mf.containsMouse ? e.sup3 : "transparent"
                            Text { anchors.centerIn: parent; text: parent.modelData[0]; color: e.fg2; font.pixelSize: e.u * 1.1 }
                            MouseArea { id: mf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.moverMes(parent.modelData[1]) }
                        }
                    }
                }
            }
            Grid {
                id: cal
                columns: 7
                width: parent.width
                readonly property real celda: width / 7
                Repeater {
                    model: ["L", "M", "M", "J", "V", "S", "D"]
                    delegate: Text {
                        required property string modelData
                        width: cal.celda; horizontalAlignment: Text.AlignHCenter
                        text: modelData; color: e.fg3; font.family: e.mono; font.pixelSize: e.u * 0.68
                        bottomPadding: e.u * 0.3
                    }
                }
                Repeater {
                    model: 42
                    delegate: Item {
                        id: c
                        required property int index
                        readonly property int primero: (new Date(t.anio, t.mes, 1).getDay() + 6) % 7
                        readonly property int dia: index - primero + 1
                        readonly property int dias: new Date(t.anio, t.mes + 1, 0).getDate()
                        readonly property bool valido: dia >= 1 && dia <= dias
                        readonly property bool hoy: valido && dia === t.ahora.getDate() && t.mes === t.ahora.getMonth() && t.anio === t.ahora.getFullYear()
                        readonly property bool festivo: valido && t.esFestivo(t.anio, t.mes, dia)
                        visible: index < 35 || (primero + dias > 35)
                        width: cal.celda; height: e.u * 2
                        Rectangle {
                            anchors.centerIn: parent
                            width: e.u * 1.85; height: width; radius: width / 2
                            color: c.hoy ? e.fg : (mc.containsMouse && c.valido ? e.sup3 : "transparent")
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: c.valido
                            text: c.dia
                            color: c.hoy ? "#0b0b0c" : c.festivo ? e.fg : e.fg2
                            font.family: e.sans; font.pixelSize: e.u * 0.85; font.weight: c.hoy ? Font.Bold : Font.Normal
                            font.features: { "tnum": 1 }
                        }
                        Rectangle {
                            visible: c.festivo && !c.hoy
                            width: e.u * 0.28; height: width; radius: width / 2
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: e.u * 0.05
                            color: e.fg
                        }
                        MouseArea { id: mc; anchors.fill: parent; hoverEnabled: true }
                    }
                }
            }
            Rectangle { width: parent.width; height: 1; color: e.linea }
            Titulo { text: "PRÓXIMOS FESTIVOS" }
            Repeater {
                model: t.proximos()
                delegate: Row {
                    required property var modelData
                    spacing: e.u * 0.6
                    Text { width: e.u * 3.6; text: t.loc.toString(modelData.fecha, "d MMM").replace(".", ""); color: e.fg3; font.family: e.mono; font.pixelSize: e.u * 0.75 }
                    Text { text: modelData.n; color: e.fg; font.family: e.sans; font.pixelSize: e.u * 0.85 }
                }
            }
            Item { width: 1; height: e.u * 0.2 }
        }
    }
}
