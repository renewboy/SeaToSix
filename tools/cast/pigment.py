"""Tileable four-channel gouache and caustics texture for skin.gdshader."""

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates


def pigment():
    n = 512
    rng = np.random.default_rng(40)
    y, x = np.mgrid[0:n, 0:n]

    def wrapped(x):
        return np.remainder(x + n / 2, n) - n / 2

    def unit(t):
        return (t - np.mean(t)) / np.std(t)

    def noise(s, sx=None):
        return unit(
            gaussian_filter(
                rng.standard_normal((n, n)), sigma=(s, sx or s), mode="wrap"
            )
        )

    def octave():
        return unit(sum(noise(2**i) * (0.38 + 0.11 * i) for i in range(-1, 7)))

    def warped(t, ax, ay):
        return map_coordinates(t, [y + ay, x + ax], order=1, mode="grid-wrap")

    def streak(t):
        return unit(
            warped(
                t,
                noise(12, 15) * 5,
                noise(26, 33) * 7 + noise(12, 22) * 2.2 + noise(5, 8) * 0.6,
            )
        )

    # R and G are mottled pigment and directional dry-brush marks.
    r = 0.5 + 0.18 * octave()
    g = 0.5 + 0.18 * streak(
        0.66 * noise(1, 6)
        + 0.38 * noise(2.8, 16)
        + 0.33 * noise(0.5, 1.2)
        + 0.3 * noise(6, 34)
    )

    # B is the clustered stippling on the chin, fins and back.
    b = np.zeros_like(r)
    for _ in range(215):
        px, py = rng.uniform(0, n, 2)
        spot = rng.uniform(0.3, 1.8) ** 1.35
        for j in range(1 + rng.poisson(3.3)):
            cx = px + rng.normal() * 6 * spot
            cy = py + rng.normal() * 4 * spot
            rad = spot * rng.uniform(0.3, 1.7) + 0.5
            yi, xi = np.mgrid[int(cy) - 10 : int(cy) + 11, int(cx) - 10 : int(cx) + 11]
            dd = (((xi - cx) * 0.91) ** 2 + ((yi - cy) * 1.1) ** 2) ** 0.5 / rad
            dot = (
                np.exp(-(dd**2)) * 0.57 + np.exp(-(((dd - 0.9) * 3) ** 2)) * 0.52
            ) * rng.uniform(0.34, 1.26)
            b[yi % n, xi % n] += dot
    b = warped(b, 0.66 * noise(1.8), 0.37 * noise(2.2))

    # Count refracted rays on the focal plane, sampling 8 by 8 rays per texel.
    height = noise(28, 23) + 0.18 * noise(16, 18) + 0.013 * noise(8, 6)
    fy, fx = [
        unit(np.roll(height, 1, k) - np.roll(height, -1, k)) * 14.0 for k in [0, 1]
    ]
    a = np.zeros_like(r)
    for i in range(8):
        for j in range(8):
            ys = y + i / 8.0
            xs = x + j / 8.0
            yy = ys + map_coordinates(fy, [ys, xs], order=1, mode="grid-wrap")
            xx = xs + map_coordinates(fx, [ys, xs], order=1, mode="grid-wrap")
            at = (np.rint(yy).astype(int) % n) * n + np.rint(xx).astype(int) % n
            a += np.bincount(at.ravel(), minlength=n * n).reshape(n, n) / 64.0
    a = 0.85 * gaussian_filter(a, 0.63, mode="wrap") + 0.15 * gaussian_filter(
        a, 4, mode="wrap"
    )
    a = 1 - np.exp(-0.21 * np.maximum(0, a - 0.49))

    # A carries ragged arcs of sunlight over the ray field.
    joints = []
    for j in range(6):
        for i in range(5):
            cx, cy = (np.array([i, j]) + rng.uniform(0.04, 0.96, 2)) * [n / 5, n / 6]
            joints.append([cx, cy])
    dx = noise(32) * 7 + noise(13) * 1.5 + noise(7) * 0.51
    dy = noise(32) * 11 + noise(11) * 2.0 + noise(5) * 0.45
    ds = np.stack(
        [np.hypot(wrapped(x + dx - cx), wrapped(y + dy - cy)) for cx, cy in joints]
    )
    dd = np.sort(ds, axis=0)
    w = (dd[1] - dd[0]) / (4.0 + 1.04 * noise(24))
    ribbon = np.exp(-w * w) + 0.32 * np.exp(-0.13 * w * w)
    ribbon *= np.clip(0.62 + 0.25 * noise(28) + 0.054 * noise(3), 0, 1.28)
    a = np.maximum(ribbon, a * 0.54) + a * 0.18
    return np.clip(np.stack([r, g, b, a], axis=-1) * 255.0, 0, 255).astype("u1")
