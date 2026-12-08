.pragma library
// Íconos de trazo blanco de ZeroFuann (~/.local/share/zerofuann-iconos), como en la propuesta.
// Se busca por id de la app; si no hay uno propio, se deja el ícono normal de la app.
const BASE = "file://__HOME__/.local/share/zerofuann-iconos/";
const MAPA = [
    ["brave-hnpf", "chat"], ["whatsapp", "chat"], ["telegram", "chat"], ["discord", "chat"], ["vesktop", "chat"],
    ["brave", "globo"], ["firefox", "globo"], ["chrom", "globo"], ["browser", "globo"],
    ["kitty", "terminal"], ["konsole", "terminal"], ["terminal", "terminal"],
    ["dolphin", "carpeta"], ["filemanager", "carpeta"], ["nautilus", "carpeta"],
    ["visualstudio", "codigo"], ["vscode", "codigo"], ["code-oss", "codigo"], ["kate", "codigo"],
    ["spotify", "musica"], ["elisa", "musica"],
    ["systemsettings", "ajustes"], ["discover", "tienda"], ["steam", "control"], ["lutris", "control"],
    ["kdenlive", "video"], ["vlc", "video"], ["mpv", "video"], ["obs", "grabar"],
    ["onlyoffice", "documento"], ["okular", "documento"], ["kwrite", "documento"], ["libreoffice", "documento"],
    ["spectacle", "camara"], ["gwenview", "imagen"], ["gimp", "imagen"], ["krita", "imagen"],
    ["kdeconnect", "telefono"], ["vault", "escudo"]
];
function icono(id) {
    id = String(id || "").toLowerCase();
    // apps web de Brave (…-default) que no son WhatsApp: no son el navegador, se dejan con su ícono (en gris)
    if (id.indexOf("-default") >= 0 && id.indexOf("brave-hnpf") < 0) return "";
    for (let i = 0; i < MAPA.length; i++) if (id.indexOf(MAPA[i][0]) >= 0) return BASE + "zf-" + MAPA[i][1] + ".svg";
    return "";
}
