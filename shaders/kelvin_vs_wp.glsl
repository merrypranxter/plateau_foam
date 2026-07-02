// ============================================================================
// kelvin_vs_wp.glsl — the 106-year rematch, split screen (Shadertoy-style)
//
// LEFT : Kelvin (1887). Voronoi of the BCC lattice = truncated octahedra,
//        one cell shape, 14 faces (8 hexagons + 6 squares). Believed optimal
//        for the equal-volume / minimal-area partition for 106 years.
// RIGHT: Weaire & Phelan (1993). Voronoi of the A15 lattice = 2 dodecahedra
//        + 6 tetrakaidecahedra per unit cell. After relaxing to curved,
//        constant-mean-curvature films: ~0.3% less area. Kelvin loses.
//
// Both sides here are drawn as *film networks* (walls between cells), with
// weighted sites so the films curve slightly — flat films are wrong.
// Drag the mouse to move the dividing line.
// ============================================================================

#define FILM 0.014
#define CURV 0.04

// BCC sites (Kelvin), unit cell [0,1)^3
const vec3 BCC[2] = vec3[2](vec3(0.0), vec3(0.5));

// A15 sites (Weaire-Phelan); w: 1 = dodecahedral site
const vec4 A15[8] = vec4[8](
    vec4(0.00, 0.00, 0.00, 1.0), vec4(0.50, 0.50, 0.50, 1.0),
    vec4(0.25, 0.00, 0.50, 0.0), vec4(0.75, 0.00, 0.50, 0.0),
    vec4(0.50, 0.25, 0.00, 0.0), vec4(0.50, 0.75, 0.00, 0.0),
    vec4(0.00, 0.50, 0.25, 0.0), vec4(0.00, 0.50, 0.75, 0.0)
);

// mode 0 = Kelvin, 1 = Weaire-Phelan. Returns (F1, F2, F3, nearest type).
vec4 field(vec3 p, int mode) {
    vec3 base = floor(p);
    float f1 = 1e9, f2 = 1e9, f3 = 1e9, id = 0.0;
    for (int x = -1; x <= 1; x++)
    for (int y = -1; y <= 1; y++)
    for (int z = -1; z <= 1; z++) {
        vec3 cell = base + vec3(x, y, z);
        int n = mode == 0 ? 2 : 8;
        for (int i = 0; i < n; i++) {
            vec3 site; float w;
            if (mode == 0) { site = cell + BCC[i];     w = 0.0; }
            else           { site = cell + A15[i].xyz; w = A15[i].w; }
            float d = length(p - site) - w * CURV;
            if (d < f1)      { f3 = f2; f2 = f1; f1 = d; id = w; }
            else if (d < f2) { f3 = f2; f2 = d; }
            else if (d < f3) { f3 = d; }
        }
    }
    return vec4(f1, f2, f3, id);
}

float map(vec3 p, int mode) {
    vec4 f = field(p, mode);
    return (f.y - f.x) * 0.5 - FILM;
}

vec3 calcNormal(vec3 p, int mode) {
    const vec2 e = vec2(0.002, 0.0);
    return normalize(vec3(
        map(p + e.xyy, mode) - map(p - e.xyy, mode),
        map(p + e.yxy, mode) - map(p - e.yxy, mode),
        map(p + e.yyx, mode) - map(p - e.yyx, mode)));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;
    float split = iMouse.z > 0.0 ? iMouse.x / iResolution.x : 0.5;
    int mode = fragCoord.x / iResolution.x < split ? 0 : 1;

    float yaw = 0.15 * iTime;
    vec3 ro = 3.0 * vec3(cos(yaw), 0.55, sin(yaw));
    vec3 ww = normalize(-ro);
    vec3 uu = normalize(cross(ww, vec3(0, 1, 0)));
    vec3 vv = cross(uu, ww);
    vec3 rd = normalize(uv.x * uu + uv.y * vv + 1.7 * ww);
    ro += 0.5;

    float t = 0.0; bool hit = false;
    for (int i = 0; i < 130; i++) {
        float d = map(ro + t * rd, mode);
        if (d < 0.001) { hit = true; break; }
        t += d * 0.8;
        if (t > 12.0) break;
    }

    vec3 col = vec3(0.03, 0.04, 0.07);
    if (hit) {
        vec3 p = ro + t * rd;
        vec4 f = field(p, mode);
        vec3 n = calcNormal(p, mode);
        float dif = max(dot(n, normalize(vec3(0.6, 0.9, 0.3))), 0.0);
        float fre = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);

        vec3 cellCol = mode == 0
            ? vec3(0.55, 0.60, 0.45)                              // Kelvin: uniform
            : mix(vec3(0.35, 0.55, 0.75), vec3(0.85, 0.55, 0.30), f.w);
        col = cellCol * (0.15 + 0.85 * dif) + 0.6 * fre * vec3(0.9, 0.95, 1.0);

        float border = 1.0 - smoothstep(0.0, 0.06, f.z - f.x);   // Plateau borders
        col = mix(col, vec3(1.0, 0.95, 0.8), 0.7 * border);
        col *= exp(-0.12 * t);
    }

    // dividing line
    col = mix(col, vec3(1.0), 1.0 - smoothstep(0.0, 0.003, abs(fragCoord.x / iResolution.x - split)));

    fragColor = vec4(pow(col, vec3(0.4545)), 1.0);
}
