// ============================================================================
// foam_2d.glsl — 2D soap froth cross-section (Shadertoy-style)
//
// A flat foam obeys Plateau's laws in 2D: films meet in threes at exactly
// 120 degrees, and each film is a circular arc (constant curvature) whose
// bow is set by the pressure difference between its two cells
// (Young-Laplace in 2D: dp = gamma * kappa).
//
// We build it from an additively weighted Voronoi diagram over jittered
// grid sites. Random per-cell weights = random cell pressures, so every
// film curves — smaller/higher-pressure cells bulge into their neighbours,
// which is also why real froths coarsen (von Neumann's law: cells with
// fewer than 6 sides shrink, more than 6 grow).
//
// Mouse X = wetness. Left: dry foam, films are thin lines fattening into
// Plateau borders only at junctions. Right: wet foam, borders flood until
// cells round off toward circles (the wet limit is a 2D sphere packing —
// see the sibling repo `sphere_packing`).
// ============================================================================

#define SCALE 5.0

vec2 hash2(vec2 p) {
    p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
    return fract(sin(p) * 43758.5453);
}

// Weighted Voronoi: x,y = F1,F2 ; z = F3 ; w = cell id hash
vec4 froth(vec2 p) {
    vec2 base = floor(p);
    float f1 = 1e9, f2 = 1e9, f3 = 1e9, id = 0.0;
    for (int x = -2; x <= 2; x++)
    for (int y = -2; y <= 2; y++) {
        vec2 cell = base + vec2(x, y);
        vec2 h = hash2(cell);
        vec2 site = cell + 0.5 + 0.35 * (h - 0.5) * 2.0;   // jittered grid
        float w = 0.18 * (h.x - 0.5);                       // cell "pressure"
        float d = length(p - site) - w;                     // curved interfaces
        if (d < f1)      { f3 = f2; f2 = f1; f1 = d; id = h.y; }
        else if (d < f2) { f3 = f2; f2 = d; }
        else if (d < f3) { f3 = d; }
    }
    return vec4(f1, f2, f3, id);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 p = SCALE * (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    p += 0.15 * iTime;                                      // slow drift

    float wet = iMouse.z > 0.0 ? iMouse.x / iResolution.x
                               : 0.5 + 0.45 * sin(0.3 * iTime);

    vec4 f = froth(p);
    float film   = (f.y - f.x) * 0.5;    // distance to nearest film
    float triple = (f.z - f.x) * 0.5;    // distance to nearest junction

    // Dry foam: hairline films. Wet foam: liquid floods the borders.
    float filmW   = mix(0.008, 0.10, wet);
    float borderW = mix(0.05,  0.30, wet);

    float inFilm   = 1.0 - smoothstep(filmW, filmW + 0.01, film);
    float inBorder = 1.0 - smoothstep(borderW, borderW + 0.02, triple);

    // Gas cells: pastel per-cell tint, shaded brighter near the centre
    vec3 gas = 0.75 + 0.25 * cos(6.2831 * f.w + vec3(0.0, 1.4, 2.8));
    gas *= 0.85 + 0.15 * smoothstep(0.0, 0.4, film);

    // Liquid phase (films + Plateau borders)
    vec3 liquid = vec3(0.06, 0.10, 0.16);
    liquid += 0.25 * vec3(0.4, 0.7, 1.0) * (1.0 - smoothstep(0.0, 0.03, film)); // film glint

    vec3 col = gas;
    col = mix(col, liquid, max(inFilm, inBorder));

    // Highlight the Plateau borders themselves — three films, 120 degrees
    float junctionGlow = (1.0 - smoothstep(0.0, 0.12, triple)) * (1.0 - wet);
    col += junctionGlow * vec3(0.9, 0.8, 0.5) * 0.35;

    fragColor = vec4(col, 1.0);
}
