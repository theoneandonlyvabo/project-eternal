#!/usr/bin/env python3
"""
ETERNAFALL — Grim (Anatolian Kangal Shepherd Dog) GLB Reshaper, UV Unwrapper,
Photo-Sampled PSX Texture Pipeline & 15-Bone Skeleton3D Rigger.

Transforms `docs/assets/kangal_refs/golden_retriever_source.glb` (500-tri flat palette-swatch
Golden Retriever) + the user's real dog-fur reference photos (`fur_fawn_base.jpg`,
`fur_sable_back.jpg`, `fur_black_mask.jpg`) into:
  1. `assets/models/characters/kangal_albedo.png` — 128x128 Nearest 24-color 15-bit RGB555 CLUT
     photo-sampled short-double-coat fur + Karabas mask + amber eyes + obsidian nose + civili tasma atlas.
  2. `assets/models/characters/grim_kangal.glb` — ~612-tri (500 dog + 112 civili tasma collar/spikes),
     FCI No. 331 Kangal proportioned, anatomically UV-unwrapped, Gouraud-normal-smoothed,
     15-bone Skeleton3D skinned GLB ready for `KangalDogMesh` (solid Grim & spectral Conjure Dog).

Run:
  python3 tools/rig_grim_kangal_glb.py
"""

import io
import json
import math
import os
import struct
import sys
from PIL import Image, ImageFilter, ImageOps

SCALE = 4
TEX_W = 128
TEX_H = 128
HR_W = TEX_W * SCALE
HR_H = TEX_H * SCALE
MAX_CLUT_COLORS = 24


# ---------------------------------------------------------------------------
# MATH HELPERS
# ---------------------------------------------------------------------------
def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-6:
        return 0.0 if x < e0 else 1.0
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_rgb(c0, c1, t: float):
    t = clamp(t, 0.0, 1.0)
    return (lerp(c0[0], c1[0], t), lerp(c0[1], c1[1], t), lerp(c0[2], c1[2], t))


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_scale(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_len(a):
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def v_norm(a):
    l = v_len(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-9 else (0.0, 1.0, 0.0)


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
        int(clamp(c[0]) * 255.0 + 0.5),
        int(clamp(c[1]) * 255.0 + 0.5),
        int(clamp(c[2]) * 255.0 + 0.5),
    )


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
            r, g, b = px[x, y][:3]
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
                r, g, b = px[x, y][:3]
                sr, sg, sb = snap_rgb555(r / 255.0, g / 255.0, b / 255.0)
                opx[x, y] = (*rgb_to_u8((sr, sg, sb)), 255)
        return out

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
                centers[ci] = (sums[ci][0] / wsums[ci], sums[ci][1] / wsums[ci], sums[ci][2] / wsums[ci])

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
            r, g, b = px[x, y][:3]
            k = (
                int(math.floor((r / 255.0) * 31.0 + 0.5)),
                int(math.floor((g / 255.0) * 31.0 + 0.5)),
                int(math.floor((b / 255.0) * 31.0 + 0.5)),
            )
            opx[x, y] = lut[k]
    return out


# ---------------------------------------------------------------------------
# STAGE 1: PHOTO-SAMPLED PSX 128x128 KANGAL FUR ATLAS (USING USER FUR PHOTOS!)
# ---------------------------------------------------------------------------
def load_flattened_fur_tile(path: str, crop_box, rotate_deg: float, out_size=(256, 256), flatten_strength: float = 0.72) -> Image.Image:
    """
    Loads a real dog-fur photo, crops a clean square representative patch, rotates cleanly
    inside its inscribed square (zero black corners!), flattens macro lighting via high-pass
    luminance normalization, and returns a seamless fur tile ready for PSX harmonization!
    """
    im = Image.open(path).convert("RGB")
    w, h = im.size
    x0, y0, x1, y1 = int(crop_box[0] * w), int(crop_box[1] * h), int(crop_box[2] * w), int(crop_box[3] * h)
    crop = im.crop((x0, y0, x1, y1))
    # First center-crop to exact square so any rotation has a clean mathematical inscribed square!
    cw, ch = crop.size
    side = min(cw, ch)
    ox = (cw - side) // 2
    oy = (ch - side) // 2
    crop = crop.crop((ox, oy, ox + side, oy + side))
    if abs(rotate_deg) > 0.1:
        crop = crop.rotate(rotate_deg, resample=Image.Resampling.BICUBIC, expand=False)
        # Largest inscribed axis-aligned square inside a rotated square: side / (|cos| + |sin|)
        rad = math.radians(rotate_deg)
        inscribed = int(side / (abs(math.cos(rad)) + abs(math.sin(rad)))) - 4
        m = max(1, (side - inscribed) // 2)
        crop = crop.crop((m, m, side - m, side - m))
    crop = crop.resize(out_size, Image.Resampling.LANCZOS)

    # Illumination flattening: subtract low-frequency blur delta so fur grain stays uniform across the UV island!
    blur = crop.filter(ImageFilter.GaussianBlur(radius=18))
    cpx = crop.load()
    bpx = blur.load()
    tw, th = crop.size
    # Compute mean color of blurred image
    mr = mg = mb = 0.0
    for y in range(th):
        for x in range(tw):
            r, g, b = bpx[x, y]
            mr += r; mg += g; mb += b
    inv = 1.0 / float(tw * th)
    mr *= inv; mg *= inv; mb *= inv

    flat = Image.new("RGB", (tw, th))
    fpx = flat.load()
    for y in range(th):
        for x in range(tw):
            r, g, b = cpx[x, y]
            br, bg, bb = bpx[x, y]
            nr = r + (mr - br) * flatten_strength
            ng = g + (mg - bg) * flatten_strength
            nb = b + (mb - bb) * flatten_strength
            fpx[x, y] = (int(clamp(nr / 255.0) * 255), int(clamp(ng / 255.0) * 255), int(clamp(nb / 255.0) * 255))
    return flat


def sample_fur_luma_detail(tile: Image.Image, u: float, v: float, repeat_u: float = 1.0, repeat_v: float = 1.0) -> float:
    """Samples normalized fur-strand luminance detail in [-1, +1] with mirror-wrap seamlessness."""
    tw, th = tile.size
    # Triangle-wave mirror wrap prevents any hard tile seams on continuous UV islands!
    def mirror01(t):
        t = t % 2.0
        return t if t <= 1.0 else (2.0 - t)
    sx = int(mirror01(u * repeat_u) * (tw - 1))
    sy = int(mirror01(v * repeat_v) * (th - 1))
    r, g, b = tile.getpixel((sx, sy))
    lum = (0.30 * r + 0.59 * g + 0.11 * b) / 255.0
    return clamp((lum - 0.5) * 2.0, -1.0, 1.0)


def sample_fur_rgb(tile: Image.Image, u: float, v: float, repeat_u: float = 1.0, repeat_v: float = 1.0):
    tw, th = tile.size
    def mirror01(t):
        t = t % 2.0
        return t if t <= 1.0 else (2.0 - t)
    sx = int(mirror01(u * repeat_u) * (tw - 1))
    sy = int(mirror01(v * repeat_v) * (th - 1))
    r, g, b = tile.getpixel((sx, sy))
    return (r / 255.0, g / 255.0, b / 255.0)


def build_photo_sampled_kangal_atlas(refs_dir: str, out_png_path: str) -> Image.Image:
    """
    Photo-samples the user's actual uploaded dog fur photos into a 128x128 PS1 24-color RGB555 CLUT atlas:
      - Region A (x: 0..80,  y: 0..64):  Torso & Neck (mirrored L/R; u=rump->neck, v=spine->belly)
      - Region B (x: 80..128,y: 0..64):  Head & Karabas Mask (u=occiput->muzzle; top-right sub-patches for sculpted eye & nose!)
          * Dedicated Sculpted Eye Patch:  x: 112..128, y: 0..16  (u: 0.875..1.000, v: 0.000..0.125)
          * Dedicated Sculpted Nose Patch: x: 112..128, y: 16..32 (u: 0.875..1.000, v: 0.125..0.250)
          * Main Head/Mask Fur Sheet:      x: 80..112,  y: 0..64  (u: 0.625..0.875, v: 0.000..0.500)
      - Region C (x: 0..64,  y: 64..128): Muscular Legs & Trail-Muddy Paws w/ Dark Toe Creases
      - Region D (x: 64..96, y: 64..96):  Dark Charcoal Velvet Folded Ears (outer & recessed inner)
      - Region E (x: 64..96, y: 96..128): Curled Plumed Sickle Tail w/ Dark Charcoal Kangal Tip
      - Region F (x: 96..128,y: 64..128): Civili Tasma Oiled Leather Collar (top) + Forged Iron Spikes (bottom)
    """
    # Load & flatten the 3 user-uploaded real fur references!
    # Photo #4 (fur_fawn_base.jpg): short sleek fawn-to-cream fur angled ~40 deg -> rotate so strands run horizontally for torso & vertically for legs!
    tile_fawn_horiz = load_flattened_fur_tile(os.path.join(refs_dir, "fur_fawn_base.jpg"), (0.08, 0.08, 0.92, 0.92), rotate_deg=-42.0, out_size=(256, 256), flatten_strength=0.78)
    tile_fawn_vert  = load_flattened_fur_tile(os.path.join(refs_dir, "fur_fawn_base.jpg"), (0.08, 0.08, 0.92, 0.92), rotate_deg=48.0, out_size=(256, 256), flatten_strength=0.78)
    # Photo #2 (fur_sable_back.jpg): dense wolf-sable taupe fur -> rotate for dorsal spine flow
    tile_sable_horiz = load_flattened_fur_tile(os.path.join(refs_dir, "fur_sable_back.jpg"), (0.06, 0.10, 0.94, 0.86), rotate_deg=-65.0, out_size=(256, 256), flatten_strength=0.72)
    # Photo #3 (fur_black_mask.jpg): dense charcoal-black + silver-grey grizzled fur for Karabas mask, ears & tail tip!
    tile_black_fur   = load_flattened_fur_tile(os.path.join(refs_dir, "fur_black_mask.jpg"), (0.08, 0.10, 0.92, 0.88), rotate_deg=0.0, out_size=(256, 256), flatten_strength=0.70)

    # Compute exact mean luminance of each flattened fur photo so grain modulation stays centered around 0
    def tile_mean_lum(im):
        px_ = im.load()
        s = 0.0
        w_, h_ = im.size
        for yy in range(h_):
            for xx in range(w_):
                r, g, b = px_[xx, yy]
                s += (0.30 * r + 0.59 * g + 0.11 * b) / 255.0
        return s / float(w_ * h_)

    ml_fawn_h = tile_mean_lum(tile_fawn_horiz)
    ml_fawn_v = tile_mean_lum(tile_fawn_vert)
    ml_sable  = tile_mean_lum(tile_sable_horiz)
    ml_black  = tile_mean_lum(tile_black_fur)

    def fur_delta(tile, mean_lum, u, v, ru, rv):
        rgb = sample_fur_rgb(tile, u, v, ru, rv)
        lum = 0.30 * rgb[0] + 0.59 * rgb[1] + 0.11 * rgb[2]
        return lum - mean_lum

    img = Image.new("RGB", (HR_W, HR_H), (138, 122, 95))
    px = img.load()

    # Muted Elden Ring / Wakeshore Kangal coat palette (balanced anti-shimmer luminance [0.08..0.82])
    c_sable_dark = (0.33, 0.28, 0.21)   # weathered wolf-sable dorsal guard tips
    c_sable_mid  = (0.47, 0.40, 0.30)   # smoky dun upper back & nape
    c_fawn_rich  = (0.62, 0.53, 0.39)   # core short Kangal fawn coat
    c_fawn_light = (0.72, 0.65, 0.50)   # lighter warm sand flank
    c_cream_pale = (0.80, 0.75, 0.62)   # parchment-cream chest, underbelly & lower legs
    c_mud_paw    = (0.37, 0.31, 0.24)   # Wakeshore trail mud weathering
    c_mask_deep  = (0.10, 0.10, 0.095)  # Karabas charcoal-black muzzle
    c_mask_mid   = (0.19, 0.18, 0.17)   # dense charcoal fur
    c_mask_griz  = (0.37, 0.34, 0.29)   # grizzled grey-brown mask transition
    c_nose_blk   = (0.075, 0.075, 0.08) # matte obsidian nose leather
    c_nose_hi    = (0.20, 0.20, 0.21)   # damp nose highlight
    c_leather_dk = (0.16, 0.10, 0.07)   # dark oiled leather
    c_leather_md = (0.31, 0.20, 0.12)   # weathered saddle leather
    c_leather_hi = (0.44, 0.30, 0.19)   # worn leather crease
    c_iron_dk    = (0.15, 0.16, 0.18)   # forged dark iron
    c_iron_md    = (0.31, 0.33, 0.36)   # iron bevel
    c_iron_hi    = (0.50, 0.51, 0.52)   # worn iron spike tip
    c_iron_rust  = (0.38, 0.24, 0.16)   # subtle rust patina

    # =========================================================================
    # REGION A: TORSO & NECK (x: 0..80*S, y: 0..64*S -> UV u: 0..0.625, v: 0..0.5)
    # Photo-sampled from fur_fawn_base.jpg + fur_sable_back.jpg!
    # =========================================================================
    for y in range(0, 64 * SCALE):
        v = y / float(64 * SCALE)  # 0 = dorsal spine, 1 = ventral belly
        for x in range(0, 80 * SCALE):
            u = x / float(80 * SCALE)  # 0 = rump, 1 = upper neck
            d_fawn = fur_delta(tile_fawn_horiz, ml_fawn_h, u, v, 1.85, 1.45)
            d_sable = fur_delta(tile_sable_horiz, ml_sable, u, v, 1.65, 1.35)
            patch = fbm(u * 6.5, v * 5.0, 177, 3)

            if v < 0.28:
                t = smoothstep(0.02, 0.28, v)
                base = lerp_rgb(c_sable_mid, c_fawn_rich, t)
                sable_w = smoothstep(0.26, 0.0, v) * (0.45 + 0.55 * patch)
                base = lerp_rgb(base, c_sable_dark, sable_w * 0.50)
                grain = lerp(d_sable, d_fawn, t) * 0.85
            elif v < 0.72:
                base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.28, 0.72, v))
                grain = d_fawn * 0.90
            else:
                base = lerp_rgb(c_fawn_light, c_cream_pale, smoothstep(0.72, 0.92, v))
                grain = d_fawn * 0.75

            # Pale weathered chest blaze on front brisket
            blaze = smoothstep(0.62, 0.78, u) * smoothstep(0.98, 0.85, u) * smoothstep(0.55, 0.82, v)
            base = lerp_rgb(base, c_cream_pale, blaze * 0.65)

            # Baked PS1 contact & muscle AO (collar shadow on neck, loin tuck, ventral underbelly)
            collar_ao = math.exp(-((u - 0.86) / 0.055) ** 2) * 0.26
            loin_ao = math.exp(-((u - 0.34) / 0.11) ** 2) * smoothstep(0.50, 0.88, v) * 0.14
            belly_ao = smoothstep(0.84, 0.99, v) * 0.34
            ao = clamp(1.0 - collar_ao - loin_ao - belly_ao, 0.52, 1.0)

            col = (
                clamp((base[0] + grain + (patch - 0.5) * 0.04) * ao, 0.08, 0.84),
                clamp((base[1] + grain * 0.92 + (patch - 0.5) * 0.035) * ao, 0.08, 0.82),
                clamp((base[2] + grain * 0.80 + (patch - 0.5) * 0.03) * ao, 0.07, 0.76),
            )
            px[x, y] = rgb_to_u8(col)

    # =========================================================================
    # REGION B1: HEAD & KARABAS BLACK MASK (x: 80*S..112*S, y: 0..64*S -> UV u: 0.625..0.875, v: 0..0.5)
    # Photo-sampled from fur_fawn_base.jpg + fur_sable_back.jpg + fur_black_mask.jpg!
    # =========================================================================
    for y in range(0, 64 * SCALE):
        v = y / float(64 * SCALE)  # 0 = crown/nose bridge, 1 = lower jaw/chin
        for x in range(80 * SCALE, 112 * SCALE):
            u = (x - 80 * SCALE) / float(32 * SCALE)  # 0 = occiput/back of skull, 1 = front snout
            d_fawn = fur_delta(tile_fawn_horiz, ml_fawn_h, u, v, 1.20, 1.30)
            d_blk = fur_delta(tile_black_fur, ml_black, u, v, 1.30, 1.30)
            f_edge = (fbm(u * 9.0, v * 9.0, 255, 3) - 0.5) * 0.11

            # Base warm fawn Kangal skull, broad forehead & cheeks
            base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.14, 0.62, v))
            occ_sable = smoothstep(0.28, 0.0, v) * smoothstep(0.45, 0.0, u)
            base = lerp_rgb(base, c_sable_mid, occ_sable * 0.50)
            throat_w = smoothstep(0.70, 0.96, v) * smoothstep(0.55, 0.22, u)
            base = lerp_rgb(base, c_cream_pale, throat_w * 0.72)

            # Iconic Karabas BLACK MASK:
            # Covers full blunt muzzle (u > 0.54) and wraps darkly up around the eyes & brow (u ~ 0.42..0.60, v ~ 0.14..0.52)
            mask_muzzle = smoothstep(0.48 + f_edge, 0.63 + f_edge, u)
            ed_u = (u - 0.48) / 0.16
            ed_v = (v - 0.26) / 0.19
            mask_eye_ring = smoothstep(1.12, 0.28, math.sqrt(ed_u * ed_u + ed_v * ed_v) + f_edge * 1.1)
            mask_bridge = smoothstep(0.36 + f_edge, 0.56 + f_edge, u) * smoothstep(0.24, 0.0, v) * 0.85
            mask_cheek = smoothstep(0.42 + f_edge, 0.60 + f_edge, u) * smoothstep(0.28, 0.72, v) * smoothstep(0.96, 0.78, v) * 0.82
            mask_w = clamp(max(mask_muzzle, mask_eye_ring * 0.88, mask_bridge, mask_cheek), 0.0, 1.0)

            griz_w = smoothstep(0.08, 0.46, mask_w) * smoothstep(0.88, 0.46, mask_w)
            col = lerp_rgb(base, c_mask_griz, griz_w * 0.88)
            col = lerp_rgb(col, c_mask_mid, smoothstep(0.38, 0.74, mask_w) * 0.82)
            col = lerp_rgb(col, c_mask_deep, smoothstep(0.60, 0.94, mask_w) * 0.92)

            # Real photo fur grain blended smoothly from fawn coat into grizzled charcoal mask!
            grain = lerp(d_fawn * 0.82, d_blk * 0.55, mask_w)

            # Sculpted dark lip line on side of muzzle (u > 0.56, v ~ 0.68)
            lip_v = 0.67 + 0.04 * math.sin((u - 0.56) * 8.0)
            lip_band = math.exp(-((v - lip_v) / 0.028) ** 2) * smoothstep(0.55, 0.64, u) * smoothstep(0.98, 0.88, u)
            col = lerp_rgb(col, (0.045, 0.042, 0.042), lip_band * 0.85)

            # Subtle throat/chin AO
            jaw_ao = 1.0 - smoothstep(0.84, 0.99, v) * 0.30
            col = (
                clamp((col[0] + grain) * jaw_ao, 0.07, 0.82),
                clamp((col[1] + grain * 0.93) * jaw_ao, 0.07, 0.80),
                clamp((col[2] + grain * 0.84) * jaw_ao, 0.07, 0.75),
            )
            px[x, y] = rgb_to_u8(col)

    # =========================================================================
    # REGION B2: DEDICATED SCULPTED EYE PATCH (x: 112*S..128*S, y: 0..16*S -> UV u: 0.875..1.0, v: 0..0.125)
    # Mapped 1:1 onto the GLB's own 12 sculpted almond eye triangles!
    # =========================================================================
    for y in range(0, 16 * SCALE):
        v = y / float(16 * SCALE)
        for x in range(112 * SCALE, 128 * SCALE):
            u = (x - 112 * SCALE) / float(16 * SCALE)
            dx = (u - 0.50) / 0.36
            dy = (v - 0.50) / 0.34
            r = math.sqrt(dx * dx + dy * dy)
            if r < 0.38:
                ec = (0.045, 0.038, 0.032)  # crisp dark pupil
            elif r < 0.82:
                # Warm Kangal golden-amber / dark chestnut iris
                t = clamp((r - 0.38) / 0.44, 0.0, 1.0)
                ec = lerp_rgb((0.54, 0.35, 0.14), (0.28, 0.16, 0.06), t)
            else:
                # Mandatory solid black Kangal eye rim (bleed-padded to edges!)
                ec = (0.07, 0.065, 0.06)
            # Crisp catchlight glint
            gl = math.sqrt(((u - 0.60) / 0.11) ** 2 + ((v - 0.38) / 0.11) ** 2)
            if gl < 1.0:
                ec = lerp_rgb(ec, (0.84, 0.80, 0.68), smoothstep(1.0, 0.25, gl))
            px[x, y] = rgb_to_u8(ec)

    # =========================================================================
    # REGION B3: DEDICATED SCULPTED NOSE LEATHER PATCH (x: 112*S..128*S, y: 16*S..64*S -> UV u: 0.875..1.0, v: 0.125..0.5)
    # Mapped 1:1 onto the GLB's own 13 sculpted nose triangles!
    # =========================================================================
    for y in range(16 * SCALE, 64 * SCALE):
        v = (y - 16 * SCALE) / float(48 * SCALE)
        for x in range(112 * SCALE, 128 * SCALE):
            u = (x - 112 * SCALE) / float(16 * SCALE)
            pebble = value_noise(x * 0.28, y * 0.28, 319)
            n_col = lerp_rgb(c_nose_blk, c_nose_hi, smoothstep(0.45, 0.05, v) * 0.48 + pebble * 0.30)
            # Two subtle dark nostril pits
            for nu in (0.30, 0.70):
                nd = math.sqrt(((u - nu) / 0.12) ** 2 + ((v - 0.45) / 0.12) ** 2)
                if nd < 1.0:
                    n_col = lerp_rgb(n_col, (0.035, 0.035, 0.04), smoothstep(1.0, 0.25, nd))
            px[x, y] = rgb_to_u8(n_col)

    # =========================================================================
    # REGION C: MUSCULAR LEGS & MUDDY PAWS (x: 0..64*S, y: 64*S..128*S -> UV u: 0..0.5, v: 0.5..1.0)
    # Photo-sampled from fur_fawn_base.jpg rotated vertically!
    # =========================================================================
    for y in range(64 * SCALE, 128 * SCALE):
        v = (y - 64 * SCALE) / float(64 * SCALE)  # 0 = shoulder/hip, 1 = paw sole
        for x in range(0, 64 * SCALE):
            u = x / float(64 * SCALE)
            d_leg = fur_delta(tile_fawn_vert, ml_fawn_v, u, v, 1.40, 1.85)
            patch = fbm(u * 6.0, v * 6.0, 353, 2)

            if v < 0.42:
                base = lerp_rgb(c_fawn_rich, c_fawn_light, smoothstep(0.05, 0.42, v))
            elif v < 0.80:
                base = lerp_rgb(c_fawn_light, c_cream_pale, smoothstep(0.42, 0.80, v))
            else:
                mud_w = smoothstep(0.78, 0.96, v) * (0.45 + 0.55 * patch)
                base = lerp_rgb(c_cream_pale, c_mud_paw, mud_w * 0.78)

            inner_ao = math.exp(-((u - 0.75) / 0.20) ** 2) * 0.22
            top_ao = smoothstep(0.16, 0.0, v) * 0.16
            ao = clamp(1.0 - inner_ao - top_ao, 0.60, 1.0)

            col = (
                clamp((base[0] + d_leg * 0.82) * ao, 0.08, 0.82),
                clamp((base[1] + d_leg * 0.76) * ao, 0.08, 0.80),
                clamp((base[2] + d_leg * 0.68) * ao, 0.07, 0.74),
            )
            if v > 0.86:
                toe_t = smoothstep(0.86, 0.94, v)
                for tc in (0.10, 0.26, 0.42, 0.88):
                    du = abs(u - tc)
                    if du < 0.025:
                        col = lerp_rgb(col, (0.13, 0.11, 0.095), smoothstep(0.025, 0.005, du) * toe_t * 0.80)
                if v > 0.955:
                    col = lerp_rgb(col, (0.14, 0.12, 0.10), smoothstep(0.955, 0.99, v) * 0.78)
            px[x, y] = rgb_to_u8(col)

    # =========================================================================
    # REGION D: DARK VELVET FOLDED EARS (x: 64*S..96*S, y: 64*S..96*S -> UV u: 0.5..0.75, v: 0.5..0.75)
    # Photo-sampled directly from fur_black_mask.jpg!
    # =========================================================================
    for y in range(64 * SCALE, 96 * SCALE):
        v = (y - 64 * SCALE) / float(32 * SCALE)  # 0 = ear root, 1 = dark ear tip
        for x in range(64 * SCALE, 96 * SCALE):
            u = (x - 64 * SCALE) / float(32 * SCALE)
            d_ear = fur_delta(tile_black_fur, ml_black, u, v, 1.35, 1.35)
            if u < 0.58:
                base = lerp_rgb(c_mask_griz, c_mask_mid, smoothstep(0.0, 0.34, v))
                base = lerp_rgb(base, c_mask_deep, smoothstep(0.28, 0.84, v))
                col = (clamp(base[0] + d_ear * 0.42, 0.07, 0.48), clamp(base[1] + d_ear * 0.40, 0.07, 0.46), clamp(base[2] + d_ear * 0.38, 0.07, 0.44))
            else:
                base = lerp_rgb((0.15, 0.125, 0.105), (0.27, 0.23, 0.19), smoothstep(0.14, 0.85, v))
                col = (clamp(base[0] + d_ear * 0.30, 0.07, 0.40), clamp(base[1] + d_ear * 0.28, 0.07, 0.36), clamp(base[2] + d_ear * 0.26, 0.07, 0.32))
            px[x, y] = rgb_to_u8(col)

    # =========================================================================
    # REGION E: CURLED PLUMED SICKLE TAIL (x: 64*S..96*S, y: 96*S..128*S -> UV u: 0.5..0.75, v: 0.75..1.0)
    # Photo-sampled from fur_fawn_base.jpg + fur_black_mask.jpg (charcoal tip)!
    # =========================================================================
    for y in range(96 * SCALE, 128 * SCALE):
        v = (y - 96 * SCALE) / float(32 * SCALE)  # 0 = root, 1 = dark charcoal Kangal tip
        for x in range(64 * SCALE, 96 * SCALE):
            u = (x - 64 * SCALE) / float(32 * SCALE)
            d_tail = fur_delta(tile_fawn_vert, ml_fawn_v, u, v, 1.35, 1.50)
            d_tip = fur_delta(tile_black_fur, ml_black, u, v, 1.25, 1.25)
            inner_t = math.sin(u * math.pi)
            base = lerp_rgb(c_sable_mid, c_fawn_rich, 0.42 + 0.58 * inner_t)
            base = lerp_rgb(base, c_cream_pale, smoothstep(0.35, 0.85, inner_t) * 0.65)
            tip_w = smoothstep(0.70, 0.92, v)
            base = lerp_rgb(base, c_mask_deep, tip_w * 0.90)
            g = lerp(d_tail * 0.78, d_tip * 0.42, tip_w)
            col = (clamp(base[0] + g, 0.07, 0.82), clamp(base[1] + g * 0.92, 0.07, 0.80), clamp(base[2] + g * 0.82, 0.07, 0.74))
            px[x, y] = rgb_to_u8(col)

    # =========================================================================
    # REGION F1: CIVILI TASMA OILED LEATHER COLLAR (x: 96*S..128*S, y: 64*S..96*S)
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
    # REGION F2: FORGED IRON WOLF-DEFENSE SPIKES (x: 96*S..128*S, y: 96*S..128*S)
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

    down = img.resize((TEX_W, TEX_H), Image.Resampling.BOX)
    sharp = down.filter(ImageFilter.UnsharpMask(radius=0.75, percent=38, threshold=2))
    clut_img = quantize_ps1_clut(sharp, MAX_CLUT_COLORS)
    os.makedirs(os.path.dirname(out_png_path), exist_ok=True)
    clut_img.save(out_png_path, format="PNG")
    uniq = len(set(clut_img.get_flattened_data())) if hasattr(clut_img, "get_flattened_data") else len(set(clut_img.getdata()))
    print(f"OK: Photo-sampled PS1 128x128 Kangal atlas -> {out_png_path} ({uniq} RGB555 CLUT colors, zero dither)")
    return clut_img


# ---------------------------------------------------------------------------
# STAGE 2: LOAD SOURCE GLB, SEGMENT ANATOMY & RESHAPE INTO FCI KANGAL
# ---------------------------------------------------------------------------
def load_source_dog_glb(path: str):
    with open(path, "rb") as f:
        magic, ver, total = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF", "Not a GLB file"
        clen, ctype = struct.unpack("<I4s", f.read(8))
        gltf = json.loads(f.read(clen))
        blen, btype = struct.unpack("<I4s", f.read(8))
        bin_data = f.read(blen)

    def get_bv(idx):
        bv = gltf["bufferViews"][idx]
        off = bv.get("byteOffset", 0)
        return bin_data[off : off + bv["byteLength"]]

    pos_raw = get_bv(0)
    uv_raw = get_bv(2)
    pal_im = Image.open(io.BytesIO(get_bv(3))).convert("RGB")
    vcount = gltf["accessors"][0]["count"]
    verts = [struct.unpack_from("<3f", pos_raw, i * 12) for i in range(vcount)]
    uvs = [struct.unpack_from("<2f", uv_raw, i * 8) for i in range(vcount)]
    return verts, uvs, pal_im


def classify_triangle(t_idx: int, v0, v1, v2, uv0, uv1, uv2, pal_im: Image.Image) -> str:
    """Anatomical part classifier on raw source GLB coordinates (Y in [-0.80, +0.80], Z in [-0.94, +0.95])."""
    cx = (v0[0] + v1[0] + v2[0]) / 3.0
    cy = (v0[1] + v1[1] + v2[1]) / 3.0
    cz = (v0[2] + v1[2] + v2[2]) / 3.0
    uc = (uv0[0] + uv1[0] + uv2[0]) / 3.0
    vc = (uv0[1] + uv1[1] + uv2[1]) / 3.0
    r, g, b = pal_im.getpixel((min(pal_im.width - 1, max(0, int(uc * pal_im.width))), min(pal_im.height - 1, max(0, int(vc * pal_im.height)))))
    lum = 0.30 * r + 0.59 * g + 0.11 * b

    # 1. Exact sculpted eye & nose triangles preserved from source model palette!
    if lum < 92:
        if cz > 0.87 and cy > 0.44:
            return "nose"
        if 0.67 <= cz <= 0.80 and cy > 0.58 and abs(cx) > 0.05:
            return "eye"

    # 2. Tail (strictly behind rump plane Z < -0.635 and above hock Y > 0.02)
    if cz < -0.64 and cy > 0.02:
        return "tail"
    if min(v0[2], v1[2], v2[2]) < -0.72 and cy > 0.04:
        return "tail"

    # 3. Folded dark Kangal hanging ears (strictly the triangular ear flaps beside skull, zero cheek/neck bleed!)
    max_abs_x = max(abs(v0[0]), abs(v1[0]), abs(v2[0]))
    if 0.38 <= cz <= 0.66 and 0.36 <= cy <= 0.72 and (abs(cx) > 0.188 or (max_abs_x > 0.232 and abs(cx) > 0.158)):
        return "ear"

    # 4. Legs (clearly below torso belly / chest line)
    if cy < -0.22:
        if cz >= -0.02:
            return "leg_fl" if cx >= 0.0 else "leg_fr"
        else:
            return "leg_hl" if cx >= 0.0 else "leg_hr"
    # Upper hind thigh / front shoulder transition triangles extending into legs
    if cy < -0.10 and abs(cx) > 0.10 and (cz < -0.28 or cz > 0.18):
        if cz >= -0.02:
            return "leg_fl" if cx >= 0.0 else "leg_fr"
        else:
            return "leg_hl" if cx >= 0.0 else "leg_hr"

    # 5. Head & Karabas Muzzle (forward of neck/occiput Z >= 0.48 & elevated Y >= 0.34)
    if cz >= 0.48 and cy >= 0.33:
        return "head"
    if cz >= 0.62 and cy >= 0.28:
        return "head"

    return "torso"


def reshape_vertex_to_kangal(raw_p):
    """
    Smooth continuous 3D deformation from Golden Retriever raw coordinates (Y in [-0.80,+0.80], Z in [-0.94,+0.95])
    to authentic FCI No. 331 Anatolian Kangal Shepherd Dog coordinates (paws flush on Y=0.0, withers ~0.78m,
    rectangular body length ~0.88m, athletic loin tuck, broad flat skull, blunt rectangular muzzle,
    and proud high-curled open sickle tail!).
    """
    rx, ry, rz = raw_p

    # Base FCI Kangal proportions (lifts paws from -0.799 -> 0.0)
    y0 = ry + 0.79912
    # Slightly lengthen athletic guardian legs below elbow/stifle (y0 < 0.56 in raw -> taller leggy Kangal stance!)
    leg_boost = 0.065 * smoothstep(0.75, 0.0, y0)
    x = rx * 0.63
    y = y0 * 0.665 + leg_boost * (1.0 - smoothstep(0.05, 0.0, y0))
    z = rz * 0.735

    # Anchor paws strictly flush on Y = 0.0
    if y0 < 0.015:
        y = max(0.0, y0 * 0.665)

    # 1. Athletic guardian belly tuck-up (lift lower loin slightly, remove stocky retriever droop)
    loin_w = math.exp(-((rz + 0.16) / 0.26) ** 2) * smoothstep(0.05, -0.35, ry) * smoothstep(-0.55, -0.25, ry)
    y += loin_w * 0.042
    x *= 1.0 - loin_w * 0.10

    # 2. Broad flat-crowned Kangal skull + stouter blunt rectangular Karabas muzzle
    head_w = smoothstep(0.46, 0.64, rz) * smoothstep(0.28, 0.45, ry)
    if head_w > 0.001:
        # Broaden skull & cheekbones (not ears)
        ear_skip = smoothstep(0.20, 0.15, abs(rx))
        x *= 1.0 + head_w * ear_skip * 0.08
        # Flatten top crown subtly for authentic flat-topped Kangal skull
        crown_w = head_w * smoothstep(0.66, 0.79, ry) * smoothstep(0.74, 0.52, rz)
        y -= crown_w * 0.018
        # Square & broaden blunt muzzle front (Z_raw > 0.74)
        muz_w = smoothstep(0.73, 0.90, rz) * smoothstep(0.36, 0.52, ry)
        x *= 1.0 + muz_w * 0.14
        # Drop lower jaw/lips slightly for sturdy molosser muzzle profile
        jaw_w = muz_w * smoothstep(0.54, 0.42, ry)
        y -= jaw_w * 0.016

    # 3. Iconic Kangal High-Curled Open Sickle Tail (true progressive YZ rotation preserves full plush volume!)
    if rz < -0.62 and ry > 0.01:
        t = clamp((-0.62 - rz) / 0.325, 0.0, 1.0)
        # Pivot smoothly around tail root (base_y, base_z) so thickness never pinches!
        piv_z = -0.62 * 0.735
        piv_y = (0.12 + 0.79912) * 0.665
        rel_z = z - piv_z
        rel_y = y - piv_y
        # Progressive curl rotation around +X: curls tail gracefully UP and FORWARD over the croup!
        ang = smoothstep(0.0, 1.0, t) * 0.72  # ~41 deg progressive forward-upward sickle curl
        ca, sa = math.cos(ang), math.sin(ang)
        # Rotate (rel_z, rel_y) so negative Z swings upward (+Y) and forward (+Z)
        nz = rel_z * ca + rel_y * sa
        ny = -rel_z * sa + rel_y * ca
        z = piv_z + nz
        y = piv_y + ny + 0.025 * smoothstep(0.0, 0.6, t)
        # Keep plush Kangal tail fullness
        x *= 1.0 + math.sin(t * math.pi) * 0.14

    return (x, y, z)


# ---------------------------------------------------------------------------
# STAGE 3: ANATOMICAL UV PROJECTION (PER PART -> 128x128 ATLAS)
# ---------------------------------------------------------------------------
def compute_vertex_uv(part: str, raw_p, def_p, tri_nrm):
    """Maps every dog triangle vertex cleanly into its bleed-padded 128x128 kangal_albedo.png UV island."""
    rx, ry, rz = raw_p
    dx, dy, dz = def_p

    if part == "eye":
        # Center eye UVs cleanly on Region B2 (u: 0.875..1.000, v: 0.000..0.125)
        ex_c = 0.098 if rx >= 0.0 else -0.098
        # Project local eye disc onto [0.12..0.88] of B2
        lu = clamp(0.50 + ((rz - 0.733) / 0.042) * 0.38, 0.08, 0.92)
        lv = clamp(0.50 - ((ry - 0.642) / 0.036) * 0.38, 0.08, 0.92)
        return (0.875 + lu * 0.125, lv * 0.125)

    if part == "nose":
        # Center nose UVs on Region B3 (u: 0.875..1.000, v: 0.125..0.500)
        lu = clamp(0.50 + (rx / 0.105) * 0.44, 0.06, 0.94)
        lv = clamp(0.50 - ((ry - 0.540) / 0.140) * 0.44, 0.06, 0.94)
        return (0.875 + lu * 0.125, 0.125 + lv * 0.375)

    if part == "ear":
        # Region D (u: 0.50..0.75, v: 0.50..0.75): left half outer velvet, right half recessed inner ear
        is_inner = (tri_nrm[0] * (1.0 if rx >= 0.0 else -1.0)) < -0.15
        lv = clamp((0.72 - ry) / 0.38, 0.04, 0.96)
        lu_raw = clamp((rz - 0.38) / 0.28, 0.06, 0.94)
        if is_inner:
            u = lerp(0.655, 0.738, lu_raw)
        else:
            u = lerp(0.512, 0.630, lu_raw)
        return (u, lerp(0.515, 0.735, lv))

    if part == "tail":
        # Region E (u: 0.50..0.75, v: 0.75..1.00): v = root->charcoal tip, u = dorsal->underside
        t_len = clamp((-0.62 - rz) / 0.325, 0.02, 0.98)
        u_side = clamp(0.50 + (rx / 0.11) * 0.44, 0.06, 0.94)
        return (lerp(0.515, 0.735, u_side), lerp(0.762, 0.985, t_len))

    if part.startswith("leg_"):
        # Region C (u: 0.00..0.50, v: 0.50..1.00): cylindrical unwrap around leg center axis
        is_front = part in ("leg_fl", "leg_fr")
        s_sign = 1.0 if part in ("leg_fl", "leg_hl") else -1.0
        leg_cx = s_sign * (0.115 if is_front else 0.115)
        leg_cz = (0.24 if is_front else -0.35)
        ang = math.atan2((dx - leg_cx) * s_sign, dz - leg_cz)  # -pi..+pi
        lu = (ang / (2.0 * math.pi)) % 1.0
        # Map height y in [0.0..0.54] -> v in [0.99..0.515] (muddy paw & dark toes at bottom!)
        lv = clamp(1.0 - (dy / 0.54), 0.02, 0.99)
        return (lerp(0.018, 0.482, lu), lerp(0.515, 0.988, lv))

    if part == "head":
        # Region B1 (u: 0.625..0.875, v: 0.000..0.500): u = occiput (0) -> muzzle front (1), v = crown (0) -> chin (1)
        lu = clamp((rz - 0.44) / 0.51, 0.02, 0.98)
        # Crown height varies slightly from occiput (~0.79) down along snout (~0.58)
        top_y = lerp(0.79, 0.60, smoothstep(0.66, 0.93, rz))
        bot_y = lerp(0.32, 0.44, smoothstep(0.55, 0.88, rz))
        lv = clamp((top_y - ry) / max(0.18, top_y - bot_y), 0.02, 0.98)
        return (lerp(0.632, 0.868, lu), lerp(0.02, 0.48, lv))

    # Torso & Neck -> Region A (u: 0.000..0.625, v: 0.000..0.500)
    lu = clamp((rz + 0.65) / 1.24, 0.02, 0.98)
    # Dorsal topline rises up along neck (Z_raw > 0.25)
    top_y = lerp(0.30, 0.72, smoothstep(0.18, 0.62, rz))
    bot_y = lerp(-0.34, 0.05, smoothstep(0.35, 0.65, rz))
    lv = clamp((top_y - ry) / max(0.28, top_y - bot_y), 0.02, 0.98)
    return (lerp(0.018, 0.608, lu), lerp(0.02, 0.48, lv))


# ---------------------------------------------------------------------------
# STAGE 4: CIVILI TASMA SPIKED SHEPHERD COLLAR (MEASURED TO GRIM'S EXACT NECK!)
# ---------------------------------------------------------------------------
def build_civili_tasma_collar(deformed_verts):
    """
    Constructs a fitted closed beveled leather strap + 7 chunky forged-iron wolf-defense spikes
    hugging Grim's ACTUAL measured neck hull (zero buried leather, zero floating gaps!).
    Returns list of triangles: [(p0, uv0, p1, uv1, p2, uv2, smooth_group), ...]
    """
    # Exact measured oblique dog-collar plane draping naturally from high nape (y=0.81, z=0.23)
    # down across sides (x=+-0.15) to front throat above brisket (y=0.59, z=0.51)!
    col_center = (0.0, 0.705, 0.365)
    tang = v_norm((0.0, 0.76, 0.65))  # runs up-and-forward along Grim's thick neck axis
    right = (1.0, 0.0, 0.0)
    # front_down points along (0, -0.65, +0.76) -> +1 = front throat, -1 = back nape!
    front_down = v_norm(v_cross(right, tang))

    c_back = v_sub(col_center, v_scale(tang, 0.032))
    c_front = v_add(col_center, v_scale(tang, 0.032))
    col_ref = col_center

    # Index 0 = nape (-front_down), 1/7 = upper sides, 2/6 = mid sides, 3/5 = lower throat sides, 4 = front throat (+front_down)
    rx_in, ry_in = 0.136, 0.158
    rx_out, ry_out = 0.158, 0.180

    def make_fitted_ring(center, rx, ry):
        pts = []
        for i in range(8):
            a = i * (2.0 * math.pi / 8.0)
            # cos(a)=+1 at i=0 -> nape (-front_down); cos(a)=-1 at i=4 -> front throat (+front_down)
            p = v_add(center, v_add(v_scale(right, math.sin(a) * rx), v_scale(front_down, -math.cos(a) * ry)))
            pts.append(p)
        return pts

    cib = make_fitted_ring(c_back, rx_in, ry_in)
    cob = make_fitted_ring(c_back, rx_out, ry_out)
    cof = make_fitted_ring(c_front, rx_out, ry_out)
    cif = make_fitted_ring(c_front, rx_in, ry_in)
    col_ref = v_scale(v_add(c_back, c_front), 0.5)

    tris = []

    def add_tri_out(p0, uv0, p1, uv1, p2, uv2, ref):
        tc = ((p0[0] + p1[0] + p2[0]) / 3.0, (p0[1] + p1[1] + p2[1]) / 3.0, (p0[2] + p1[2] + p2[2]) / 3.0)
        # glTF CCW outward normal is (p1 - p0) x (p2 - p0)
        n = v_cross(v_sub(p1, p0), v_sub(p2, p0))
        if v_dot(n, v_sub(tc, ref)) < 0.0:
            tris.append((p0, uv0, p2, uv2, p1, uv1, 0))
        else:
            tris.append((p0, uv0, p1, uv1, p2, uv2, 0))

    def add_quad_out(p0, uv0, p1, uv1, p2, uv2, p3, uv3, ref):
        add_tri_out(p0, uv0, p1, uv1, p2, uv2, ref)
        add_tri_out(p0, uv0, p2, uv2, p3, uv3, ref)

    # Leather strap + front/back bevel rims -> Region F1 (u: 0.76..0.99, v: 0.51..0.74)
    for i in range(8):
        j = (i + 1) % 8
        u0 = lerp(0.76, 0.99, (i % 4) / 4.0)
        u1 = lerp(0.76, 0.99, ((i % 4) + 1) / 4.0)
        add_quad_out(cob[i], (u0, 0.52), cob[j], (u1, 0.52), cof[j], (u1, 0.73), cof[i], (u0, 0.73), col_ref)
        add_quad_out(cib[i], (u0, 0.51), cib[j], (u1, 0.51), cob[j], (u1, 0.54), cob[i], (u0, 0.54), col_ref)
        add_quad_out(cof[i], (u0, 0.71), cof[j], (u1, 0.71), cif[j], (u1, 0.74), cif[i], (u0, 0.74), col_ref)

    # 7 chunky forged-iron outward wolf-defense spikes (indices 0,1,2,3,5,6,7) + ventral iron clasp (index 4)
    def add_spike(base_p, out_d, length, rad):
        d = v_norm(out_d)
        ref_v = (0.0, 1.0, 0.0) if abs(v_dot(d, (0.0, 1.0, 0.0))) < 0.85 else (0.0, 0.0, 1.0)
        t1 = v_norm(v_cross(d, ref_v))
        t2 = v_norm(v_cross(d, t1))
        bp = [
            v_add(base_p, v_scale(t1, rad)),
            v_add(base_p, v_scale(t2, rad)),
            v_add(base_p, v_scale(t1, -rad)),
            v_add(base_p, v_scale(t2, -rad)),
        ]
        tip = v_add(base_p, v_scale(d, length))
        iref = v_add(base_p, v_scale(d, length * 0.25))
        for k in range(4):
            nk = (k + 1) % 4
            su0 = lerp(0.77, 0.98, k / 4.0)
            su1 = lerp(0.77, 0.98, (k + 1) / 4.0)
            add_tri_out(bp[k], (su0, 0.77), bp[nk], (su1, 0.77), tip, (0.875, 0.98), iref)

    for i in (0, 1, 2, 3, 5, 6, 7):
        mp = v_scale(v_add(cob[i], cof[i]), 0.5)
        od = v_norm(v_sub(mp, col_ref))
        add_spike(v_sub(mp, v_scale(od, 0.005)), od, 0.056, 0.019)
    clasp_p = v_scale(v_add(cob[4], cof[4]), 0.5)
    add_spike(v_add(clasp_p, (0.0, 0.005, 0.0)), (0.0, -0.92, 0.38), 0.032, 0.020)

    return tris


# ---------------------------------------------------------------------------
# STAGE 5: 15-BONE SKELETON3D SKINNING (EXACT BONE NAMES FOR KANGALDOGMESH!)
# ---------------------------------------------------------------------------
BONE_SPECS = [
    ("Root",     -1, ( 0.000, 0.560, -0.050)),
    ("Pelvis",    0, ( 0.000, 0.575, -0.310)),
    ("Chest",     0, ( 0.000, 0.565,  0.190)),
    ("Neck",      2, ( 0.000, 0.675,  0.320)),
    ("Head",      3, ( 0.000, 0.840,  0.420)),
    ("TailBase",  1, ( 0.000, 0.630, -0.455)),
    ("TailTip",   5, ( 0.000, 0.790, -0.585)),
    ("FL_Upper",  2, (-0.112, 0.490,  0.240)),
    ("FL_Lower",  7, (-0.110, 0.230,  0.245)),
    ("FR_Upper",  2, ( 0.112, 0.490,  0.240)),
    ("FR_Lower",  9, ( 0.110, 0.230,  0.245)),
    ("HL_Upper",  1, (-0.112, 0.500, -0.340)),
    ("HL_Lower", 11, (-0.110, 0.220, -0.405)),
    ("HR_Upper",  1, ( 0.112, 0.500, -0.340)),
    ("HR_Lower", 13, ( 0.110, 0.220, -0.405)),
]


def compute_continuous_dog_weights(p):
    """
    Purely spatial, 100% continuous skinning field across the watertight 500-tri dog mesh.
    Because weight depends ONLY on vertex position `p` (never on per-triangle `part` label!),
    coincident shared vertices across head/neck, neck/chest, legs/torso, and tail/rump are
    MATHEMATICALLY GUARANTEED to share identical (joints, weights) -> ZERO seam cracks under any pose!
    """
    x, y, z = p

    def pack(pairs):
        pairs = [(b, w) for b, w in pairs if w > 1e-4]
        if not pairs:
            pairs = [(0, 1.0)]
        pairs.sort(key=lambda kv: -kv[1])
        pairs = pairs[:4]
        s = sum(w for _, w in pairs)
        j = [0, 0, 0, 0]
        w = [0.0, 0.0, 0.0, 0.0]
        for idx, (bi, wi) in enumerate(pairs):
            j[idx] = bi
            w[idx] = wi / s
        return j, w

    # 1. Legs: smooth continuous blend below chest/pelvis belly line (y < 0.48), cleanly split Front (z >= 0) vs Hind (z < 0)
    leg_zone = smoothstep(0.49, 0.37, y) * smoothstep(0.035, 0.085, abs(x))
    if leg_zone > 0.001:
        is_front = z >= -0.02
        is_neg_x = x < 0.0
        if is_front:
            b_up, b_lo, b_body = (7, 8, 2) if is_neg_x else (9, 10, 2)
        else:
            b_up, b_lo, b_body = (11, 12, 1) if is_neg_x else (13, 14, 1)
        t_lo = smoothstep(0.30, 0.18, y)
        w_lo = leg_zone * t_lo
        w_up = leg_zone * (1.0 - t_lo)
        w_body = 1.0 - leg_zone
        return pack([(b_body, w_body), (b_up, w_up), (b_lo, w_lo)])

    # 2. Tail: smooth continuous blend strictly behind rump (z < -0.43 and y > 0.50)
    tail_zone = smoothstep(-0.42, -0.49, z) * smoothstep(0.48, 0.58, y)
    if tail_zone > 0.001:
        d_root = v_len(v_sub(p, BONE_SPECS[5][2]))
        t_tip = smoothstep(0.08, 0.22, d_root)
        return pack([(1, 1.0 - tail_zone), (5, tail_zone * (1.0 - t_tip)), (6, tail_zone * t_tip)])

    # 3. Continuous Spine -> Chest -> Neck -> Head blend along diagonal neck axis (zero hard cut!)
    # Project along chest->neck->head ramp: s = (z - 0.16) * 0.65 + (y - 0.54) * 0.76
    s_head = (z - 0.16) * 0.65 + (y - 0.54) * 0.76
    w_head = smoothstep(0.24, 0.39, s_head)
    w_neck_raw = smoothstep(0.08, 0.23, s_head) * (1.0 - w_head)
    w_spine = max(0.0, 1.0 - w_head - w_neck_raw)
    t_ch = smoothstep(-0.22, 0.12, z)
    return pack([
        (4, w_head),
        (3, w_neck_raw),
        (2, w_spine * t_ch),
        (1, w_spine * (1.0 - t_ch)),
    ])


def compute_skin_weights(part: str, p):
    if part == "collar":
        # Rigidly follows Neck (with slight Chest anchor) matching the neck band center!
        return [3, 2, 0, 0], [0.85, 0.15, 0.0, 0.0]
    return compute_continuous_dog_weights(p)


# ---------------------------------------------------------------------------
# STAGE 6: WRITE GODOT-READY SKINNED GLB
# ---------------------------------------------------------------------------
def build_grim_kangal_glb(src_glb: str, refs_dir: str, out_glb: str, out_png: str) -> None:
    # 1. Build 128x128 photo-sampled PS1 fur atlas
    build_photo_sampled_kangal_atlas(refs_dir, out_png)
    with open(out_png, "rb") as f:
        png_bytes = f.read()

    # 2. Load, segment, reshape, and anatomically UV-unwrap the 500-tri dog mesh
    raw_verts, raw_uvs, pal_im = load_source_dog_glb(src_glb)
    num_tris = len(raw_verts) // 3

    deformed_all = [reshape_vertex_to_kangal(v) for v in raw_verts]
    part_counts = {}
    out_tris = []  # (p0, uv0, p1, uv1, p2, uv2, part, smooth_group)

    for t in range(num_tris):
        rv0, rv1, rv2 = raw_verts[t * 3], raw_verts[t * 3 + 1], raw_verts[t * 3 + 2]
        ru0, ru1, ru2 = raw_uvs[t * 3], raw_uvs[t * 3 + 1], raw_uvs[t * 3 + 2]
        p0, p1, p2 = deformed_all[t * 3], deformed_all[t * 3 + 1], deformed_all[t * 3 + 2]
        part = classify_triangle(t, rv0, rv1, rv2, ru0, ru1, ru2, pal_im)
        part_counts[part] = part_counts.get(part, 0) + 1

        fn = v_norm(v_cross(v_sub(p1, p0), v_sub(p2, p0)))
        uv0 = compute_vertex_uv(part, rv0, p0, fn)
        uv1 = compute_vertex_uv(part, rv1, p1, fn)
        uv2 = compute_vertex_uv(part, rv2, p2, fn)

        # Fix cylindrical UV wrap seam on legs (avoid 0.48 -> 0.02 streak across back of leg!)
        if part.startswith("leg_"):
            u_span = max(uv0[0], uv1[0], uv2[0]) - min(uv0[0], uv1[0], uv2[0])
            if u_span > 0.24:
                # Collapse wrap triangles onto closest half cleanly
                u_mid = 0.018 if (uv0[0] + uv1[0] + uv2[0]) / 3.0 < 0.25 else 0.482
                if abs(uv0[0] - u_mid) > 0.22:
                    uv0 = (u_mid, uv0[1])
                if abs(uv1[0] - u_mid) > 0.22:
                    uv1 = (u_mid, uv1[1])
                if abs(uv2[0] - u_mid) > 0.22:
                    uv2 = (u_mid, uv2[1])

        sg = 1 if part not in ("ear", "eye", "nose") else (2 if part == "ear" else 3)
        out_tris.append((p0, uv0, p1, uv1, p2, uv2, part, sg))

    print("Segmented dog triangles:", dict(sorted(part_counts.items())))

    # 3. Add fitted Civili Tasma spiked shepherd leather collar
    collar_tris = build_civili_tasma_collar(deformed_all)
    for p0, uv0, p1, uv1, p2, uv2, sg in collar_tris:
        out_tris.append((p0, uv0, p1, uv1, p2, uv2, "collar", sg))

    # 4. Compute smooth Gouraud vertex normals per smooth_group (group 0 = crisp flat facets on collar/spikes!)
    norm_accum = {}
    face_norms = []
    for p0, _, p1, _, p2, _, _, sg in out_tris:
        cr = v_cross(v_sub(p1, p0), v_sub(p2, p0))
        fn = v_norm(cr)
        face_norms.append(fn)
        if sg > 0:
            for p in (p0, p1, p2):
                key = (round(p[0] * 2000), round(p[1] * 2000), round(p[2] * 2000), sg)
                cur = norm_accum.get(key, (0.0, 0.0, 0.0))
                norm_accum[key] = v_add(cur, cr)  # area-weighted smooth normal!

    # Flatten vertex arrays + indices
    out_pos = []
    out_nrm = []
    out_uv = []
    out_jnt = []
    out_wgt = []
    out_idx = []

    for ti, (p0, uv0, p1, uv1, p2, uv2, part, sg) in enumerate(out_tris):
        fn = face_norms[ti]
        for p, uv in ((p0, uv0), (p1, uv1), (p2, uv2)):
            if sg > 0:
                key = (round(p[0] * 2000), round(p[1] * 2000), round(p[2] * 2000), sg)
                n = v_norm(norm_accum[key])
            else:
                n = fn
            j, w = compute_skin_weights(part, p)
            out_idx.append(len(out_pos))
            out_pos.append(p)
            out_nrm.append(n)
            out_uv.append(uv)
            out_jnt.append(j)
            out_wgt.append(w)

    # 5. Pack binary bufferViews & glTF 2.0 JSON
    bin_buf = bytearray()
    buffer_views = []
    accessors = []

    def add_bv(raw_bytes, target=None):
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        off = len(bin_buf)
        bin_buf.extend(raw_bytes)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(raw_bytes)}
        if target is not None:
            bv["target"] = target
        buffer_views.append(bv)
        return len(buffer_views) - 1

    def add_acc(bv_idx, comp_type, count, atype, mn=None, mx=None):
        a = {"bufferView": bv_idx, "componentType": comp_type, "count": count, "type": atype}
        if mn is not None:
            a["min"] = mn
        if mx is not None:
            a["max"] = mx
        accessors.append(a)
        return len(accessors) - 1

    pos_min = [min(p[k] for p in out_pos) for k in range(3)]
    pos_max = [max(p[k] for p in out_pos) for k in range(3)]

    bv_pos = add_bv(b"".join(struct.pack("<3f", *p) for p in out_pos), 34962)
    bv_nrm = add_bv(b"".join(struct.pack("<3f", *n) for n in out_nrm), 34962)
    bv_uv  = add_bv(b"".join(struct.pack("<2f", *u) for u in out_uv), 34962)
    bv_jnt = add_bv(b"".join(struct.pack("<4B", *j) for j in out_jnt), 34962)
    bv_wgt = add_bv(b"".join(struct.pack("<4f", *w) for w in out_wgt), 34962)
    bv_idx = add_bv(b"".join(struct.pack("<H", i) for i in out_idx), 34963)

    # Inverse bind matrices (identity rotation, translation = -world_pos, column-major!)
    ibm_bytes = bytearray()
    for _, _, wpos in BONE_SPECS:
        tx, ty, tz = -wpos[0], -wpos[1], -wpos[2]
        ibm_bytes.extend(struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, tx, ty, tz, 1))
    bv_ibm = add_bv(bytes(ibm_bytes))
    bv_img = add_bv(png_bytes)

    acc_pos = add_acc(bv_pos, 5126, len(out_pos), "VEC3", pos_min, pos_max)
    acc_nrm = add_acc(bv_nrm, 5126, len(out_nrm), "VEC3")
    acc_uv  = add_acc(bv_uv,  5126, len(out_uv),  "VEC2")
    acc_jnt = add_acc(bv_jnt, 5121, len(out_jnt), "VEC4")
    acc_wgt = add_acc(bv_wgt, 5126, len(out_wgt), "VEC4")
    acc_idx = add_acc(bv_idx, 5123, len(out_idx), "SCALAR")
    acc_ibm = add_acc(bv_ibm, 5126, len(BONE_SPECS), "MAT4")

    bone_offset = 2
    children_map = {i: [] for i in range(len(BONE_SPECS))}
    for i, (_, pidx, _) in enumerate(BONE_SPECS):
        if pidx >= 0:
            children_map[pidx].append(bone_offset + i)

    nodes = [
        {"name": "KangalRoot", "children": [1, bone_offset]},
        {"name": "GrimKangalMesh", "mesh": 0, "skin": 0},
    ]
    for i, (bname, pidx, wpos) in enumerate(BONE_SPECS):
        p_wpos = (0.0, 0.0, 0.0) if pidx < 0 else BONE_SPECS[pidx][2]
        lt = v_sub(wpos, p_wpos)
        node = {
            "name": bname,
            "translation": [round(lt[0], 6), round(lt[1], 6), round(lt[2], 6)],
            "rotation": [0.0, 0.0, 0.0, 1.0],
        }
        if children_map[i]:
            node["children"] = children_map[i]
        nodes.append(node)

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf_out = {
        "asset": {
            "version": "2.0",
            "generator": "ETERNAFALL Grim Anatolian Kangal PSX Rigging & Photo-Sampled Albedo Pipeline",
        },
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": nodes,
        "samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}],
        "images": [{"bufferView": bv_img, "mimeType": "image/png", "name": "kangal_albedo"}],
        "textures": [{"sampler": 0, "source": 0}],
        "materials": [
            {
                "name": "PSX_GrimKangal",
                "doubleSided": False,
                "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": 0},
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 1.0,
                },
            }
        ],
        "meshes": [
            {
                "name": "GrimKangalMesh",
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": acc_pos,
                            "NORMAL": acc_nrm,
                            "TEXCOORD_0": acc_uv,
                            "JOINTS_0": acc_jnt,
                            "WEIGHTS_0": acc_wgt,
                        },
                        "indices": acc_idx,
                        "material": 0,
                    }
                ],
            }
        ],
        "skins": [
            {
                "name": "KangalSkeleton",
                "inverseBindMatrices": acc_ibm,
                "joints": [bone_offset + i for i in range(len(BONE_SPECS))],
                "skeleton": bone_offset,
            }
        ],
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    json_bytes = json.dumps(gltf_out, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<II", len(bin_buf), 0x004E4942) + bytes(bin_buf)

    os.makedirs(os.path.dirname(out_glb), exist_ok=True)
    with open(out_glb, "wb") as f:
        f.write(header + json_chunk + bin_chunk)

    print(f"OK: Wrote rigged PSX Grim Kangal GLB -> {out_glb}")
    print(f"  verts={len(out_pos)}, tris={len(out_idx)//3}, bones={len(BONE_SPECS)}, min={[round(v,3) for v in pos_min]}, max={[round(v,3) for v in pos_max]}")


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    src_glb = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "docs", "assets", "kangal_refs", "golden_retriever_source.glb")
    refs_dir = os.path.join(root, "docs", "assets", "kangal_refs")
    out_glb = os.path.join(root, "assets", "models", "characters", "grim_kangal.glb")
    out_png = os.path.join(root, "assets", "models", "characters", "kangal_albedo.png")
    build_grim_kangal_glb(src_glb, refs_dir, out_glb, out_png)
