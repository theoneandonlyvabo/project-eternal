#!/usr/bin/env python3
"""Generate a dark battle-worn parchment/cartographic 2D world map texture for Wakeshore.

Matches tools/capture_wakeshore_top_view.gd orthographic framing 1:1:
  ORTHO_W = 1560.0m, ORTHO_H = 1040.0m, CENTER = (0.0, -45.0)
  MIN_X = -780.0, MAX_X = +780.0, MIN_Z = -565.0, MAX_Z = +475.0
"""

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_PNG = ROOT / "docs/assets/wakeshore_top_view.png"
OUT_PNG = ROOT / "assets/ui/wakeshore_world_map.png"

TARGET_W = 1920
TARGET_H = 1280
ORTHO_H = 1040.0
ORTHO_W = ORTHO_H * (TARGET_W / TARGET_H)  # 1560.0m
CENTER_X = 0.0
CENTER_Z = -45.0
MIN_X = CENTER_X - ORTHO_W * 0.5
MIN_Z = CENTER_Z - ORTHO_H * 0.5


def world_to_px(x: float, z: float) -> tuple[float, float]:
    return (
        (x - MIN_X) / ORTHO_W * TARGET_W,
        (z - MIN_Z) / ORTHO_H * TARGET_H,
    )


def main() -> None:
    if not SRC_PNG.exists():
        raise FileNotFoundError(f"Missing {SRC_PNG}")

    img = Image.open(SRC_PNG).convert("RGB").resize((TARGET_W, TARGET_H), Image.Resampling.LANCZOS)
    arr = np.asarray(img, dtype=np.float32) / 255.0

    # Detect teal ocean vs land pixels cleanly so water becomes dark abyssal slate-parchment
    # while land retains crisp desaturated antique-cartography sepia/moss relief!
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    luma = 0.299 * r + 0.587 * g + 0.114 * b

    # Sea color in top_view is near uniform muted blue-teal (b > r + 0.05 and low saturation variance)
    sea_mask = np.clip((b - r - 0.045) * 14.0, 0.0, 1.0)
    sea_img = Image.fromarray((sea_mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius=2.0))
    sea_soft = np.asarray(sea_img, dtype=np.float32) / 255.0

    # Subtle shoreline highlight halo right at the coast boundary
    coast_edge = np.clip(sea_soft * (1.0 - sea_soft) * 4.0, 0.0, 1.0)

    # Desaturate land ~58% toward warm weathered ash/parchment so HD gold/verdigris map markers pop cleanly!
    desat = np.stack([luma, luma, luma], axis=-1)
    land_col = arr * 0.44 + desat * 0.56
    # Warm battle-worn bronze-parchment tint & slight contrast lift for terrain contours
    land_tint = np.array([1.06, 0.99, 0.84], dtype=np.float32)
    land_col = np.clip((land_col - 0.04) * 1.08, 0.0, 1.0) * land_tint * 0.86

    # Deep dark charcoal-slate sea matching Eternafall's weathered dark-fantasy UI palette
    yy, xx = np.mgrid[0:TARGET_H, 0:TARGET_W].astype(np.float32)
    # Deterministic antique paper/wave grain
    grain = (
        np.sin(xx * 0.028 + np.cos(yy * 0.022) * 1.6) * 0.010
        + np.sin(xx * 0.11 - yy * 0.09) * 0.005
    )
    sea_base = np.stack([
        np.full_like(luma, 0.072) + grain,
        np.full_like(luma, 0.078) + grain,
        np.full_like(luma, 0.076) + grain * 0.9,
    ], axis=-1)

    out = land_col * (1.0 - sea_soft[:, :, None]) + sea_base * sea_soft[:, :, None]

    # Soft antique brass-ink coastline ring
    coast_col = np.array([0.36, 0.33, 0.26], dtype=np.float32)
    out = out * (1.0 - coast_edge[:, :, None] * 0.42) + coast_col * (coast_edge[:, :, None] * 0.42)

    # Subtle edge vignette
    nx = (xx / TARGET_W - 0.5) * 2.0
    ny = (yy / TARGET_H - 0.5) * 2.0
    vig = np.clip(1.0 - (nx * nx * 0.26 + ny * ny * 0.26), 0.56, 1.0)
    out = np.clip(out * vig[:, :, None], 0.0, 1.0)

    res = Image.fromarray((out * 255.0).astype(np.uint8), mode="RGB").convert("RGBA")
    overlay = Image.new("RGBA", (TARGET_W, TARGET_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay, "RGBA")

    # Delicate antique cartographic 200m coordinate grid & subtle compass rhumb lines
    grid_col = (152, 138, 112, 26)
    axis_col = (176, 160, 128, 42)
    for wx in range(-600, 601, 200):
        px, _ = world_to_px(wx, 0.0)
        draw.line([(px, 0), (px, TARGET_H)], fill=axis_col if wx == 0 else grid_col, width=1)
    for wz in range(-400, 401, 200):
        _, py = world_to_px(0.0, wz)
        draw.line([(0, py), (TARGET_W, py)], fill=axis_col if wz == 0 else grid_col, width=1)

    # Faint decorative compass circle around island center
    cx, cy = world_to_px(0.0, -45.0)
    for rad in (220, 440, 660):
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(168, 152, 120, 22), width=1)

    # Fine outer cartographic border frame
    draw.rectangle([16, 16, TARGET_W - 17, TARGET_H - 17], outline=(138, 124, 98, 72), width=2)
    draw.rectangle([24, 24, TARGET_W - 25, TARGET_H - 25], outline=(138, 124, 98, 36), width=1)

    final_img = Image.alpha_composite(res, overlay).convert("RGB")
    OUT_PNG.parent.mkdir(parents=True, exist_ok=True)
    final_img.save(OUT_PNG, format="PNG", optimize=True)
    print(f"Saved weathered cartographic world map ({final_img.width}x{final_img.height}) -> {OUT_PNG}")


if __name__ == "__main__":
    main()
