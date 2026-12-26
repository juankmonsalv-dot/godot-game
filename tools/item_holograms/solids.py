"""Distance functions of basic solids, ways to combine them, and the ray marcher.

x right, y up, z towards the viewer; a model fits in -1..1. A shape is a function from points to
distances. Short names on purpose: a model is a long list of them.
"""

import numpy as np

# Materials: (own light, lightness).
D = (0, 0.25)
S = (0, 0.6)
L_ = (0, 0.95)
G = (0.92, 1)
M = (0.6, 0.8)
H = (0.35, 0.6)

# Rays per side: three per texel of the 96 px picture.
N = 288


def rot(ax, ay, az):
    ax, ay, az = np.radians([ax, ay, az])
    c, s = np.cos, np.sin
    X = np.array([[1, 0, 0], [0, c(ax), -s(ax)], [0, s(ax), c(ax)]])
    Y = np.array([[c(ay), 0, s(ay)], [0, 1, 0], [-s(ay), 0, c(ay)]])
    Z = np.array([[c(az), -s(az), 0], [s(az), c(az), 0], [0, 0, 1]])
    return Z @ X @ Y


ln = lambda v: np.sqrt((v * v).sum(-1))
V = lambda *a: np.array(a, np.float32)


def sph(p, c, r):
    return ln(p - V(*c)) - r


def ell(p, c, r):
    q = p - V(*c)
    r = V(*r)
    k0 = ln(q / r)
    k1 = ln(q / (r * r)) + 1e-6
    return k0 * (k0 - 1) / k1


def cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a = V(*a)
    b = V(*b)
    ba = b - a
    t = np.clip(((p - a) @ ba) / (ba @ ba), 0, 1)
    return ln(p - a - t[..., None] * ba) - (ra + (rb - ra) * t)


def cyl(p, c, r, h, ax=1, rd=0.02):
    q = p - V(*c)
    o = [i for i in range(3) if i != ax]
    d0 = np.hypot(q[..., o[0]], q[..., o[1]]) - r + rd
    d1 = abs(q[..., ax]) - h + rd
    return np.minimum(np.maximum(d0, d1), 0) + np.hypot(np.maximum(d0, 0), np.maximum(d1, 0)) - rd


def box(p, c, b, rd=0.03):
    q = abs(p - V(*c)) - V(*b) + rd
    return ln(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - rd


def hexp(p, c, r, h, rd=0.03):
    q = abs(p - V(*c))
    d = np.maximum(q[..., 0] * 0.866 + q[..., 1] * 0.5, q[..., 1]) - r
    e = q[..., 2] - h
    d, e = d + rd, e + rd
    return np.minimum(np.maximum(d, e), 0) + np.hypot(np.maximum(d, 0), np.maximum(e, 0)) - rd


def tor(p, c, R, r):
    q = p - V(*c)
    return np.hypot(np.hypot(q[..., 0], q[..., 2]) - R, q[..., 1]) - r


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def fib(n):
    i = np.arange(n) + 0.5
    y = 1 - 2 * i / n
    r = np.sqrt(1 - y * y)
    t = i * 2.39996
    return np.stack([r * np.cos(t), y, r * np.sin(t)], 1)


def trace(parts, R, names, span=1.13, off=(0, 0)):
    """Ray marches `parts` [(distance function, material name or painter)] turned by R."""
    u = (np.arange(N) + 0.5) / N * 2 - 1
    X, Y = np.meshgrid(u * span + off[0], -u * span + off[1])
    o = np.stack([X, Y, np.full_like(X, 2.0)], -1).reshape(-1, 3).astype(np.float32)
    d = V(0, 0, -1)
    D = lambda p: np.stack([f(p @ R) for f, _ in parts])
    t = np.zeros(len(o), np.float32)
    act = np.arange(len(o))
    for _ in range(90):
        dd = D(o[act] + t[act, None] * d).min(0)
        t[act] += dd * 0.9
        act = act[(dd > 0.0015) & (t[act] < 4.2)]
        if not len(act):
            break
    hit = t < 4
    I = np.where(hit)[0]
    p = o[I] + t[I, None] * d
    e = 0.004
    n = np.stack([D(p + V(*(np.eye(3)[i] * e))).min(0) - D(p - V(*(np.eye(3)[i] * e))).min(0) for i in range(3)], -1)
    n /= ln(n)[:, None] + 1e-9
    ids = D(p).argmin(0)
    mat = np.empty(len(p), "U8")
    q = p @ R
    nq = n @ R
    for i, (f, m) in enumerate(parts):
        k = ids == i
        if k.any():
            mat[k] = m if isinstance(m, str) else m(q[k], nq[k])
    ao = np.ones(len(p))
    for h, w in ((0.05, 0.9), (0.12, 0.8), (0.25, 0.55)):
        ao -= w * np.clip(h - D(p + n * h).min(0), 0, h) / h * 0.4
    L = V(-0.5, 0.72, 0.55)
    L /= np.linalg.norm(L)
    sh = np.ones(len(p))
    tt = np.full(len(p), 0.04)
    for _ in range(22):
        dd = D(p + n * 0.01 + L * tt[:, None]).min(0)
        sh = np.minimum(sh, np.clip(9 * dd / tt, 0, 1))
        tt += np.clip(dd, 0.02, 0.15)
    G = dict(hit=hit.reshape(N, N), names=names)

    def full(v, fill=0):
        a = np.full((N * N,) + v.shape[1:], fill, v.dtype)
        a[I] = v
        return a.reshape((N, N) + v.shape[1:])

    G["id"] = full(np.array([names.index(m) for m in mat]), -1)
    G["n"] = full(n)
    G["z"] = full(p[:, 2], -9.0)
    G["part"] = full(ids, -1)
    dif = np.clip(n @ L, 0, 1) * sh
    H = L + V(0, 0, 1)
    H /= np.linalg.norm(H)
    G["lit"] = full(np.clip(0.2 + 0.2 * (n[:, 1] * 0.5 + 0.5) + 0.72 * dif, 0, 1) * np.clip(ao, 0.35, 1))
    G["spec"] = full(np.clip(n @ H, 0, 1) * sh)
    G["ao"] = full(ao)
    return G


def SP(c, r):
    return lambda p: sph(p, c, r)


def EL(c, r):
    return lambda p: ell(p, c, r)


def CP(a, b, ra, rb=None):
    return lambda p: cap(p, a, b, ra, rb)


def CY(c, r, h, ax=1, rd=0.02):
    return lambda p: cyl(p, c, r, h, ax, rd)


def BX(c, b, rd=0.03):
    return lambda p: box(p, c, b, rd)


def HX(c, r, h, rd=0.03):
    return lambda p: hexp(p, c, r, h, rd)


def TO(c, R, r, ax=1):
    o = [i for i in range(3) if i != ax]

    def f(p):
        q = p - V(*c)
        return np.hypot(np.hypot(q[..., o[0]], q[..., o[1]]) - R, q[..., ax]) - r

    return f


def ARC(c, R, r, a0, a1, ax=2, n=14):
    A = np.radians(np.linspace(a0, a1, n))
    o = [i for i in range(3) if i != ax]
    P = np.tile(np.array(c, float), (n, 1))
    P[:, o[0]] += np.cos(A) * R
    P[:, o[1]] += np.sin(A) * R
    return PT(P, r)


def PT(P, r):
    return U(*[CP(tuple(a), tuple(b), r) for a, b in zip(P, P[1:])])


def U(*f):
    return lambda p: np.minimum.reduce([g(p) for g in f])


def SU(k, *f):
    def h(p):
        d = f[0](p)
        for g in f[1:]:
            d = smin(d, g(p), k)
        return d

    return h


def MI(a, *b):
    def h(p):
        d = a(p)
        for g in b:
            d = np.maximum(d, -g(p))
        return d

    return h


def IN(*f):
    return lambda p: np.maximum.reduce([g(p) for g in f])


def T(f, r=(0, 0, 0), t=(0, 0, 0), s=1):
    R = rot(*r)
    return lambda p: f((p - V(*t)) @ R / s) * s


def PR(P, h, rd=0.015, t=(0, 0, 0)):
    P = np.array(P, float)

    def f(p):
        x = p[..., 0] - t[0]
        y = p[..., 1] - t[1]
        d = np.full(x.shape, 1e9)
        s = np.ones(x.shape)
        for i in range(len(P)):
            a, b = P[i], P[i - 1]
            e = b - a
            wx = x - a[0]
            wy = y - a[1]
            k = np.clip((wx * e[0] + wy * e[1]) / (e @ e), 0, 1)
            d = np.minimum(d, (wx - e[0] * k) ** 2 + (wy - e[1] * k) ** 2)
            c1 = y >= a[1]
            c2 = y < b[1]
            c3 = e[0] * wy > e[1] * wx
            s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        d = s * np.sqrt(d) + rd
        z = abs(p[..., 2] - t[2]) - h + rd
        return np.minimum(np.maximum(d, z), 0) + np.hypot(np.maximum(d, 0), np.maximum(z, 0)) - rd

    return f


def STAR(c, R, r, n=5, h=0.06):
    return PR(
        [
            ((R if i % 2 == 0 else r) * np.sin(np.pi * i / n), (R if i % 2 == 0 else r) * np.cos(np.pi * i / n))
            for i in range(2 * n)
        ],
        h,
        0.01,
        c,
    )


BOLT = [(0.12, 0.5), (-0.26, -0.06), (-0.03, -0.06), (-0.14, -0.5), (0.26, 0.08), (0.03, 0.08)]


def BO(c, s=1, h=0.06):
    return PR([(x * s, y * s) for x, y in BOLT], h, 0.01, c)


def SPK(c, R, n=14, w=0.05):
    return U(
        SP(c, R * 0.4),
        *[CP(c, tuple(np.array(c) + v * R * (0.7 + 0.3 * ((i * 0.618) % 1))), w, 0.006) for i, v in enumerate(fib(n))]
    )


def SHIELD(s=1, h=0.12):
    return PR(
        [
            (0, 0.95 * s),
            (0.42 * s, 0.78 * s),
            (0.78 * s, 0.72 * s),
            (0.76 * s, 0.05 * s),
            (0.5 * s, -0.5 * s),
            (0, -0.92 * s),
            (-0.5 * s, -0.5 * s),
            (-0.76 * s, 0.05 * s),
            (-0.78 * s, 0.72 * s),
            (-0.42 * s, 0.78 * s),
        ],
        h,
        0.04,
    )


def BUL(c, L, r, rz=0, ry=0):
    "bullet pointing +x; returns parts"
    K = lambda f: T(f, (0, ry, rz), c)
    return [
        (K(CY((-0.22 * L, 0, 0), r, 0.28 * L, 0, 0.02)), D),
        (K(EL((0.06 * L, 0, 0), (0.44 * L, r * 0.93, r * 0.93))), S),
        (K(CY((-0.02 * L, 0, 0), r * 1.08, 0.03 * L, 0, 0.01)), L_),
        (K(CY((-0.46 * L, 0, 0), r * 1.1, 0.04 * L, 0, 0.01)), S),
    ]


def SHIP(c, s=1, r=(0, 0, 0)):
    K = lambda f: T(f, r, c, s)
    return [
        (K(EL((0, 0.05, 0), (0.16, 0.62, 0.13))), S),
        (
            K(
                PR(
                    [
                        (0, 0.25),
                        (0.62, -0.32),
                        (0.6, -0.48),
                        (0.15, -0.36),
                        (-0.15, -0.36),
                        (-0.6, -0.48),
                        (-0.62, -0.32),
                    ],
                    0.045,
                )
            ),
            D,
        ),
        (K(EL((0, 0.2, 0.1), (0.07, 0.2, 0.07))), G),
        (K(U(CY((0.3, -0.38, 0), 0.07, 0.14), CY((-0.3, -0.38, 0), 0.07, 0.14))), S),
    ]


def BATT(c, s=1):
    K = lambda f: T(f, (0, 0, 0), c, s)
    return [
        (K(CY((0, -0.05, 0), 0.42, 0.68, 1, 0.05)), D),
        (K(U(CY((0, 0.66, 0), 0.44, 0.08), CY((0, -0.76, 0), 0.44, 0.08))), S),
        (K(CY((0, 0.8, 0), 0.18, 0.08)), L_),
        (K(U(CY((0, 0.35, 0), 0.435, 0.025), CY((0, -0.45, 0), 0.435, 0.025))), M),
    ]
