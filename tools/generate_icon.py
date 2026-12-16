#!/usr/bin/env python3
"""MenuBar Studio — AppIcon generator.

Renders the MenuBar Studio app icon procedurally (no source artwork, no fonts):

    deep indigo → violet squircle (824 px content inside a 1024 px canvas)
      ├─ a dark translucent menu-bar band: ≡ menu mark + 4 status glyphs
      │    (ring · dot · rounded square · capsule)
      ├─ two bright "spacing" rails with a glowing cyan ↔ between them
      └─ a tiny precision tick row (the "tuning" cue)

Everything is drawn with signed-distance fields + gradients in a 1024 × 1024
design space, rendered at 2× supersampling and downsampled with Lanczos.
Pillow/numpy are only used as a raster canvas — there are no bitmap sources.

Three optical layouts share one design language:
    standard   64 px and up        fine detail, tick row, film grain
    compact    32 px (16@2x)       bolder rails/arrow, larger glyphs
    mini       16 px               boldest arrow, 3 status dots, no menu mark

Outputs (default: ../Resources/Icon relative to this script):
    AppIcon-1024.png      1024 × 1024 master, transparent background
    AppIcon-512.png       512 px preview
    AppIcon.iconset/      full iconset (16 … 1024, @1x / @2x, 10 PNGs)
    AppIcon.icns          compiled with `iconutil` (macOS only)
    (optional) --proof    light/dark/small-size contact sheet → tools/icon-proof.png

Usage:
    python3 MenuBarStudio/tools/generate_icon.py            # all assets
    python3 MenuBarStudio/tools/generate_icon.py --proof    # + proof sheet
    python3 MenuBarStudio/tools/generate_icon.py --only-master
    python3 MenuBarStudio/tools/generate_icon.py --out /tmp/icon

Requires: Python 3.9+, numpy, Pillow. `iconutil` (Xcode CLT) is needed for the
.icns; use --skip-icns on machines without it. Rendering is deterministic
(fixed seed); the whole build takes ~15 s on Apple silicon.
"""

from __future__ import annotations

import argparse
import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

# ---------------------------------------------------------------------------
# Design space constants
# ---------------------------------------------------------------------------

CANVAS = 1024.0
CX = CANVAS / 2.0
CY = CANVAS / 2.0

# macOS icon grid: 824 × 824 content inside a 1024 canvas (100 px transparent margin).
TILE_HALF = 412.0
TILE_EXPONENT = 4.9  # superellipse ≈ Apple's continuous "squircle" corners

# Supersampling factor for every render. 2× gives clean sub-pixel edges after
# the Lanczos downsample; glows/shadows are computed in float precision.
MASTER_SCALE = 2

SEED = 20261217


# ---------------------------------------------------------------------------
# Small utilities
# ---------------------------------------------------------------------------

def rgb(hex_str: str) -> np.ndarray:
    """'#RRGGBB' → float32 RGB in 0..1."""
    h = hex_str.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def eval_stops(t: np.ndarray, stops: list[tuple[float, tuple[float, float, float]]]) -> np.ndarray:
    """Multi-stop colour ramp. t: arbitrary shape → (..., 3) float32."""
    t = np.clip(t, 0.0, 1.0)
    pos = [s[0] for s in stops]
    out = np.empty(t.shape + (3,), dtype=np.float32)
    for c in range(3):
        out[..., c] = np.interp(t, pos, [s[1][c] for s in stops])
    return out


def linear_ramp(x, y, x0, y0, x1, y1, stops):
    dx, dy = x1 - x0, y1 - y0
    t = ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy)
    return eval_stops(t, stops)


def radial_glow(x, y, cx, cy, rx, ry=None, power=2.0):
    """Smooth gaussian-ish falloff: 1 at centre → 0 at the rim."""
    ry = rx if ry is None else ry
    d2 = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
    return np.exp(-power * d2).astype(np.float32)


def gaussian_blur(arr: np.ndarray, sigma_px: float) -> np.ndarray:
    """Float-precision gaussian blur via FFT with zero padding (no wrap-around)."""
    if sigma_px <= 0.05:
        return arr
    pad = int(math.ceil(sigma_px * 3.0))
    pad_width = ((pad, pad), (pad, pad)) + (((0, 0),) if arr.ndim == 3 else ())
    a = np.pad(arr, pad_width, mode="constant")
    h, w = a.shape[:2]
    fy = np.fft.fftfreq(h).astype(np.float32)[:, None]
    fx = np.fft.rfftfreq(w).astype(np.float32)[None, :]
    kernel = np.exp(-2.0 * (math.pi ** 2) * (sigma_px ** 2) * (fx ** 2 + fy ** 2)).astype(np.float32)
    if a.ndim == 2:
        out = np.fft.irfft2(np.fft.rfft2(a.astype(np.float32)) * kernel, s=(h, w))
    else:
        out = np.stack(
            [np.fft.irfft2(np.fft.rfft2(a[..., c].astype(np.float32)) * kernel, s=(h, w)) for c in range(a.shape[-1])],
            axis=-1,
        )
    return out[pad:pad + arr.shape[0], pad:pad + arr.shape[1]].astype(np.float32)


def shift(arr: np.ndarray, dx_px: int, dy_px: int) -> np.ndarray:
    """Zero-filled integer translation."""
    out = np.zeros_like(arr)
    h, w = arr.shape[:2]
    xs0, xs1 = max(0, dx_px), min(w, w + dx_px)
    ys0, ys1 = max(0, dy_px), min(h, h + dy_px)
    if xs1 > xs0 and ys1 > ys0:
        out[ys0:ys1, xs0:xs1] = arr[ys0 - dy_px:ys1 - dy_px, xs0 - dx_px:xs1 - dx_px]
    return out


# ---------------------------------------------------------------------------
# Signed-distance primitives (design-space units; negative = inside)
# ---------------------------------------------------------------------------

def sd_circle(x, y, cx, cy, r):
    return np.hypot(x - cx, y - cy) - r


def sd_segment(x, y, ax, ay, bx, by, r):
    """Capsule around segment (a → b) with radius r."""
    pax, pay = x - ax, y - ay
    bax, bay = bx - ax, by - ay
    h = np.clip((pax * bax + pay * bay) / (bax * bax + bay * bay + 1e-9), 0.0, 1.0)
    return np.hypot(pax - bax * h, pay - bay * h) - r


def sd_round_rect(x, y, cx, cy, hw, hh, r):
    qx = np.abs(x - cx) - (hw - r)
    qy = np.abs(y - cy) - (hh - r)
    outside = np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0))
    inside = np.minimum(np.maximum(qx, qy), 0.0)
    return outside + inside - r


def sd_rounded_convex(x, y, pts, r):
    """Signed distance to a convex polygon with rounded corners of radius r."""
    pts = np.asarray(pts, dtype=np.float32)
    area = 0.5 * float(np.sum(pts[:, 0] * np.roll(pts[:, 1], -1) - np.roll(pts[:, 0], -1) * pts[:, 1]))
    if area < 0:
        pts = pts[::-1]
    c = pts.mean(axis=0)
    d = np.full(x.shape, -1e9, dtype=np.float32)
    for i in range(len(pts)):
        a = pts[i]
        b = pts[(i + 1) % len(pts)]
        e = b - a
        n = np.array([-e[1], e[0]], dtype=np.float32) / (np.hypot(e[0], e[1]) + 1e-9)
        # orient the normal towards the polygon interior
        if (c[0] - a[0]) * n[0] + (c[1] - a[1]) * n[1] > 0.0:
            n = -n
        d = np.maximum(d, (x - a[0]) * n[0] + (y - a[1]) * n[1] - r)
    return d + r


def sd_tile(x, y, n=TILE_EXPONENT, a=TILE_HALF):
    """Superellipse squircle; returns an approximate signed distance in design px."""
    dx = np.abs(x - CX)
    dy = np.abs(y - CY)
    f = (dx / a) ** n + (dy / a) ** n - 1.0
    gx = n * (dx / a) ** (n - 1.0) / a * np.sign(x - CX)
    gy = n * (dy / a) ** (n - 1.0) / a * np.sign(y - CY)
    return (f / np.maximum(np.hypot(gx, gy), 1e-6)).astype(np.float32)


def cov(sd, scale):
    """Anti-aliased coverage from a signed distance (design px) at render scale."""
    return np.clip(0.5 - sd * scale, 0.0, 1.0).astype(np.float32)


# ---------------------------------------------------------------------------
# Layouts
# ---------------------------------------------------------------------------

STANDARD = dict(
    name="standard",
    band_bottom=340.0,
    band_top_alpha=0.94,
    band_bottom_alpha=0.80,
    # status glyph row (right side of the menu bar)
    glyph_y=218.0,
    glyph_centers=(584.0, 652.0, 720.0, 788.0),
    ring_r=17.0, ring_stroke=9.5,
    dot_r=19.0,
    sq_hw=19.0, sq_r=6.5,
    cap_hw=23.0, cap_hh=11.0,
    glyph_alpha=0.97,
    # "menu" mark (left side of the menu bar)
    mark_cx=216.0, mark_cy=218.0,
    mark_half_len=28.0, mark_thick=9.0, mark_gap=17.0,
    # spacing rails
    rail_cxs=(286.0, 738.0), rail_cy=632.0,
    rail_hw=30.0, rail_hh=155.0,
    # double-headed arrow (solid rounded arrowheads + shaft)
    arrow_cy=632.0, arrow_apex=342.0, arrow_back=450.0,
    arrow_dy=88.0, arrow_half_thick=28.0, arrow_shaft_ratio=0.92,
    arrow_style="triangle",
    # decorations
    ticks=True,
    grain=0.011,
    rim_strength=1.0,
    glow_strength=1.0,
)

COMPACT = dict(
    name="compact",
    band_bottom=374.0,
    band_top_alpha=0.95,
    band_bottom_alpha=0.84,
    glyph_y=238.0,
    glyph_centers=(566.0, 644.0, 722.0, 800.0),
    ring_r=23.0, ring_stroke=12.5,
    dot_r=26.0,
    sq_hw=26.5, sq_r=9.0,
    cap_hw=32.0, cap_hh=15.0,
    glyph_alpha=0.98,
    mark_cx=214.0, mark_cy=238.0,
    mark_half_len=38.0, mark_thick=13.0, mark_gap=24.0,
    rail_cxs=(262.0, 762.0), rail_cy=650.0,
    rail_hw=40.0, rail_hh=188.0,
    arrow_cy=650.0, arrow_apex=330.0, arrow_back=482.0,
    arrow_dy=112.0, arrow_half_thick=34.0, arrow_shaft_ratio=0.86,
    arrow_style="triangle",
    ticks=False,
    grain=0.0,
    rim_strength=1.35,
    glow_strength=1.25,
)


MINI = dict(
    name="mini",
    band_bottom=384.0,
    band_top_alpha=0.96,
    band_bottom_alpha=0.86,
    glyph_y=242.0,
    glyph_mode="dots3",
    glyph_centers=(588.0, 676.0, 764.0),
    dot_r=36.0,
    glyph_alpha=0.99,
    mark_mode="none",
    mark_cx=212.0, mark_cy=242.0,
    mark_half_len=38.0, mark_thick=17.0, mark_gap=28.0,
    rail_cxs=(236.0, 788.0), rail_cy=660.0,
    rail_hw=50.0, rail_hh=200.0,
    arrow_cy=660.0, arrow_apex=308.0, arrow_back=476.0,
    arrow_dy=142.0, arrow_half_thick=44.0, arrow_shaft_ratio=0.80,
    arrow_style="triangle",
    ticks=False,
    grain=0.0,
    rim_strength=1.45,
    glow_strength=1.25,
)


# ---------------------------------------------------------------------------
# SDF builders for the icon's motif
# ---------------------------------------------------------------------------

def glyph_sdf(x, y, L):
    gx = L["glyph_centers"]
    gy = L["glyph_y"]
    if L.get("glyph_mode", "four") == "dots3":
        d = None
        for cx in gx:
            dd = sd_circle(x, y, cx, gy, L["dot_r"])
            d = dd if d is None else np.minimum(d, dd)
        return d.astype(np.float32)
    d = np.abs(np.hypot(x - gx[0], y - gy) - L["ring_r"]) - L["ring_stroke"] / 2.0
    d = np.minimum(d, sd_circle(x, y, gx[1], gy, L["dot_r"]))
    d = np.minimum(d, sd_round_rect(x, y, gx[2], gy, L["sq_hw"], L["sq_hw"], L["sq_r"]))
    d = np.minimum(d, sd_round_rect(x, y, gx[3], gy, L["cap_hw"], L["cap_hh"], L["cap_hh"]))
    return d.astype(np.float32)


def mark_sdf(x, y, L):
    if L.get("mark_mode", "bars") == "none":
        return np.full(x.shape, 1e9, dtype=np.float32)
    d = None
    for off in (-L["mark_gap"], 0.0, L["mark_gap"]):
        dd = sd_segment(
            x, y,
            L["mark_cx"] - L["mark_half_len"], L["mark_cy"] + off,
            L["mark_cx"] + L["mark_half_len"], L["mark_cy"] + off,
            L["mark_thick"] / 2.0,
        )
        d = dd if d is None else np.minimum(d, dd)
    return d.astype(np.float32)


def rails_sdf(x, y, L):
    d = None
    for cx in L["rail_cxs"]:
        dd = sd_round_rect(x, y, cx, L["rail_cy"], L["rail_hw"], L["rail_hh"], L["rail_hw"])
        d = dd if d is None else np.minimum(d, dd)
    return d.astype(np.float32)


def arrow_sdf(x, y, L):
    cy = L["arrow_cy"]
    al, ar = L["arrow_apex"], CX * 2.0 - L["arrow_apex"]
    bl, br = L["arrow_back"], CX * 2.0 - L["arrow_back"]
    r = L["arrow_half_thick"]
    dy = L["arrow_dy"]
    rs = r * L.get("arrow_shaft_ratio", 1.0)
    if L.get("arrow_style", "chevron") == "triangle":
        # solid rounded triangular heads + shaft — reads as ↔ even at 16–32 px
        d = sd_segment(x, y, al + 70.0, cy, ar - 70.0, cy, rs)
        corner = r * 0.72
        d = np.minimum(d, sd_rounded_convex(x, y, [(al, cy), (bl, cy - dy), (bl, cy + dy)], corner))
        d = np.minimum(d, sd_rounded_convex(x, y, [(ar, cy), (br, cy - dy), (br, cy + dy)], corner))
        return d.astype(np.float32)
    # The shaft runs apex → apex so the chevrons fuse into one solid, clean
    # arrow (crisp inner corners, no notch where shaft and head meet).
    d = sd_segment(x, y, al + rs * 0.25, cy, ar - rs * 0.25, cy, rs)
    for pts in (
        ((bl, cy - dy), (al, cy), (bl, cy + dy)),
        ((br, cy - dy), (ar, cy), (br, cy + dy)),
    ):
        for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
            d = np.minimum(d, sd_segment(x, y, ax, ay, bx, by, r))
    return d.astype(np.float32)


# ---------------------------------------------------------------------------
# Compositing helpers (premultiplied float RGBA canvas)
# ---------------------------------------------------------------------------

def over(canvas, color, alpha):
    """Composite a colour (tuple or HxWx3 array) with coverage alpha over canvas."""
    a = np.clip(alpha, 0.0, 1.0).astype(np.float32)
    a3 = a[..., None]
    if isinstance(color, np.ndarray) and color.ndim == 3:
        col = color
    else:
        col = np.asarray(color, dtype=np.float32).reshape(1, 1, 3)
    canvas[..., :3] = col * a3 + canvas[..., :3] * (1.0 - a3)
    canvas[..., 3] = a + canvas[..., 3] * (1.0 - a)


def screen(canvas, color, alpha):
    """Screen-blend a light colour over an opaque interior buffer."""
    a = np.clip(alpha, 0.0, 1.0).astype(np.float32)[..., None]
    if isinstance(color, np.ndarray) and color.ndim == 3:
        col = color
    else:
        col = np.asarray(color, dtype=np.float32).reshape(1, 1, 3)
    canvas[..., :3] = 1.0 - (1.0 - canvas[..., :3]) * (1.0 - col * a)


# ---------------------------------------------------------------------------
# The renderer
# ---------------------------------------------------------------------------

def render(L: dict, scale: int = MASTER_SCALE) -> np.ndarray:
    """Render the icon to a premultiplied float RGBA array (1024*scale)²."""
    n = int(round(CANVAS * scale))
    rng = np.random.default_rng(SEED + (0 if L["name"] == "standard" else 7))

    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (xs + 0.5) / scale
    y = (ys + 0.5) / scale
    del xs, ys

    # ----- 1. tile background -------------------------------------------------
    # Deep indigo (top-left) → electric violet (bottom-right).
    bg = linear_ramp(x, y, 120.0, 260.0, 890.0, 930.0, [
        (0.00, rgb("#1E1779")),
        (0.32, rgb("#2B1CA6")),
        (0.60, rgb("#4727D0")),
        (0.82, rgb("#6C38EC")),
        (1.00, rgb("#915AFB")),
    ])

    # Luminous colour blooms (screen-blended, clipped inside the tile later).
    bg = bg + (1.0 - bg) * (rgb("#B18CFF") * 0.52 * radial_glow(x, y, 760.0, 350.0, 430.0)[..., None])
    bg = bg + (1.0 - bg) * (rgb("#3B6BFF") * 0.40 * radial_glow(x, y, 205.0, 770.0, 420.0)[..., None])
    bg = bg + (1.0 - bg) * (rgb("#D66BFF") * 0.46 * radial_glow(x, y, 850.0, 890.0, 380.0)[..., None])

    # Soft diagonal sheen across the upper-left (glass-like light).
    sheen_u = ((x - 160.0) * 0.80 + (y - 140.0) * 0.60)
    sheen = np.exp(-((sheen_u - 90.0) / 150.0) ** 2) * smoothstep(820.0, 120.0, x + y * 0.4)
    bg = bg + (1.0 - bg) * (np.float32(0.10) * sheen[..., None])

    # Gentle vignette to seat the bright centre.
    r_norm = np.hypot((x - CX) / TILE_HALF, (y - CY) / TILE_HALF)
    bg *= (1.0 - 0.20 * smoothstep(0.55, 1.08, r_norm))[..., None]

    # Fine film grain for a tactile, premium finish.
    if L["grain"] > 0.0:
        bg += rng.standard_normal((n, n, 1), dtype=np.float32) * L["grain"]

    bg = np.clip(bg, 0.0, 1.0).astype(np.float32)

    # Tile coverage (anti-aliased superellipse).
    sd_t = sd_tile(x, y)
    tile_cov = cov(sd_t, scale)

    # ----- 2. interior buffer (opaque while inside the tile) -----------------
    F = np.empty((n, n, 4), dtype=np.float32)
    F[..., :3] = bg
    F[..., 3] = 1.0

    # Ambient light pooling behind the main motif.
    gs = L["glow_strength"]
    screen(F, rgb("#7F72FF"), 0.26 * gs * radial_glow(x, y, 512.0, 640.0, 360.0, 300.0))
    screen(F, rgb("#3FE6FF"), 0.10 * gs * radial_glow(x, y, 512.0, 632.0, 260.0, 190.0))

    # ----- 3. menu-bar band ---------------------------------------------------
    yb = L["band_bottom"]
    band_cov = np.clip((yb - y) * scale + 0.5, 0.0, 1.0).astype(np.float32)

    # shadow cast by the band onto the content below it
    band_shadow = gaussian_blur(band_cov, 20.0 * scale)
    band_shadow = np.maximum(band_shadow - band_cov, 0.0) * 1.35
    over(F, (0.012, 0.008, 0.06), np.clip(band_shadow * 1.15, 0.0, 0.62))

    # dark translucent glass body
    band_grad = eval_stops(np.clip((y - 100.0) / (yb - 100.0), 0.0, 1.0), [
        (0.00, rgb("#07051F")),
        (0.52, rgb("#0A0729")),
        (0.84, rgb("#100B3C")),
        (1.00, rgb("#241A66")),
    ])
    band_alpha = (L["band_top_alpha"] + (L["band_bottom_alpha"] - L["band_top_alpha"])
                  * smoothstep(0.0, 1.0, (y - 100.0) / (yb - 100.0)))
    over(F, band_grad, band_cov * band_alpha)

    # glossy top light inside the band
    top_sheen = np.clip(1.0 - (y - 100.0) / 150.0, 0.0, 1.0) ** 2
    screen(F, rgb("#CFC7FF"), band_cov * top_sheen * 0.13)
    # faint bottom bounce light just above the hairline
    bot_sheen = np.clip(1.0 - np.abs(y - (yb - 13.0)) / 36.0, 0.0, 1.0) ** 2
    screen(F, rgb("#9D8CFF"), band_cov * bot_sheen * 0.065)

    # left "menu" mark (≡)
    d_mark = mark_sdf(x, y, L)
    mark_cov = cov(d_mark, scale)
    mark_shadow = gaussian_blur(shift(mark_cov, 0, int(round(4 * scale))), 5.0 * scale)
    over(F, (0.01, 0.0, 0.05), np.clip(mark_shadow * 0.55, 0.0, 0.5))
    mark_col = eval_stops(np.clip((y - (L["mark_cy"] - 36.0)) / 72.0, 0.0, 1.0), [
        (0.0, (1.0, 1.0, 1.0)), (1.0, rgb("#CDC4FF")),
    ])
    over(F, mark_col, mark_cov * 0.93)

    # four status glyphs
    d_glyph = glyph_sdf(x, y, L)
    glyph_cov = cov(d_glyph, scale)
    glyph_shadow = gaussian_blur(shift(glyph_cov, 0, int(round(4 * scale))), 5.0 * scale)
    over(F, (0.01, 0.0, 0.05), np.clip(glyph_shadow * 0.60, 0.0, 0.55))
    # soft halo so the glyphs read as lit glass
    glyph_glow = gaussian_blur(glyph_cov, 7.0 * scale)
    screen(F, rgb("#B7A8FF"), np.clip(glyph_glow * 0.30, 0.0, 1.0))
    glyph_col = eval_stops(np.clip((y - (L["glyph_y"] - 26.0)) / 52.0, 0.0, 1.0), [
        (0.0, (1.0, 1.0, 1.0)), (0.55, rgb("#F3EFFF")), (1.0, rgb("#CFC6FF")),
    ])
    over(F, glyph_col, glyph_cov * L["glyph_alpha"])

    # bottom edge of the glass band: bright hairline + soft bloom, then a dark
    # contact line on the content side so the bar feels physically stacked.
    hair_y = yb - 1.5
    hair = np.clip(1.0 - np.abs((y - hair_y) / 1.35), 0.0, 1.0) ** 1.3
    screen(F, rgb("#F2EEFF"), hair * 0.72)
    hair_glow = np.exp(-((y - yb) / 7.0) ** 2) * np.clip((yb - y) * 0.5 + 0.5, 0.0, 1.0)
    screen(F, rgb("#9C8BFF"), hair_glow * 0.15)
    contact = np.exp(-((y - (yb + 2.6)) / 2.6) ** 2) * np.clip((y - yb + 0.4) * 1.2, 0.0, 1.0)
    over(F, (0.015, 0.01, 0.07), contact * 0.62)

    # ----- 4. precision tick row (standard layout only) -----------------------
    if L["ticks"]:
        tick_d = np.full((n, n), 1e9, dtype=np.float32)
        tick_xs = [400.0 + 22.4 * i for i in range(11)]
        for i, tx in enumerate(tick_xs):
            if i == 5:
                half_h, r = 15.0, 3.6
            elif i in (0, 10):
                half_h, r = 11.0, 3.2
            else:
                half_h, r = 6.5, 2.8
            tick_d = np.minimum(tick_d, sd_segment(x, y, tx, 846.0 - half_h, tx, 846.0 + half_h, r))
        tick_cov = cov(tick_d, scale)
        tick_center = np.clip(1.0 - np.abs(x - 512.0) / 18.0, 0.0, 1.0)
        # the middle tick glows cyan like the arrow
        over(F, rgb("#DCD5FF"), tick_cov * 0.32)
        over(F, rgb("#8FF7FF"), tick_cov * tick_center * 0.92)
        screen(F, rgb("#3DE8FF"), gaussian_blur(tick_cov * tick_center, 7.0 * scale) * 0.45)

    # ----- 5. spacing rails ----------------------------------------------------
    d_rail = rails_sdf(x, y, L)
    rail_cov = cov(d_rail, scale)

    # glow + shadow
    rail_glow = gaussian_blur(rail_cov, 26.0 * scale)
    screen(F, rgb("#B9A5FF"), np.clip(rail_glow * 0.42 * gs, 0.0, 1.0))
    rail_shadow = gaussian_blur(shift(rail_cov, 0, int(round(14 * scale))), 17.0 * scale)
    over(F, (0.012, 0.008, 0.06), np.clip(rail_shadow * 0.62, 0.0, 0.62))

    ry0, ry1 = L["rail_cy"] - L["rail_hh"], L["rail_cy"] + L["rail_hh"]
    rail_col = eval_stops(np.clip((y - ry0) / (ry1 - ry0), 0.0, 1.0), [
        (0.00, rgb("#FFFFFF")),
        (0.26, rgb("#F8F5FF")),
        (0.56, rgb("#E9E1FF")),
        (0.82, rgb("#CEC1FF")),
        (1.00, rgb("#B3A1FF")),
    ])
    # cylindrical shading: brighter on the left flank, softly shaded on the right
    for cx in L["rail_cxs"]:
        u = np.clip(((x - cx) + L["rail_hw"]) / (2.0 * L["rail_hw"]), 0.0, 1.0)
        shade = 1.0 - 0.085 * u ** 1.8
        rail_col = np.where((np.abs(x - cx) < L["rail_hw"] + 2.0)[..., None], rail_col * shade[..., None], rail_col)
    over(F, np.clip(rail_col, 0.0, 1.0), rail_cov)

    # crisp inner highlight along the upper-left of each rail
    rail_rim = np.clip(1.0 - np.abs((d_rail + 4.0) / 3.0), 0.0, 1.0)
    rim_fade = np.clip(1.0 - (y - ry0) / (ry1 - ry0) * 1.15, 0.0, 1.0)
    screen(F, (1.0, 1.0, 1.0), rail_rim * rim_fade * 0.55)

    # a whisper of cyan bounce-light on the rails facing the arrow
    bounce = np.exp(-((y - L["arrow_cy"]) / 120.0) ** 2)
    screen(F, rgb("#4DE9FF"), rail_cov * bounce * 0.10)

    # ----- 6. glowing double-headed arrow -------------------------------------
    d_arrow = arrow_sdf(x, y, L)
    arrow_cov = cov(d_arrow, scale)

    # wide cyan aura + tighter halo
    a_glow_wide = gaussian_blur(arrow_cov, 46.0 * scale)
    screen(F, rgb("#2CC9FF"), np.clip(a_glow_wide * 0.40 * gs, 0.0, 1.0))
    a_glow_tight = gaussian_blur(arrow_cov, 16.0 * scale)
    screen(F, rgb("#55F2FF"), np.clip(a_glow_tight * 0.52 * gs, 0.0, 1.0))

    # drop shadow
    arrow_shadow = gaussian_blur(shift(arrow_cov, 0, int(round(14 * scale))), 16.0 * scale)
    over(F, (0.012, 0.008, 0.07), np.clip(arrow_shadow * 0.66, 0.0, 0.6))

    # luminous body: aqua at the top → saturated electric cyan at the bottom
    ay0, ay1 = L["arrow_cy"] - L["arrow_dy"], L["arrow_cy"] + L["arrow_dy"]
    arrow_col = eval_stops(np.clip((y - ay0) / (ay1 - ay0), 0.0, 1.0), [
        (0.00, rgb("#C6FDFF")),
        (0.26, rgb("#8DF7FF")),
        (0.52, rgb("#4FEDFF")),
        (0.78, rgb("#25D9FA")),
        (1.00, rgb("#12BDED")),
    ])
    over(F, arrow_col, arrow_cov)

    # slim specular following the top-facing contours (crisp, glass-like)
    top_gloss = np.clip(1.0 - np.abs((d_arrow + 4.6) / 4.2), 0.0, 1.0) ** 1.5
    top_gloss *= smoothstep(L["arrow_cy"] + 44.0, L["arrow_cy"] - 52.0, y) * arrow_cov
    screen(F, (1.0, 1.0, 1.0), top_gloss * 0.46)

    # soft reflection streak on the shaft
    streak_y = L["arrow_cy"] - 11.0
    streak = sd_segment(x, y, L["arrow_back"] - 6.0, streak_y, CX * 2.0 - L["arrow_back"] + 6.0, streak_y, 4.6)
    streak_cov = gaussian_blur(cov(streak, scale), 2.6 * scale) * arrow_cov
    screen(F, (1.0, 1.0, 1.0), streak_cov * 0.42)

    # slightly darker lower edge for volume
    edge = np.clip(1.0 - np.abs((d_arrow + 2.3) / 2.5), 0.0, 1.0)
    edge *= smoothstep(L["arrow_cy"] - 14.0, L["arrow_cy"] + 86.0, y) * arrow_cov
    over(F, (0.02, 0.40, 0.62), edge * 0.30)

    # ----- 7. rim light + inner edge shading on the tile ----------------------
    s = ((x - 100.0) + (y - 100.0)) / 1648.0  # 0 at top-left → 1 at bottom-right
    s = np.clip(s, 0.0, 1.0)
    rim_col = eval_stops(s, [
        (0.00, rgb("#FFFFFF")),
        (0.40, rgb("#E9E3FF")),
        (0.72, rgb("#C9BBFF")),
        (1.00, rgb("#9C8CFF")),
    ])
    rim = np.clip(1.0 - np.abs((sd_t + 2.6) / 2.6), 0.0, 1.0) ** 1.2
    rim_alpha = rim * (0.80 - 0.62 * s) * L["rim_strength"]
    over(F, rim_col, np.clip(rim_alpha, 0.0, 1.0))

    # dark inner edge low on the tile for extra depth
    inner_shadow = smoothstep(-34.0, 0.0, sd_t) * smoothstep(0.55, 1.0, (y - 100.0) / 824.0)
    over(F, (0.03, 0.02, 0.12), inner_shadow * 0.24)

    # outer subtle dark contour just outside the rim (keeps the edge readable
    # on light wallpapers without looking like a stroke)
    contour = np.clip(1.0 - np.abs((sd_t - 1.4) / 1.8), 0.0, 1.0)
    contour_alpha = contour * (0.55 * smoothstep(0.25, 1.0, s) + 0.28 * (1.0 - smoothstep(0.0, 0.45, s)))

    interior_rgb = np.clip(F[..., :3], 0.0, 1.0)

    # ----- 8. assemble: outer glow → shadows → tile ----------------------------
    C = np.zeros((n, n, 4), dtype=np.float32)

    # coloured ambient halo (visible on dark wallpapers)
    halo = gaussian_blur(tile_cov, 36.0 * scale)
    over(C, rgb("#7560FF"), np.clip(halo * 0.27, 0.0, 1.0))

    # two-layer soft drop shadow, faded to zero before the canvas boundary
    edge_fade = smoothstep(0.0, 42.0, np.minimum(np.minimum(x, y), CANVAS - np.maximum(x, y)))
    sh_near = gaussian_blur(shift(tile_cov, 0, int(round(20 * scale))), 25.0 * scale)
    sh_far = gaussian_blur(shift(tile_cov, 0, int(round(32 * scale))), 43.0 * scale)
    sh_a = 1.0 - (1.0 - np.clip(sh_near * 0.52, 0.0, 1.0)) * (1.0 - np.clip(sh_far * 0.30, 0.0, 1.0))
    sh_a = np.clip(sh_a, 0.0, 1.0) * edge_fade
    over(C, (0.0, 0.0, 0.0), sh_a)
    # subtle dark contour outside the tile (drawn before the tile fills it in)
    over(C, rgb("#0A0724"), np.clip(contour_alpha, 0.0, 1.0) * 1.0)

    # tile
    over(C, interior_rgb, tile_cov)

    return C


# ---------------------------------------------------------------------------
# Resampling / export helpers
# ---------------------------------------------------------------------------

def resize_premul(arr: np.ndarray, size: int) -> np.ndarray:
    """Lanczos-resize a premultiplied float RGBA array to size × size."""
    h, w = arr.shape[:2]
    if h == size and w == size:
        return arr.astype(np.float32)
    chans = []
    for c in range(arr.shape[-1]):
        im = Image.fromarray(np.ascontiguousarray(arr[..., c], dtype=np.float32), mode="F")
        im = im.resize((size, size), Image.Resampling.LANCZOS)
        chans.append(np.asarray(im, dtype=np.float32))
    out = np.stack(chans, axis=-1)
    out[..., :3] = np.clip(out[..., :3], 0.0, np.maximum(out[..., 3:4], 0.0))
    out[..., 3] = np.clip(out[..., 3], 0.0, 1.0)
    return out


def premul_to_rgba8(arr: np.ndarray, dither: bool = True, seed: int = SEED) -> np.ndarray:
    """Premultiplied float RGBA → straight-alpha uint8 RGBA (dither in RGB only)."""
    alpha = np.clip(arr[..., 3], 0.0, 1.0)
    rgbv = np.where(alpha[..., None] > 1e-7, arr[..., :3] / np.maximum(alpha[..., None], 1e-7), 0.0)
    rgbv = np.clip(rgbv, 0.0, 1.0)
    if dither:
        rng = np.random.default_rng(seed)
        rgbv = rgbv + (rng.random(rgbv.shape, dtype=np.float32) - 0.5) / 255.0
    out = np.empty(arr.shape[:2] + (4,), dtype=np.uint8)
    out[..., :3] = np.round(np.clip(rgbv, 0.0, 1.0) * 255.0).astype(np.uint8)
    out[..., 3] = np.round(alpha * 255.0).astype(np.uint8)
    # fully transparent pixels carry no colour
    out[..., :3][out[..., 3] == 0] = 0
    return out


def save_png(rgba8: np.ndarray, path: Path):
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba8, mode="RGBA").save(path, format="PNG", optimize=True)


def downsample_to_rgba8(premul: np.ndarray, size: int, dither_seed: int = SEED) -> np.ndarray:
    return premul_to_rgba8(resize_premul(premul, size), dither=size >= 128, seed=dither_seed)


ICONSET_FILES = [
    ("icon_16x16.png", 16, "mini"),
    ("icon_16x16@2x.png", 32, "compact"),
    ("icon_32x32.png", 32, "compact"),
    ("icon_32x32@2x.png", 64, "standard"),
    ("icon_128x128.png", 128, "standard"),
    ("icon_128x128@2x.png", 256, "standard"),
    ("icon_256x256.png", 256, "standard"),
    ("icon_256x256@2x.png", 512, "standard"),
    ("icon_512x512.png", 512, "standard"),
    ("icon_512x512@2x.png", 1024, "standard"),
]


# ---------------------------------------------------------------------------
# Proof sheet (optional, for design review on light + dark + small sizes)
# ---------------------------------------------------------------------------

def _proof_font(size: int, weight: str = "regular"):
    """SF Pro on macOS, Helvetica/Arial fallback, then Pillow's default."""
    from PIL import ImageFont

    names = {"regular": "Regular", "medium": "Medium", "semibold": "Semibold", "bold": "Bold"}
    for path in ("/System/Library/Fonts/SFNS.ttf", "/System/Library/Fonts/HelveticaNeue.ttc",
                 "/System/Library/Fonts/Helvetica.ttc"):
        if not Path(path).exists():
            continue
        try:
            f = ImageFont.truetype(path, size)
            if weight != "regular":
                try:
                    f.set_variation_by_name(names.get(weight, "Regular"))
                except Exception:
                    pass
            return f
        except Exception:
            continue
    return ImageFont.load_default()


def _make_wallpaper(w: int, h: int, mode: str) -> Image.Image:
    """Soft, abstract desktop-ish backdrop for the proof sheet (not part of the icon)."""
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xs + 0.5) / w
    v = (ys + 0.5) / h
    if mode == "light":
        img = np.zeros((h, w, 3), np.float32) + np.array([0.925, 0.910, 0.885], np.float32)
        blobs = [
            (0.84, 0.06, 0.42, 0.54, (1.00, 0.82, 0.68), 0.70),
            (0.05, 0.98, 0.42, 0.56, (0.62, 0.80, 1.00), 0.55),
            (0.50, 0.42, 0.46, 0.52, (1.00, 0.99, 0.965), 0.60),
        ]
    else:
        img = np.zeros((h, w, 3), np.float32) + np.array([0.050, 0.047, 0.070], np.float32)
        blobs = [
            (0.82, 0.04, 0.44, 0.56, (0.40, 0.18, 0.60), 0.72),
            (0.04, 0.98, 0.46, 0.58, (0.05, 0.25, 0.42), 0.80),
            (0.52, 0.55, 0.42, 0.58, (0.13, 0.12, 0.22), 0.55),
        ]
    for cx, cy, rx, ry, col, s in blobs:
        a = np.exp(-2.0 * (((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)) * s
        img = img + (1.0 - img) * (np.array(col, np.float32) * a[..., None])
    return Image.fromarray((np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), "RGB")


def _round_mask(size, radius):
    """Anti-aliased rounded-rectangle mask (4× supersampled)."""
    ss = 4
    n = size * ss
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    px = (xx + 0.5) / ss
    py = (yy + 0.5) / ss
    qx = np.abs(px - size / 2) - (size / 2 - radius)
    qy = np.abs(py - size / 2) - (size / 2 - radius)
    d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - radius
    m = (d <= 0).astype(np.float32)
    m = m.reshape(size, ss, size, ss).mean(axis=(1, 3))
    return Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8), "L")


def build_proof(master_png: Path, iconset_dir: Path, out_path: Path):
    """Design-review contact sheet: light/dark wallpapers, size ladder, 1:1 pixels, menu-bar mock."""
    from PIL import ImageDraw, ImageFilter

    W, H = 1680, 1368
    half = W // 2
    sheet = Image.new("RGB", (W, H), (13, 12, 19))
    draw = ImageDraw.Draw(sheet)

    f_title = _proof_font(28, "semibold")
    f_h2 = _proof_font(21, "semibold")
    f_sub = _proof_font(14, "medium")
    f_cap = _proof_font(13, "medium")
    f_small = _proof_font(12, "regular")
    f_lab = _proof_font(12, "medium")
    f_foot = _proof_font(12, "regular")

    def load(name: str, size: int | None = None) -> Image.Image:
        im = Image.open(master_png if name == "master" else iconset_dir / name).convert("RGBA")
        if size is not None and im.width != size:
            im = im.resize((size, size), Image.Resampling.LANCZOS)
        return im

    def paste(im: Image.Image, cx: float, cy: float, shadow: float = 0.0):
        x = int(round(cx - im.width / 2.0))
        y = int(round(cy - im.height / 2.0))
        if shadow > 0.0:
            pad = max(14, im.width // 4)
            sh = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
            sh.paste((6, 4, 20, int(255 * shadow)), (pad, pad), im.split()[3])
            sh = sh.filter(ImageFilter.GaussianBlur(pad * 0.38))
            sheet.paste(sh, (x - pad, y - pad + max(2, int(im.height * 0.04))), sh)
        sheet.paste(im, (x, y), im)

    def rounded_block(x0, y0, x1, y1, radius, fill, border=None):
        layer = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.rounded_rectangle([0, 0, x1 - x0 - 1, y1 - y0 - 1], radius=radius, fill=fill,
                            outline=border, width=1)
        sheet.paste(layer, (x0, y0), layer)

    # ------------------------------------------------------------------ hero
    hero_h = 640
    palette = {
        "light": dict(ink=(34, 30, 52), sub=(98, 92, 118), note=(86, 80, 106)),
        "dark": dict(ink=(246, 243, 255), sub=(172, 166, 204), note=(160, 154, 194)),
    }
    for mode, x0 in (("light", 0), ("dark", half)):
        pal = palette[mode]
        sheet.paste(_make_wallpaper(half, hero_h, mode), (x0, 0))
        draw.text((x0 + 46, 42), "MenuBar Studio", font=f_title, fill=pal["ink"])
        draw.text((x0 + 46, 84), "AppIcon  ·  1024 × 1024  ·  824 px content area", font=f_sub, fill=pal["sub"])
        draw.text((x0 + half - 46, 50), f"{mode} wallpaper", font=f_cap, fill=pal["sub"], anchor="ra")
        paste(load("master", 372), x0 + half / 2, 350, shadow=0.30)
        draw.text((x0 + 46, 590), "deep indigo → violet squircle   ·   glass menu bar   ·   glowing cyan spacing arrow",
                  font=f_small, fill=pal["note"])

    # ------------------------------------------------------ optical sizes row
    y2 = hero_h
    row2_h = 312
    for mode, x0 in (("light", 0), ("dark", half)):
        pal = palette[mode]
        sheet.paste(_make_wallpaper(half, row2_h, mode), (x0, y2))
        draw.text((x0 + 46, y2 + 26), "Optical sizes", font=f_h2, fill=pal["ink"])
        draw.text((x0 + 46, y2 + 58),
                  "64 px and up: standard drawing  ·  32 px: compact cut  ·  16 px: mini cut",
                  font=f_cap, fill=pal["sub"])
        ladder = [
            (192, "master"), (128, "icon_128x128.png"), (96, "icon_128x128.png"), (64, "icon_32x32@2x.png"),
            (48, "icon_32x32@2x.png"), (32, "icon_16x16@2x.png"), (16, "icon_16x16.png"),
        ]
        gap = 22
        total = sum(s for s, _ in ladder) + gap * (len(ladder) - 1)
        x = x0 + (half - total) / 2.0
        for sz, name in ladder:
            im = load(name, sz)
            paste(im, x + sz / 2.0, y2 + 184, shadow=0.28 if mode == "light" else 0.0)
            draw.text((x + sz / 2.0, y2 + 274), str(sz), font=f_lab, fill=pal["sub"], anchor="mt")
            x += sz + gap

    # ---------------------------------------------------------- small-size row
    y3 = y2 + row2_h
    row3_h = H - y3 - 46
    # left: pixel-exact enlargements (light)
    sheet.paste(_make_wallpaper(half, row3_h, "light"), (0, y3))
    pal = palette["light"]
    draw.text((46, y3 + 26), "Small-size proof", font=f_h2, fill=pal["ink"])
    draw.text((46, y3 + 58), "Actual iconset pixels, enlarged with nearest-neighbour sampling.",
              font=f_cap, fill=pal["sub"])
    tiles = [(64, 3, "icon_32x32@2x.png"), (32, 5, "icon_16x16@2x.png"), (16, 8, "icon_16x16.png")]
    tile_sizes = [s * k for s, k, _ in tiles]
    tgap = 42
    total = sum(tile_sizes) + tgap * (len(tile_sizes) - 1)
    x = (half - total) / 2.0
    for (src_sz, k, name), tsz in zip(tiles, tile_sizes):
        im = load(name).resize((tsz, tsz), Image.Resampling.NEAREST)
        ty = y3 + 96 + (192 - tsz) // 2
        # soft card behind each enlargement
        rounded_block(int(x) - 10, ty - 10, int(x) + tsz + 10, ty + tsz + 10, 16,
                      (255, 255, 255, 110), (120, 110, 130, 40))
        sheet.paste(im, (int(x), ty), im)
        draw.text((x + tsz / 2.0, y3 + 306), f"{src_sz} px  ×{k}", font=f_lab, fill=pal["sub"], anchor="mt")
        x += tsz + tgap

    # right: faux menu bars (dark)
    x0 = half
    sheet.paste(_make_wallpaper(half, row3_h, "dark"), (x0, y3))
    pal = palette["dark"]
    draw.text((x0 + 46, y3 + 26), "In the menu bar", font=f_h2, fill=pal["ink"])
    draw.text((x0 + 46, y3 + 58), "The 16 px mini cut at 1× and the 32 px compact cut at 2×.",
              font=f_cap, fill=pal["sub"])

    def menu_bar(x, y, w, h, icon_px, mode, scale=1.0, simple=False):
        """A tiny faux macOS menu bar with our icon among generic status items."""
        ink = (242, 240, 250) if mode == "dark" else (44, 42, 58)
        soft = (170, 166, 194) if mode == "dark" else (126, 122, 144)
        fill = (34, 33, 46, 242) if mode == "dark" else (246, 243, 237, 246)
        edge = (255, 255, 255, 26) if mode == "dark" else (30, 26, 50, 22)
        rounded_block(x, y, x + w, y + h, int(10 * scale), fill, edge)
        # left: app mark + app name + menus
        mark = int(round(16 * scale))
        mx, my = x + int(round(14 * scale)), y + (h - mark) // 2
        rounded_block(mx, my, mx + mark, my + mark, int(round(4.5 * scale)), (124, 92, 250, 255))
        accent = int(round(6 * scale))
        draw.ellipse([mx + mark // 2 - accent // 2, my + mark // 2 - accent // 2,
                      mx + mark // 2 + (accent + 1) // 2, my + mark // 2 + (accent + 1) // 2], fill=(92, 240, 255, 255))
        f_app = _proof_font(int(round(12.5 * scale)), "semibold")
        f_bar = _proof_font(int(round(12.5 * scale)), "regular")
        f_clock = _proof_font(int(round(12.5 * scale)), "medium")
        cy = y + h // 2
        draw.text((mx + mark + int(round(7 * scale)), cy), "MenuBar Studio", font=f_app, fill=ink, anchor="lm")
        cx = mx + mark + int(round(7 * scale)) + int(draw.textlength("MenuBar Studio", font=f_app))
        if not simple:
            for item in ("File", "Edit", "View", "Help"):
                cx += int(round(15 * scale))
                draw.text((cx, cy), item, font=f_bar, fill=soft, anchor="lm")
                cx += int(draw.textlength(item, font=f_bar))
        # right: clock, our icon, two generic status dots
        rx = x + w - int(round(14 * scale))
        draw.text((rx, cy), "Mon 9:41", font=f_clock, fill=ink, anchor="rm")
        rx -= int(draw.textlength("Mon 9:41", font=f_clock)) + int(round(14 * scale))
        icon = load("icon_16x16@2x.png" if icon_px == 32 else "icon_16x16.png", icon_px)
        sheet.paste(icon, (rx - icon_px, y + (h - icon_px) // 2), icon)
        rx -= icon_px + int(round(13 * scale))
        for k, (dw, dh) in enumerate(((int(round(15 * scale)), int(round(9 * scale))), (int(round(8 * scale)), int(round(8 * scale))))):
            draw.ellipse([rx - dw, cy - dh // 2, rx, cy - dh // 2 + dh], fill=soft)
            rx -= dw + int(round(8 * scale))

    bx, bw = x0 + 46, half - 92
    menu_bar(bx, y3 + 96, bw, 36, 16, "dark", 1.0)
    menu_bar(bx, y3 + 138, bw, 36, 16, "light", 1.0)
    menu_bar(bx, y3 + 180, bw, 56, 32, "dark", 1.72, simple=True)
    draw.text((bx + 2, y3 + 254), "1× bars use icon_16x16.png  ·  2× bar uses icon_16x16@2x.png (32 px)",
              font=f_small, fill=pal["sub"])

    # ---------------------------------------------------------------- footer
    fy = H - 46
    draw.rectangle([0, fy, W, H], fill=(11, 10, 16))
    draw.text((46, fy + 16),
              "Procedural render — MenuBarStudio/tools/generate_icon.py  ·  SDF shapes, gradients and grain at 2× supersampling  ·  no fonts, bitmaps or text inside the icon",
              font=f_foot, fill=(132, 127, 154))
    draw.text((W - 46, fy + 16), "AppIcon-1024.png  ·  AppIcon-512.png  ·  AppIcon.iconset/  ·  AppIcon.icns",
              font=f_foot, fill=(132, 127, 154), anchor="ra")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG", optimize=True)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def find_iconutil() -> str | None:
    return shutil.which("iconutil") or ("/usr/bin/iconutil" if Path("/usr/bin/iconutil").exists() else None)


def main(argv=None) -> int:
    here = Path(__file__).resolve().parent
    default_out = here.parent / "Resources" / "Icon"
    default_proof = here / "icon-proof.png"

    ap = argparse.ArgumentParser(description="Generate the MenuBar Studio app icon (all assets are procedural).")
    ap.add_argument("--out", type=Path, default=default_out, help="output directory (default: ../Resources/Icon)")
    ap.add_argument("--proof", type=Path, nargs="?", const=default_proof, default=None,
                    help="also write a light/dark/small-size proof sheet (default path: tools/icon-proof.png)")
    ap.add_argument("--only-master", action="store_true", help="only render the 1024 master + 512 preview")
    ap.add_argument("--skip-icns", action="store_true", help="skip AppIcon.icns (iconutil); the iconset is still written")
    args = ap.parse_args(argv)

    out_dir: Path = args.out.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    print(f"→ MenuBar Studio icon · design space 1024 · supersample ×{MASTER_SCALE}", flush=True)

    work = Path(tempfile.mkdtemp(prefix="menubar-icon-"))
    try:
        layouts = {"standard": STANDARD, "compact": COMPACT, "mini": MINI}
        wanted = ("standard",) if args.only_master else ("standard", "compact", "mini")
        sources: dict[str, np.ndarray] = {}
        for variant in wanted:
            print(f"  · rendering {variant} layout …", flush=True)
            sources[variant] = render(layouts[variant], MASTER_SCALE)

        # ---- master + preview -------------------------------------------------
        master_1024 = downsample_to_rgba8(sources["standard"], 1024)
        master_path = out_dir / "AppIcon-1024.png"
        save_png(master_1024, master_path)
        print(f"  ✓ {master_path.name}  (1024 × 1024, transparent)")

        preview_512 = downsample_to_rgba8(sources["standard"], 512, dither_seed=SEED + 1)
        preview_path = out_dir / "AppIcon-512.png"
        save_png(preview_512, preview_path)
        print(f"  ✓ {preview_path.name}  (512 × 512)")

        if args.only_master:
            print("done (--only-master).")
            return 0

        # ---- iconset ------------------------------------------------------------
        iconset_dir = out_dir / "AppIcon.iconset"
        if iconset_dir.exists():
            shutil.rmtree(iconset_dir)
        iconset_dir.mkdir(parents=True)
        for i, (fname, size, variant) in enumerate(ICONSET_FILES):
            if variant == "standard" and size == 1024:
                rgba = master_1024
            elif variant == "standard" and size == 512:
                rgba = preview_512
            else:
                rgba = downsample_to_rgba8(sources[variant], size, dither_seed=SEED + 100 + i)
            save_png(rgba, iconset_dir / fname)
        print(f"  ✓ AppIcon.iconset/  ({len(ICONSET_FILES)} PNGs: 16 … 1024, @1x/@2x)")

        # ---- .icns via iconutil -------------------------------------------------
        icns_path = out_dir / "AppIcon.icns"
        iconutil = None if args.skip_icns else find_iconutil()
        if iconutil:
            if icns_path.exists():
                icns_path.unlink()
            proc = subprocess.run([iconutil, "-c", "icns", str(iconset_dir), "-o", str(icns_path)],
                                  capture_output=True, text=True)
            if proc.returncode != 0:
                print("  ! iconutil failed:", proc.stderr.strip(), file=sys.stderr)
                return 1
            print(f"  ✓ AppIcon.icns  ({icns_path.stat().st_size / 1024:.1f} KB, iconutil)")
        elif args.skip_icns:
            print("  · AppIcon.icns skipped (--skip-icns)")
        else:
            print("  ! iconutil not found — skipped AppIcon.icns (the iconset is complete)")

        # ---- proof sheet (optional) ---------------------------------------------
        if args.proof is not None:
            proof_path = Path(args.proof).resolve()
            build_proof(master_path, iconset_dir, proof_path)
            print(f"  ✓ proof sheet: {proof_path}")

        print("done.")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
