import QtQuick

// Barra de avance ondulada (M3): onda hasta el progreso, línea tenue después y bolita.
Canvas {
    id: onda
    property real progreso: 0
    property bool animando: false
    property real fase: 0

    onProgresoChanged: requestPaint()
    onWidthChanged: requestPaint()
    Timer {
        interval: 33; repeat: true; running: onda.animando
        onTriggered: { onda.fase += 0.12; onda.requestPaint() }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const w = width, h = height, m = h / 2, xp = Math.max(0, Math.min(w, w * progreso));
        const grosor = h * 0.19, amp = h * 0.25, largo = h * 1.2;
        ctx.lineCap = "round";
        ctx.lineWidth = grosor;
        // resto
        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.19);
        ctx.beginPath(); ctx.moveTo(Math.min(w, xp + h * 0.5), m); ctx.lineTo(w, m); ctx.stroke();
        // onda
        ctx.strokeStyle = "#f2f2f2";
        ctx.beginPath();
        for (let x = 0; x <= xp; x += 2) {
            const y = m + Math.sin(x / largo * Math.PI + fase) * (animando ? amp : amp * 0.25);
            if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
        }
        ctx.stroke();
        // bolita
        ctx.fillStyle = "#f2f2f2";
        ctx.beginPath(); ctx.arc(xp, m, h * 0.31, 0, Math.PI * 2); ctx.fill();
    }
}
