import QtQuick
import org.kde.plasma.plasma5support as P5

// Pilas del mouse, el teclado y lo que esté conectado por Bluetooth.
// Lee el JSON que escribe el servicio zerofuann-bateria (~/.local/share/zerofuann-bateria).
Item {
    id: pilas
    property real u: 19.2
    Estilo { id: e }

    property var filas: []
    readonly property string comando: "cat \"$XDG_RUNTIME_DIR/zerofuann-bateria.json\""

    function hace(t) {
        const m = Math.round((Date.now() / 1000 - t) / 60);
        if (m < 90) return "";                       // reciente: no se dice nada
        return m < 60 * 24 ? "hace " + Math.round(m / 60) + " h" : "hace días";
    }

    P5.DataSource {
        id: ds
        engine: "executable"
        onNewData: (fuente, datos) => {
            disconnectSource(fuente);
            try {
                const j = JSON.parse(datos["stdout"]);
                const f = [];
                const agrega = (nombre, d) => f.push({
                    nombre: nombre,
                    pct: d && d.pct !== null && d.pct !== undefined ? d.pct : -1,
                    nota: !d ? "sin señal" : d.cargando ? (d.lleno || d.pct >= 100 ? "lleno" : "cargando")
                                                     : (d.t ? pilas.hace(d.t) : "")
                });
                agrega("mouse", j.mouse);
                agrega("teclado", j.teclado);
                for (const b of (j.bluetooth || []))
                    agrega(b.nombre.length > 9 ? b.nombre.slice(0, 9) : b.nombre, { pct: b.pct, cargando: false });
                pilas.filas = f;
            } catch (err) {}
        }
    }
    Timer { interval: 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ds.connectSource(pilas.comando) }

    width: u * 22
    height: col.height

    Column {
        id: col
        width: parent.width
        spacing: pilas.u * 0.55

        Text { text: "PILAS"; color: e.fg3; font.family: e.mono; font.pixelSize: pilas.u * 0.85; font.letterSpacing: pilas.u * 0.1 }

        Repeater {
            model: pilas.filas
            Row {
                id: fila
                required property var modelData
                readonly property bool baja: modelData.pct >= 0 && modelData.pct <= 15 && modelData.nota !== "cargando"
                spacing: pilas.u * 0.8
                height: pilas.u * 1.5

                Text {
                    width: pilas.u * 5.4
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.nombre
                    color: e.fg2; font.family: e.mono; font.pixelSize: pilas.u * 1
                }
                // 10 bloques, estilo terminal
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: pilas.u * 0.18
                    Repeater {
                        model: 10
                        Rectangle {
                            required property int index
                            width: pilas.u * 0.55; height: pilas.u * 1.05
                            radius: pilas.u * 0.08
                            color: modelData.pct >= 0 && index < Math.max(1, Math.round(modelData.pct / 10)) ? e.fg : Qt.rgba(1, 1, 1, 0.12)
                        }
                    }
                }
                Text {
                    width: pilas.u * 3.2
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.pct >= 0 ? modelData.pct + "%" : "--"
                    color: e.fg; font.family: e.mono; font.weight: Font.Medium; font.pixelSize: pilas.u * 1.1
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: fila.baja ? "cárgalo" : modelData.nota
                    color: fila.baja ? e.fg : e.fg3
                    font.family: e.mono; font.pixelSize: pilas.u * 0.85
                    SequentialAnimation on opacity {
                        running: fila.baja
                        alwaysRunToEnd: true
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 900 }
                        NumberAnimation { to: 1; duration: 900 }
                    }
                }
            }
        }
    }
}
