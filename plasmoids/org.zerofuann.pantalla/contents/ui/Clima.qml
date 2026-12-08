import QtQuick

// Clima de Misantla (Open-Meteo, sin clave): grados grandes, estado y 4 días.
Item {
    id: clima
    property real u: 19.2
    Estilo { id: e }

    readonly property string ciudad: "Misantla"
    readonly property real latitud: 19.9325
    readonly property real longitud: -96.8508
    property var actual: null
    property var dias: []

    function estado(c) {
        if (c === 0) return "despejado";
        if (c <= 2) return "casi despejado";
        if (c === 3) return "nublado";
        if (c <= 48) return "niebla";
        if (c <= 57) return "llovizna";
        if (c <= 67) return "lluvia";
        if (c <= 77) return "nieve";
        if (c <= 82) return "chubascos";
        if (c <= 86) return "nieve";
        return "tormenta";
    }

    function pedir() {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200) return;
            try {
                const d = JSON.parse(xhr.responseText);
                clima.actual = {
                    temp: Math.round(d.current.temperature_2m), codigo: d.current.weather_code,
                    max: Math.round(d.daily.temperature_2m_max[0]), min: Math.round(d.daily.temperature_2m_min[0])
                };
                const loc = Qt.locale("es_MX"), lista = [];
                for (let i = 1; i <= 4; i++) {
                    const f = new Date(d.daily.time[i] + "T12:00:00");
                    lista.push({ nombre: loc.toString(f, "ddd").replace(".", "").toLowerCase(),
                                 max: Math.round(d.daily.temperature_2m_max[i]) });
                }
                clima.dias = lista;
            } catch (err) {}
        };
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + latitud + "&longitude=" + longitud
                 + "&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min"
                 + "&forecast_days=5&timezone=auto");
        xhr.send();
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: clima.pedir() }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: clima.u * 1.6

        Text { text: "CLIMA"; color: e.fg3; font.family: e.mono; font.pixelSize: clima.u * 0.85; font.letterSpacing: clima.u * 0.1 }
        Text {
            topPadding: clima.u * 0.3
            lineHeight: 0.82
            text: clima.actual ? clima.actual.temp + "°" : "--°"
            color: e.fg; font.family: e.mono; font.weight: Font.Medium; font.pixelSize: clima.u * 5.2
            font.letterSpacing: -clima.u * 0.2
        }
        Text {
            topPadding: clima.u * 0.4
            bottomPadding: clima.u * 0.9
            width: parent.width
            elide: Text.ElideRight
            text: clima.ciudad + (clima.actual ? " · " + clima.estado(clima.actual.codigo) + " · máx " + clima.actual.max + "° mín " + clima.actual.min + "°" : "")
            color: e.fg2; font.family: e.mono; font.pixelSize: clima.u * 1
        }
        Row {
            width: parent.width
            Repeater {
                model: clima.dias
                Column {
                    required property var modelData
                    width: parent.width / 4
                    Text { text: modelData.nombre; color: e.fg2; font.family: e.mono; font.pixelSize: clima.u * 0.95 }
                    Text { text: modelData.max + "°"; color: e.fg; font.family: e.mono; font.weight: Font.Medium; font.pixelSize: clima.u * 1.35 }
                }
            }
        }
    }
}
