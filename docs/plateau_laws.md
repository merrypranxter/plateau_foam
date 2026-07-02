# Plateau's Laws & the Kelvin Problem

Joseph Plateau (1801–1883) spent years staring at soap films — long after
losing his eyesight, reportedly from staring at the sun for a vision
experiment — and distilled every dry foam ever poured into four laws.
Jean Taylor proved them rigorously in 1976 using geometric measure theory.

## The Laws

1. **Films are smooth surfaces.** Each soap film is a piece of a smooth
   surface, unbroken away from its borders.
2. **Constant mean curvature.** Every film has constant mean curvature *H*,
   fixed by the pressure difference across it (Young–Laplace):

   ```
   Δp = 4γH        (γ = surface tension; factor 4 because a film has two sides)
   ```

   Equal pressures → *H* = 0 (a minimal surface, not necessarily flat).
   Unequal pressures → the film bows toward the lower-pressure cell.
   **This is why flat films are wrong** unless both neighbours are at
   exactly equal pressure.
3. **Films meet in threes.** Films always meet along edges — *Plateau
   borders* — three at a time, at exactly **120°**. Never two, never four.
4. **Borders meet in fours.** Plateau borders meet at vertices four at a
   time, at the tetrahedral angle **arccos(−1/3) ≈ 109.47°**.

Any foam violating these is unstable and instantly rearranges (a *T1
topological event*).

## Wet vs dry

- **Dry foam** (liquid fraction ≲ 1%): films are near-zero-thickness,
  Plateau borders are slender concave-triangle channels. The laws above
  hold sharply.
- **Wet foam** (liquid fraction ≳ 10%): borders swell, cells round off,
  and at ~36% liquid the foam "melts" into a sphere packing — the dual
  structure (see the sibling repo `sphere_packing`).

## The Kelvin problem

*Partition space into equal-volume cells with the least surface area.*

- **1887 — Kelvin:** the truncated octahedron (14 faces: 8 hexagons,
  6 squares, gently curved), one cell type tiling on the BCC lattice.
  Believed optimal.
- **1993 — Weaire & Phelan:** a two-cell-type structure on the A15 lattice
  (2 pyritohedral dodecahedra + 6 tetrakaidecahedra per unit cell,
  relaxed to curved films in Surface Evolver) with **≈0.3% less area**.
  106 years of conjecture gone.
- **Today:** Weaire–Phelan is the best known. It is *not* proven optimal —
  the Kelvin problem is still open.

The structure exists outside mathematics: clathrate hydrates and some
intermetallics crystallise on A15; the Beijing 2008 "Water Cube" wears a
sliced Weaire–Phelan foam as its skin; trabecular bone and cork are its
messy biological cousins.

## How this repo maps onto the physics

| Physics | Where |
| --- | --- |
| A15 → flat Voronoi partition | `python/weaire_phelan_lattice.py` |
| Film relaxation, CMC surfaces | `evolver/bubble.fe`, `evolver/double_bubble.fe` |
| Curved films via weighted Voronoi | `shaders/weaire_phelan.glsl` |
| Kelvin vs Weaire–Phelan | `shaders/kelvin_vs_wp.glsl` |
| 120° borders, wet↔dry | `shaders/foam_2d.glsl`, `demo/index.html` |
| Equal-volume relaxation | `python/voronoi_relax.py` |
