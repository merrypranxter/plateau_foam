#!/usr/bin/env python3
"""voronoi_relax.py — Lloyd relaxation of a 2D Voronoi froth.

A freshly-poured foam is a Voronoi diagram of random nucleation sites:
wildly unequal cells. Real foams equalise by film motion; here we do the
computational analogue — Lloyd's algorithm — moving each site to the
centroid of its cell and recomputing. The cell-area variance drops fast,
the froth becomes near-hexagonal (2D Plateau: three films per vertex,
120 degrees), and edge lengths equalise.

Honesty note: Lloyd converges to a *centroidal* Voronoi tessellation,
which is only approximately equal-area. Exact equal-volume partitions
need weighted sites (power/Laguerre diagrams) — that's what the
`CURVATURE` weights in shaders/*.glsl and the volume constraints in
evolver/*.fe stand in for.

Boundary handling uses the mirror trick: reflecting all sites across the
four walls of the unit square makes every interior region bounded and
clips it to the square exactly.

Usage:
    python voronoi_relax.py                  # 64 cells, 40 iterations
    python voronoi_relax.py -n 128 -i 80 --plot relax.png

Requires: numpy, scipy; matplotlib only with --plot.
"""

import argparse

import numpy as np
from scipy.spatial import Voronoi


def mirror(points):
    """Reflect sites across the 4 walls of [0,1]^2. Interior cells of the
    combined set are exactly the wall-clipped cells of the originals."""
    p = points
    return np.vstack([
        p,
        p * [-1, 1],            # x = 0 wall
        p * [1, -1],            # y = 0 wall
        [2, 0] + p * [-1, 1],   # x = 1 wall
        [0, 2] + p * [1, -1],   # y = 1 wall
    ])


def order_convex(v):
    """Sort polygon vertices counterclockwise around their mean. scipy does
    not guarantee region vertex ordering; Voronoi cells are convex, so an
    angular sort always recovers the correct winding."""
    c = v.mean(axis=0)
    return v[np.argsort(np.arctan2(v[:, 1] - c[1], v[:, 0] - c[0]))]


def cell_polygons(points):
    """Bounded Voronoi polygon (as vertex array) for each original site."""
    vor = Voronoi(mirror(points))
    polys = []
    for i in range(len(points)):
        region = vor.regions[vor.point_region[i]]
        polys.append(order_convex(vor.vertices[region]))
    return polys


def polygon_area_centroid(v):
    """Shoelace area and centroid of polygon vertices v (in order)."""
    x, y = v[:, 0], v[:, 1]
    cross = x * np.roll(y, -1) - np.roll(x, -1) * y
    area = 0.5 * cross.sum()
    cx = ((x + np.roll(x, -1)) * cross).sum() / (6 * area)
    cy = ((y + np.roll(y, -1)) * cross).sum() / (6 * area)
    return abs(area), np.array([cx, cy])


def relax(points, iterations, report_every=5):
    for it in range(iterations + 1):
        polys = cell_polygons(points)
        areas, cents = zip(*(polygon_area_centroid(p) for p in polys))
        areas = np.array(areas)
        if it % report_every == 0 or it == iterations:
            cv = areas.std() / areas.mean()
            print(f"  iter {it:3d}   area CV = {cv:.4f}   "
                  f"min/max = {areas.min() / areas.max():.3f}")
        if it < iterations:
            points = np.clip(np.array(cents), 1e-6, 1 - 1e-6)
    return points, polys, areas


def plot(before, after, path):
    import matplotlib.pyplot as plt
    from matplotlib.collections import PolyCollection

    fig, axes = plt.subplots(1, 2, figsize=(11, 5.5))
    for ax, (title, polys, areas) in zip(axes, [before, after]):
        pc = PolyCollection(polys, array=areas, edgecolor="black",
                            linewidth=0.8, cmap="YlGnBu_r")
        ax.add_collection(pc)
        ax.set(xlim=(0, 1), ylim=(0, 1), title=title, aspect="equal")
        ax.set_xticks([]), ax.set_yticks([])
    fig.colorbar(pc, ax=axes, label="cell area", shrink=0.8)
    fig.savefig(path, dpi=150, bbox_inches="tight")
    print(f"  wrote {path}")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-n", type=int, default=64, help="number of cells")
    ap.add_argument("-i", type=int, default=40, help="Lloyd iterations")
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--plot", metavar="PNG", help="save before/after figure")
    args = ap.parse_args()

    rng = np.random.default_rng(args.seed)
    pts = rng.random((args.n, 2))

    print(f"Relaxing {args.n} cells, {args.i} Lloyd iterations "
          f"(CV = coefficient of variation of cell areas):")
    polys0 = cell_polygons(pts)
    areas0 = np.array([polygon_area_centroid(p)[0] for p in polys0])
    pts, polys1, areas1 = relax(pts, args.i)

    if args.plot:
        plot(("random froth", polys0, areas0),
             (f"after {args.i} Lloyd iterations", polys1, areas1), args.plot)


if __name__ == "__main__":
    main()
