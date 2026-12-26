"""Bake the grandmother's left and right arm detail maps for portrait.gdshader.

Run from the repository root after packing Grandmother.scn:
    python3 tools/actors/bake_skin.py
    python3 tools/actors/bake_skin.py --output <review-directory> --godot <executable>

Requires Godot 4 (standard build), NumPy, SciPy and Pillow. The default output
is godot/floors/home. Run Godot's project import after replacing the maps.
Landmarks are thousandths of the figure's height in bind pose. Left and right
use mirrored coordinates and separate seeds. R carries signed relief and spots,
G carries a signed warm/cool shift, B masks the nail bed.
"""

import argparse
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image
from scipy import ndimage as nd


SIZE = 1024
PROJECT = Path(__file__).resolve().parents[2] / "godot"


def rasterize(path):
    """Interpolate the bind-pose position and normal at each native UV texel."""
    with path.open("rb") as f:
        count = int(np.fromfile(f, "<u4", 1)[0])
        positions = np.fromfile(f, "<f4", 3 * count).reshape(-1, 3)
        normals = np.fromfile(f, "<f4", 3 * count).reshape(-1, 3)
        uv = np.fromfile(f, "<f4", 2 * count).reshape(-1, 2) * SIZE
        tris = np.fromfile(f, "<i4").reshape(-1, 3)

    vertex = np.column_stack((positions, normals))
    atlas = np.zeros((SIZE, SIZE, 6), np.float32)

    def cross(a, b):
        return a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]

    # Process a few thousand triangles at a time to bound working memory.
    for start in range(0, len(tris), 2048):
        ids = tris[start : start + 2048]
        corners = uv[ids]
        a, b, c = corners.transpose(1, 0, 2)
        u, v = b - a, c - a
        area = cross(u, v)
        lo = np.clip(corners.min(axis=1).astype(int), 0, SIZE - 1)
        hi = np.clip(corners.max(axis=1).astype(int), 0, SIZE - 1)
        width, height = (hi - lo + 1).T
        size = width * height
        size[np.abs(area) < 1e-6] = 0
        face = np.repeat(np.arange(len(ids)), size)
        local = np.arange(size.sum()) - (np.cumsum(size) - size)[face]
        x = lo[face, 0] + local % width[face]
        y = lo[face, 1] + local // width[face]
        d = np.column_stack((x, y)).astype("f4") + 0.5 - a[face]
        w1 = cross(d, v[face]) / area[face]
        w2 = cross(u[face], d) / area[face]
        w0 = 1 - w1 - w2
        inside = np.minimum(np.minimum(w0, w1), w2) >= -2e-5
        i, j, k = ids[face[inside]].T
        atlas[y[inside], x[inside]] = (
            vertex[i] * w0[inside, None] + vertex[j] * w1[inside, None] + vertex[k] * w2[inside, None]
        )
    atlas[:, :, :3] *= 1000
    return atlas


def g(d, r=1):
    return np.exp(-((d / r) ** 2))


def smooth(x, a=0, b=1):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def bump(x, a, b, c, d):
    return smooth(x, a, b) * smooth(x, d, c)


def paint(p, i):
    ok = p[:, :, 1] > 0.0
    x, y, z, nx, ny, nz = p[ok].T.copy()
    if i == 5:
        x *= -1
        nx *= -1
    rng = np.random.default_rng(seed=900 + i * 73)

    def noise(f, order=1):
        field = rng.standard_normal((48, 48, 48)).astype("f4")
        return nd.map_coordinates(field, (x / f, y / f, z / f), order=order, mode="grid-wrap") * (
            1.75 if order == 1 else 1.30
        )

    # Physical units are 1/1000 of the unscaled figure height.
    hue = noise(8.9)
    large = noise(4.4)
    fine = noise(1.22)
    grain = noise(0.51)
    pore = noise(0.23)
    hand = smooth(y, 552, 508)
    dorsal = smooth(nx + ny * 0.49 - 0.15 * nz, -0.11, 0.77)
    palm = smooth(-nx - ny * 0.46, -0.13, 0.7)
    back = hand * dorsal
    palm_side = hand * palm
    tone = 0.013 * hue + 0.008 * large + 0.011 * fine + 0.008 * grain + 0.008 * pore
    shade = 0.010 * large + 0.009 * fine + 0.009 * grain + 0.007 * pore
    nail = np.zeros_like(x)
    # Distinct soft lentigines in highlighted skin, with a second fine population.
    spot = smooth(noise(2.6, 3) + 0.15 * grain + 0.12 * large, 1.74, 3.09)
    small = smooth(noise(0.99, 3) + 0.16 * fine, 2.15, 3.2)
    freckles = (
        (0.208 * spot + 0.137 * small)
        * (0.51 + 0.48 * back - 0.39 * palm_side)
        * (0.49 + 0.51 * smooth(y, 464, 481))
    )
    shade -= freckles
    tone += freckles * 0.35

    # The branches of superficial veins follow the wrist and hand.
    def vessel(d, a, b, thick=1.33):
        nonlocal shade, tone
        mask = (0.68 + 0.32 * smooth(hue, -1.6, 0.82)) * bump(y, a, a + 10, b - 13, b) * dorsal
        d += 0.37 * large + 0.13 * fine
        shade += mask * (
            0.038 * g(d + thick, thick * 0.74)
            - 0.063 * g(d - thick, thick * 0.92)
            - 0.020 * g(d, thick * 1.9)
        )
        tone -= mask * (0.080 * g(d, thick * 1.10) + 0.032 * g(d, thick * 2.36))

    k = 3.8 * (i - 4)
    q = y - 480
    vessel(z - (36.0 - 0.18 * q + 2.8 * np.sin(q * 0.096 + k) + 1.65 * np.sin(q * 0.27 - k)), 467, 584)
    vessel(
        z - (65.0 - 0.40 * q + 3.4 * np.sin(q * 0.108 + 1 + k) + 1.42 * np.sin(q * 0.24)), 472, 628, 1.52
    )
    vessel(z - (48.0 - 0.90 * (q - 12.0) + 2.3 * np.sin(q * 0.22 - k)), 482, 519, 1.05)
    vessel(z - (25.0 + 0.50 * (q - 66.0) + 3.0 * np.cos(q * 0.11 + k)), 528, 580, 1.19)

    # Narrow, softly rimmed papillary creases. Curves follow each joint.
    def crease(d, w=0.44):
        return 0.045 * g(d - 0.70, w * 1.13) - 0.174 * g(d, w) - 0.024 * g(d, w * 2.4)

    # Short wrist folds on both faces with naturally staggered ends.
    wrist = (
        y
        + 0.33 * (x - 279.0)
        - 0.27 * (z - 35.0)
        - 530.0
        + 0.004 * (z - 36.0) ** 2
        + 0.45 * large
        + 0.13 * fine
    )
    shade += (
        (
            crease(wrist - 1.7, 0.58) * 0.68
            + crease(wrist + 2.5 + 0.096 * (z - 31.0), 0.44) * 0.46
            + crease(wrist + 0.24, 0.32) * 0.31
        )
        * g(z - 36, 18)
        * (0.35 + 0.64 * palm)
    )
    # Palmar thenar crease, metacarpal and transverse fold.
    inside = palm * smooth(x, 277, 300)
    for D, M in [
        (z - 50.0 + 0.025 * (y - 495) ** 2, g(y - 498, 18)),
        (y - 483.0 - 0.006 * (z - 38) ** 2, g(z - 42, 23)),
        (y - 497.0 + 0.34 * (z - 41.0), g(z - 42, 19)),
    ]:
        shade += 0.63 * inside * crease(D + 0.24 * large + 0.12 * fine, 0.65) * M

    # Short nails with a translucent nail bed, pale free edge and crescents.
    def plate(u, v, w, h, mask):
        nonlocal shade, tone, nail
        s = u / w
        v = v + 0.31 * s * s
        r = (abs(s) ** 2.46 + abs(v / h) ** 2.62) ** (1 / 2.53)
        edge = smooth(r, 1.05, 0.87) * mask
        nail = np.maximum(nail, edge)
        shade -= 0.108 * g(r - 1.034, 0.115) * mask
        shade += edge * (
            0.014
            + 0.071 * g(s + 0.28, 0.31)
            - 0.043 * s * s
            + 0.147 * smooth(v / h + 0.19 * s * s, 0.56, 0.78)
            + 0.065 * g(v / h + 0.81 - 0.14 * s * s, 0.15)
        )
        tone -= edge * (
            0.108
            + 0.082 * smooth(v / h + 0.19 * s * s, 0.58, 0.77)
            + 0.046 * g(v / h + 0.81 - 0.14 * s * s, 0.15)
        )

    # Little finger through index finger. Each row specifies tip depth, tip height,
    # the three joint heights, knuckle depth and half width.
    for j, (zs, tip, end, mid, base, well, wide) in enumerate(
        [
            (30.1, 437.8, 447.0, 457.4, 474.0, 28.0, 4.5),
            (46.6, 430.1, 441.7, 455.0, 477.4, 42.8, 5.45),
            (62.0, 433.5, 444.8, 457.1, 478.6, 56.0, 5.8),
            (78.0, 434.6, 446.4, 458.7, 477.8, 71.0, 5.6),
        ]
    ):
        zz = zs + (well - zs) * np.clip((y - tip) / (base - tip), 0, 1)
        u = z - zz
        d = smooth(x, 299, 311)
        plate(u + 0.21, tip + 4.81 - y, wide * 0.678, 3.65 if j else 3.02, smooth(nx, 0.28, 0.64) * d)
        # Gentle fingertip warmth.
        tone += 0.103 * g(u, wide) * g(y - tip, 9.0) * d
        for m, (joint, weight) in enumerate(((end, 0.75), (mid, 1.0), (base, 0.61))):
            v = y - joint
            r = wide * (1.19 if m == 2 else 0.91)
            mask = d * smooth(abs(u), r * 1.23, r * 0.45)
            ring = v - 0.044 * u * u + 0.16 * large + 0.11 * fine + 0.052 * grain + 0.14 * (j - 2) * u
            m1 = crease(ring, 0.43) * (0.59 + 0.43 * smooth(large, -1.5, 1.4))
            m2 = crease(ring - 1.81 + 0.063 * u * u + 0.17 * u + 0.15 * large, 0.37) * g(u + 1.1, 3.15)
            m3 = crease(ring + 1.47 - 0.095 * u + 0.18 * fine, 0.33) * g(u - 1.9, 3.51)
            shade += weight * mask * (m1 + 0.62 * m2 + 0.49 * m3) * (0.45 + 0.52 * dorsal + 0.38 * palm)
            shade += weight * mask * (0.053 * g(v - 3.0, 2.37) - 0.034 * g(v + 2.4, 1.74))
            tone += weight * mask * 0.107 * g(v, 4.47)
        # Tendons converge towards the wrist.
        tendon = z - (well + (36.0 - well) * smooth(y, 475, 565) + 0.26 * large)
        support = bump(y, base - 9, base + 6, 505, 542) * dorsal
        shade += support * (0.060 * g(tendon + 0.28, 3.32) - 0.070 * g(tendon - 5.25, 3.48))
    # The thumb turns outward so its nail and joint creases face across the palm.
    th = smooth(x, 308, 292) * smooth(nz, 0.12, 0.82) * smooth(z, 65, 74)
    u = x - 288.5 + 0.224 * (y - 464.0)
    plate(u, 463.55 - y, 4.38, 3.90, th)
    v = y - 475.86 - 0.18 * u - 0.042 * u * u + 0.14 * large + 0.10 * fine
    shade += (
        th
        * g(u, 5.9)
        * (
            0.78 * crease(v, 0.55)
            + 0.48 * crease(v - 2.31 + 0.21 * u, 0.40)
            + 0.31 * crease(v + 1.6, 0.32)
        )
    )
    tone += th * (0.099 * g(v, 6.0) + 0.10 * g(y - 460.0, 7.0))
    # Irregular fine folds, clustered on the backs of the hands and wrists.
    micro = smooth(np.abs(fine * 0.33 + grain * 0.49 + 0.23 * large), 0.34, 0.026)
    shade -= (0.012 + 0.029 * back) * (micro - 0.25)
    out = np.zeros((SIZE, SIZE, 3), "f4")
    out[ok] = np.stack((0.5 + shade, 0.5 + tone, nail), axis=-1)
    # Extend each UV island into the margin before Godot generates mipmaps.
    ind = nd.distance_transform_edt(~ok, return_indices=True, return_distances=False)
    out = out[ind[0], ind[1]]
    out = np.clip((out * 255).round(), 0, 255).astype("uint8")
    return Image.fromarray(out)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=PROJECT / "floors/home",
        help="Destination folder for both PNG maps",
    )
    parser.add_argument(
        "--godot",
        default=os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot"),
        help="Godot executable (defaults to GODOT, then the macOS app)",
    )
    args = parser.parse_args()
    helper = Path(__file__).resolve().with_name("skin_surface.gd")
    args.output.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as folder:
        subprocess.run(
            [args.godot, "--headless", "--path", str(PROJECT), "--script", str(helper), "--", folder],
            check=True,
        )
        for i, side in [(4, "left"), (5, "right")]:
            path = args.output / f"age_{side}.png"
            arm = rasterize(Path(folder) / f"arm_{i}.bin")
            paint(arm, i).save(path)
            print(path)


if __name__ == "__main__":
    main()
