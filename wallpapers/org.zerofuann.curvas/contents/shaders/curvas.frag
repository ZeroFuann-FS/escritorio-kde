#version 440
// Curvas de nivel que fluyen (fondo animado ZeroFuann, 8 dic 2026).
// Ruido de valor con 3 octavas + deformación que cambia con el tiempo; cada 0.04 una curva
// de 1 px (cada cuarta, más marcada). Fondo: degradado radial #1e1e20 → #0c0c0d y grano fijo.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float tiempo;
    float ancho;
    float alto;
    float brillo;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
    return ruido(p) * 0.6 + ruido(p * 2.1 + 5.0) * 0.28 + ruido(p * 4.3 + 1.0) * 0.12;
}

void main() {
    vec2 px = qt_TexCoord0 * vec2(ancho, alto);
    vec2 p = px / ancho * 5.1;
    float t = tiempo;

    // deformación suave que cambia con el tiempo: las curvas "fluyen"
    vec2 w = vec2(fbm(p * 0.7 + vec2(t * 0.045, -t * 0.03)), fbm(p * 0.7 + vec2(3.1 - t * 0.035, 7.4 + t * 0.04)));
    float v = fbm(p + (w - 0.5) * 1.6 + vec2(t * 0.012, t * 0.008));

    // curvas: distancia al nivel más cercano medida en pixeles
    float f = v / 0.04;
    float d = abs(fract(f + 0.5) - 0.5) / max(fwidth(f), 1e-4);
    float linea = 1.0 - smoothstep(0.35, 1.25, d);
    float fuerte = (mod(floor(f + 0.5), 4.0) < 0.5) ? 1.0 : 0.0;
    float a = linea * mix(0.06, 0.15, fuerte) * brillo;

    // fondo
    vec2 c = vec2(ancho * 0.85, alto * 1.05);
    float k = clamp(length(px - c) / (ancho * 0.9), 0.0, 1.0);
    vec3 fondo = mix(vec3(0.118, 0.118, 0.125), vec3(0.047, 0.047, 0.051), k);
    float grano = (hash(floor(px)) - 0.5) * 0.035;

    vec3 col = fondo + vec3(a) + vec3(grano);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
