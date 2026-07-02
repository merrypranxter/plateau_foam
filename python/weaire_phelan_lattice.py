#!/usr/bin/env python3
"""weaire_phelan_lattice.py — build and verify the Weaire-Phelan partition.

The Weaire-Phelan structure (before film relaxation) is the Voronoi diagram
of the A15 lattice — the site arrangement of beta-tungsten / Cr3Si. Per
cubic unit cell there are 8 sites:

    2 at (0,0,0), (1/2,1/2,1/2)                      -> pyritohedra (12 faces)
    6 at (1/4,0,1/2) (3/4,0,1/2) (1/2,1/4,0)
         (1/2,3/4,0) (0,1/2,1/4) (0,1/2,3/4)         -> 14-hedra (12+2 faces)

This script tiles the sites, computes the Voronoi diagram (with periodic
image padding so interior cells are correct), then verifies:

  * face counts   — you should see exactly 12s and 14s,
  * cell volumes  — dodecahedra come out slightly SMALLER than 14-hedra
                    in the flat Voronoi version.

That volume mismatch is the whole point: Weaire & Phelan took this flat
partition into Surface Evolver, enforced equal volumes, and let the films
relax to constant-mean-curvature surfaces. The curved result beats Kelvin's
truncated-octahedron partition by ~0.3% surface area. Flat films are wrong;
this script is the honest starting point, `evolver/` is the relaxation.

Usage:
    python weaire_phelan_lattice.py            # verify a 3x3x3 tiling
    python weaire_phelan_lattice.py --obj out.obj   # also export cell meshes

Requires: numpy, scipy.
"""

import argparse
import itertools

import numpy as np
from scipy.spatial import ConvexHull, Voronoi

# A15 unit-cell sites: (x, y, z, type) with type 0 = dodecahedral site.
A15_SITES = np.array([
    (0.00, 0.00, 0.00, 0),
    (0.50, 0.50, 0.50, 0),
    (0.25, 0.00, 0.50, 1),
    (0.75, 0.00, 0.50, 1),
    (0.50, 0.25, 0.00, 1),
    (0.50, 0.75, 0.00, 1),
    (0.00, 0.50, 0.25, 1),
    (0.00, 0.50, 0.75, 1),
])


def build_sites(n: int):
    """Tile the A15 unit cell n^3 times; return (points, types)."""
    offsets = np.array(list(itertools.product(range(n), repeat=3)), dtype=float)
    pts = (A15_SITES[None, :, :3] + offsets[:, None, :]).reshape(-1, 3)
    types = np.tile(A15_SITES[:, 3].astype(int), len(offsets))
    return pts, types


def periodic_pad(pts, n: int):
    """Surround the n^3 block with its 26 periodic images so that every
    original site's Voronoi cell is bounded and correct."""
    shifts = [s for s in itertools.product((-n, 0, n), repeat=3)
              if s != (0, 0, 0)]
    # originals first, so site i keeps index i in the padded array
    return np.vstack([pts] + [pts + np.asarray(s, dtype=float) for s in shifts])


def cell_geometry(vor: Voronoi, i: int):
    """Face count and volume of site i's Voronoi cell."""
    region = vor.regions[vor.point_region[i]]
    assert -1 not in region, "unbounded cell — increase padding"
    verts = vor.vertices[region]
    hull = ConvexHull(verts)
    # Face count = number of Voronoi ridges incident to this site.
    faces = int(np.sum((vor.ridge_points == i).any(axis=1)))
    return faces, hull.volume


def export_obj(vor: Voronoi, indices, types, path: str):
    """Write the Voronoi cells of `indices` as one OBJ (per-cell hulls)."""
    with open(path, "w") as f:
        f.write("# Weaire-Phelan flat Voronoi cells (A15 lattice)\n")
        vbase = 1
        for i in indices:
            region = vor.regions[vor.point_region[i]]
            assert -1 not in region, "unbounded cell — increase padding"
            verts = vor.vertices[region]
            hull = ConvexHull(verts)
            kind = "dodeca" if types[i] == 0 else "tetrakaideca"
            f.write(f"o cell_{i}_{kind}\n")
            for v in verts:
                f.write(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")
            for tri in hull.simplices:
                a, b, c = (int(t) + vbase for t in tri)
                f.write(f"f {a} {b} {c}\n")
            vbase += len(verts)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-n", type=int, default=3, help="unit cells per axis")
    ap.add_argument("--obj", metavar="PATH", help="export cells as OBJ")
    args = ap.parse_args()

    pts, types = build_sites(args.n)
    vor = Voronoi(periodic_pad(pts, args.n))

    face_counts = {0: [], 1: []}
    volumes = {0: [], 1: []}
    for i in range(len(pts)):
        faces, vol = cell_geometry(vor, i)
        face_counts[types[i]].append(faces)
        volumes[types[i]].append(vol)

    names = {0: "dodecahedra   ", 1: "14-hedra      "}
    print(f"A15 tiling: {args.n}^3 unit cells, {len(pts)} sites")
    for t in (0, 1):
        fc = sorted(set(face_counts[t]))
        v = np.array(volumes[t])
        print(f"  {names[t]} count={len(v):4d}  faces={fc}  "
              f"volume={v.mean():.6f} +/- {v.std():.2e}")

    v0, v1 = np.mean(volumes[0]), np.mean(volumes[1])
    print(f"  volume ratio dodeca/14-hedra = {v0 / v1:.5f}  "
          f"(<1: flat Voronoi is NOT equal-volume — that's Evolver's job)")

    if args.obj:
        export_obj(vor, range(len(pts)), types, args.obj)
        print(f"  wrote {args.obj}")


if __name__ == "__main__":
    main()
