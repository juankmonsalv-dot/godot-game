"""A vector icon (dump_items.gd) inflated into a relief and seen from an angle."""

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf
from solids import N, rot

M = 320


def relief(o, yaw=-24, pitch=14, sc=0.86):
    H = np.full((M, M), -9.0, np.float32)
    B = np.full((M, M), 9.0, np.float32)
    I = np.full((M, M), -1, np.int16)
    hot = []
    alb = []
    tints = o["tints"]
    c0 = o["color"]
    lum = lambda t: 0.55 + 0.4 * (max(c0) if t < 0 else max(tints[t])) - (0.3 if t >= 0 and max(tints[t]) < 0.45 else 0)

    def add(mask, h, emis, a, back=0.16, raise_=0.045):
        if not mask.any():
            return
        under = H[mask]
        base = np.where(under > -5, under, -0.02)
        b = np.median(base) if len(base) else 0
        top = max(b, -0.02) + raise_
        k = len(hot)
        hot.append(emis)
        alb.append(a)
        nh = (top + h)[mask] if isinstance(h, np.ndarray) else top + h
        H[mask] = nh
        B[mask] = np.minimum(B[mask], -back)
        I[mask] = k

    def pm(pts, w=0):
        im = Image.new("1", (M, M))
        d = ImageDraw.Draw(im)
        p = [((x + 1.1) / 2.2 * M, (y + 1.1) / 2.2 * M) for x, y in pts]
        if w:
            d.line(p, 1, int(w))
            [d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), 1) for x, y in p]
        elif len(p) > 2:
            d.polygon(p, 1)
        return np.array(im)

    for p, t in zip(o["solids"], o["solids_t"]):
        m = pm(p)
        d = edt(m) / M * 2.2
        R = max(d.max(), 0.02)
        r = min(R, 0.3)
        u = np.clip(d / r, 0, 1)
        add(m, (r * 0.62 * np.sqrt(1 - (1 - u) ** 2)).astype(np.float32), 0, lum(t), back=0.06 + 0.3 * min(R, 0.4))
    for p, t in zip(o["brights"], o["brights_t"]):
        m = pm(p)
        d = edt(m) / M * 2.2
        add(m, (0.35 * np.minimum(d, 0.12)).astype(np.float32), 0.86, 1, back=0.04, raise_=0.02)
    for p, t in zip(o["lines"], o["lines_t"]):
        m = pm(p, 10)
        d = edt(m) / M * 2.2
        add(
            m,
            (0.9 * np.sqrt(np.clip(d * (0.07 - d), 0, 1))).astype(np.float32),
            0.0 if t >= 0 else 0.55,
            1,
            back=0.03,
            raise_=0.03,
        )
    for p, t in zip(o["details"], o["details_t"]):
        m = pm(p, 5)
        on = m & (I >= 0)
        k = len(hot)
        hot.append(0.0)
        alb.append(0.05)
        I[on] = k
        H[on] -= 0.02
        off = m & (I < 0)
        if off.any():
            add(off, 0.0, 0.5, 1, back=0.02)
    for x, y, r in o["dots"]:
        c = (np.arange(M) + 0.5) / M * 2.2 - 1.1
        d2 = (c[None] - x) ** 2 + (c[:, None] - y) ** 2
        r = max(r, 0.035)
        m = d2 < r * r
        add(m, np.sqrt(np.clip(r * r - d2, 0, None)).astype(np.float32) * 0.8, 1.0, 1, back=0.03, raise_=0.0)
    fill = np.where(H > -5, H, -0.25)
    sm = gf(fill, 1.2)
    gy, gx = np.gradient(sm, 2.2 / M)
    n = np.dstack([-gx, gy, np.ones_like(gx)])
    n /= np.sqrt((n**2).sum(-1, keepdims=True))
    R = rot(pitch, yaw, 0)
    A = R[:2, :2] * sc
    b = R[:2, 2] * sc
    Ai = np.linalg.inv(A)
    u = (np.arange(N) + 0.5) / N * 2 - 1
    X, Y = np.meshgrid(u, -u)
    out = dict(hit=np.zeros((N, N), bool), id=np.full((N, N), 0), z=np.full((N, N), -9.0), n=np.zeros((N, N, 3)))
    zs = np.arange(B.min(), H.max() + 0.008, 0.008)
    for z in zs:
        x = Ai[0, 0] * (X - b[0] * z) + Ai[0, 1] * (Y - b[1] * z)
        y = Ai[1, 0] * (X - b[0] * z) + Ai[1, 1] * (Y - b[1] * z)
        i = ((-y + 1.1) / 2.2 * M).astype(int)
        j = ((x + 1.1) / 2.2 * M).astype(int)
        ok = (i >= 0) & (i < M) & (j >= 0) & (j < M)
        i = np.clip(i, 0, M - 1)
        j = np.clip(j, 0, M - 1)
        s = ok & (H[i, j] >= z) & (B[i, j] <= z) & (I[i, j] >= 0)
        out["hit"] |= s
        out["id"][s] = I[i, j][s]
        out["z"][s] = (R[2, 0] * x + R[2, 1] * y + R[2, 2] * z)[s]
        nn = n[i[s], j[s]]
        side = (H[i, j][s] - z) > 0.03
        nn = nn.copy()
        nn[side, 2] *= 0.15
        nn /= np.sqrt((nn**2).sum(-1, keepdims=True)) + 1e-6
        out["n"][s] = nn @ R.T
    L = np.array([-0.5, 0.72, 0.55])
    L /= np.linalg.norm(L)
    out["lit"] = np.clip(0.25 + 0.8 * (out["n"] @ L), 0, 1)
    out["n"][..., 2] = np.clip(out["n"][..., 2], 0, 1)
    return out, np.array(hot), np.array(alb)
