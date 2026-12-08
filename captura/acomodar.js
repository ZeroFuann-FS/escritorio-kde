// Script de KWin (se carga ANTES de abrir la interfaz): en cuanto aparece una ventana
// «Captura ZeroFuann · <monitor>», la manda a ese monitor a pantalla completa.
function acomodar(w) {
    const t = w.caption || "";
    if (!t.startsWith("Captura ZeroFuann · ")) return;
    const salida = workspace.screens.find(s => s.name === t.split(" · ")[1]);
    if (!salida) return;
    workspace.sendClientToScreen(w, salida);
    w.fullScreen = true;
    w.keepAbove = true;
}
workspace.windowAdded.connect(w => { acomodar(w); w.captionChanged.connect(() => acomodar(w)); });
for (const w of workspace.windowList()) acomodar(w);
