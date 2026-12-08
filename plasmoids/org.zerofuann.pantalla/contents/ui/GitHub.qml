import QtQuick
import org.kde.plasma.plasma5support as P5

// Contribuciones de GitHub (ZeroFuann-FS) de las últimas 20 semanas.
// Usa `gh api graphql` con la sesión que ya tiene gh; se actualiza cada 30 min.
Item {
    id: git
    property real u: 19.2
    Estilo { id: e }

    readonly property int semanas: 20
    property var celdas: []      // [{ nivel 0-4, futuro }]
    property int total: 0
    property int racha: 0
    property bool listo: false

    readonly property string comando: "/usr/bin/gh api graphql -f query='query{viewer{contributionsCollection{contributionCalendar{weeks{contributionDays{date contributionCount contributionLevel}}}}}}'"

    P5.DataSource {
        id: ds
        engine: "executable"
        onNewData: (fuente, datos) => {
            disconnectSource(fuente);
            try {
                const semanas = JSON.parse(datos["stdout"]).data.viewer.contributionsCollection.contributionCalendar.weeks.slice(-git.semanas);
                const niveles = { NONE: 0, FIRST_QUARTILE: 1, SECOND_QUARTILE: 2, THIRD_QUARTILE: 3, FOURTH_QUARTILE: 4 };
                const c = [], dias = [];
                let total = 0;
                for (const s of semanas) {
                    for (let d = 0; d < 7; d++) {
                        const dia = s.contributionDays[d];
                        if (!dia) { c.push({ nivel: 0, futuro: true }); continue; }
                        c.push({ nivel: niveles[dia.contributionLevel] ?? 0, futuro: false });
                        total += dia.contributionCount;
                        dias.push(dia.contributionCount);
                    }
                }
                // racha: días seguidos con algo, contando desde hoy (o ayer si hoy va en 0)
                let i = dias.length - 1, r = 0;
                if (i >= 0 && dias[i] === 0) i--;
                while (i >= 0 && dias[i] > 0) { r++; i--; }
                git.celdas = c; git.total = total; git.racha = r; git.listo = true;
            } catch (err) {}
        }
    }
    Timer {
        interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: ds.connectSource(git.comando)
    }

    Column {
        anchors.fill: parent
        anchors.topMargin: git.u * 1.6
        spacing: git.u * 1

        Text { text: "GITHUB · ZEROFUANN-FS"; color: e.fg3; font.family: e.mono; font.pixelSize: git.u * 0.85; font.letterSpacing: git.u * 0.1 }

        Grid {
            id: grid
            rows: 7
            flow: Grid.TopToBottom
            spacing: git.u * 0.3
            readonly property real lado: Math.min((git.u * 9.6 - spacing * 6) / 7, (parent.width - spacing * (git.semanas - 1)) / git.semanas)
            Repeater {
                model: git.listo ? git.celdas : git.semanas * 7
                Rectangle {
                    required property var modelData
                    readonly property int nivel: git.listo ? modelData.nivel : 0
                    width: grid.lado; height: grid.lado
                    radius: git.u * 0.25
                    visible: !(git.listo && modelData.futuro)
                    color: Qt.rgba(1, 1, 1, [0.063, 0.19, 0.38, 0.66, 1][nivel])
                }
            }
        }

        Item {
            width: grid.width
            height: pie1.height
            Text {
                id: pie1
                textFormat: Text.StyledText
                text: git.listo ? "<font color='#f2f2f2'>" + git.total + "</font> contribuciones en " + git.semanas + " semanas" : "cargando…"
                color: e.fg3; font.family: e.mono; font.pixelSize: git.u * 0.85
            }
            Text {
                anchors.right: parent.right
                visible: git.listo
                textFormat: Text.StyledText
                text: "racha <font color='#f2f2f2'>" + git.racha + "</font> " + (git.racha === 1 ? "día" : "días")
                color: e.fg3; font.family: e.mono; font.pixelSize: git.u * 0.85
            }
        }
    }
}
