"""Parametric meshes for the humpback and the three minnows.

The rostrum is the origin. Stations advance toward the tail, opposite +X in
Godot, and Y points up. One humpback length is 1,000 units, one minnow length
is 100 units. UV2.x stores the part ID used to animate each surface.
"""

from math import pi
from struct import pack

import numpy as np
from scipy.interpolate import PchipInterpolator


def curve(table, t):
    a = np.array(table).T
    return np.moveaxis(PchipInterpolator(a[0], a[1:].T, extrapolate=False)(t), -1, 0)


def mix(a, b, t):
    return a * (1 - t) + b * t


def smooth(a, b, u):
    t = np.clip((u - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(x, w):
    return np.exp(-((x / w) ** 2))


class Mesh:
    def __init__(self):
        self.vertices = []
        self.indices = []

    def loft(self, x, y, z, u, v, tag, extra, side=1):
        """Join successive closed rings with indexed triangles and smooth normals."""
        x, y, z, u, v, tag, extra = np.broadcast_arrays(x, y, z, u, v, tag, extra)
        P = np.stack([-x, y, z], axis=-1)
        # Share a normal across the angular seam.
        ds = np.gradient(P, axis=0)
        da = np.roll(P, -1, axis=1) - np.roll(P, 1, axis=1)
        da[:, 0] = da[:, -1] = P[:, 1] - P[:, -2]
        N = np.cross(ds, da) * side
        N = N / np.maximum(1e-7, np.linalg.norm(N, axis=2)[..., None])
        uv = np.stack([u, v, tag, extra], axis=-1)
        n, m = P.shape[:2]
        start = sum(len(row) for row in self.vertices)
        self.vertices.append(np.concatenate([P, N, uv], axis=2).reshape(-1, 10))
        idx = np.arange(n * m).reshape(n, m) + start
        a, b, c, d = idx[:-1, :-1], idx[:-1, 1:], idx[1:, :-1], idx[1:, 1:]
        tris = np.stack([a, b, c, b, d, c], axis=-1).reshape(-1, 3)
        self.indices.append(tris if side == 1 else tris[:, ::-1])

    def write(self, target):
        """Write a vertex count, an index count, 10 floats per vertex, then indices."""
        vertices = np.vstack(self.vertices).astype("<f")
        indices = np.vstack(self.indices).astype("<i")
        assert np.isfinite(vertices).all()
        with target.open("wb") as f:
            f.write(pack("<ii", len(vertices), indices.size))
            f.write(vertices.tobytes())
            f.write(indices.tobytes())


def trunk(mesh):
    rand = np.random.default_rng(17)
    # Lengthwise profile. Narrow keel through the peduncle; a broad flattened rostrum.
    # Each row specifies distance from the nose, top, bottom and half-width.
    stations = [
        (0, 0.03, -0.03, 0.03),
        (0.3, 1, -3, 4),
        (1, 2.7, -6, 8),
        (2, 3.7, -9, 12),
        (4, 5, -13, 16),
        (8, 6.5, -19, 22),
        (16, 8, -28, 30),
        (21, 8.4, -32, 33),
        (37, 8, -42, 41),
        (62, 6.6, -53, 49),
        (92, 7.3, -68, 56),
        (118, 8, -79, 62),
        (153, 11, -93, 71),
        (184, 14, -105, 78),
        (212, 16, -116, 84),
        (244, 20, -126, 89),
        (261, 24, -131, 91),
        (296, 32, -137.5, 95),
        (352, 41, -144, 98),
        (391, 43, -145, 96),
        (447, 40, -141, 91),
        (501, 31, -132, 83),
        (552, 17, -114, 71),
        (590, 8, -100, 58),
        (628, -2, -86, 45),
        (674, -8, -71, 33),
        (705, -8, -61, 25),
        (740, -4, -50, 19.5),
        (775, 1, -41, 15),
        (801, 5, -33, 14),
        (832, 9, -25, 13),
        (852, 8, -15, 11),
        (867, 5, -7, 7),
        (872, 0.08, -0.08, 0.1),
    ]
    s = np.r_[
        np.linspace(0, 8, 13),
        np.arange(9, 260, 1.5),
        np.arange(260, 845, 3.5),
        np.linspace(845, 872, 13),
    ][:, None]
    a = np.linspace(-pi, pi, 85)[None, :]
    top, bot, w = curve(stations, s)
    h = (top - bot) * 0.5
    center = (top + bot) * 0.5
    yy = np.cos(a)
    zz = np.sin(a)
    # Outer lips face outward, sweeping the lower jaw into a rounded keel.
    y = center + yy * h
    z = w * zz * (1 + 0.11 * yy * bump(s - 94, 175))
    lip = curve(
        [
            (0, -1.0),
            (4, -0.8),
            (16, 0),
            (24, 0.1),
            (47, -1.0),
            (70, -3),
            (96, -6.6),
            (128, -11),
            (152, -16.5),
            (166, -22),
            (181, -37),
            (192, -48),
            (204, -55),
            (223, -60),
            (277, -69),
            (900, -115),
        ],
        s,
    )[0]
    edge = y - lip
    # To the side of the head, depress the jawline and model the inset lip and shelf.
    z += (
        np.sign(z)
        * smooth(0.1, 0.65, np.abs(zz))
        * smooth(0, 18, s)
        * (1 - smooth(175, 228, s))
        * (2.4 * bump(edge + 5, 7) + 1.8 * bump(edge - 4, 4) - 4 * bump(edge, 2.3))
    )
    # Three rows of sensory knobs, a few raised callosities on the chin.
    knobs = np.zeros_like(y)
    for off, loc, n, step in [
        (0, 12, 8, 18),
        (0.49, 13, 8, 17),
        (-0.53, 16, 8, 16),
        (1.02, 16, 9, 16),
        (-1, 10, 9, 16),
        (2.0, 5, 3, 11),
        (-2, 3, 3, 10),
    ]:
        for k in range(n):
            sx = loc + k * step + rand.uniform(-2.8, 2.8)
            ax = off + rand.uniform(-0.06, 0.06)
            knobw = rand.uniform(3.3, 7.4) * (1.1 if k > 2 else 0.86)
            scale = rand.uniform(1.7, 4.2)
            shape = bump(s - sx, knobw) * bump(
                (a - ax) * (0.58 * w + 0.42 * h), knobw * 0.84
            )
            knobs += shape
            y += shape * scale * yy
            z += shape * scale * zz
    # Subtle rostral ridges rising into the two spiracles.
    y += (
        2.7 * bump(s - 168, 94) * bump(a, 0.16)
        + 3.1 * bump(s - 208, 14) * bump(a, 0.3)
        + 1.9 * bump(s - 192, 31) * bump(np.abs(a) - 0.16, 0.06)
        - 2.2 * bump(s - 198, 17) * bump(np.abs(a) - 0.075, 0.065)
    ) * smooth(6, 65, s)
    # Eyelid, orbital ring and the muscle over the cheek.
    dx = 214.0 - s
    dy = y + 46 - dx * 0.065
    arch = dy - 9 + 0.019 * dx * dx
    f = np.sqrt((dx / 22) ** 2 + (dy / 13) ** 2)
    eye = (
        3.7 * bump(arch - 4, 5) * bump(dx + 1, 19)
        + 2.3 * bump(f - 0.89, 0.28)
        - 3 * bump(f, 0.73)
        + 4.8 * bump(f, 0.45)
    )
    z += (
        np.sign(z)
        * (eye + 2.9 * bump(dx + 22, 34) * bump(dy - 8, 14))
        * smooth(0.3, 0.73, np.abs(zz))
    )
    # Ventral pleats and the chin. A slightly different period along the jaw than on the abdomen.
    u = (
        (np.abs(a) - 1.36) * 9.2
        + (0.63 * bump(s - 87, 94))
        + 0.26 * np.sin(3 * a + 0.02 * s)
    )
    folds = (0.5 + 0.5 * np.cos(2 * pi * u)) ** 2
    crease = (
        folds
        * smooth(0, 25, s)
        * (1 - smooth(377, 515, s))
        * smooth(0.03, 0.52, np.abs(a) - 1.36)
        * smooth(-2, -23, edge)
    )
    y -= yy * crease * 0.65
    z -= zz * crease * 0.78
    # Crest in front of the dorsal fin. Slightly compressed peduncle cross-section.
    y += bump(a, 0.30) * 5.8 * bump(s - 570, 39)
    z *= 1.0 - 0.14 * bump(s - 741, 86) * yy * yy
    mesh.loft(s, y, z, knobs, a, 0, edge)


def dorsal(mesh):
    r = np.linspace(0, 1, 28)[:, None]
    a = np.linspace(0, 2 * pi, 25)[None, :]
    lead, trail, y, w = curve(
        [
            (0, 524, 661, -15, 15),
            (0.27, 546, 639, 10, 10),
            (0.48, 576, 617, 21, 6),
            (0.67, 589, 612, 29, 3.6),
            (0.83, 603, 618, 36, 2.1),
            (0.98, 622, 631, 39, 1),
            (1, 628, 628.04, 39.6, 0.03),
        ],
        r,
    )
    x = mix(lead, trail, 0.5 - 0.5 * np.cos(a))
    y = y + np.cos(a) * 14 * (1 - r) - 7.2 * r
    z = w * np.sin(a)
    mesh.loft(x, y, z, r, 0.5 + 0.5 * np.cos(a), 3, 0, 1)


def pectoral(mesh, side):
    # Leading edge and scalloped tips; bend in the elbow and wrist.
    r = np.r_[np.arange(0, 0.98, 0.008), np.linspace(0.98, 1, 9)][:, None]
    a = np.linspace(-pi, pi, 33)[None, :]
    x, y, z, width, thick = curve(
        [
            (0, 301, -56, 76, 18, 9),
            (0.07, 314, -66, 92, 22, 12),
            (0.18, 342, -84, 113, 20, 9),
            (0.32, 382, -102, 134, 22.6, 7),
            (0.48, 424, -127, 148, 28, 6),
            (0.62, 467, -155, 159, 29.7, 6),
            (0.76, 507, -179, 166, 24, 4.6),
            (0.88, 549, -201, 173, 18, 4),
            (0.95, 576, -211, 174, 13.0, 3),
            (0.99, 589, -216, 173, 6, 1.7),
            (1.0, 591, -217, 172, 0.08, 0.04),
        ],
        r,
    )
    c = 0.5 + 0.5 * np.cos(a)
    # width axis points to the front and down
    tubercles = np.zeros_like(r)
    for u, w, h in [
        (0.17, 0.027, 3),
        (0.265, 0.024, 4),
        (0.362, 0.025, 5),
        (0.461, 0.022, 6),
        (0.553, 0.021, 5.2),
        (0.623, 0.018, 4.6),
        (0.681, 0.017, 4.4),
        (0.738, 0.019, 4.7),
        (0.791, 0.017, 3.4),
        (0.84, 0.015, 3.9),
        (0.885, 0.014, 2.5),
        (0.923, 0.012, 2.4),
        (0.957, 0.011, 1.7),
    ]:
        tubercles += h * bump(r - u, w)
    d = width * np.cos(a) + tubercles * c**5
    dx = np.gradient(x, axis=0)
    dy = np.gradient(y, axis=0)
    rot = np.arctan2(dy, dx)
    x = x + d * np.sin(rot)
    y = y - d * np.cos(rot)
    z = side * (z + thick * np.sin(a) + 5 * d / 24 - 4 * (d / 25) ** 2)
    if side < 0:
        x = 308 + 0.58 * (x - 308)
        y += 45 * r
        z -= 120 * r
    mesh.loft(x, y, z, r, c, side, tubercles, -side)


def fluke(mesh, side):
    r = np.r_[np.arange(0, 0.97, 0.009), np.linspace(0.97, 1, 9)][:, None]
    a = np.linspace(-pi, pi, 29)[None, :]
    lead, trail, y, thick = curve(
        [
            (0, 782, 865, -8, 10),
            (0.05, 784, 884, -8, 11),
            (0.14, 792, 899, -6, 11),
            (0.26, 803, 911, -2, 11),
            (0.45, 825, 927, 1, 8),
            (0.68, 870, 954, 6, 5),
            (0.82, 912, 968, 8, 4),
            (0.93, 953, 987, 8, 3),
            (0.986, 984, 997, 8, 1.6),
            (1, 995, 995.05, 8, 0.06),
        ],
        r,
    )
    # scalloped trailing edge
    q = 0.5 + 0.5 * np.cos(a)
    ripple = (
        (
            0.72 * np.cos(126 * r)
            + 1.4 * np.cos(63 * r + 0.5 * np.cos(18 * r))
            + 0.75 * np.cos(r * 43.83)
        )
        * smooth(0, 0.16, r)
        * (1.0 - smooth(0.87, 1.0, r))
    )
    x = mix(lead, trail, q) + ripple * q**5
    y = (
        y
        + thick * np.sin(a) * (1.15 - 0.45 * q)
        + (1.0 - r) * (4 * np.sin(pi * q) - 7 * q * r)
    )
    z = side * 160 * r
    mesh.loft(x, y, z, r, q, 2 * side, ripple, side)


def humpback():
    mesh = Mesh()
    trunk(mesh)
    dorsal(mesh)
    for side in [-1, 1]:
        pectoral(mesh, side)
        fluke(mesh, side)
    return mesh


def minnow():
    mesh = Mesh()
    # Concentrate rings at the lips, cheek and tail stock. The same mesh
    # appears in a shoal at street scale and in the framed close-up.
    r = np.r_[np.linspace(0, 4, 9), np.linspace(5, 17, 13),
              np.linspace(18.5, 75, 34), np.linspace(76, 81, 8)][:, None]
    a = np.linspace(-pi, pi, 37)[None, :]
    top, bot, w = curve(
        [
            (0, 0.46, 0.42, 0.04),
            (0.35, 1.30, -0.66, 0.81),
            (1, 2, -1.8, 1.3),
            (6, 5.5, -5.4, 3.2),
            (12, 8.8, -8.1, 4.8),
            (21, 10.9, -9.7, 6.3),
            (29, 11.6, -10, 6.8),
            (38, 10.3, -8.7, 6.5),
            (55, 6, -4.8, 4.7),
            (70, 2.6, -2.7, 2.4),
            (77, 2, -2.2, 1.6),
            (81, 0.07, -0.07, 0.04),
        ],
        r,
    )
    h = (top - bot) * 0.5
    y = (top + bot) * 0.5 + np.cos(a) * h
    z = w * np.sin(a)
    mesh.loft(r, y, z, r, a, 0, 0)
    r = np.linspace(0, 1, 27)[:, None]
    a = np.linspace(-pi, pi, 13)[None, :]
    chord = 0.5 + 0.5 * np.cos(a)
    for side in [-1, 1]:
        lead, trail, y, w = curve(
            [
                (0, 71, 86, 0.0, 1.0),
                (0.25, 74, 90, 3.4, 0.8),
                (0.6, 83, 95, 8.9, 0.55),
                (0.89, 94, 99, 13, 0.39),
                (1, 99.9, 100, 14, 0.07),
            ],
            r,
        )
        x = mix(lead, trail, chord)
        mesh.loft(x, side * y, w * np.sin(a), r, chord, side, 0, -side)
    # Dorsal, pelvic, anal and pectoral fins.
    for tag, ctl, ori in [
        (
            2,
            [
                (0, 20, 54, 6, 1.8),
                (0.5, 31, 44, 13, 1),
                (0.9, 38, 42, 17, 0.53),
                (1, 41, 41.15, 17.8, 0.06),
            ],
            -1,
        ),
        (
            3,
            [(0, 32, 46, -5, 1.0), (0.63, 38, 47, -11, 0.6), (1, 47, 47.1, -14, 0.06)],
            1,
        ),
        (
            4,
            [(0, 52, 67, -2, 1.0), (0.5, 55, 65, -5, 0.6), (1, 61, 61.1, -6.4, 0.06)],
            1,
        ),
        (
            5,
            [
                (0, 18, 26, 0, 1.6),
                (0.29, 21, 30, -3, 1.3),
                (0.66, 26, 34, -6, 0.72),
                (1, 37, 37.2, -9, 0.06),
            ],
            1,
        ),
    ]:
        lead, trail, y, w = curve(ctl, r)
        x = mix(lead, trail, chord)
        z = w * np.sin(a)
        if tag == 5:
            z = z + 5.1 + 6 * r
        mesh.loft(x, y, z, r, chord, tag, 0, ori)
    return mesh
