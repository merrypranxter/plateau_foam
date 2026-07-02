# plateau_foam

> Weaire-Phelan foam: the most efficient way to fill space with bubbles.

## What This Is

Lord Kelvin (1887) asked: what shape partitions space into equal-volume cells with minimal surface area? He proposed the **truncated octahedron** (14 faces). For 106 years, this was believed optimal.

In 1993, Weaire & Phelan found a better structure using two different cell shapes:
- **12-sided dodecahedra** (irregular pentagonal faces)
- **14-sided polyhedra** (2 hexagons + 12 pentagons)

This structure has 0.3% less surface area than Kelvin's. It appears in:
- **Real foams** — soap bubbles, beer head
- **Bone structure** — trabecular bone is a foam
- **Cork** — cellular structure
- **Metallic foams** — lightweight engineering materials

## Weaire-Phelan Structure

The unit cell contains 8 cells:
- 2 dodecahedra (12 faces)
- 6 14-hedra (14 faces)

All faces are slightly curved (constant mean curvature surfaces) to equalize pressure.

## Parameters

- `cell_type` — Kelvin / Weaire-Phelan / random foam
- `surface_tension` — affects face curvature
- `equal_volume` — enforce uniform cell size
- `show_films` — render thin soap films
- `show_edges` — highlight Plateau borders (where 3 films meet)
- `wet_vs_dry` — wet foam (thick films) vs dry foam (thin films)

## Visual Approaches

### 1. Ray-Marching SDF
Approximate the foam structure with SDF and ray-march.

### 2. Voronoi Foam
Generate Voronoi from random seeds, then relax for equal volume.

### 3. Surface Evolver
Simulate soap films using surface tension minimization.

## Repository Layout

```
shaders/
  weaire_phelan.glsl     raymarched WP foam (Shadertoy-ready): A15 weighted
                         Voronoi, curved films, Plateau border highlighting
  kelvin_vs_wp.glsl      split-screen rematch: Kelvin (BCC) vs Weaire-Phelan
  foam_2d.glsl           2D soap froth: 120° junctions, wet ↔ dry morph
python/
  weaire_phelan_lattice.py  builds the A15 Voronoi partition and *verifies*
                            the 12/14 face counts and cell volumes (scipy)
  voronoi_relax.py          Lloyd relaxation of a random froth toward
                            equal-area cells, with before/after plot
evolver/
  bubble.fe              Surface Evolver starter: cube → sphere under
                         surface tension + volume constraint
  double_bubble.fe       two unequal bubbles: the internal film MUST curve
demo/
  index.html             interactive WebGL2 demo — cell_type, surface_tension,
                         wet_vs_dry, show_films, show_edges as live controls
docs/
  plateau_laws.md        the four laws, Young-Laplace, and the Kelvin problem
.github/agents/
  plateau-foam.md        the Foam Sculptor custom agent definition
```

### Quick start

```bash
# verify the structure really is 2 dodecahedra + 6 fourteen-hedra
pip install numpy scipy
python python/weaire_phelan_lattice.py

# relax a random froth toward equal volumes
python python/voronoi_relax.py --plot relax.png

# see it: paste shaders/weaire_phelan.glsl into shadertoy.com,
# or open demo/index.html in a browser (no build step)
```

## Related

- `sphere_packing` — dual relationship
- `voronoi_systems` — shared Voronoi foundations

---

*Kelvin was wrong for 106 years. The universe is subtler than we thought.*
