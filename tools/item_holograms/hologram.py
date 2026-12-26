"""Turns a traced surface into the 96 px picture of a hologram, in one colour."""

import numpy as np
from PIL import Image

N = 288


def shift(a, dy, dx, fill):
    b = np.full_like(a, fill)
    H, W = a.shape[:2]
    b[max(0, dy) : H + min(0, dy), max(0, dx) : W + min(0, dx)] = a[
        max(0, -dy) : H + min(0, -dy), max(0, -dx) : W + min(0, -dx)
    ]
    return b


def blocks(a, g):
    k = N // g
    return a.reshape(g, k, g, k, *a.shape[2:]).swapaxes(1, 2).reshape(g, g, k * k, *a.shape[2:])


def holo(G, col, hot, alb, g=96, seed=5):
    """G: hit,id,lit,n,z (N x N). hot/alb per id. Returns the 96 px body (hard pixels) RGBA."""
    col = np.array(col, float)
    if col.min() > 0.75:
        col = np.array([0.72, 0.86, 1.0])  # white items: moonlight, or they lose the lines
    hb = blocks(G["hit"], g)
    cov = hb.mean(-1)
    idb = blocks(G["id"], g)
    ng = len(hot)
    cnt = np.stack([(idb == i).sum(-1) * (1 + 0.5 * hot[i]) for i in range(ng)], -1)
    id_ = cnt.argmax(-1)
    same = idb == id_[..., None]
    w = np.maximum(same.sum(-1), 1)
    f = lambda a: (blocks(a, g) * same).sum(-1) / w
    on = cov > 0.4
    lit = f(G["lit"])
    nz = f(G["n"][..., 2])
    z = f(G["z"])
    h = hot[id_]
    a = alb[id_]
    tone = (0.10 + 0.32 * lit + 0.7 * np.clip(1 - nz, 0, 1) ** 1.6) * (0.5 + 0.75 * a)
    tone = np.maximum(tone, h)
    e = np.zeros((g, g), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        z2 = shift(z, dy, dx, -9.0)
        p2 = shift(id_, dy, dx, -1)
        o2 = shift(on, dy, dx, False)
        e |= on & (~o2 | (z - z2 > 0.1))
        if dx > 0 or dy > 0:
            tone = np.where(on & o2 & (p2 != id_), np.maximum(tone, 0.62), tone)
    tone = np.where(e, 1.0, tone)
    q = np.round(np.clip(tone, 0, 1.1) * 7) / 7
    q = np.where(e | (h > 0.6), q, q * np.where(np.arange(g)[:, None] % 4 == 0, 0.72, 1.0))
    img = (
        np.array([0.05, 0.06, 0.2]) * (1 - q[..., None])
        + col * q[..., None]
        + np.clip(q - 0.72, 0, 1)[..., None] * 1.5 * (1 - col) * 0.8
    )
    im = np.dstack([img, np.where(on, np.clip(0.62 + q * 0.6, 0, 1), 0)])
    rng = np.random.RandomState(seed)
    for _ in range(26):
        t, r = rng.rand() * 6.28, 0.55 + 0.42 * rng.rand()
        x = int(g / 2 + np.cos(t) * r * g / 2)
        y = int(g / 2 + np.sin(t) * r * g / 2)
        al = 0.35 + 0.6 * rng.rand()
        if 0 <= x < g and 0 <= y < g and not on[y, x]:
            im[y, x] = [*(col * 0.5 + 0.5), al]
    return Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8))
