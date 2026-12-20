"""Motor de sprites pixel art hi-bit para las láminas de temáticas."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import random

S = 6
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def sym(pts):
    """Puntos del lado izquierdo (de arriba a abajo); devuelve el polígono simétrico."""
    right = [(1 - x, y) for x, y in reversed(pts)]
    return list(pts) + right


def mirror_shape(sh):
    k = sh[0]
    if k == "poly":
        return ("poly", [(1 - x, y) for x, y in sh[1]])
    if k == "ell":
        x0, y0, x1, y1 = sh[1]
        return ("ell", (1 - x1, y0, 1 - x0, y1))
    if k == "rect":
        x0, y0, x1, y1 = sh[1]
        return ("rect", (1 - x1, y0, 1 - x0, y1))
    if k == "line":
        return ("line", [(1 - x, y) for x, y in sh[1]], sh[2])
    return sh


def draw_shapes(d, shapes, n, s, fill=255):
    m = n * s
    for sh in shapes:
        k = sh[0]
        if k == "poly":
            d.polygon([(x * m, y * m) for x, y in sh[1]], fill=fill)
        elif k == "ell":
            x0, y0, x1, y1 = sh[1]
            d.ellipse([x0 * m, y0 * m, x1 * m, y1 * m], fill=fill)
        elif k == "rect":
            x0, y0, x1, y1 = sh[1]
            d.rectangle([x0 * m, y0 * m, x1 * m, y1 * m], fill=fill)
        elif k == "line":
            pts = [(x * m, y * m) for x, y in sh[1]]
            w = max(1, int(sh[2] * m))
            d.line(pts, fill=fill, width=w, joint="curve")
            for p in (pts[0], pts[-1]):
                d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=fill)


def expand(shapes, mirror):
    out = list(shapes)
    if mirror:
        out += [mirror_shape(s) for s in shapes]
    return out


def mask(shapes, n, s=S):
    im = Image.new("L", (n * s, n * s), 0)
    draw_shapes(ImageDraw.Draw(im), shapes, n, s)
    return im


def dist(im, maxit):
    acc = np.zeros(im.size[::-1], np.float32)
    cur = im
    for _ in range(maxit):
        a = np.asarray(cur, np.float32) / 255
        if a.sum() == 0:
            break
        acc += a
        cur = cur.filter(ImageFilter.MinFilter(3))
    return acc


def down(a, n, s=S):
    return a.reshape(n, s, n, s).mean(axis=(1, 3))


def render(spec):
    """spec: n, parts[{ramp, shapes, mirror, h, cut}], lights[(color, shapes, mirror)],
    outline, ring, soft. Devuelve RGBA uint8 n×n."""
    n = spec["n"]
    parts = spec["parts"]
    H = np.zeros((n, n), np.float32)
    PID = np.full((n, n), -1, np.int32)
    for i, p in enumerate(parts):
        shapes = expand(p["shapes"], p.get("mirror", False))
        m = mask(shapes, n)
        md = down(np.asarray(m, np.float32) / 255, n)
        sel = md > .5
        if p.get("cut"):
            PID[sel] = -1
            H[sel] = 0
            continue
        dm = dist(m, max(2, int(n * S * p.get("round", .18))))
        dm = np.sqrt(dm / max(dm.max(), 1)) * p.get("h", 1.0)
        hd = down(dm, n) + i * 0.02
        H[sel] = hd[sel] + p.get("lift", 0)
        PID[sel] = i
    cov = PID >= 0
    gy, gx = np.gradient(H)
    k = 2.2
    nx, ny, nz = -gx * k, -gy * k, np.ones_like(H)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    L = np.array([-.45, -.65, .62])
    L /= np.linalg.norm(L)
    lam = (nx * L[0] + ny * L[1] + nz * L[2]) / ln
    yy, xx = np.mgrid[0:n, 0:n]
    bay = BAYER[yy % 4, xx % 4]
    out = np.zeros((n, n, 4), np.uint8)
    # sombra proyectada por partes más altas (desde arriba-izquierda)
    shadow = np.zeros((n, n), bool)
    up = np.full((n, n), -1, np.int32)
    up[1:, 1:] = PID[:-1, :-1]
    up2 = np.full((n, n), -1, np.int32)
    up2[1:, :] = PID[:-1, :]
    shadow = cov & (((up > PID) & (up >= 0)) | ((up2 > PID) & (up2 >= 0)))
    for i, p in enumerate(parts):
        if p.get("cut"):
            continue
        sel = PID == i
        if not sel.any():
            continue
        ramp = [hexc(c) for c in p["ramp"]]
        nr = len(ramp)
        v = .18 + .82 * np.clip(lam, 0, 1) ** 1.3 + p.get("bright", 0)
        dith = spec.get("dither", .9)
        idx = np.clip(v * (nr - .2) + (bay - .5) * dith, 0, nr - 1).astype(int)
        idx = np.where(shadow, np.maximum(idx - 2, 0), idx)
        if spec.get("bevel") and not p.get("nobevel"):
            u = np.full((n, n), -2, np.int32); u[1:, :] = PID[:-1, :]
            l = np.full((n, n), -2, np.int32); l[:, 1:] = PID[:, :-1]
            dn = np.full((n, n), -2, np.int32); dn[:-1, :] = PID[1:, :]
            r = np.full((n, n), -2, np.int32); r[:, :-1] = PID[:, 1:]
            hi = sel & (((u != i) & (u < i)) | ((l != i) & (l < i)))
            lo = sel & (((dn != i) & (dn < i)) | ((r != i) & (r < i)))
            idx = np.where(hi, np.minimum(idx + 2, nr - 1), idx)
            idx = np.where(lo & ~hi, np.maximum(idx - 2, 0), idx)
        # borde interior más oscuro entre partes
        cols = np.array(ramp, np.uint8)[idx]
        out[sel, :3] = cols[sel]
        out[sel, 3] = p.get("alpha", 255)
    # luces planas
    for li in spec.get("lights", []):
        col, shapes = li[0], li[1]
        mir = li[2] if len(li) > 2 else False
        m = mask(expand(shapes, mir), n)
        md = down(np.asarray(m, np.float32) / 255, n) > .45
        c = hexc(col)
        out[md, :3] = c
        out[md, 3] = 255
        cov = cov | md
    # bordes suaves (gas): quitar texeles de borde con tramado
    if spec.get("soft"):
        a = np.asarray(Image.fromarray((cov * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))) > 0
        a2 = np.asarray(Image.fromarray(a.astype(np.uint8) * 255).filter(ImageFilter.MinFilter(3))) > 0
        edge1 = cov & ~a
        edge2 = a & ~a2
        drop = (edge1 & (bay > .35)) | (edge2 & (bay > .8))
        out[drop] = 0
        cov = out[..., 3] > 0
    if spec.get("outline", True):
        dil = np.asarray(Image.fromarray((cov * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
        ol = dil & ~cov
        out[ol, :3] = hexc(spec.get("outline_color", "#0a0710"))
        out[ol, 3] = 255
        cov = cov | ol
    if spec.get("ring"):
        dil = np.asarray(Image.fromarray((cov * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
        rg = dil & ~cov
        c = hexc(spec["ring"])
        # anillo tramado al 50 % para que no pese
        keep = rg & ((xx + yy) % 2 == 0) if spec.get("ring_dither") else rg
        out[keep, :3] = c
        out[keep, 3] = 255
    if spec.get("halo"):
        col, rad, alpha = spec["halo"]
        base = (out[..., 3] > 0).astype(np.uint8) * 255
        im = Image.fromarray(base)
        layers = []
        for k in range(rad, 0, -1):
            dil = np.asarray(im.filter(ImageFilter.MaxFilter(2 * k + 1))) > 0
            layers.append((dil, int(alpha * (rad - k + 1) / rad)))
        c = hexc(col)
        halo = np.zeros_like(out)
        for dil, a in layers:
            halo[dil, :3] = c
            halo[dil, 3] = a
        empty = out[..., 3] == 0
        out[empty] = halo[empty]
    return out


def to_img(arr, scale):
    im = Image.fromarray(arr, "RGBA")
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def pad(arr, size):
    n = arr.shape[0]
    o = np.zeros((size, size, 4), np.uint8)
    off = (size - n) // 2
    o[off:off + n, off:off + n] = arr
    return o


def ascii_icon(rows, colors):
    h = len(rows)
    w = max(len(r) for r in rows)
    o = np.zeros((h, w, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in colors:
                o[y, x, :3] = hexc(colors[ch])
                o[y, x, 3] = 255
    return o


def explosion(kind, cols, seed, n=48, t=0.5):
    """Un fotograma de explosión con partículas propias de la temática."""
    rnd = random.Random(seed)
    im = Image.new("RGBA", (n * 4, n * 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n * 2
    m = n * 4
    # destello central
    r0 = m * (.22 - .14 * t)
    d.ellipse([c - r0, c - r0, c + r0, c + r0], fill=hexc(cols[0]) + (255,))
    r1 = r0 * .55
    d.ellipse([c - r1, c - r1, c + r1, c + r1], fill=hexc(cols[-1]) + (255,))
    count = 16
    for i in range(count):
        a = rnd.uniform(0, 6.283)
        rr = m * (.12 + .34 * t) * rnd.uniform(.6, 1.1)
        x = c + np.cos(a) * rr
        y = c + np.sin(a) * rr
        col = hexc(rnd.choice(cols[:-1] if len(cols) > 1 else cols)) + (255,)
        sz = m * rnd.uniform(.025, .05)
        if kind == "plank":
            ang = rnd.uniform(0, 3.14)
            dx, dy = np.cos(ang) * sz * 1.8, np.sin(ang) * sz * 1.8
            d.line([(x - dx, y - dy), (x + dx, y + dy)], fill=col, width=int(sz * .8))
        elif kind == "blob":
            d.ellipse([x - sz, y - sz, x + sz, y + sz], fill=col)
            d.line([(x, y), (c + np.cos(a) * rr * .6, c + np.sin(a) * rr * .6)], fill=col, width=int(sz * .7))
        elif kind == "spark":
            d.line([(x, y), (c + np.cos(a) * rr * .7, c + np.sin(a) * rr * .7)], fill=col, width=max(4, int(sz * .4)))
        elif kind == "shard":
            ang = rnd.uniform(0, 6.28)
            pts = [(x + np.cos(ang + k * 2.1) * sz * (1.6 if k == 0 else .8), y + np.sin(ang + k * 2.1) * sz * (1.6 if k == 0 else .8)) for k in range(3)]
            d.polygon(pts, fill=col)
        elif kind == "puff":
            s2 = sz * 2.2
            d.ellipse([x - s2, y - s2, x + s2, y + s2], fill=col[:3] + (140,))
        elif kind == "rune":
            w = int(sz * .5)
            d.line([(x - sz, y), (x + sz, y)], fill=col, width=w)
            d.line([(x, y - sz * 1.4), (x, y + sz)], fill=col, width=w)
        elif kind == "bolt":
            d.rectangle([x - sz * .8, y - sz * .8, x + sz * .8, y + sz * .8], fill=col)
        elif kind == "plate":
            ang = rnd.uniform(0, 6.28)
            pts = [(x + np.cos(ang + k * 1.57) * sz * 1.4 * (1.4 if k % 2 else 1), y + np.sin(ang + k * 1.57) * sz * 1.4 * (1.4 if k % 2 else 1)) for k in range(4)]
            d.polygon(pts, fill=col)
    small = im.resize((n, n), Image.BOX)
    a = np.asarray(small).copy()
    a[..., 3] = np.where(a[..., 3] > 100, 255, 0)
    return a
