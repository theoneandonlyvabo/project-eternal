#!/usr/bin/env python3
"""
ETERNAFALL — Generate PS1-Spec Cloth Textures from Reference Photos
- assets/textures/props/psx_spawn_cloth.png (128x128, <=24-color 15-bit RGB555 CLUT, zero dither)
  Derived from uploaded reference #1 (soft folded off-white linen cloth) for spawn loincloth/wrap.
- assets/textures/props/psx_woven_cloth.png (64x64, <=16-color 15-bit RGB555 CLUT, zero dither)
  Derived from uploaded reference #2 (coarse homespun weave) for Halvard's shirt/trousers & woven cloth.
"""

import math
import os
import sys
from PIL import Image, ImageEnhance, ImageOps


def snap_rgb555(r, g, b):
    qr = int(round(r * 31.0 / 255.0)) * 255 // 31
    qg = int(round(g * 31.0 / 255.0)) * 255 // 31
    qb = int(round(b * 31.0 / 255.0)) * 255 // 31
    return (qr, qg, qb)


def quantize_rgb555_clut(img_rgb, max_colors=24):
    """Median-cut quantize with ZERO dithering, then snap palette onto 15-bit RGB555."""
    q = img_rgb.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal = q.getpalette()[: max_colors * 3]
    snapped_pal = []
    for i in range(0, len(pal), 3):
        sr, sg, sb = snap_rgb555(pal[i], pal[i + 1], pal[i + 2])
        snapped_pal.extend([sr, sg, sb])
    q.putpalette(snapped_pal)
    return q.convert("RGBA")


def make_seamless_x(img_rgb, blend_frac=0.22):
    """Blend left/right edges cleanly via half-shift cosine crossfade so horizontal wrap is seamless."""
    w, h = img_rgb.size
    src = img_rgb.load()
    shifted = Image.new("RGB", (w, h))
    sh = shifted.load()
    half = w // 2
    for y in range(h):
        for x in range(w):
            sh[x, y] = src[(x + half) % w, y]
    out = Image.new("RGB", (w, h))
    dst = out.load()
    band = max(4, int(w * blend_frac))
    for y in range(h):
        for x in range(w):
            # Distance from center seam (where original 0/w seam now sits at x=half)
            d = abs(x - half)
            if d < band:
                t = 0.5 * (1.0 + math.cos(math.pi * d / float(band)))  # 1 at seam, 0 outside band
                r0, g0, b0 = sh[x, y]
                r1, g1, b1 = src[x, y]
                dst[x, y] = (
                    int(round(r0 * (1.0 - t) + r1 * t)),
                    int(round(g0 * (1.0 - t) + g1 * t)),
                    int(round(b0 * (1.0 - t) + b1 * t)),
                )
            else:
                dst[x, y] = sh[x, y]
    return out


def make_seamless_xy(img_rgb, blend_frac=0.24):
    """Make a woven texture seamlessly tileable in both X and Y."""
    step_x = make_seamless_x(img_rgb, blend_frac)
    rot = step_x.transpose(Image.Transpose.TRANSPOSE)
    step_xy = make_seamless_x(rot, blend_frac).transpose(Image.Transpose.TRANSPOSE)
    return step_xy


def balance_anti_shimmer(img_rgb, lo=0.18, hi=0.86, warm_shift=(1.0, 0.985, 0.955)):
    """Keep luminance inside balanced PS1 Nearest anti-shimmer bounds with slight dark-fantasy warmth."""
    w, h = img_rgb.size
    px = img_rgb.load()
    out = Image.new("RGB", (w, h))
    dst = out.load()
    min_l, max_l = 1.0, 0.0
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            if lum < min_l:
                min_l = lum
            if lum > max_l:
                max_l = lum
    span = max(0.05, max_l - min_l)
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            rn = lo + ((r / 255.0 - min_l) / span) * (hi - lo)
            gn = lo + ((g / 255.0 - min_l) / span) * (hi - lo)
            bn = lo + ((b / 255.0 - min_l) / span) * (hi - lo)
            rn = max(0.06, min(0.95, rn * warm_shift[0]))
            gn = max(0.06, min(0.95, gn * warm_shift[1]))
            bn = max(0.06, min(0.95, bn * warm_shift[2]))
            dst[x, y] = (int(round(rn * 255.0)), int(round(gn * 255.0)), int(round(bn * 255.0)))
    return out


def build_spawn_cloth(src_path, out_path):
    """Build 128x128 folded off-white linen spawn cloth texture from Reference #1."""
    im = Image.open(src_path).convert("RGB")
    # Crop slightly inward to discard border vignetting and keep richest central drapery folds
    w, h = im.size
    m = int(min(w, h) * 0.04)
    im = im.crop((m, m, w - m, h - m))
    # Resize cleanly via Lanczos to 128x128, then make horizontally seamless for waist wrapping
    im = im.resize((128, 128), Image.Resampling.LANCZOS)
    im = make_seamless_x(im, blend_frac=0.22)
    # Gentle contrast polish so drapery folds read clearly without pixel shimmer
    im = ImageEnhance.Contrast(im).enhance(1.06)
    im = balance_anti_shimmer(im, lo=0.24, hi=0.88, warm_shift=(1.01, 0.99, 0.95))
    out = quantize_rgb555_clut(im, max_colors=24)
    out.save(out_path)
    print(f"Saved {out_path} ({out.size}, <=24-col RGB555)")


def build_woven_cloth(src_path, out_path):
    """Build 64x64 coarse homespun weave texture from Reference #2."""
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    # Crop central 208x208 patch (~20-24 threads across) so each warp/weft thread spans ~2.5-3px at 64x64!
    side = min(w, h, 212)
    cx, cy = w // 2, h // 2
    im = im.crop((cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2))
    im = im.resize((64, 64), Image.Resampling.LANCZOS)
    im = make_seamless_xy(im, blend_frac=0.24)
    # Keep moderate weave contrast (crisp tactile threads without shimmering) and bright neutral-warm base for clean dyeing
    im = ImageEnhance.Contrast(im).enhance(0.96)
    im = ImageEnhance.Sharpness(im).enhance(1.12)
    im = balance_anti_shimmer(im, lo=0.46, hi=0.88, warm_shift=(1.02, 0.995, 0.965))
    out = quantize_rgb555_clut(im, max_colors=16)
    out.save(out_path)
    print(f"Saved {out_path} ({out.size}, <=16-col RGB555)")


def main():
    if len(sys.argv) < 3:
        print("Usage: generate_psx_clothing_textures.py <ref1_spawn_cloth> <ref2_woven_cloth>")
        sys.exit(1)
    os.makedirs("assets/textures/props", exist_ok=True)
    build_spawn_cloth(sys.argv[1], "assets/textures/props/psx_spawn_cloth.png")
    build_woven_cloth(sys.argv[2], "assets/textures/props/psx_woven_cloth.png")


if __name__ == "__main__":
    main()
