#!/usr/bin/env python3
"""
ETERNAFALL — Authentic PS1/PSX Anatolian Kangal Shepherd Dog Texture Atlas Generator
Generates `assets/models/characters/kangal_albedo.png` (128x128, Nearest, <=24-color 15-bit RGB555 CLUT, zero dither).

Crafted from real Anatolian Kangal (FCI No. 331 / *Karabas*) standards + short double-coat fur references:
  - Layered micro-bristle short double coat (dense undercoat + short directional guard-hair ticks,
    NOT wavy wood-grain!) matching sleek fawn/cream body fur, smoky wolf-sable dorsal shading,
    and grizzled charcoal-black *Karabas* muzzle & velvet ears.
  - Muted Elden Ring / Wakeshore dark-fantasy palette with balanced moderate internal contrast (anti-shimmer).
  - Crisp pixel-art dark-rimmed amber almond eye, matte obsidian nose leather, trail-dusted muddy paws
    with toe creases, and weathered oiled dark leather *civili tasma* collar + forged iron wolf spikes.

UV Layout (128x128, bleed-padded for Nearest filtering):
  - Torso & Neck (mirrored L/R):  x:  0..80,  y:  0..64  (u: 0.000..0.625, v: 0.000..0.500)
      u = spine back->front (rump -> pelvis -> loin -> chest -> thick neck)
      v = dorsal->ventral   (spine ridge -> upper flank -> lower flank -> pale belly + baked AO)
  - Head & Karabas Mask (L/R):    x: 80..128, y:  0..64  (u: 0.625..1.000, v: 0.000..0.500)
      u = occiput -> skull/cheek -> brow/eye -> grizzled mask -> black muzzle -> obsidian nose
      v = crown/nose-bridge -> brow/eye -> cheek/lip -> lower jaw/chin
  - Legs & Muddy Paws:            x:  0..64,  y: 64..128 (u: 0.000..0.500, v: 0.500..1.000)
      u = circumference (front -> outer -> rear -> inner w/ baked AO)
      v = shoulder/hip -> elbow/stifle -> hock/carpus -> pastern -> muddy paw & dark toes
  - Folded Dark Velvet Ears:      x: 64..96,  y: 64..96  (u: 0.500..0.750, v: 0.500..0.750)
      left half (x: 64..82) = outer dark velvet ear; right half (x: 82..96) = recessed inner ear AO
  - Curled Plumed Sickle Tail:    x: 64..96,  y: 96..128 (u: 0.500..0.750, v: 0.750..1.000)
      u = circumference (dark dorsal -> pale brush); v = root -> mid plume -> dark charcoal tip
  - Civili Tasma Collar & Spikes: x: 96..128, y: 64..128 (u: 0.750..1.000, v: 0.500..1.000)
      top half (y: 64..96)  = oiled stitched dark leather strap + iron rivets
      bot half (y: 96..128) = forged weathered iron collar spikes & buckle ring
"""

import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

SCALE = 4
W = 128 * SCALE
H = 128 * SCALE
OUT_W = 128
OUT_H = 128
MAX_CLUT_COLORS = 24


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(e0: float, e1: float, x: float) -> float:
    """Standard GLSL-style smoothstep supporting both ascending (e0 < e1) and descending (e0 > e1) edges."""
    if abs(e1 - e0) < 1e-6:
        return 0.0 if x < e0 else 1.0
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_rgb(c0, c1, t: float):
    t = clamp(t, 0.0, 1.0)
    return (
        lerp(c0[0], c1[0], t),
        lerp(c0[1], c1[1], t),
        lerp(c0[2], c1[2], t),
    )


def hash2(ix: int, iy: int, seed: int) -> float:
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0x7FFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
    return (n & 0xFFFF) / 65535.0


def value_noise(x: float, y: float, seed: int) -> float:
    ix = math.floor(x)
    iy = math.floor(y)
    fx = x - ix
    fy = y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    n00 = hash2(ix, iy, seed)
    n10 = hash2(ix + 1, iy, seed)
    n01 = hash2(ix, iy + 1, seed)
    n11 = hash2(ix + 1, iy + 1, seed)
    return lerp(lerp(n00, n10, ux), lerp(n01, n11, ux), uy)


def fbm(x: float, y: float, seed: int, octaves: int = 3) -> float:
    total = 0.0
    amp = 0.55
    freq = 1.0
    norm = 0.0
    for o in range(octaves):
        total += value_noise(x * freq, y * freq, seed + o * 97) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.05
    return total / max(1e-6, norm)


def rgb_to_u8(c):
    return (
        int(clamp(c[0], 0.0, 1.0) * 255.0 + 0.5),
        int(clamp(c[1], 0.0, 1.0) * 255.0 + 0.5),
        int(clamp(c[2], 0.0, 1.0) * 255.0 + 0.5),
    )


def splat_short_coat_bristles(
    img: Image.Image,
    rect,
    count: int,
    flow_fn,
    len_range,
    width_range,
    tint_range,
    seed: int,
) -> None:
    """
    Overlays thousands of crisp short tapered hair bristles clipped cleanly inside `rect` (x0, y0, x1, y1),
    replicating real short double-coat canine fur (agouti dark tips + pale guard-hair highlights).
    """
    x0, y0, x1, y1 = rect
    w = x1 - x0
    h = y1 - y0
    rng = random.Random(seed)
    px = img.load()
    # Read base colors from snapshot so bristles modulate cleanly over the regional coat map
    base_px = img.copy().load()

    for _ in range(count):
        sx = x0 + rng.random() * (w - 1)
        sy = y0 + rng.random() * (h - 1)
        u = (sx - x0) / float(w)
        v = (sy - y0) / float(h)
        ang = flow_fn(u, v) + (rng.random() - 0.5) * 0.24
        blen = rng.uniform(len_range[0], len_range[1])
        bw = rng.uniform(width_range[0], width_range[1])
        # Bimodal agouti hair polarity: darker shadow bristles + lighter sunlit guard hairs
        polarity = rng.choice((-1.0, 1.0)) * rng.uniform(tint_range[0], tint_range[1])
        # Slight warm/cool guard-hair shift
        warm = rng.uniform(-0.02, 0.02)

        dx = math.cos(ang)
        dy = math.sin(ang)
        steps = max(4, int(blen * 1.4))
        for s in range(steps + 1):
            t = s / float(steps)
            # Subtle natural curve along hair tip
            cx = sx + dx * blen * t
            cy = sy + dy * blen * t + 0.35 * (t * t)
            ix = int(round(cx))
            iy = int(round(cy))
            if ix < x0 or ix >= x1 or iy < y0 or iy >= y1:
                continue
            # Taper intensity smoothly toward root and tip
            taper = math.sin(t * math.pi)
            # Darker root -> brighter shaft -> slight tip darkening (real agouti banding)
            agouti = polarity * (0.65 + 0.35 * t)
            alpha = clamp(taper * 0.62, 0.0, 0.72)

            br, bg, bb = base_px[ix, iy]
            tr = clamp(br / 255.0 + agouti + warm, 0.06, 0.85)
            tg = clamp(bg / 255.0 + agouti * 0.93, 0.06, 0.83)
            tb = clamp(bb / 255.0 + agouti * 0.83 - warm * 0.5, 0.06, 0.77)

            cr, cg, cb = px[ix, iy]
            nr = lerp(cr / 255.0, tr, alpha)
            ng = lerp(cg / 255.0, tg, alpha)
            nb = lerp(cb / 255.0, tb, alpha)
            px[ix, iy] = rgb_to_u8((nr, ng, nb))

            if bw > 1.35:
                nx_i = ix + (1 if abs(dy) > abs(dx) else 0)
                ny_i = iy + (0 if abs(dy) > abs(dx) else 1)
                if x0 <= nx_i < x1 and y0 <= ny_i < y1:
                    cr2, cg2, cb2 = px[nx_i, ny_i]
                    a2 = alpha * 0.55
                    px[nx_i, ny_i] = rgb_to_u8((
                        lerp(cr2 / 255.0, tr, a2),
                        lerp(cg2 / 255.0, tg, a2),
                        lerp(cb2 / 255.0, tb, a2),
                    ))


def snap_rgb555(r: float, g: float, b: float):
    return (
        math.floor(clamp(r) * 31.0 + 0.5) / 31.0,
        math.floor(clamp(g) * 31.0 + 0.5) / 31.0,
        math.floor(clamp(b) * 31.0 + 0.5) / 31.0,
    )


def perceptual_dist2(a, b) -> float:
    dr = a[0] - b[0]
    dg = a[1] - b[1]
    db = a[2] - b[2]
    return dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11


def quantize_ps1_clut(img: Image.Image, max_colors: int = MAX_CLUT_COLORS) -> Image.Image:
    """Exact match to tools/enforce_psx_textures.gd: farthest-point + weighted Lloyd k-means on 15-bit RGB555, zero dither."""
    w, h = img.size
    px = img.load()
    hist = {}
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            k = (
                int(math.floor((r / 255.0) * 31.0 + 0.5)),
                int(math.floor((g / 255.0) * 31.0 + 0.5)),
                int(math.floor((b / 255.0) * 31.0 + 0.5)),
            )
            hist[k] = hist.get(k, 0) + 1

    keys = list(hist.keys())
    pts = [(k[0] / 31.0, k[1] / 31.0, k[2] / 31.0) for k in keys]
    weights = [float(hist[k]) for k in keys]

    if len(pts) <= max_colors:
        out = Image.new("RGBA", (w, h))
        opx = out.load()
        for y in range(h):
            for x in range(w):
                r, g, b = px[x, y]
                sr, sg, sb = snap_rgb555(r / 255.0, g / 255.0, b / 255.0)
                opx[x, y] = (*rgb_to_u8((sr, sg, sb)), 255)
        return out

    # Seed with highest-weight color + weighted farthest-point
    best_idx = max(range(len(pts)), key=lambda i: weights[i])
    centers = [pts[best_idx]]
    min_d2 = [perceptual_dist2(p, centers[0]) for p in pts]

    while len(centers) < max_colors:
        pick = max(range(len(pts)), key=lambda i: min_d2[i] * (weights[i] ** 0.35))
        nc = pts[pick]
        centers.append(nc)
        for i, p in enumerate(pts):
            d2 = perceptual_dist2(p, nc)
            if d2 < min_d2[i]:
                min_d2[i] = d2

    # 12 iterations of weighted Lloyd k-means
    for _ in range(12):
        sums = [[0.0, 0.0, 0.0] for _ in range(max_colors)]
        wsums = [0.0] * max_colors
        for p, wt in zip(pts, weights):
            bi = min(range(max_colors), key=lambda ci: perceptual_dist2(p, centers[ci]))
            sums[bi][0] += p[0] * wt
            sums[bi][1] += p[1] * wt
            sums[bi][2] += p[2] * wt
            wsums[bi] += wt
        for ci in range(max_colors):
            if wsums[ci] > 0.0:
                centers[ci] = (
                    sums[ci][0] / wsums[ci],
                    sums[ci][1] / wsums[ci],
                    sums[ci][2] / wsums[ci],
                )

    palette = []
    seen = set()
    for c in centers:
        q = snap_rgb555(*c)
        pk = (round(q[0] * 31), round(q[1] * 31), round(q[2] * 31))
        if pk not in seen:
            seen.add(pk)
            palette.append(q)

    lut = {}
    for k, p in zip(keys, pts):
        best_c = min(palette, key=lambda pc: perceptual_dist2(p, pc))
        lut[k] = (*rgb_to_u8(best_c), 255)

    out = Image.new("RGBA", (w, h))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            k = (
                int(math.floor((r / 255.0) * 31.0 + 0.5)),
                int(math.floor((g / 255.0) * 31.0 + 0.5)),
                int(math.floor((b / 255.0) * 31.0 + 0.5)),
            )
            opx[x, y] = lut[k]
    return out


def generate_kangal_atlas(out_path: str) -> None:
    img = Image.new("RGB", (W, H), (140, 124, 96))
    px = img.load()

    # Muted Elden Ring / Wakeshore Kangal coat palette (balanced moderate contrast, anti-shimmer!)
    c_sable_dark = (0.33, 0.28, 0.21)   # weathered wolf-sable dorsal guard tips (Photo #2)
    c_sable_mid  = (0.47, 0.40, 0.30)   # smoky dun upper back & nape
    c_fawn_rich  = (0.62, 0.53, 0.39)   # core short Kangal fawn coat (Photo #4)
    c_fawn_light = (0.72, 0.64, 0.49)   # sunlit sand flank
    c_cream_pale = (0.80, 0.75, 0.62)   # parchment-cream chest, underbelly & lower legs
    c_mud_paw    = (0.38, 0.32, 0.25)   # Wakeshore trail dust/mud weathering
    c_mask_deep  = (0.11, 0.105, 0.10)  # Karabas charcoal-black muzzle (Photo #3)
    c_mask_mid   = (0.20, 0.19, 0.175)  # dense charcoal fur
    c_mask_griz  = (0.38, 0.35, 0.30)   # grizzled grey-tan mask transition
    c_nose_blk   = (0.075, 0.075, 0.08) # matte obsidian nose leather
    c_nose_hi    = (0.20, 0.20, 0.21)   # subtle nose ridge highlight
    c_leather_dk = (0.16, 0.10, 0.07)   # oiled dark leather shadow
    c_leather_md = (0.31, 0.20, 0.12)   # weathered saddle leather body
    c_leather_hi = (0.44, 0.30, 0.19)   # worn leather crease
    c_iron_dk    = (0.15, 0.16, 0.18)   # dark forged iron base
    c_iron_md    = (0.31, 0.33, 0.36)   # forged iron bevel
    c_iron_hi    = (0.50, 0.51, 0.52)   # worn iron spike tip
    c_iron_rust  = (0.38, 0.24, 0.16)   # rust patina

    # =========================================================================
    # REGION A: TORSO & NECK BASE MAP (x: 0..320, y: 0..256)
    # =========================================================================
    for y in range(0, 64 * SCALE):
        v = y / float(64 * SCALE)  # 0 = dorsal spine, 1 = ventral belly
        for x in range(0, 80 * SCALE):
            u = x / float(80 * SCALE)  # 0 = rump, 1 = upper neck
            patch = fbm(x * 0.020, y * 0.024, 177, 3)

            if v < 0.26:
                t = smoothstep(0.02, 0.26, v)
                base = lerp_rgb(c_sable_mid, c_fawn_rich, t)
                sable_w = smoothstep(0.24, 0.0, v) * (0.42 + 0.58 * patch)
                base = lerp_rgb(base, c_sable_dark, sable_w * 0.45)
            elif v < 0.70:
                base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.26, 0.70, v))
            else:
                base = lerp_rgb(c_fawn_light, c_cream_pale, smoothstep(0.70, 0.90, v))

            # Pale weathered chest blaze on front brisket (u: 0.65..0.88, v: 0.58..0.95)
            blaze = smoothstep(0.62, 0.76, u) * smoothstep(0.98, 0.85, u) * smoothstep(0.56, 0.82, v)
            base = lerp_rgb(base, c_cream_pale, blaze * 0.65)

            # Baked PS1 muscle & contact AO (collar shadow on neck, loin tuck, ventral underbelly)
            collar_ao = math.exp(-((u - 0.85) / 0.055) ** 2) * 0.25
            shoulder_shade = math.exp(-((u - 0.55) / 0.09) ** 2) * smoothstep(0.30, 0.78, v) * 0.08
            loin_ao = math.exp(-((u - 0.34) / 0.11) ** 2) * smoothstep(0.52, 0.88, v) * 0.13
            belly_ao = smoothstep(0.84, 0.99, v) * 0.34
            ao = clamp(1.0 - collar_ao - shoulder_shade - loin_ao - belly_ao, 0.54, 1.0)

            col = (
                clamp((base[0] + (patch - 0.5) * 0.06) * ao, 0.08, 0.84),
                clamp((base[1] + (patch - 0.5) * 0.055) * ao, 0.08, 0.82),
                clamp((base[2] + (patch - 0.5) * 0.045) * ao, 0.07, 0.76),
            )
            px[x, y] = rgb_to_u8(col)

    # Dense short double-coat fur bristles on Torso & Neck (flowing cleanly back & slightly down!)
    splat_short_coat_bristles(
        img,
        (0, 0, 80 * SCALE, 64 * SCALE),
        count=14500,
        flow_fn=lambda u, v: math.pi - lerp(0.16, 0.42, smoothstep(0.62, 0.96, u)) - lerp(0.0, 0.22, v),
        len_range=(7.0, 15.0),
        width_range=(1.0, 1.8),
        tint_range=(0.06, 0.15),
        seed=1001,
    )

    # =========================================================================
    # REGION B: HEAD, KARABAS BLACK MASK, EYES & NOSE (x: 320..512, y: 0..256)
    # =========================================================================
    for y in range(0, 64 * SCALE):
        v = y / float(64 * SCALE)  # 0 = crown/nose bridge, 1 = lower jaw/chin
        for x in range(80 * SCALE, 128 * SCALE):
            u = (x - 80 * SCALE) / float(48 * SCALE)  # 0 = occiput, 1 = nose tip
            patch = fbm(x * 0.032, y * 0.032, 231, 3)
            f_edge = (fbm(x * 0.065, y * 0.065, 255, 3) - 0.5) * 0.10

            # Warm fawn Kangal skull, forehead & broad cheeks (u: 0..0.48)
            base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.14, 0.62, v))
            # Subtle sable shading on occiput crown
            occ_sable = smoothstep(0.26, 0.0, v) * smoothstep(0.45, 0.0, u)
            base = lerp_rgb(base, c_sable_mid, occ_sable * 0.48)
            # Pale cream under-cheek / throat behind the black jaw
            throat_w = smoothstep(0.70, 0.95, v) * smoothstep(0.56, 0.28, u)
            base = lerp_rgb(base, c_cream_pale, throat_w * 0.72)

            # Authentic Karabas BLACK MASK:
            # 1) Full black muzzle from u ~ 0.52 forward to snout
            mask_muzzle = smoothstep(0.48 + f_edge, 0.61 + f_edge, u)
            # 2) Dark eye-socket mask wrapping around almond eye (u ~ 0.43, v ~ 0.34)
            ed_u = (u - 0.45) / 0.14
            ed_v = (v - 0.33) / 0.18
            ed = math.sqrt(ed_u * ed_u + ed_v * ed_v) + f_edge * 1.1
            mask_eye = smoothstep(1.10, 0.32, ed)
            # 3) Darkened upper brow bridge + lower flews/jowls
            mask_bridge = smoothstep(0.36 + f_edge, 0.55 + f_edge, u) * smoothstep(0.22, 0.0, v) * 0.85
            mask_cheek = smoothstep(0.40 + f_edge, 0.58 + f_edge, u) * smoothstep(0.32, 0.70, v) * smoothstep(0.95, 0.78, v) * 0.82
            mask_w = clamp(max(mask_muzzle, mask_eye * 0.85, mask_bridge, mask_cheek), 0.0, 1.0)

            # Smooth grizzled charcoal transition -> matte deep charcoal muzzle
            griz_w = smoothstep(0.08, 0.46, mask_w) * smoothstep(0.88, 0.46, mask_w)
            col = lerp_rgb(base, c_mask_griz, griz_w * 0.88)
            col = lerp_rgb(col, c_mask_mid, smoothstep(0.38, 0.74, mask_w) * 0.80)
            col = lerp_rgb(col, c_mask_deep, smoothstep(0.60, 0.94, mask_w) * 0.92)

            # Subtle grizzled whiskers/chin edge under lower jaw
            chin_w = smoothstep(0.76, 0.96, v) * smoothstep(0.52, 0.84, u)
            col = lerp_rgb(col, c_mask_griz, chin_w * 0.32)

            # Subtle variation + ventral throat/chin AO
            jaw_ao = 1.0 - smoothstep(0.84, 0.99, v) * 0.30
            col = (
                clamp((col[0] + (patch - 0.5) * 0.05) * jaw_ao, 0.07, 0.82),
                clamp((col[1] + (patch - 0.5) * 0.045) * jaw_ao, 0.07, 0.80),
                clamp((col[2] + (patch - 0.5) * 0.04) * jaw_ao, 0.07, 0.75),
            )
            px[x, y] = rgb_to_u8(col)

    # Short velvety directional head & mask fur bristles (radiating backward from snout!)
    splat_short_coat_bristles(
        img,
        (80 * SCALE, 0, 128 * SCALE, 64 * SCALE),
        count=7200,
        flow_fn=lambda u, v: math.pi + lerp(0.22, -0.44, v),
        len_range=(5.0, 11.0),
        width_range=(0.9, 1.5),
        tint_range=(0.05, 0.13),
        seed=2002,
    )

    # Paint lip crease, pebbled obsidian nose pad, and deep-set dark-rimmed amber almond eye ON TOP of fur!
    for y in range(0, 64 * SCALE):
        v = y / float(64 * SCALE)
        for x in range(80 * SCALE, 128 * SCALE):
            u = (x - 80 * SCALE) / float(48 * SCALE)
            cur = tuple(c / 255.0 for c in px[x, y])

            # Sculpted dark lip seam along side of muzzle (u: 0.56..0.88, v ~ 0.68)
            lip_v = 0.66 + 0.045 * math.sin((u - 0.56) * 8.5)
            lip_band = math.exp(-((v - lip_v) / 0.026) ** 2) * smoothstep(0.54, 0.62, u) * smoothstep(0.91, 0.83, u)
            if lip_band > 0.02:
                cur = lerp_rgb(cur, (0.045, 0.042, 0.042), lip_band * 0.85)

            # Matte pebbled obsidian nose pad (u > 0.85, v < 0.70)
            nose_w = smoothstep(0.84, 0.89, u) * smoothstep(0.76, 0.62, v)
            if nose_w > 0.01:
                pebble = value_noise(x * 0.35, y * 0.35, 319)
                n_col = lerp_rgb(c_nose_blk, c_nose_hi, smoothstep(0.36, 0.0, v) * 0.52 + pebble * 0.32)
                nd = math.sqrt(((u - 0.935) / 0.036) ** 2 + ((v - 0.42) / 0.095) ** 2)
                if nd < 1.0:
                    n_col = lerp_rgb(n_col, (0.035, 0.035, 0.04), smoothstep(1.0, 0.30, nd))
                cur = lerp_rgb(cur, n_col, nose_w)

            px[x, y] = rgb_to_u8(cur)

    # Crisp dark-rimmed Kangal golden-amber almond eye (head u ~ 0.435, v ~ 0.34 -> 128px ~ (101, 22))
    eye_cx = int((80 + 48 * 0.435) * SCALE)
    eye_cy = int((64 * 0.340) * SCALE)
    for dy in range(-18, 19):
        for dx in range(-22, 23):
            ex = eye_cx + dx
            ey = eye_cy + dy
            if not (80 * SCALE <= ex < 128 * SCALE and 0 <= ey < 64 * SCALE):
                continue
            rx = (dx * 0.94 + dy * 0.24) / 14.0
            ry = (-dx * 0.24 + dy * 0.94) / 9.2
            r = math.sqrt(rx * rx + ry * ry)
            if r < 1.38:
                cur = tuple(c / 255.0 for c in px[ex, ey])
                if r < 0.45:
                    ec = (0.045, 0.038, 0.032)
                elif r < 0.88:
                    iris_t = clamp((r - 0.45) / 0.43, 0.0, 1.0)
                    ec = lerp_rgb((0.52, 0.34, 0.14), (0.30, 0.18, 0.07), iris_t)
                elif r < 1.15:
                    ec = (0.065, 0.06, 0.055)
                else:
                    ec = lerp_rgb((0.09, 0.085, 0.08), cur, smoothstep(1.15, 1.38, r))
                gl = math.sqrt(((dx - 4.0) / 3.8) ** 2 + ((dy + 2.8) / 3.5) ** 2)
                if gl < 1.0:
                    ec = lerp_rgb(ec, (0.84, 0.80, 0.68), smoothstep(1.0, 0.20, gl))
                px[ex, ey] = rgb_to_u8(ec)

    # =========================================================================
    # REGION C: MUSCULAR LEGS & MUDDY PAWS (x: 0..256, y: 256..512)
    # =========================================================================
    for y in range(64 * SCALE, 128 * SCALE):
        v = (y - 64 * SCALE) / float(64 * SCALE)
        for x in range(0, 64 * SCALE):
            u = x / float(64 * SCALE)
            patch = fbm(x * 0.028, y * 0.028, 353, 2)

            if v < 0.42:
                base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.05, 0.42, v))
            elif v < 0.82:
                base = lerp_rgb(c_fawn_light, c_cream_pale, smoothstep(0.42, 0.82, v))
            else:
                mud_w = smoothstep(0.80, 0.97, v) * (0.45 + 0.55 * patch)
                base = lerp_rgb(c_cream_pale, c_mud_paw, mud_w * 0.76)

            inner_ao = math.exp(-((u - 0.75) / 0.20) ** 2) * 0.22
            top_ao = smoothstep(0.16, 0.0, v) * 0.16
            ao = clamp(1.0 - inner_ao - top_ao, 0.62, 1.0)
            col = (
                clamp((base[0] + (patch - 0.5) * 0.05) * ao, 0.08, 0.82),
                clamp((base[1] + (patch - 0.5) * 0.045) * ao, 0.08, 0.80),
                clamp((base[2] + (patch - 0.5) * 0.04) * ao, 0.07, 0.74),
            )
            px[x, y] = rgb_to_u8(col)

    splat_short_coat_bristles(
        img,
        (0, 64 * SCALE, 64 * SCALE, 128 * SCALE),
        count=10500,
        flow_fn=lambda u, v: math.pi * 0.5 + 0.08,
        len_range=(6.0, 14.0),
        width_range=(0.9, 1.6),
        tint_range=(0.05, 0.13),
        seed=3003,
    )

    # Dark toe separation creases & claws at bottom of paws (v > 0.87)
    for y in range(int((64 + 64 * 0.87) * SCALE), 128 * SCALE):
        v = (y - 64 * SCALE) / float(64 * SCALE)
        toe_t = smoothstep(0.87, 0.94, v)
        for x in range(0, 64 * SCALE):
            u = x / float(64 * SCALE)
            cur = tuple(c / 255.0 for c in px[x, y])
            for tc in (0.10, 0.25, 0.42, 0.88):
                du = abs(u - tc)
                if du < 0.025:
                    crease = smoothstep(0.025, 0.005, du) * toe_t
                    cur = lerp_rgb(cur, (0.13, 0.11, 0.095), crease * 0.80)
            if v > 0.955:
                cur = lerp_rgb(cur, (0.14, 0.12, 0.10), smoothstep(0.955, 0.99, v) * 0.78)
            px[x, y] = rgb_to_u8(cur)

    # =========================================================================
    # REGION D: DARK VELVET FOLDED EARS (x: 256..384, y: 256..384)
    # =========================================================================
    for y in range(64 * SCALE, 96 * SCALE):
        v = (y - 64 * SCALE) / float(32 * SCALE)
        for x in range(64 * SCALE, 96 * SCALE):
            u = (x - 64 * SCALE) / float(32 * SCALE)
            if u < 0.56:
                base = lerp_rgb(c_mask_griz, c_mask_mid, smoothstep(0.0, 0.34, v))
                base = lerp_rgb(base, c_mask_deep, smoothstep(0.28, 0.84, v))
            else:
                base = lerp_rgb((0.16, 0.13, 0.11), (0.28, 0.24, 0.19), smoothstep(0.14, 0.85, v))
            px[x, y] = rgb_to_u8(base)

    splat_short_coat_bristles(
        img,
        (64 * SCALE, 64 * SCALE, 96 * SCALE, 96 * SCALE),
        count=2800,
        flow_fn=lambda u, v: math.pi * 0.5 + 0.12,
        len_range=(5.0, 10.0),
        width_range=(0.9, 1.4),
        tint_range=(0.04, 0.10),
        seed=4004,
    )

    # =========================================================================
    # REGION E: CURLED PLUMED SICKLE TAIL (x: 256..384, y: 384..512)
    # =========================================================================
    for y in range(96 * SCALE, 128 * SCALE):
        v = (y - 96 * SCALE) / float(32 * SCALE)
        for x in range(64 * SCALE, 96 * SCALE):
            u = (x - 64 * SCALE) / float(32 * SCALE)
            inner_t = math.sin(u * math.pi)
            base = lerp_rgb(c_sable_mid, c_fawn_rich, 0.42 + 0.58 * inner_t)
            base = lerp_rgb(base, c_cream_pale, smoothstep(0.35, 0.85, inner_t) * 0.65)
            tip_w = smoothstep(0.74, 0.94, v)
            base = lerp_rgb(base, c_mask_deep, tip_w * 0.90)
            px[x, y] = rgb_to_u8(base)

    splat_short_coat_bristles(
        img,
        (64 * SCALE, 96 * SCALE, 96 * SCALE, 128 * SCALE),
        count=3400,
        flow_fn=lambda u, v: math.pi * 0.5 + (0.28 if u < 0.5 else -0.28),
        len_range=(7.0, 15.0),
        width_range=(1.0, 1.6),
        tint_range=(0.06, 0.14),
        seed=5005,
    )

    # =========================================================================
    # REGION F1: CIVILI TASMA OILED LEATHER COLLAR (x: 384..512, y: 256..384)
    # =========================================================================
    for y in range(64 * SCALE, 96 * SCALE):
        v = (y - 64 * SCALE) / float(32 * SCALE)
        for x in range(96 * SCALE, 128 * SCALE):
            u = (x - 96 * SCALE) / float(32 * SCALE)
            grain = fbm(x * 0.09, y * 0.11, 601, 3)
            crease = value_noise(x * 0.22, y * 0.04, 619)
            base = lerp_rgb(c_leather_dk, c_leather_md, 0.35 + 0.65 * grain)
            base = lerp_rgb(base, c_leather_hi, smoothstep(0.62, 0.92, crease) * 0.45)

            if v < 0.13 or v > 0.87:
                base = lerp_rgb(base, c_leather_dk, 0.78)
            elif (0.18 < v < 0.25 or 0.75 < v < 0.82) and (int(u * 14.0) % 2 == 0):
                base = lerp_rgb(base, (0.58, 0.50, 0.38), 0.58)

            rivet_u = (u * 4.0) % 1.0 - 0.5
            rivet_v = (v - 0.5) * 2.2
            rd = math.sqrt(rivet_u * rivet_u + rivet_v * rivet_v)
            if rd < 0.24:
                rcol = lerp_rgb(c_iron_hi, c_iron_dk, smoothstep(0.04, 0.22, rd))
                base = lerp_rgb(base, rcol, smoothstep(0.24, 0.14, rd))

            px[x, y] = rgb_to_u8(base)

    # =========================================================================
    # REGION F2: FORGED IRON WOLF-DEFENSE SPIKES (x: 384..512, y: 384..512)
    # =========================================================================
    for y in range(96 * SCALE, 128 * SCALE):
        v = (y - 96 * SCALE) / float(32 * SCALE)
        for x in range(96 * SCALE, 128 * SCALE):
            pit = fbm(x * 0.10, y * 0.10, 701, 3)
            base = lerp_rgb(c_iron_dk, c_iron_md, smoothstep(0.08, 0.65, v))
            base = lerp_rgb(base, c_iron_hi, smoothstep(0.60, 0.96, v) * 0.85)
            rust_w = smoothstep(0.48, 0.05, v) * smoothstep(0.42, 0.78, pit)
            base = lerp_rgb(base, c_iron_rust, rust_w * 0.65)
            d = (pit - 0.5) * 0.16
            col = (clamp(base[0] + d, 0.08, 0.64), clamp(base[1] + d, 0.08, 0.64), clamp(base[2] + d, 0.09, 0.64))
            px[x, y] = rgb_to_u8(col)

    # Clean box-area downscale 512x512 -> 128x128 + subtle tactile unsharp + strict 15-bit RGB555 24-color CLUT!
    down = img.resize((OUT_W, OUT_H), Image.Resampling.BOX)
    sharp = down.filter(ImageFilter.UnsharpMask(radius=0.75, percent=40, threshold=2))
    clut_img = quantize_ps1_clut(sharp, MAX_CLUT_COLORS)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    clut_img.save(out_path, format="PNG")
    uniq = len(set(clut_img.getdata()))
    print(f"OK: Generated PS1 128x128 Kangal atlas -> {out_path} ({uniq} RGB555 CLUT colors, zero dither)")


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "assets", "models", "characters", "kangal_albedo.png")
    generate_kangal_atlas(out)
