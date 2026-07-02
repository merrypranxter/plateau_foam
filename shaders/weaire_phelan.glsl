// ============================================================================
// weaire_phelan.glsl — raymarched Weaire-Phelan foam (Shadertoy-style)
//
// Paste into https://www.shadertoy.com (Image tab). Mouse drag orbits.
//
// How it works
// ------------
// The Weaire-Phelan partition is the Voronoi diagram of the A15 lattice
// (the site arrangement of beta-tungsten / Cr3Si): per cubic unit cell,
//   2 "dodecahedral" sites  -> pyritohedra (12 pentagonal faces)
//   6 "tetrakaidecahedral" sites -> 14-hedra (12 pentagons + 2 hexagons)
// A plain Voronoi gives FLAT films. Flat films are wrong — real soap films
// carry a pressure difference across them and curve (Young-Laplace:
// dp = 4*gamma*H). We approximate that by an additively weighted Voronoi:
// giving the dodecahedral sites a slightly different weight bows every
// 12/14 interface into a curved sheet, exactly the sense in which the
// higher-pressure dodecahedra bulge into their 14-hedral neighbours.
//
// Distance field:  F1, F2, F3 = three smallest weighted site distances.
//   film surface   d = (F2 - F1) / 2      (zero on the wall between cells)
//   Plateau border        where F3 - F1 is also small (3 films meet, 120 deg)
//
// The camera flies INSIDE the foam — a space-filling partition has no
// outside. For an orbitable sliced-specimen view, see demo/index.html.
// ============================================================================

#define FILM_THICKNESS 0.012   // dry foam ~0.005, wet foam ~0.05
#define CURVATURE      0.045   // weight offset on dodecahedral sites (0 = flat)
#define SHOW_BORDERS   1       // highlight Plateau borders
#define MAX_STEPS      140
#define MAX_DIST       12.0

// A15 sites, unit cell [0,1)^3.  w component: 1 = dodecahedron, 0 = 14-hedron.
const vec4 A15[8] = vec4[8](
    vec4(0.00, 0.00, 0.00, 1.0),
    vec4(0.50, 0.50, 0.50, 1.0),
    vec4(0.25, 0.00, 0.50, 0.0),
    vec4(0.75, 0.00, 0.50, 0.0),
    vec4(0.50, 0.25, 0.00, 0.0),
    vec4(0.50, 0.75, 0.00, 0.0),
    vec4(0.00, 0.50, 0.25, 0.0),
    vec4(0.00, 0.50, 0.75, 0.0)
);

// Weighted Voronoi: returns (F1, F2, F3, type-of-nearest).
vec4 foamField(vec3 p) {
    vec3 base = floor(p);
    float f1 = 1e9, f2 = 1e9, f3 = 1e9, id = 0.0;
    for (int x = -1; x <= 1; x++)
    for (int y = -1; y <= 1; y++)
    for (int z = -1; z <= 1; z++) {
        vec3 cell = base + vec3(x, y, z);
        for (int i = 0; i < 8; i++) {
            vec3 site = cell + A15[i].xyz;
            // Additive weight -> curved (hyperboloidal) interfaces.
            float d = length(p - site) - A15[i].w * CURVATURE;
            if (d < f1)      { f3 = f2; f2 = f1; f1 = d; id = A15[i].w; }
            else if (d < f2) { f3 = f2; f2 = d; }
            else if (d < f3) { f3 = d; }
        }
    }
    return vec4(f1, f2, f3, id);
}

// SDF of the film network: thin shell around every cell wall.
float map(vec3 p) {
    vec4 f = foamField(p);
    float wall = (f.y - f.x) * 0.5;          // distance to nearest film
    return wall - FILM_THICKNESS;             // negative inside a film
}

vec3 calcNormal(vec3 p) {
    const vec2 e = vec2(0.002, 0.0);
    return normalize(vec3(
        map(p + e.xyy) - map(p - e.xyy),
        map(p + e.yxy) - map(p - e.yxy),
        map(p + e.yyx) - map(p - e.yyx)));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;

    // Orbit camera
    vec2 m = iMouse.z > 0.0 ? iMouse.xy / iResolution.xy : vec2(0.32, 0.42);
    float yaw = 6.2831 * m.x + 0.1 * iTime, pitch = 2.4 * (m.y - 0.5);
    vec3 ro = 3.2 * vec3(cos(pitch) * cos(yaw), sin(pitch), cos(pitch) * sin(yaw));
    vec3 ww = normalize(-ro);
    vec3 uu = normalize(cross(ww, vec3(0, 1, 0)));
    vec3 vv = cross(uu, ww);
    vec3 rd = normalize(uv.x * uu + uv.y * vv + 1.7 * ww);
    ro += 0.5;  // look at the middle of a unit cell

    // Raymarch
    float t = 0.0; bool hit = false;
    for (int i = 0; i < MAX_STEPS; i++) {
        float d = map(ro + t * rd);
        if (d < 0.001) { hit = true; break; }
        t += d * 0.8;                        // soften: field is not exact SDF
        if (t > MAX_DIST) break;
    }

    vec3 col = mix(vec3(0.03, 0.04, 0.07), vec3(0.10, 0.12, 0.18), uv.y * 0.5 + 0.5);
    if (hit) {
        vec3 p = ro + t * rd;
        vec4 f = foamField(p);
        vec3 n = calcNormal(p);
        vec3 l = normalize(vec3(0.6, 0.9, 0.3));

        // Cell identity: warm = dodecahedra (higher pressure), cool = 14-hedra
        vec3 cellCol = mix(vec3(0.35, 0.55, 0.75), vec3(0.85, 0.55, 0.30), f.w);

        float dif = max(dot(n, l), 0.0);
        float fre = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);   // soap-film sheen
        col = cellCol * (0.15 + 0.85 * dif) + fre * vec3(0.9, 0.95, 1.0) * 0.6;

        // Iridescence: thin-film interference tint by view angle
        col += 0.15 * cos(vec3(0.0, 2.1, 4.2) + 14.0 * fre);

#if SHOW_BORDERS
        // Plateau border: third cell nearly as close as the first two
        float border = 1.0 - smoothstep(0.0, 0.06, f.z - f.x);
        col = mix(col, vec3(1.0, 0.95, 0.8), 0.7 * border);
#endif
        col *= exp(-0.12 * t);               // depth fade
    }

    fragColor = vec4(pow(col, vec3(0.4545)), 1.0);
}
