import QtQuick
import org.kde.ksysguard.sensors as Sensors

// CPU, GPU y RAM con porcentaje y gráfica chiquita de los últimos ~45 s;
// abajo temperatura del CPU y la red.
Item {
    id: sis
    property real u: 19.2
    Estilo { id: e }

    Sensors.Sensor { id: cpu;  sensorId: "cpu/all/usage";               updateRateLimit: 1500 }
    Sensors.Sensor { id: gpu;  sensorId: "gpu/gpu0/usage";              updateRateLimit: 1500 }
    Sensors.Sensor { id: ram;  sensorId: "memory/physical/usedPercent"; updateRateLimit: 1500 }
    Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature";  updateRateLimit: 3000 }
    Sensors.Sensor { id: baja; sensorId: "network/all/download";        updateRateLimit: 1500 }
    Sensors.Sensor { id: sube; sensorId: "network/all/upload";          updateRateLimit: 1500 }

    property var hCpu: []
    property var hGpu: []
    property var hRam: []
    function empuja(lista, v) { const n = lista.slice(-29); n.push(Number(v) || 0); return n; }
    Timer {
        interval: 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            sis.hCpu = sis.empuja(sis.hCpu, cpu.value);
            sis.hGpu = sis.empuja(sis.hGpu, gpu.value);
            sis.hRam = sis.empuja(sis.hRam, ram.value);
        }
    }
    function velocidad(bps) {
        const v = Number(bps) || 0;
        if (v >= 1048576) return (v / 1048576).toFixed(1) + " MB/s";
        if (v >= 1024) return Math.round(v / 1024) + " KB/s";
        return Math.round(v) + " B/s";
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: sis.u * 1

        Metrica { u: sis.u; titulo: "CPU"; valor: cpu.value ?? 0; historia: sis.hCpu; tinta: e.fg }
        Metrica { u: sis.u; titulo: "GPU"; valor: gpu.value ?? 0; historia: sis.hGpu; tinta: e.fg2 }
        Metrica { u: sis.u; titulo: "RAM"; valor: ram.value ?? 0; historia: sis.hRam; tinta: e.fg2 }
        Text {
            text: ((temp.value ?? 0) > 0 ? Math.round(temp.value) + " °C · " : "")
                  + "↓ " + sis.velocidad(baja.value) + "  ↑ " + sis.velocidad(sube.value)
            color: e.fg3; font.family: e.mono; font.pixelSize: sis.u * 0.9
        }
    }

    component Metrica: Item {
        id: m
        property string titulo
        property real valor
        property var historia: []
        property color tinta
        property real u: 19.2
        readonly property color c1: "#f2f2f2"
        readonly property color c2: "#a3a3a6"
        readonly property string fuente: "JetBrains Mono"
        width: parent.width
        height: m.u * 2.6
        onHistoriaChanged: graf.requestPaint()

        Text { width: m.u * 4.2; anchors.verticalCenter: parent.verticalCenter; text: m.titulo; color: m.c2; font.family: m.fuente; font.pixelSize: m.u * 1 }
        Text {
            x: m.u * 4.2; anchors.verticalCenter: parent.verticalCenter
            text: Math.round(m.valor) + "%"
            color: m.c1; font.family: m.fuente; font.weight: Font.Medium; font.pixelSize: m.u * 2
        }
        Canvas {
            id: graf
            x: m.u * 10.6
            width: parent.width - x
            height: m.u * 2.1
            anchors.verticalCenter: parent.verticalCenter
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const h = m.historia, n = 30;
                if (h.length < 2) return;
                ctx.strokeStyle = m.tinta;
                ctx.lineWidth = Math.max(1, m.u * 0.08);
                ctx.lineJoin = "round";
                ctx.beginPath();
                for (let i = 0; i < h.length; i++) {
                    const x = width * (i + n - h.length) / (n - 1);
                    const y = height - 1 - (height - 2) * Math.min(100, h[i]) / 100;
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.stroke();
            }
        }
    }
}
