#!/usr/bin/env python3
"""Furry Rice pixel wallpapers: original 4K pixel-art landscapes in a Terraria-like style.

Every scene is painted procedurally at 480x270 (parallax layers: sky, mountains,
hills, tree line, trees, ground) and then scaled x8 with nearest neighbour, so
the pixels stay sharp at 3840x2160. Nothing is copied from any game: shapes,
palettes and textures all come from the code below. Fixed seeds: the same run
gives the same pictures.

Usage:  tools/pixel-wallpapers.py [out_dir] [--only forest,snow] [--scale 8]
Needs:  python-numpy, python-pillow
"""
import argparse
import math
import os

import numpy as np
from PIL import Image

W, H = 480, 270
YY, XX = np.mgrid[0:H, 0:W]
_B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], float) / 16
BAY = _B4[YY % 4, XX % 4]          # ordered-dither threshold per pixel
LIGHT = [0.55, 0.85]               # light direction: comes from the upper left


# ── colours & dithering ──────────────────────────────────────────────────────
def C(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def P(*hexes):
    return np.array([C(h) for h in hexes])


def mix(a, b, k):
    return a + (b - a) * k


def ramp(stops, n):
    """[(t, '#hex'), ...] -> n colours along the stops."""
    out = []
    for i in range(n):
        t = i / (n - 1)
        j = 0
        while j < len(stops) - 2 and t > stops[j + 1][0]:
            j += 1
        (t0, c0), (t1, c1) = stops[j], stops[j + 1]
        out.append(mix(C(c0), C(c1), min(max((t - t0) / max(t1 - t0, 1e-9), 0), 1)))
    return np.array(out)


def banded(t, cols, sharp=2.5, bay=BAY):
    """Value 0..1 -> flat colour bands with ordered dither only at the seams."""
    n = len(cols)
    v = np.clip(t, 0, 1) * (n - 1)
    b = np.floor(v)
    f = np.clip((v - b - 0.5) * sharp + 0.5, 0, 1)
    return cols[np.clip(b + (bay < f), 0, n - 1).astype(int)]


def quant(v, levels, sharp=2.0, bay=BAY):
    v = np.clip(v, 0, 1) * levels
    b = np.floor(v)
    f = np.clip((v - b - 0.5) * sharp + 0.5, 0, 1)
    return np.minimum(b + (bay < f), levels) / levels


def hashn(x, y, s=0.0):
    v = np.sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453
    return v - np.floor(v)


# ── noise ────────────────────────────────────────────────────────────────────
def noise1(rng, n, feat, octaves=4, persist=0.5):
    out = np.zeros(n)
    amp, tot = 1.0, 0.0
    for _ in range(octaves):
        pts = rng.random(int(n / feat) + 3)
        x = np.arange(n) / feat
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        out += amp * (pts[i] * (1 - f) + pts[i + 1] * f)
        tot += amp
        amp *= persist
        feat = max(feat / 2, 1)
    return (out - out.min()) / (out.max() - out.min() + 1e-9)


def noise2(rng, feat, octaves=3, persist=0.5):
    out = np.zeros((H, W))
    amp = 1.0
    for _ in range(octaves):
        g = rng.random((int(H / feat) + 3, int(W / feat) + 3))
        y, x = YY / feat, XX / feat
        iy, ix = y.astype(int), x.astype(int)
        fy, fx = y - iy, x - ix
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        top = g[iy, ix] * (1 - fx) + g[iy, ix + 1] * fx
        bot = g[iy + 1, ix] * (1 - fx) + g[iy + 1, ix + 1] * fx
        out += amp * (top * (1 - fy) + bot * fy)
        amp *= persist
        feat = max(feat / 2, 1)
    return (out - out.min()) / (out.max() - out.min() + 1e-9)


def smooth(a, k):
    p = np.pad(a, k, mode="edge")
    return np.convolve(p, np.ones(2 * k + 1) / (2 * k + 1), mode="same")[k:-k]


# ── layers ───────────────────────────────────────────────────────────────────
class Layer:
    def __init__(self):
        self.c = np.zeros((H, W, 3))
        self.m = np.zeros((H, W), bool)

    def fill(self, mask, col):
        col = np.asarray(col, float)
        self.c[mask] = col[mask] if col.ndim == 3 else col
        self.m |= mask

    def px(self, x, y, col):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < W and 0 <= y < H:
            self.c[y, x] = col
            self.m[y, x] = True

    def erase(self, mask):
        self.m &= ~mask


def comp(img, L, haze=None, k=0.0):
    col = L.c[L.m]
    if haze is not None and k:
        col = mix(col, C(haze), k)
    img[L.m] = col


def shift(m, dy, dx, fill=True):
    out = np.full_like(m, fill)
    out[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = \
        m[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return out


def shade_edges(L, hi=0.25, lo=0.3, light="#fff6dc", dark="#0c0912", mask=None):
    m = L.m if mask is None else mask
    top = m & ~shift(m, 1, 0)
    left = m & ~shift(m, 0, 1)
    bot = m & ~shift(m, -1, 0)
    right = m & ~shift(m, 0, -1)
    d = bot | right
    L.c[d] = mix(L.c[d], C(dark), lo)
    t = (top | left) & ~d
    L.c[t] = mix(L.c[t], C(light), hi)


def paint_disc(L, cx, cy, r, fn, sy=1.0, ymax=None, rough=0.0):
    """Fill an ellipse (radius r, vertical squash sy); fn(dx, dy, d, bay, xx, yy) -> colours."""
    if r <= 0:
        return
    y0, y1 = max(int(cy - r * sy - 1), 0), min(int(cy + r * sy + 2), H)
    x0, x1 = max(int(cx - r - 1), 0), min(int(cx + r + 2), W)
    if y0 >= y1 or x0 >= x1:
        return
    yy, xx = YY[y0:y1, x0:x1], XX[y0:y1, x0:x1]
    dx, dy = xx - cx, yy - cy
    d = np.hypot(dx, dy / sy) / r
    if rough:
        ang = np.arctan2(dy, dx)
        d = d / (1 + rough * (0.6 * np.sin(ang * 7 + cx * 1.3) + 0.9 * (hashn(xx // 2, yy // 2, cx) - 0.5)))
    m = d <= 1.0
    if ymax is not None:
        m &= yy <= ymax
    cols = fn(dx, dy, d, BAY[y0:y1, x0:x1], xx, yy)
    sub = L.c[y0:y1, x0:x1]
    sub[m] = cols[m]
    L.m[y0:y1, x0:x1] |= m


def flat(col):
    c = C(col) if isinstance(col, str) else np.asarray(col, float)
    return lambda dx, dy, d, bay, xx, yy: np.broadcast_to(c, dx.shape + (3,))


def line(L, x0, y0, x1, y1, col):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(n - 1, 1)
        L.px(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, col)


# ── sky things ───────────────────────────────────────────────────────────────
def sky(stops, n=10, top=0, bottom=H, sharp=2.5):
    t = (YY - top) / (bottom - top)
    return banded(t, ramp(stops, n), sharp).astype(float)


def glow(img, cx, cy, r, col, k=0.5, levels=5, power=2.0, mask=None):
    g = np.clip(1 - np.hypot(XX - cx, YY - cy) / r, 0, 1) ** power * k
    q = quant(g, levels)
    if mask is not None:
        q = q * mask
    img[:] = mix(img, C(col), q[..., None])


def stars(img, rng, n, ymax, cols=("#ffffff", "#fff3b0", "#bfe3ff", "#ffd0f0"), big=8, mask=None):
    pal = P(*cols)
    for _ in range(n):
        x, y = rng.integers(W), int(ymax * rng.random() ** 1.3)
        if mask is not None and not mask[y, x]:
            continue
        img[y, x] = mix(img[y, x], pal[rng.integers(len(pal))], 0.3 + 0.7 * rng.random())
    for _ in range(big):
        x, y = rng.integers(4, W - 4), rng.integers(3, int(ymax * 0.8))
        if mask is not None and not mask[y, x]:
            continue
        c = pal[rng.integers(len(pal))]
        img[y, x] = c
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            img[y + dy, x + dx] = mix(img[y + dy, x + dx], c, 0.75)
        if rng.random() < 0.5:
            for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
                img[y + dy, x + dx] = mix(img[y + dy, x + dx], c, 0.35)


def sun(img, cx, cy, r, cols=("#ffb03b", "#ffd966", "#fff7d6"), glow_col="#fff2c0", gk=0.55, gr=6):
    glow(img, cx, cy, r * gr, glow_col, gk, 6, 1.6)
    glow(img, cx, cy, r * 2.2, cols[2], 0.55, 4, 1.2)
    L = Layer()
    pal = P(*cols)
    paint_disc(L, cx, cy, r, lambda dx, dy, d, bay, xx, yy: banded(1 - d ** 2 * 0.9, pal, 2, bay))
    comp(img, L)


def moon(img, cx, cy, r, rng, cols=("#8f93a8", "#c8ccd8", "#f4f1e8"), glow_col="#c8d8ff", gk=0.4):
    glow(img, cx, cy, r * 5, glow_col, gk, 5, 1.8)
    L = Layer()
    pal = P(*cols)
    paint_disc(L, cx, cy, r, lambda dx, dy, d, bay, xx, yy:
               banded(0.55 - (dx * 0.6 + dy * 0.5) / r * 0.45 - (d > 0.85) * 0.2, pal, 2, bay))
    for _ in range(int(r * 0.6)):
        a, rr = rng.random() * 6.28, rng.random() ** 0.7 * r * 0.75
        cr = rng.uniform(1, max(1.5, r * 0.22))
        paint_disc(L, cx + math.cos(a) * rr, cy + math.sin(a) * rr, cr,
                   lambda dx, dy, d, bay, xx, yy: np.where(((d > 0.55) & (dx + dy > 0))[..., None],
                                                            mix(pal[1], pal[2], 0.6), mix(pal[0], pal[1], 0.4)))
    L.m &= np.hypot(XX - cx, YY - cy) <= r + 0.3
    comp(img, L)


def cloud(L, cx, cy, w, rng, cols, sy=1.0):
    pal = P(*cols)
    n = max(3, int(w / 7))
    hgt = w * 0.26 * sy
    for i in range(n):
        t = i / (n - 1)
        r = w * 0.15 * (0.55 + 0.75 * math.sin(math.pi * t)) * rng.uniform(0.85, 1.15)
        bx = cx - w / 2 + w * t + rng.uniform(-2, 2)
        by = cy - r * 0.35 * sy
        paint_disc(L, bx, by, r,
                   lambda dx, dy, d, bay, xx, yy: banded((cy + 2 - yy) / (hgt + 2) + 0.15 - (d > 0.9) * 0.1, pal, 2.5, bay),
                   sy=sy, ymax=cy + 2)


def shooting_star(img, x, y, ln, dx=-1.0, dy=0.45, col="#ffffff"):
    c = C(col)
    for i in range(ln):
        px, py = int(x + dx * i * 1.0), int(y + dy * i)
        if 0 <= px < W and 0 <= py < H:
            k = (1 - i / ln) ** 1.2
            img[py, px] = mix(img[py, px], c, k)
    glow(img, x, y, 6, col, 0.5, 3)


# ── land ─────────────────────────────────────────────────────────────────────
def ridge(rng, base, amp, feat, cols, octaves=4, ridged=False, plateau=None, snow=None, snow_line=None,
          lightk=0.35, vfade=0.25, profile=None):
    n = noise1(rng, W, feat, octaves)
    if ridged:
        n = (1 - np.abs(2 * n - 1)) ** 1.4
        n = (n - n.min()) / (n.max() - n.min())
    if plateau:
        n = np.minimum(n, plateau) / plateau
    topf = base - n * amp
    if profile is not None:
        topf = topf + profile
    top = np.round(topf).astype(int)
    g = np.gradient(smooth(topf, 2))
    lit = np.clip(0.5 - g * lightk * (1 if LIGHT[0] > 0 else -1), 0, 1)
    m = YY >= top[None, :]
    depth = np.clip((YY - top[None, :]) / (amp * 0.8 + 12), 0, 1)
    L = Layer()
    pal = P(*cols)
    L.fill(m, banded(lit[None, :] * (1 - vfade) + (1 - depth) * vfade, pal, 2))
    if snow:
        sd = 2 + noise1(rng, W, 6, 2) * 6 + np.clip(snow_line - topf, 0, 40) * 0.35
        sm = m & (YY < (top + sd)[None, :]) & (topf < snow_line)[None, :]
        L.fill(sm, banded(np.broadcast_to(lit[None, :], (H, W)), P(*snow), 2))
    return L, top


def treeline(rng, base, amp, feat, cols, kind="round", rmin=3, rmax=7, step=(3, 6), snow=None):
    pal = P(*cols)
    L = Layer()
    gl = base - noise1(rng, W, feat, 3) * amp
    L.fill(YY >= gl[None, :].astype(int), pal[max(len(pal) // 2 - 1, 0)])
    x = -6
    while x < W + 6:
        r = int(rng.integers(rmin, rmax + 1))
        gy = gl[min(max(x, 0), W - 1)]
        if kind == "round":
            paint_disc(L, x, gy - r * 0.55, r, lambda dx, dy, d, bay, xx, yy:
                       banded(0.45 - (dx * LIGHT[0] + dy * LIGHT[1]) / r * 0.5, pal, 2, bay))
        else:
            h = r * 3
            yy0 = gy - h
            for y in range(int(yy0), int(gy) + 1):
                hw = (y - yy0) / h * r * 0.9
                for xx in range(int(x - hw), int(x + hw) + 1):
                    side = (xx - x) / (hw + 1) * (1 if LIGHT[0] > 0 else -1)
                    if snow and (y - yy0) % 6 < 1 and abs(xx - x) < hw:
                        L.px(xx, y, C(snow))
                    else:
                        L.px(xx, y, pal[min(len(pal) - 1, max(0, int((0.55 - side * 0.5) * len(pal))))])
        x += int(rng.integers(*step))
    return L


def terrain(rng, base, amp, feat, grass, dirt, stones=None, grass_depth=3, blades=0.35, octaves=3,
            strata=False, flat=None, profile=None):
    """Foreground ground: grassy top, textured dirt, buried stones. Returns (layer, surface y per x)."""
    n = noise1(rng, W, feat, octaves)
    topf = base - n * amp
    if flat:
        x0, x1, fy = flat
        k = np.clip(np.minimum(np.arange(W) - x0, x1 - np.arange(W)) / 18, 0, 1)
        topf = topf * (1 - k) + fy * k
    if profile is not None:
        topf = topf + profile
    top = np.round(topf).astype(int)
    L = Layer()
    m = YY >= top[None, :]
    depth = YY - top[None, :]
    tex = noise2(rng, 3, 2)
    dp = P(*dirt)
    tv = 1 - np.clip(depth / 70, 0, 1) * 0.55 - (tex - 0.5) * 0.5
    if strata:
        tv += np.sin(YY * 0.55 + noise2(rng, 20, 2) * 4) * 0.18
    L.fill(m, banded(tv, dp, 2))
    speck = m & (hashn(XX, YY, 3) < 0.04) & (depth > grass_depth + 2)
    L.c[speck] = mix(L.c[speck], dp[0], 0.6)
    if stones:
        sp = P(*stones)
        for _ in range(int(W / 14)):
            x = rng.integers(W)
            y = top[x] + rng.integers(grass_depth + 4, max(grass_depth + 6, H - top[x]))
            r = rng.uniform(1.5, 4.5)
            paint_disc(L, x, y, r, lambda dx, dy, d, bay, xx, yy:
                       banded(0.5 - (dx * 0.6 + dy * 0.8) / r * 0.6, sp, 2, bay), sy=rng.uniform(0.6, 1.0))
        L.m &= m
    if grass:
        gp = P(*grass)
        gd = grass_depth + rng.integers(0, 3, W)
        gm = m & (depth < gd[None, :])
        L.fill(gm, banded(1 - depth / gd[None, :] + (hashn(XX, YY, 5) - 0.5) * 0.3, gp, 2))
        for x in range(W):
            if rng.random() < blades:
                for k in range(1, int(rng.integers(1, 4))):
                    L.px(x, top[x] - k, gp[-1] if k == 1 else gp[-2])
    return L, top


# ── trees & props ────────────────────────────────────────────────────────────
def leaf_blob(L, cx, cy, r, pal, sy=1.0, tex=0.25, rough=0.22):
    def fn(dx, dy, d, bay, xx, yy):
        light = -(dx * LIGHT[0] + dy / sy * LIGHT[1]) / r
        v = 0.5 + light * 0.55 - (d > 0.82) * 0.18 + (hashn(xx // 2, yy // 2, cx) - 0.5) * tex
        return banded(v, pal, 2.5, bay)
    paint_disc(L, cx, cy, r, fn, sy, rough=rough)


def trunk(L, x, y0, y1, w, tr):
    x0 = x - w // 2
    left = 2 if LIGHT[0] > 0 else 0
    for y in range(int(y0), int(y1) + 1):
        for i in range(w):
            col = tr[left] if i == 0 else tr[2 - left] if i == w - 1 else tr[1]
            L.px(x0 + i, y, col)
    return x0


def tree_round(L, x, gy, h, rng, trunk_cols, leaves, R=None, blobs=7, sy=1.0, spread=0.7):
    tr, lc = P(*trunk_cols), (P(*leaves) if isinstance(leaves[0], str) else None)
    w = 3 if h < 50 else 4 if h < 90 else 5
    top = gy - h
    x0 = trunk(L, x, top, gy + 1, w, tr)
    for _ in range(h // 5):
        L.px(x0 + rng.integers(1, w), rng.integers(top, gy), tr[0])
    for k in (1, 2):
        L.px(x0 - k, gy + 2 - k, tr[1]); L.px(x0 + w - 1 + k, gy + 2 - k, tr[0])
    L.px(x0 - 1, gy - 1, tr[1])
    R = R or max(6, int(h * 0.4))

    def pal():
        return lc if lc is not None else P(*leaves[rng.integers(len(leaves))])
    for side in (-1, 1):
        if rng.random() < 0.75:
            by, ln = int(gy - h * rng.uniform(0.3, 0.55)), int(rng.integers(4, 8))
            bx = x0 + (w if side > 0 else -1)
            for k in range(ln):
                L.px(bx + side * k, by - k // 2, tr[1]); L.px(bx + side * k, by - k // 2 + 1, tr[0])
            leaf_blob(L, bx + side * ln, by - ln // 2 - 1, rng.uniform(3, 5), pal())
    bl = [(x, top, R * 0.78)]
    for _ in range(int(blobs * 1.8)):
        bl.append((x + rng.normal() * R * spread, top + rng.uniform(-0.75, 0.5) * R * sy,
                   R * rng.uniform(0.3, 0.52)))
    bl.sort(key=lambda b: -b[1])
    for bx, by, br in bl:
        leaf_blob(L, bx, by, br, pal(), sy)


def tree_dead(L, x, gy, h, rng, trunk_cols, leaves=None, thorn="#8a6ac0"):
    """Bare twisted tree: recursive branches, a few small leaf clumps and thorns."""
    tr = P(*trunk_cols)
    lp = P(*leaves) if leaves else None
    split = gy - h * 0.5
    trunk(L, x, split, gy + 1, 4 if h > 60 else 3, tr)
    for k in (1, 2):
        L.px(x - 2 - k, gy + 2 - k, tr[1]); L.px(x + 1 + k, gy + 2 - k, tr[0])

    def branch(x0, y0, ang, ln, depth):
        x1, y1 = x0 + math.cos(ang) * ln, y0 - math.sin(ang) * ln
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n):
            t = i / max(n - 1, 1)
            bx, by = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + math.sin(t * 3 + x0) * 1.2
            L.px(bx, by, tr[2] if depth >= 1 else tr[1])
            if depth >= 1:
                L.px(bx + 1, by, tr[1])
            if depth >= 2:
                L.px(bx + 2, by, tr[0]); L.px(bx + 1, by + 1, tr[0])
            if depth <= 1 and rng.random() < 0.12:
                L.px(bx + rng.choice((-1, 1)), by - 1, C(thorn))
        if depth > 0:
            for _ in range(2 if depth > 1 else int(rng.integers(1, 3))):
                branch(x1, y1, ang + rng.uniform(-0.75, 0.75), ln * rng.uniform(0.55, 0.78), depth - 1)
        elif lp is not None and rng.random() < 0.55:
            leaf_blob(L, x1, y1, rng.uniform(2.5, 4.5), lp)
    for a in (math.pi / 2 + rng.uniform(-0.4, 0.4), math.pi / 2 + rng.uniform(-0.9, -0.5),
              math.pi / 2 + rng.uniform(0.5, 0.9)):
        branch(x, split, a, h * rng.uniform(0.28, 0.4), 3)


def tree_pine(L, x, gy, h, rng, trunk_cols, leaves, snow=None, tiers=None):
    tr, lp = P(*trunk_cols), P(*leaves)
    trunk(L, x, gy - h * 0.3, gy + 1, 2 if h < 50 else 3, tr)
    n = tiers or max(3, h // 13)
    top = gy - h
    body = h * 0.82
    step = body / n
    for i in reversed(range(n)):
        ty0 = top + i * step * 0.92
        ty1 = ty0 + step * 1.45
        mhw = 2 + (i + 1) / n * h * 0.24
        y0, y1 = int(ty0), int(ty1)
        x0, x1 = int(x - mhw - 1), int(x + mhw + 2)
        yy, xx = YY[max(y0, 0):y1, max(x0, 0):min(x1, W)], XX[max(y0, 0):y1, max(x0, 0):min(x1, W)]
        if yy.size == 0:
            continue
        rel = (yy - ty0) / (ty1 - ty0)
        hw = rel * mhw + ((xx + yy) % 3 == 0) * (rel > 0.85)
        m = np.abs(xx - x) <= hw
        m &= ~((rel > 0.92) & ((xx % 2) == 0))
        v = 0.55 - (xx - x) / (mhw + 1) * 0.45 * (1 if LIGHT[0] > 0 else -1) - rel * 0.25 \
            + (hashn(xx, yy, x) - 0.5) * 0.2
        cols = banded(v, lp, 2.5, BAY[yy, xx])
        if snow is not None:
            above = np.abs(xx - x) > (rel - 1.5 / (ty1 - ty0)) * mhw
            sm = m & (above | (rel < 0.12)) & (hashn(xx, yy, 9) < 0.85)
            cols = np.where(sm[..., None], np.where((xx < x)[..., None], C(snow[1]), C(snow[0])), cols)
        sub = L.c[yy[0, 0]:yy[-1, 0] + 1, xx[0, 0]:xx[0, -1] + 1]
        sub[m] = cols[m]
        L.m[yy[0, 0]:yy[-1, 0] + 1, xx[0, 0]:xx[0, -1] + 1] |= m


def tree_palm(L, x, gy, h, rng, lean=10):
    tr = P("#6b4a2a", "#9a6e3e", "#c8985a")
    lp = P("#1f6a2a", "#2f8a3a", "#5ac54f", "#9ae070")
    tx, ty = x, gy - h
    for y in range(int(ty), gy + 2):
        t = (gy - y) / h
        cx = x + lean * t * t
        band = (y % 4 == 0)
        for i in range(3):
            col = tr[2] if i == 0 else tr[0] if i == 2 else tr[1]
            L.px(cx - 1 + i, y, mix(col, tr[0], 0.5) if band else col)
        tx = cx
    for a in np.linspace(0.15, math.pi - 0.15, 7):
        ln = rng.uniform(16, 24)
        pts = []
        for s in np.arange(0, ln, 0.5):
            pts.append((tx + 0.5 + math.cos(a) * s, ty - math.sin(a) * s * 0.7 + 0.018 * s * s))
        for j, (px_, py_) in enumerate(pts):
            k = j / len(pts)
            L.px(px_, py_, lp[2] if math.cos(a) * LIGHT[0] < 0.2 else lp[1])
            if j % 2 == 0 and k > 0.15:
                for d in range(1, 3 + int(3 * (1 - k))):
                    L.px(px_ + (0.5 if math.cos(a) > 0 else -0.5) * d * 0.3, py_ + d, lp[1] if d < 3 else lp[0])
        L.px(*pts[0], lp[3])
    for dx in (-1, 1, 0):
        paint_disc(L, tx + dx * 1.5 + 0.5, ty + 2, 1.4, flat("#5a3a1a"))


def cactus(L, x, gy, h, rng):
    pal = P("#1f5a2a", "#2f7a35", "#4fa04a", "#7fc86a")
    T = Layer()

    def col(x0, y0, w, hh):
        for y in range(int(y0), int(y0 + hh)):
            for i in range(w):
                rel = i / (w - 1)
                k = 3 if rel < 0.25 else 2 if rel < 0.6 else 1 if rel < 0.85 else 0
                if (y == int(y0)) and (i == 0 or i == w - 1):
                    continue
                T.px(x0 + i, y, pal[k])
    w = 7 if h > 30 else 5
    col(x - w // 2, gy - h, w, h + 2)
    for side in (-1, 1):
        if rng.random() < 0.8:
            ay = gy - h * rng.uniform(0.35, 0.6)
            ah = h * rng.uniform(0.3, 0.45)
            aw = w - 2
            ax = x + side * (w // 2 + 3) - aw // 2
            col(ax, ay - ah, aw, ah)
            for xx in range(min(x, ax), max(x, ax + aw)):
                for yy in range(int(ay), int(ay + aw - 1)):
                    T.px(xx, yy, pal[2] if yy == int(ay) else pal[1])
    shade_edges(T, 0.0, 0.45)
    for _ in range(h // 3):
        ys, xs = np.nonzero(T.m)
        i = rng.integers(len(ys))
        T.px(xs[i], ys[i], C("#e8f0c0"))
    L.c[T.m] = T.c[T.m]
    L.m |= T.m


def flower(L, x, y, col, stem="#2f8a3a", big=False):
    c = C(col)
    s = int(2 + big * 2)
    for k in range(1, s):
        L.px(x, y - k, C(stem))
    fy = y - s
    if big:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            L.px(x + dx, fy + dy, c)
        L.px(x, fy, C("#fff3b0"))
    else:
        L.px(x, fy, c)
        L.px(x + 1, fy, mix(c, np.zeros(3), 0.3))


def mushroom(L, x, y, cap="#e43b44", dots="#f4f1e8"):
    stem = C("#e8dcc0")
    L.px(x, y - 1, stem); L.px(x, y - 2, stem); L.px(x + 1, y - 1, mix(stem, np.zeros(3), 0.2))
    cc = C(cap)
    for dx in range(-2, 3):
        L.px(x + dx, y - 3, cc if abs(dx) < 2 else mix(cc, np.zeros(3), 0.3))
    for dx in range(-1, 2):
        L.px(x + dx, y - 4, mix(cc, C("#ffffff"), 0.15))
    L.px(x - 1, y - 3, C(dots)); L.px(x + 1, y - 4, C(dots))


def sunflower(L, x, y, h):
    for k in range(1, h):
        L.px(x, y - k, C("#2f8a3a"))
        if k in (h // 3, h // 2):
            L.px(x - 1 if k == h // 3 else x + 1, y - k, C("#5ac54f"))
            L.px(x - 2 if k == h // 3 else x + 2, y - k - 1, C("#5ac54f"))
    fy = y - h - 1
    paint_disc(L, x, fy, 2.9, lambda dx, dy, d, bay, xx, yy:
               np.where((d < 0.5)[..., None], C("#6b3e1d"),
                        np.where(((dx + dy) > 1)[..., None], C("#e0a020"), C("#ffd23a"))))


def sparkle(img, x, y, col, size=2):
    c = C(col)
    if not (size <= x < W - size and size <= y < H - size):
        return
    img[y, x] = mix(c, C("#ffffff"), 0.5)
    for k in range(1, size + 1):
        a = 0.85 if k == 1 else 0.45
        for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            img[y + dy, x + dx] = mix(img[y + dy, x + dx], c, a)


def birds(img, rng, n, x0, x1, y0, y1, col):
    c = C(col)
    for _ in range(n):
        x, y = rng.integers(x0, x1), rng.integers(y0, y1)
        for dx, dy in ((-2, -1), (-1, 0), (0, 0), (1, 0), (2, -1)):
            if 0 <= x + dx < W and 0 <= y + dy < H:
                img[y + dy, x + dx] = c


def reflect(img, y0, y1, tint, k, wob=1.2, mask=None):
    src = img.copy()
    for y in range(y0, y1):
        sy = max(2 * y0 - y - 1, 0)
        rel = (y - y0) / max(y1 - y0, 1)
        off = int(round(math.sin(y * 1.7) * wob * (0.3 + rel)))
        row = mix(np.roll(src[sy], off, axis=0), C(tint), min(k + rel * 0.25, 1))
        if mask is not None:
            img[y, mask[y]] = row[mask[y]]
        else:
            img[y] = row


def glitter(img, rng, cx, y0, y1, w0, wk, col, k=0.75, step=2):
    """Broken dashes of light on water under the sun/moon."""
    c = C(col)
    for y in range(y0, y1, step):
        w = w0 + (y - y0) * wk
        for _ in range(int(2 + w / 3)):
            x = int(cx + rng.uniform(-w, w))
            for i in range(int(rng.integers(2, 4 + int(w / 6)))):
                if 0 <= x + i < W:
                    img[y, x + i] = mix(img[y, x + i], c, k)


def ripples(img, rng, y0, y1, col, n, k=0.35, mask=None):
    c = C(col)
    for _ in range(n):
        y = rng.integers(y0, y1)
        x = rng.integers(W)
        ln = rng.integers(3, 4 + int(10 * (y - y0 + 4) / (y1 - y0 + 4)))
        for i in range(ln):
            if 0 <= x + i < W and (mask is None or mask[y, x + i]):
                img[y, x + i] = mix(img[y, x + i], c, k)


def chasm(L, x, top, w, rng, cols):
    """A deep crack in the ground (corruption/crimson): dark shaft with jagged walls."""
    pal = P(*cols)
    off_l = np.cumsum(rng.integers(-1, 2, H)) * 0.4
    off_r = np.cumsum(rng.integers(-1, 2, H)) * 0.4
    for y in range(top - 2, H):
        rel = (y - top) / (H - top)
        lx = int(x - w / 2 * (1 - rel * 0.2) + off_l[y])
        rx = int(x + w / 2 * (1 - rel * 0.2) + off_r[y])
        for xx in range(lx, rx + 1):
            e = min(xx - lx, rx - xx)
            col = pal[2] if e < 2 else pal[1] if e < 4 else pal[0]
            L.px(xx, y, mix(col, np.zeros(3), min(rel * 0.7, 0.7)))


def walk(L, rng, x, y, n, col, dx=(-1, 2), dy=(-1, 2), mask=None):
    c = C(col)
    for _ in range(n):
        if mask is None or (0 <= x < W and 0 <= y < H and mask[y, x]):
            L.px(x, y, c)
        x += int(rng.integers(*dx))
        y += int(rng.integers(*dy))


# ── scenes ───────────────────────────────────────────────────────────────────
def scene_forest(rng):
    img = sky([(0, "#3f78d8"), (0.55, "#78b4f2"), (1, "#d2eaff")], 9, 0, 205)
    sun(img, 392, 46, 13)
    cl = Layer()
    for cx, cy, w in ((70, 40, 70), (200, 62, 52), (300, 30, 44), (455, 84, 60), (130, 95, 36)):
        cloud(cl, cx, cy, w, rng, ("#a8c0e4", "#d8e6f8", "#ffffff"))
    comp(img, cl)
    L, _ = ridge(rng, 168, 78, 70, ("#4d6fa8", "#6a8cc2", "#8eaedc"), ridged=True,
                 snow=("#c8daf2", "#f4f8ff"), snow_line=118)
    comp(img, L, "#bcd6f2", 0.25)
    L, _ = ridge(rng, 192, 34, 90, ("#3a7a58", "#4c9464", "#68ae72"))
    comp(img, L, "#b8d8e8", 0.3)
    comp(img, treeline(rng, 208, 10, 60, ("#22603e", "#2f7a4a", "#46955a"), rmin=4, rmax=8), "#b8d8e8", 0.12)
    T, top = terrain(rng, 238, 18, 140, ("#2f8a3a", "#5ac54f", "#8fe060"), ("#4a2a14", "#6b3e1d", "#8a5428"),
                     ("#4a4d5c", "#7a7f8f", "#b0b4c0"))
    back = Layer()
    for x in (18, 108, 172, 268, 338, 446):
        x = x + rng.integers(-8, 9)
        tree_round(back, x, top[x] - 2, int(rng.integers(36, 52)), rng, ("#4a2c16", "#6b3e1d", "#8a5428"),
                   ("#1f5a30", "#2f7a3a", "#46954a"), blobs=5)
    comp(img, back, "#a8c8d8", 0.28)
    front = Layer()
    for x, h in ((54, 112), (222, 88), (402, 124)):
        tree_round(front, x, top[x], h, rng, ("#4a2a14", "#7a4a22", "#a8703a"),
                   ("#1a5a2a", "#2f8a3a", "#4caa44", "#7fd060"), blobs=9)
    comp(img, front)
    comp(img, T)
    D = Layer()
    for _ in range(70):
        x = int(rng.integers(2, W - 2))
        flower(D, x, top[x], ("#ff5a6a", "#ffd23a", "#ffffff", "#c88aff", "#ff9a3a")[rng.integers(5)],
               big=rng.random() < 0.3)
    for x in (140, 151, 318, 330):
        sunflower(D, x, top[x], int(rng.integers(10, 15)))
    for x in (95, 262, 285, 460):
        mushroom(D, x, top[x])
    comp(img, D)
    return img


def scene_corruption(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#1a1428"), (0.5, "#3d2f5a"), (0.85, "#7a6698"), (1, "#a894c0")], 10, 0, 210)
    sun(img, 120, 70, 15, ("#a890c8", "#c8b8e0", "#ece4f4"), "#b8a0d8", 0.45)
    cl = Layer()
    for cx, cy, w in ((60, 30, 80), (250, 50, 90), (420, 26, 70), (330, 96, 50)):
        cloud(cl, cx, cy, w, rng, ("#2a2140", "#3f3358", "#5a4c78"), sy=0.7)
    comp(img, cl)
    L, _ = ridge(rng, 175, 90, 55, ("#3a2f50", "#4a3f64", "#5c5078"), ridged=True)
    comp(img, L, "#8a78a8", 0.35)
    L, _ = ridge(rng, 205, 70, 14, ("#2a2038", "#382c4c", "#4a3c62"), ridged=True, octaves=3)
    comp(img, L, "#6a5888", 0.25)
    comp(img, treeline(rng, 214, 8, 50, ("#241c34", "#30264a", "#40345e"), rmin=3, rmax=6), "#5a4a78", 0.15)
    T, top = terrain(rng, 236, 20, 110, ("#4a3478", "#8a68c0", "#c8a8f0"), ("#221a30", "#32284a", "#463a64"),
                     ("#3a2f52", "#5a4a7a", "#8a78b0"))
    for x, w in ((150, 16), (345, 12)):
        chasm(T, x, top[x], w, rng, ("#08050e", "#3a2c58", "#8a72c0"))
    tr = Layer()
    for x, h in ((40, 96), (100, 60), (232, 120), (300, 66), (430, 104)):
        tree_dead(tr, x, top[x], h, rng, ("#1e1626", "#3a2c48", "#5e4c70"),
                  ("#3a2c5c", "#5c4888", "#8a72b8", "#b8a0e0"))
    comp(img, tr)
    comp(img, T)
    D = Layer()
    for _ in range(14):
        x = int(rng.integers(W))
        walk(D, rng, x, top[x] - 1, int(rng.integers(10, 30)), "#2a1f3a", dy=(-2, 1))
    for _ in range(22):
        x = int(rng.integers(2, W - 2))
        flower(D, x, top[x], ("#9a6ae0", "#5a3a8a", "#c8a0ff")[rng.integers(3)], stem="#3a2a58")
    glows = []
    for _ in range(9):
        x = int(rng.integers(6, W - 6))
        if any(abs(x - c) < 14 for c in (150, 345)):
            continue
        mushroom(D, x, top[x], "#8a4ad8", "#e0c8ff")
        glows.append((x, top[x] - 4))
    comp(img, D)
    for x, y in glows:
        glow(img, x, y, 12, "#b07aff", 0.45, 3)
    for _ in range(60):
        x, y = int(rng.integers(W)), int(rng.integers(40, 240))
        img[y, x] = mix(img[y, x], C("#c8a8ff"), 0.8)
        if rng.random() < 0.3:
            glow(img, x, y, 4, "#9a7ae0", 0.4, 2)
    return img


def scene_crimson(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#1a060a"), (0.45, "#4a1018"), (0.8, "#962a2a"), (1, "#d8603a")], 10, 0, 212)
    moon(img, 360, 62, 20, rng, ("#8a2a2a", "#c84a3a", "#f08a6a"), "#ff6a4a", 0.35)
    cl = Layer()
    for cx, cy, w in ((90, 36, 90), (230, 70, 70), (450, 110, 60)):
        cloud(cl, cx, cy, w, rng, ("#3a0e14", "#5a1820", "#7a2a2a"), sy=0.65)
    comp(img, cl)
    L, _ = ridge(rng, 180, 70, 80, ("#3a1016", "#4c161e", "#5e1e26"), octaves=3)
    comp(img, L, "#a83a32", 0.3)
    L = Layer()
    x = -4
    while x < W + 4:
        h, w = rng.uniform(25, 70), rng.uniform(5, 10)
        base = 212
        pal = P("#3a0c12", "#5a141c", "#7a2028", "#9a3038")
        paint_disc(L, x, base - h / 2, w / 2, lambda dx, dy, d, bay, xx, yy:
                   banded(0.55 - dx / (w / 2) * 0.4 - dy / h * 0.3, pal, 2, bay), sy=h / w)
        x += rng.integers(10, 34)
    comp(img, L, "#802a2a", 0.2)
    comp(img, treeline(rng, 216, 8, 50, ("#2a080e", "#3e0e16", "#561620"), rmin=3, rmax=7), "#702424", 0.15)
    T, top = terrain(rng, 236, 18, 100, ("#7a1820", "#c43a3a", "#f06a5a"), ("#2a0a10", "#44141c", "#5e1c26"),
                     ("#5a1a22", "#8a2a32", "#c05050"), grass_depth=4)
    vm = T.m & (YY > top[None, :] + 6)
    for _ in range(16):
        x = int(rng.integers(W))
        walk(T, rng, x, top[x] + 6, int(rng.integers(30, 80)), "#8a2432", dy=(0, 2), mask=vm)
    tr = Layer()
    for x, h in ((44, 92), (162, 60), (238, 78), (410, 104)):
        tree_round(tr, x, top[x], h, rng, ("#2a1012", "#48201e", "#6a3228"),
                   ("#6a1018", "#a0202a", "#d0403a", "#f07a5a"), blobs=7)
    comp(img, tr)
    comp(img, T)
    D = Layer()
    for _ in range(26):
        x = int(rng.integers(3, W - 3))
        c = ("#d83a3a", "#ff7a5a")[rng.integers(2)]
        paint_disc(D, x, top[x] - 1, rng.uniform(1.2, 2.6), lambda dx, dy, d, bay, xx, yy:
                   np.where(((dx < 0) & (dy < 0))[..., None], C("#ffb09a"), C(c)))
    for _ in range(18):
        x = int(rng.integers(W))
        for k in range(int(rng.integers(2, 6))):
            D.px(x, top[x] + 1 + k, C("#f5c842") if k < 3 else C("#b07818"))
    comp(img, D)
    for _ in range(50):
        x, y = int(rng.integers(W)), int(rng.integers(20, 230))
        img[y, x] = mix(img[y, x], C("#ff6a4a"), 0.75)
    return img


def scene_hallow(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#6ab4f8"), (0.5, "#a8c4ff"), (0.8, "#e0c4ff"), (1, "#ffe0f0")], 10, 0, 205)
    rb = ("#ff6a8a", "#ffa85a", "#ffe86a", "#7ae07a", "#6ac8ff", "#8a7aff", "#c87aff")
    d = np.hypot(XX - 250, (YY - 250) * 1.0)
    for i, c in enumerate(rb):
        r0 = 190 - i * 4
        band = (d <= r0) & (d > r0 - 4)
        q = quant(np.clip(0.5 - (YY - 120) / 160, 0, 0.5) * band, 3)
        img[:] = mix(img, C(c), q[..., None] * 0.9)
    sun(img, 90, 50, 12, ("#ffd0f0", "#fff0f8", "#ffffff"), "#ffe8ff", 0.5)
    cl = Layer()
    for cx, cy, w in ((180, 40, 60), (380, 30, 80), (40, 100, 50), (300, 110, 40)):
        cloud(cl, cx, cy, w, rng, ("#e0b8e8", "#f4dcf4", "#ffffff"))
    comp(img, cl)
    L, _ = ridge(rng, 170, 76, 65, ("#8a7ad0", "#a494e2", "#c0b4f2"), ridged=True,
                 snow=("#e8e0ff", "#ffffff"), snow_line=125)
    comp(img, L, "#f0e0ff", 0.3)
    L = Layer()
    for x, h, c in ((80, 70, 0), (100, 46, 1), (330, 84, 1), (350, 56, 0), (312, 40, 0), (460, 60, 1)):
        pal = (P("#b04a90", "#e07ab8", "#ffb0dc", "#fff0fa"), P("#3a88c0", "#5ac0e8", "#a8ecff", "#f0ffff"))[c]
        w = h * 0.22
        for y in range(int(205 - h), 210):
            rel = (y - (205 - h)) / h
            hw = w * min(1, rel * 2.2)
            for xx in range(int(x - hw), int(x + hw) + 1):
                s = (xx - x) / (hw + 0.5)
                k = 3 if abs(s + 0.25) < 0.12 else 2 if s < -0.2 else 1 if s < 0.4 else 0
                L.px(xx, y, pal[k])
    comp(img, L, "#f0e0ff", 0.12)
    L, _ = ridge(rng, 205, 24, 80, ("#4aa8c0", "#64c4d4", "#8ae0e4"))
    comp(img, L, "#e8e0ff", 0.25)
    T, top = terrain(rng, 238, 16, 130, ("#2aa0b0", "#5ee0e0", "#c0fff4"), ("#8a7ea0", "#a89cbc", "#c8bed8"),
                     ("#d070b0", "#f0a0d0", "#ffe0f4"))
    tr = Layer()
    leaves = (("#b04a8a", "#e07ab0", "#ffb0d8"), ("#3a90c0", "#5ac8e8", "#b0f4ff"),
              ("#c09030", "#f0c840", "#fff4a8"), ("#7a5ad0", "#a88af0", "#dcc8ff"))
    for i, (x, h) in enumerate(((36, 96), (150, 64), (250, 110), (380, 74), (452, 92))):
        tree_round(tr, x, top[x], h, rng, ("#7a6a8a", "#a898b8", "#d8cce4"), leaves[(i * 3 + 1) % 4], blobs=8)
    comp(img, tr)
    comp(img, T)
    D = Layer()
    for _ in range(80):
        x = int(rng.integers(2, W - 2))
        flower(D, x, top[x], ("#ff7ab6", "#7fdcff", "#fff3b0", "#c88aff", "#ffffff")[rng.integers(5)],
               stem="#2a9aa8", big=rng.random() < 0.3)
    comp(img, D)
    for _ in range(40):
        x, y = int(rng.integers(6, W - 6)), int(rng.integers(20, 250))
        sparkle(img, x, y, ("#ffffff", "#ffd0f0", "#c0f8ff", "#fff3b0")[rng.integers(4)], 1 + (rng.random() < 0.4))
    return img


def scene_desert(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#3a8ae0"), (0.55, "#8cc4f0"), (0.85, "#f0e4c4"), (1, "#ffe8b8")], 10, 0, 190)
    sun(img, 330, 58, 17, ("#ffc040", "#ffe070", "#fffbe0"), "#fff0b0", 0.6, 7)
    birds(img, rng, 5, 60, 200, 40, 90, "#5a4a3a")
    L, _ = ridge(rng, 170, 52, 90, ("#c07048", "#d08858", "#e0a070"), plateau=0.6, octaves=3, lightk=1.2)
    comp(img, L, "#f4dcb0", 0.4)
    L = Layer()
    for px_, h in ((120, 46), (160, 26)):
        for y in range(172 - h, 173):
            hw = (y - (172 - h)) * 1.0
            for xx in range(int(px_ - hw), int(px_ + hw) + 1):
                c = "#f0cc80" if xx < px_ else "#c89850"
                if (y - (172 - h)) % 4 == 3:
                    c = "#b88a48" if xx < px_ else "#a07838"
                L.px(xx, y, C(c))
    comp(img, L, "#f4dcb0", 0.35)
    for base, amp, k, cols in ((190, 26, 0.25, ("#d09048", "#e0a858", "#f0c070")),
                               (208, 22, 0.1, ("#c88038", "#dc9c4c", "#f0bc64"))):
        L, _ = ridge(rng, base, amp, 70, cols, octaves=2, lightk=1.0, vfade=0.15)
        comp(img, L, "#f8e0b0", k)
    T, top = terrain(rng, 238, 14, 120, ("#d09040", "#e8b060", "#f8d488"), ("#8a5a2a", "#a8703a", "#c08a4a"),
                     ("#7a5030", "#a07048", "#c89a68"), grass_depth=6, blades=0.0, strata=True, flat=(282, 372, 240))
    pond = (YY >= top[None, :]) & (YY < top[None, :] + 5) & (XX > 290) & (XX < 364)
    pl = Layer()
    pl.fill(pond, banded(1 - (YY - 240) / 5, P("#2a6a9a", "#3a8ac0", "#6ac0e8"), 2))
    pl.fill(pond & (hashn(XX // 3, YY, 2) < 0.15), C("#c8ecff"))
    pr = Layer()
    for x, h, lean in ((280, 74, 12), (372, 60, -10), (300, 48, 6)):
        tree_palm(pr, x, top[x], h, rng, lean)
    cc = Layer()
    for x, h in ((40, 44), (190, 30), (236, 52), (440, 38)):
        cactus(cc, x, top[x], h, rng)
    comp(img, pr)
    comp(img, T)
    comp(img, pl)
    comp(img, cc)
    D = Layer()
    for _ in range(20):
        x = int(rng.integers(2, W - 2))
        if 280 < x < 376:
            continue
        D.px(x, top[x] - 1, C("#8a9a4a")); D.px(x + 1, top[x] - 2, C("#a8b860")); D.px(x - 1, top[x] - 2, C("#a8b860"))
    comp(img, D)
    return img


def scene_snow(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#070d22"), (0.45, "#13264e"), (0.85, "#2f5884"), (1, "#5a86a8")], 10, 0, 200)
    stars(img, rng, 260, 150)
    base = 55 + noise1(rng, W, 120, 3) * 40
    stri = noise1(rng, W, 3, 2)
    for i, (c, k) in enumerate((("#3affb0", 0.75), ("#3ad8e8", 0.55), ("#b07aff", 0.45))):
        top_ = base[None, :] - 40 - i * 14
        rel = (YY - top_) / (base[None, :] - top_)
        inten = np.clip(rel, 0, 1) ** 2 * np.clip((base[None, :] + 10 - YY) / 12, 0, 1) \
            * (0.35 + 0.65 * stri[None, :]) * k
        img[:] = mix(img, C(c), quant(inten, 4)[..., None])
    moon(img, 70, 40, 9, rng, ("#9aa4c0", "#d0d8e8", "#f8f8ff"), "#a8c8ff", 0.3)
    L, _ = ridge(rng, 178, 92, 60, ("#2f4468", "#42608a", "#5e80a8"), ridged=True,
                 snow=("#a8c0e0", "#e8f2ff"), snow_line=150)
    comp(img, L, "#3a6088", 0.3)
    L, _ = ridge(rng, 200, 30, 80, ("#7a94b8", "#98b2d4", "#c4d8ee"), lightk=0.8)
    comp(img, L, "#4a6c94", 0.2)
    comp(img, treeline(rng, 214, 8, 50, ("#152a3a", "#1e3a4a", "#2a4c5c"), kind="pine", rmin=3, rmax=6,
                       step=(3, 6), snow="#c8dcf0"), "#4a6c94", 0.25)
    T, top = terrain(rng, 238, 16, 130, ("#8aa8d0", "#c8dcf0", "#ffffff"), ("#2a3550", "#3a4868", "#4c5c80"),
                     ("#4a90c8", "#7ac4ec", "#c8f0ff"), grass_depth=6, blades=0.0, flat=(190, 300, 244))
    lake = (YY >= 242) & (YY < 247) & (XX > 196) & (XX < 294)
    T.fill(lake, banded(0.6 + (hashn(XX // 4, YY, 4) - 0.5) * 0.8, P("#5a98c8", "#8ac4e8", "#c8ecff"), 2))
    for _ in range(4):
        x = int(rng.integers(205, 285))
        walk(T, rng, x, 242, 12, "#4a7aa8", dx=(-1, 2), dy=(0, 2), mask=lake)
    tr = Layer()
    for x, h in ((22, 120), (78, 84), (146, 58), (338, 70), (396, 128), (458, 92)):
        tree_pine(tr, x, top[x], h, rng, ("#3a2418", "#5a3a22", "#7a5030"),
                  ("#0f2a26", "#183c32", "#245242", "#346a54"), snow=("#c8dcf0", "#ffffff"))
    comp(img, tr)
    comp(img, T)
    for _ in range(320):
        x, y = int(rng.integers(W)), int(rng.integers(H))
        img[y, x] = mix(img[y, x], C("#ffffff"), 0.55 + rng.random() * 0.45)
        if rng.random() < 0.12 and 1 <= x < W - 1 and 1 <= y < H - 1:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                img[y + dy, x + dx] = mix(img[y + dy, x + dx], C("#ffffff"), 0.45)
    return img


def scene_jungle(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#3a9a98"), (0.5, "#8cd0b8"), (1, "#e4f4c8")], 9, 0, 200)
    sun(img, 250, 36, 11, ("#f8f0a0", "#fffbd0", "#ffffff"), "#ffffd8", 0.5, 8)
    L, top_m = ridge(rng, 160, 90, 110, ("#3a7a6a", "#4c8e7a", "#62a48c"), octaves=3)
    comp(img, L, "#c8ecd0", 0.5)
    cliff = Layer()
    cx0, cx1, ct = 286, 368, 96
    pal = P("#24503e", "#33664f", "#467e62", "#5e9878")
    lx = cx0 + (noise1(rng, H, 10, 2) - 0.5) * 8
    rx = cx1 + (noise1(rng, H, 10, 2) - 0.5) * 8
    tp = ct + noise1(rng, W, 8, 2) * 5
    m = (XX >= lx[:, None]) & (XX < rx[:, None]) & (YY >= tp[None, :])
    strata = np.sin(YY * 0.45 + noise2(rng, 12, 2) * 5) * 0.15
    cliff.fill(m, banded(0.55 - (XX - (cx0 + cx1) / 2) / 60 + (noise2(rng, 3, 2) - 0.5) * 0.4 + strata, pal, 2))
    for x in range(cx0 - 4, cx1 + 6, 6):
        leaf_blob(cliff, x + rng.integers(-2, 3), tp[min(max(x, 0), W - 1)] + 1, rng.uniform(4, 7),
                  P("#1e5a30", "#2f7a3a", "#4c9a48", "#6ab858"), sy=0.6)
    comp(img, cliff, "#c8ecd0", 0.3)
    wf = (XX >= 316) & (XX < 338) & (YY >= ct + 1)
    flow = hashn(XX, 0, 7) * 0.45 + (((YY + (hashn(XX, 1, 3) * 24).astype(int)) // 3) % 5 == 0) * 0.45 \
        + (XX == 316) * -0.3 + (XX == 337) * -0.4
    wv = banded(flow + 0.2, P("#6ab0d0", "#a8dcf0", "#e0f6ff", "#ffffff"), 2)
    img[wf] = mix(wv[wf], C("#d8f0f0"), 0.2)
    fo = Layer()
    for x in range(310, 346, 3):
        paint_disc(fo, x, 188 + rng.uniform(-2, 2), rng.uniform(3, 5), lambda dx, dy, d, bay, xx, yy:
                   banded(0.8 - dy / 8, P("#a8d8e8", "#e0f4fa", "#ffffff"), 2, bay))
    comp(img, fo, "#d8f0e8", 0.15)
    glow(img, 327, 186, 40, "#ffffff", 0.55, 4, 1.3)
    for base, amp, k, cols in ((184, 20, 0.35, ("#2a6a4a", "#3a7e58", "#52966a")),
                               (204, 14, 0.18, ("#1e5a36", "#2a6e42", "#3e8a52"))):
        comp(img, treeline(rng, base, amp, 60, cols, rmin=6, rmax=12, step=(5, 10)), "#c8ecd0", k)
    T, top = terrain(rng, 240, 14, 100, ("#3a8a1a", "#6ac02a", "#b6ff3b"), ("#1e160e", "#2e2216", "#40301e"),
                     ("#3a3a2a", "#5a5a40", "#7a7a58"), grass_depth=4, blades=0.55)
    tr = Layer()
    for x, h in ((30, 150), (128, 110), (226, 132), (410, 160)):
        tree_round(tr, x, top[x], h, rng, ("#2a1a10", "#4a2e1a", "#6e4428"),
                   ("#14401a", "#1e5a22", "#2f7a2a", "#56a03a"), R=int(h * 0.3), blobs=9, sy=0.55, spread=0.9)
        for s in (-1, 1):
            for k in range(1, 9):
                for j in range(max(1, 9 - k) // 2):
                    tr.px(x + s * (2 + k), top[x] + 2 - j, C("#4a2e1a") if s < 0 else C("#2a1a10"))
    comp(img, tr)
    V = Layer()
    lp = P("#1e5a22", "#2f7a2a", "#56a03a")
    for _ in range(26):
        x = int(rng.integers(W))
        ys = np.nonzero(tr.m[:, x])[0]
        y0 = (ys.max() if len(ys) else 0)
        if y0 == 0 and rng.random() < 0.5:
            continue
        ln = int(rng.integers(14, 60))
        for k in range(ln):
            xx = x + int(round(math.sin((y0 + k) * 0.25) * 0.8))
            V.px(xx, y0 + k, lp[1])
            if k % 4 == 0:
                V.px(xx + (1 if k % 8 == 0 else -1), y0 + k, lp[2])
    comp(img, V)
    comp(img, T)
    D = Layer()
    for _ in range(14):
        x = int(rng.integers(6, W - 6))
        y = top[x]
        for a in (-1, 1):
            for s in range(10):
                D.px(x + a * s * 0.9, y - 1 - s * 0.9 + 0.08 * s * s, lp[2] if s < 6 else lp[1])
                D.px(x + a * s * 0.9, y - s * 0.9 + 0.08 * s * s, lp[0])
    for _ in range(30):
        x = int(rng.integers(2, W - 2))
        flower(D, x, top[x], ("#ff4a8a", "#ff8a3a", "#ffd23a", "#c84aff")[rng.integers(4)], "#2f7a2a",
               big=rng.random() < 0.5)
    comp(img, D)
    F = Layer()
    fp = P("#0e3010", "#164a1a", "#246a24", "#3a8a30")
    edge = 6 + noise1(rng, W, 40, 2) * 22
    for x in range(-10, W + 10, 7):
        e = edge[min(max(x, 0), W - 1)]
        leaf_blob(F, x + rng.integers(-3, 4), e - rng.uniform(4, 10), rng.uniform(6, 11), fp, sy=0.75)
    for _ in range(34):
        x = int(rng.integers(W))
        ys = np.nonzero(F.m[:, x])[0]
        y0 = ys.max() if len(ys) else 0
        for k in range(int(rng.integers(8, 46))):
            xx = x + int(round(math.sin((y0 + k) * 0.3 + x) * 0.8))
            F.px(xx, y0 + k, fp[2])
            if k % 3 == 0:
                F.px(xx + (1 if k % 6 == 0 else -1), y0 + k, fp[3])
    comp(img, F)
    for _ in range(30):
        x, y = int(rng.integers(W)), int(rng.integers(60, 250))
        img[y, x] = C("#e8ff8a")
        glow(img, x, y, 3, "#d8ff6a", 0.35, 2)
    return img


def bricks(x0, y0, bw, bh, pal, mortar, seed=0):
    row = (YY - y0) // bh
    off = (row % 2) * (bw // 2)
    lx = (XX - x0 + off) % bw
    ly = (YY - y0) % bh
    col = (XX - x0 + off) // bw
    tone = (hashn(col, row, seed) * len(pal)).astype(int)
    img = pal[tone].copy()
    img += ((hashn(XX, YY, seed + 1) - 0.5) * 14)[..., None]
    hi = (lx == 0) | (ly == 0)
    img[hi] = mix(img[hi], C("#ffffff"), 0.12)
    sh = (lx == bw - 2) | (ly == bh - 2)
    img[sh] = mix(img[sh], C("#000000"), 0.18)
    mo = (lx == bw - 1) | (ly == bh - 1)
    img[mo] = C(mortar)
    return img


def scene_dungeon(rng):
    LIGHT[:] = [0.55, 0.85]
    wall = bricks(0, 0, 14, 7, P("#2a3460", "#323e70", "#3a4880"), "#141a30", 1)
    img = wall.copy()
    floor_y = 224
    pillars = (40, 160, 280, 400)
    recess = np.zeros((H, W), bool)
    for a in range(len(pillars) + 1):
        xl = (pillars[a - 1] + 14) if a else -30
        xr = (pillars[a] - 14) if a < len(pillars) else W + 30
        cx, hw = (xl + xr) / 2, (xr - xl) / 2
        r = np.hypot(XX - cx, (YY - 90) * 1.0)
        recess |= ((XX > xl) & (XX < xr) & (YY > 90) & (YY < floor_y)) | ((r < hw) & (YY <= 90))
    inner = bricks(7, 3, 14, 7, P("#1a2040", "#20284c", "#262e58"), "#0c0f1e", 2)
    img[recess] = inner[recess]
    edge = recess & ~shift(recess, 0, 1) | recess & ~shift(recess, 1, 0)
    img[edge] = C("#5a6aa8")
    edge2 = recess & ~shift(recess, 0, -1)
    img[edge2] = C("#10142a")
    for x in pillars:
        pm = (XX >= x - 13) & (XX <= x + 13) & (YY >= 24) & (YY < floor_y)
        pb = bricks(x - 13, 0, 9, 9, P("#4a5aa0", "#5464ac", "#5e70b8"), "#1e2648", 3)
        v = (XX - x) / 13
        pb = mix(pb, C("#0a0c18"), np.clip(v, 0, 1)[..., None] * 0.45)
        pb = mix(pb, C("#a8b8f0"), np.clip(-v - 0.6, 0, 1)[..., None] * 0.4)
        img[pm] = pb[pm]
        for yb in (24, floor_y - 8):
            cm = (XX >= x - 16) & (XX <= x + 16) & (YY >= yb) & (YY < yb + 8)
            img[cm] = banded(1 - (YY - yb) / 8, P("#2a3460", "#4a5aa0", "#7a8ad0"), 2)[cm]
    ceil = YY < 24
    img[ceil] = bricks(0, 0, 20, 8, P("#2a3260", "#303a6c"), "#121830", 4)[ceil]
    img[(YY >= 21) & (YY < 24)] = C("#141a34")
    fl = YY >= floor_y
    img[fl] = bricks(0, floor_y, 18, 9, P("#3a4680", "#424e8c", "#4a5898"), "#161c38", 5)[fl]
    img[YY == floor_y] = C("#8a9ae0")
    img[YY == floor_y + 1] = C("#5a6ab0")
    for x0 in (70, 220, 330):
        sh = (XX >= x0) & (XX < x0 + 52) & (YY >= 150) & (YY < 153)
        img[sh] = banded(1 - (YY - 150) / 3, P("#4a2a14", "#7a4a22", "#a8703a"), 2)[sh]
        for i in range(0, 50, 3):
            hh = int(rng.integers(6, 11))
            c = P("#8a2a3a", "#2a5a8a", "#3a7a3a", "#7a5a2a", "#5a3a7a")[rng.integers(5)]
            if rng.random() < 0.2:
                img[150 - 3:150, x0 + i + 1] = C("#7fdcff")
                img[150 - 4, x0 + i + 1] = C("#e8e8f0")
                continue
            img[150 - hh:150, x0 + i:x0 + i + 2] = c
            img[150 - hh:150, x0 + i] = mix(c, C("#ffffff"), 0.25)
            img[150 - hh + 2, x0 + i:x0 + i + 2] = C("#f5c842")
    for cx in (100, 340):
        y = floor_y
        ch = (XX >= cx - 9) & (XX <= cx + 9) & (YY >= y - 12) & (YY < y)
        img[ch] = banded(0.6 - (XX - cx) / 18 * 0.6, P("#5a3410", "#8a5420", "#b07030"), 2)[ch]
        img[(YY == y - 8) & (XX >= cx - 9) & (XX <= cx + 9)] = C("#d8a020")
        img[(YY == y - 12) & (XX >= cx - 9) & (XX <= cx + 9)] = C("#2a1a08")
        img[(XX == cx - 9) & (YY >= y - 12) & (YY < y)] = C("#d8a020")
        img[(XX == cx + 9) & (YY >= y - 12) & (YY < y)] = C("#a87010")
        img[y - 8:y - 5, cx - 1:cx + 2] = C("#f5e070")
    for cx, ln in ((100, 60), (120, 34), (220, 80), (244, 46), (340, 54), (362, 90), (460, 40), (12, 70)):
        for y in range(24, 24 + ln):
            k = (y - 24) % 6
            if (y // 6) % 2 == 0:
                if k in (0, 5):
                    img[y, cx] = C("#5a5e70")
                else:
                    img[y, cx - 1] = C("#9aa0b8"); img[y, cx + 1] = C("#4a4e60")
            else:
                img[y, cx] = C("#7a8098") if k else C("#5a5e70")
    for cx, cy in ((20, 24), (300, 24)):
        for a in np.linspace(0.1, 1.45, 5):
            for s in range(18):
                x, y = int(cx + math.cos(a) * s), int(cy + math.sin(a) * s)
                if 0 <= x < W and 0 <= y < H:
                    img[y, x] = mix(img[y, x], C("#c8ccd8"), 0.45)
        for r in (6, 11, 16):
            for a in np.linspace(0.1, 1.45, r * 2):
                x, y = int(cx + math.cos(a) * r), int(cy + math.sin(a) * r)
                if 0 <= x < W and 0 <= y < H:
                    img[y, x] = mix(img[y, x], C("#c8ccd8"), 0.35)
    for _ in range(14):
        x = int(rng.integers(W))
        img[floor_y - 1, x:x + 3] = C("#d8d4c0")
        img[floor_y - 2, x] = C("#e8e4d0"); img[floor_y - 2, x + 2] = C("#e8e4d0")
    torches = [(x, 116) for x in pillars] + [(20, 190), (460, 190)]
    light = np.full((H, W), 0.22)
    warm = np.zeros((H, W))
    for tx, ty in torches:
        d = np.hypot(XX - tx, (YY - ty) * 1.1)
        light += np.clip(1 - d / 110, 0, 1) ** 1.4 * 0.9
        warm += np.clip(1 - d / 70, 0, 1) ** 1.5
    lq = quant(np.clip(light, 0, 1), 8, 3)
    img = img * (0.1 + 0.9 * lq)[..., None]
    wq = quant(np.clip(warm, 0, 1), 4, 3)[..., None]
    img = np.clip(img * (1 + wq * np.array([0.9, 0.35, -0.35])), 0, 255)
    for tx, ty in torches:
        img[ty + 1:ty + 4, tx - 2:tx + 3] = C("#3a3a48")
        img[ty + 1, tx - 2:tx + 3] = C("#6a6a7a")
        img[ty - 4:ty + 1, tx] = C("#7a4a22")
        img[ty - 4:ty + 1, tx + 1] = C("#4a2a14")
        flame = [(0, -5, "#ff6a2a"), (1, -5, "#ff6a2a"), (-1, -6, "#ff8a2a"), (0, -6, "#ffd23a"),
                 (1, -6, "#ffd23a"), (2, -6, "#ff8a2a"), (-1, -7, "#ff6a2a"), (0, -7, "#fff3b0"),
                 (1, -7, "#ffd23a"), (2, -7, "#ff6a2a"), (0, -8, "#ffd23a"), (1, -8, "#ff8a2a"),
                 (0, -9, "#ff6a2a"), (1, -10, "#ff4a2a")]
        for dx, dy, c in flame:
            img[ty + dy, tx + dx] = C(c)
        glow(img, tx + 0.5, ty - 7, 7, "#ffd27a", 0.5, 2)
    for _ in range(60):
        tx, ty = torches[rng.integers(len(torches))]
        x, y = int(tx + rng.normal() * 30), int(ty + rng.normal() * 30)
        if 0 <= x < W and 0 <= y < H:
            img[y, x] = mix(img[y, x], C("#ffd89a"), 0.6)
    return img


def scene_night(rng):
    LIGHT[:] = [0.55, 0.85]
    img = sky([(0, "#04061a"), (0.5, "#10163e"), (0.85, "#262c66"), (1, "#3a3a7a")], 10, 0, 200)
    d = np.abs((YY - 20) - (XX * 0.32)) / 1.06
    band = np.exp(-(d / 34) ** 2) * (0.4 + 0.6 * noise2(rng, 18, 3))
    img[:] = mix(img, C("#4a3f8a"), quant(band * 0.7, 4)[..., None])
    img[:] = mix(img, C("#a898e0"), quant(np.clip(band - 0.55, 0, 1) * 1.2, 3)[..., None])
    stars(img, rng, 520, 200, big=14)
    for _ in range(260):
        x = int(rng.integers(W))
        y = int(20 + x * 0.32 + rng.normal() * 14)
        if 0 <= y < 190:
            img[y, x] = mix(img[y, x], C("#ffffff"), 0.4 + 0.6 * rng.random())
    moon(img, 92, 56, 18, rng)
    shooting_star(img, 330, 36, 34)
    L, _ = ridge(rng, 182, 50, 90, ("#141a44", "#1c2454", "#252e66"), octaves=3, lightk=0.6)
    comp(img, L, "#262c66", 0.2)
    comp(img, treeline(rng, 196, 6, 50, ("#0e1430", "#141c40", "#1c2650"), rmin=3, rmax=6), "#262c66", 0.1)
    water = (YY >= 200) & (YY < 236)
    reflect(img, 200, 236, "#0c1238", 0.35, 1.5, water)
    ripples(img, rng, 201, 235, "#8a9ae0", 40, 0.3, water)
    glitter(img, rng, 90, 201, 236, 4, 0.45, "#f4f1e8", 0.7)
    T, top = terrain(rng, 246, 10, 110, ("#123028", "#1e4a3a", "#2f6a50"), ("#0e0a16", "#161220", "#201a2c"),
                     ("#1e2030", "#2e3044", "#40445c"), flat=(60, 330, 250))
    sh = Layer()
    edge = (YY >= 230) & (YY < 238)
    sh.fill(edge & (YY >= (232 + noise1(rng, W, 30, 2) * 6)[None, :]), C("#0c1424"))
    comp(img, sh)
    tr = Layer()
    for x, h in ((22, 120), (430, 140), (378, 80), (470, 70)):
        tree_round(tr, x, top[x], h, rng, ("#0c0a14", "#1a1624", "#2e2a40"),
                   ("#0a1a1e", "#10282c", "#183a3e", "#2a5a62"), blobs=8)
    comp(img, tr)
    comp(img, T)
    D = Layer()
    for _ in range(40):
        x = int(rng.integers(2, W - 2))
        flower(D, x, top[x], ("#7a8ae0", "#c8b8ff", "#5a6ac8")[rng.integers(3)], "#1e4a3a")
    comp(img, D)
    for _ in range(36):
        x, y = int(rng.integers(W)), int(rng.integers(150, 262))
        glow(img, x, y, 5, "#c8ff6a", 0.4, 2)
        img[y, x] = C("#f0ffb0")
    return img


def scene_sunset(rng):
    LIGHT[:] = [-0.55, 0.85]
    hz = 188
    img = sky([(0, "#1e1440"), (0.3, "#5a2a6a"), (0.6, "#c8445a"), (0.82, "#ff8a3a"), (1, "#ffd27a")], 12, 0, hz)
    stars(img, rng, 60, 50, big=2)
    sun(img, 300, hz - 12, 22, ("#ff9a3a", "#ffd060", "#fff4c0"), "#ffc070", 0.55, 6)
    cl = Layer()
    for cx, cy, w in ((90, 60, 120), (250, 92, 90), (420, 70, 110), (160, 130, 70), (420, 136, 60)):
        cloud(cl, cx, cy, w, rng, ("#5a2a5a", "#b04a5a", "#ff9a6a", "#ffd090"), sy=0.35)
    comp(img, cl)
    birds(img, rng, 7, 120, 260, 70, 120, "#2a1030")
    xs = np.arange(W)
    valley = 30 * np.exp(-((xs - 300) / 50.0) ** 2)
    L, _ = ridge(rng, hz + 2, 50, 90, ("#3a1a48", "#4a2254", "#5a2a60"), octaves=3, profile=valley)
    comp(img, L, "#c85a6a", 0.4)
    L, _ = ridge(rng, hz + 2, 16, 40, ("#2e1440", "#38184a", "#421c52"), octaves=2, profile=valley * 0.5)
    comp(img, L, "#a04a62", 0.3)
    water = YY >= hz
    reflect(img, hz, H, "#2a1438", 0.25, 1.4, water)
    glitter(img, rng, 300, hz + 1, H, 6, 0.75, "#ffd890", 0.75)
    ripples(img, rng, hz + 1, H, "#ffb070", 60, 0.35, water)

    def ss(a, b):
        t = np.clip((xs - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)
    shore = 140 * ss(90, 230) * (1 - ss(380, 470))
    T, top = terrain(rng, 222, 24, 140, ("#2a1230", "#3a1a40", "#6a2e52"), ("#140a18", "#1c0e22", "#26122c"),
                     None, octaves=2, profile=shore)
    tr = Layer()
    for x, h in ((24, 128), (92, 90), (450, 108)):
        tree_round(tr, x, top[x], h, rng, ("#120814", "#1c0e20", "#3a1a30"),
                   ("#140a1c", "#1e1028", "#2e1838", "#8a3a4a"), blobs=8)
    comp(img, tr)
    comp(img, T)
    dock = Layer()
    x0 = next(x for x in range(100, W) if top[x] > 216)
    for x in range(x0 - 6, x0 + 84):
        dock.px(x, 214, C("#7a4030") if x % 6 else C("#3a1e18"))
        dock.px(x, 215, C("#3a1e18"))
    for x in (x0 + 6, x0 + 36, x0 + 66, x0 + 82):
        for y in range(216, 240):
            dock.px(x, y, C("#2a1418"))
            dock.px(x + 1, y, C("#1a0c10"))
    comp(img, dock)
    for _ in range(12):
        x, y = int(rng.integers(W)), int(rng.integers(150, 250))
        glow(img, x, y, 4, "#ffe08a", 0.35, 2)
        img[y, x] = C("#fff0b0")
    return img


SCENES = [
    ("60-pixel-forest", scene_forest, 11),
    ("61-pixel-corruption", scene_corruption, 22),
    ("62-pixel-crimson", scene_crimson, 33),
    ("63-pixel-hallow", scene_hallow, 44),
    ("64-pixel-desert", scene_desert, 55),
    ("65-pixel-snow", scene_snow, 66),
    ("66-pixel-jungle", scene_jungle, 77),
    ("67-pixel-dungeon", scene_dungeon, 88),
    ("68-pixel-starry-night", scene_night, 99),
    ("69-pixel-sunset", scene_sunset, 110),
]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("out", nargs="?", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "wallpapers"))
    ap.add_argument("--only", default="", help="comma-separated parts of scene names, e.g. forest,snow")
    ap.add_argument("--scale", type=int, default=8, help="8 -> 3840x2160 (default)")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    want = [w for w in a.only.split(",") if w]
    for name, fn, seed in SCENES:
        if want and not any(w in name for w in want):
            continue
        LIGHT[:] = [0.55, 0.85]
        img = fn(np.random.default_rng(seed))
        im = Image.fromarray(np.clip(np.round(img), 0, 255).astype(np.uint8), "RGB")
        im = im.resize((W * a.scale, H * a.scale), Image.NEAREST)
        if len(im.getcolors(1 << 16) or range(257)) <= 256:
            im = im.quantize(256, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        path = os.path.join(a.out, name + ".png")
        im.save(path, optimize=True)
        print(f"{path}  {im.size[0]}x{im.size[1]}  {os.path.getsize(path) // 1024} KiB")


if __name__ == "__main__":
    main()
