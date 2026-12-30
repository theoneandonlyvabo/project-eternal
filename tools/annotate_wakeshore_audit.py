#!/usr/bin/env python3
"""Generate an audit-ready annotated PNG overlay on top of docs/assets/wakeshore_top_view.png."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC_PNG = ROOT / "docs/assets/wakeshore_top_view.png"
OUT_PNG = ROOT / "docs/assets/wakeshore_top_view_audit.png"

# Must match tools/capture_wakeshore_top_view.gd orthographic framing 1:1
IMG_W = 2400
IMG_H = 1600
ORTHO_H = 1040.0
ORTHO_W = ORTHO_H * (IMG_W / IMG_H)  # 1560.0m
CENTER_X = 0.0
CENTER_Z = -45.0
MIN_X = CENTER_X - ORTHO_W * 0.5  # -780.0
MIN_Z = CENTER_Z - ORTHO_H * 0.5  # -565.0


def world_to_px(x: float, z: float) -> tuple[float, float]:
    px = (x - MIN_X) / ORTHO_W * IMG_W
    py = (z - MIN_Z) / ORTHO_H * IMG_H
    return (px, py)


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size=size)
    except OSError:
        return ImageFont.load_default()


# (world_x, world_z, label, sublabel, category, dx, dy, anchor)
# anchor: "left" (label box starts at target+offset), "right" (ends at target+offset), "center"
POIS = [
    # Main Chapter 1 Progression Hubs (highlighted gold/emerald)
    (-104.0, -14.0, "AWAKENING CAVERN · LAKESIDE OVERLOOK", "Non-Euclidean Spawn · Tutorial · Shrines #1A & #1B  (-104, -14)", "critical", -20, 96, "center"),
    (220.0, -66.0, "VILLAGE D · KEEPER'S CROSSROADS", "Old Shepherd · Shrine #2  (220, -66)", "critical", 85, 42, "left"),
    (198.0, -138.0, "MINE C · HILLTOP ABBEY", "Switchback Road · Catacombs & Shard Golem  (198, -138)", "critical", 150, -32, "left"),
    (34.0, -400.0, "NORTH GREAT BRIDGEHEAD (Y=36m)", "Emerald Bridge Seal · Zone D  (34, -400)", "critical", 88, -14, "left"),
    (34.0, -484.0, "MONUMENTAL MAINLAND GREAT BRIDGE", "Elevated 36m · Chapter 1 End (Z=-474)  (34, -404..-564)", "bridge", 86, -24, "left"),
    (262.0, 106.0, "LOCKED GRAVEYARD IRON GATE", "Requires Graveyard Key from Village B  (262, 106)", "lock", 86, 6, "left"),
    (-14.0, 195.0, "GRAND RUINED GOTHIC CHAPEL", "Seamless · Empty -> Wraith Ambush on Sword  (-14, 195)", "special", -210, 118, "center"),
    (266.0, -217.0, "FORT · STORMWATCH", "Palisade Garrison  (266, -217)", "fort", 85, -62, "left"),

    # Villages A, B, C, E
    (-346.0, -12.0, "VILLAGE A · SW HAMLET", "Relocated Inward  (-346, -12)", "village", -65, 36, "right"),
    (-133.0, -260.0, "VILLAGE B · NW BAY", "Graveyard Gate Key · Barricades  (-133, -260)", "village", -90, -58, "right"),
    (-14.0, -374.0, "VILLAGE C · ELEVATED NORTH PEN.", "Y=35m Plateau  (-14, -374)", "village", -105, -66, "right"),
    (259.0, 138.0, "VILLAGE E · GRAVEKEEPER HAMLET", "Locked Southern Graveyard Biome  (259, 138)", "village", 86, 48, "left"),

    # Lookouts A, C, D (Lookout B removed!)
    (-580.0, -339.0, "LOOKOUT A · NW ISLET", "Extra Exploration  (-580, -339)", "lookout", -30, -68, "center"),
    (572.0, -27.0, "LOOKOUT C · EAST CAPE", "(572, -27)", "lookout", -10, 56, "center"),
    (176.0, 298.0, "LOOKOUT D · OPTIONAL TREASURE ISLET", "Knight Longsword Chest  (176, 298)", "lookout", 82, 22, "left"),

    # Mines A, B, D & Sea Cave
    (-112.0, -145.0, "MINE A · NW QUARRY", "(-112, -145)", "mine", -80, 18, "right"),
    (29.0, -378.0, "MINE B · ELEVATED NORTH QUARRY", "Y=35m  (29, -378)", "mine", 74, 34, "left"),
    (266.0, 74.0, "MINE D · SE QUARRY", "Above Graveyard Gate  (266, 74)", "mine", 92, -32, "left"),
    (38.0, -174.0, "SEA CAVE COVE", "Smuggler Landing  (38, -174)", "special", -55, -88, "right"),

    # Rope Bridges & Shortcut (Rope Bridge NE removed!)
    (-538.0, -317.0, "ROPE BRIDGE NW", "~80m", "bridge", -75, 58, "right"),
    (177.0, 256.0, "SHORTENED ROPE BRIDGE SOUTH", "~60m", "bridge", -26, 48, "right"),
    (160.0, -40.0, "CLIFF SHORTCUT LADDER", "(160, -40)", "shortcut", -95, 52, "right"),
]

HERO_TREES = [
    (-348.0, -68.0, "Hero Tree W"),
    (122.0, -162.0, "Hero Tree C"),
    (64.0, 212.0, "Hero Tree S"),
]

ROCK_CROWNS = [
    (-436.0, -242.0, "Rock Crown NW"),
    (412.0, -112.0, "Rock Crown E"),
]

PALETTE = {
    "critical": ((255, 214, 92, 255), (28, 24, 14, 222)),
    "village":  ((152, 224, 148, 255), (16, 26, 20, 216)),
    "lookout":  ((120, 208, 242, 255), (14, 24, 30, 216)),
    "mine":     ((228, 170, 118, 255), (28, 20, 16, 216)),
    "fort":     ((244, 134, 118, 255), (30, 16, 16, 218)),
    "lock":     ((255, 138, 96, 255), (34, 18, 14, 224)),
    "special":  ((204, 158, 252, 255), (24, 16, 32, 218)),
    "bridge":   ((240, 216, 164, 255), (26, 22, 16, 212)),
    "shortcut": ((96, 240, 212, 255), (14, 28, 26, 216)),
}


def draw_grid(overlay: Image.Image, font_mono: ImageFont.FreeTypeFont) -> None:
    draw = ImageDraw.Draw(overlay, "RGBA")
    grid_col = (220, 232, 226, 34)
    axis_col = (220, 232, 226, 62)
    tick_col = (226, 236, 228, 210)

    # Island world bounds outline (-720..720, -464..464)
    x0, y0 = world_to_px(-720.0, -464.0)
    x1, y1 = world_to_px(720.0, 464.0)
    draw.rectangle([x0, y0, x1, y1], outline=(235, 220, 175, 70), width=2)

    for wx in range(-600, 601, 200):
        px, _ = world_to_px(wx, 0.0)
        col = axis_col if wx == 0 else grid_col
        draw.line([(px, 0), (px, IMG_H)], fill=col, width=1)
        lbl = f"X={wx:+d}" if wx != 0 else "X=0"
        draw.rectangle([px - 34, IMG_H - 26, px + 34, IMG_H - 6], fill=(10, 16, 18, 175))
        draw.text((px, IMG_H - 16), lbl, fill=tick_col, font=font_mono, anchor="mm")

    for wz in range(-400, 401, 200):
        _, py = world_to_px(0.0, wz)
        col = axis_col if wz == 0 else grid_col
        draw.line([(0, py), (IMG_W, py)], fill=col, width=1)
        lbl = f"Z={wz:+d}" if wz != 0 else "Z=0"
        draw.rectangle([8, py - 10, 76, py + 10], fill=(10, 16, 18, 175))
        draw.text((42, py), lbl, fill=tick_col, font=font_mono, anchor="mm")


def draw_badge(
    draw: ImageDraw.ImageDraw,
    wx: float,
    wz: float,
    title: str,
    subtitle: str,
    cat: str,
    dx: float,
    dy: float,
    anchor: str,
    font_title: ImageFont.FreeTypeFont,
    font_sub: ImageFont.FreeTypeFont,
) -> None:
    tx, ty = world_to_px(wx, wz)
    accent, bg = PALETTE[cat]

    # Measure text
    tb = draw.textbbox((0, 0), title, font=font_title)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    if subtitle:
        sb = draw.textbbox((0, 0), subtitle, font=font_sub)
        sw, sh = sb[2] - sb[0], sb[3] - sb[1]
    else:
        sw, sh = 0, 0

    pad_x, pad_y = 10, 6
    gap = 3 if subtitle else 0
    bw = max(tw, sw) + pad_x * 2
    bh = th + sh + gap + pad_y * 2

    ax, ay = tx + dx, ty + dy
    if anchor == "left":
        bx0 = ax
    elif anchor == "right":
        bx0 = ax - bw
    else:
        bx0 = ax - bw * 0.5
    by0 = ay - bh * 0.5

    bx0 = max(14.0, min(IMG_W - bw - 14.0, bx0))
    by0 = max(14.0, min(IMG_H - bh - 34.0, by0))
    bx1, by1 = bx0 + bw, by0 + bh

    # Leader line from exact POI point to nearest box edge center
    cx = max(bx0, min(bx1, tx))
    cy = max(by0, min(by1, ty))
    draw.line([(tx, ty), (cx, cy)], fill=(12, 16, 18, 220), width=4)
    draw.line([(tx, ty), (cx, cy)], fill=accent, width=2)

    # Pin marker
    r = 7 if cat == "critical" else 5
    draw.ellipse([tx - r - 2, ty - r - 2, tx + r + 2, ty + r + 2], fill=(10, 14, 16, 240))
    draw.ellipse([tx - r, ty - r, tx + r, ty + r], fill=accent)

    # Callout pill
    draw.rounded_rectangle([bx0, by0, bx1, by1], radius=6, fill=bg, outline=accent, width=2)
    draw.text((bx0 + pad_x, by0 + pad_y - 1), title, fill=accent, font=font_title)
    if subtitle:
        draw.text((bx0 + pad_x, by0 + pad_y + th + gap), subtitle, fill=(224, 232, 226, 235), font=font_sub)


def draw_header_and_legend(
    draw: ImageDraw.ImageDraw,
    font_h1: ImageFont.FreeTypeFont,
    font_title: ImageFont.FreeTypeFont,
    font_sub: ImageFont.FreeTypeFont,
    font_mono: ImageFont.FreeTypeFont,
) -> None:
    # Title banner (top-left ocean space)
    draw.rounded_rectangle([24, 22, 560, 120], radius=8, fill=(14, 20, 22, 226), outline=(218, 194, 134, 210), width=2)
    draw.text((42, 34), "WAKESHORE  ·  TOP-VIEW AUDIT MAP", fill=(246, 224, 158, 255), font=font_h1)
    draw.text((42, 74), "1440m × 928m Open-World Island  |  Orthographic 3D In-Game Render", fill=(214, 224, 216, 235), font=font_sub)
    draw.text((42, 95), "Grid: 200m  |  Bounds: X[-720..+720] Z[-464..+464]  |  North = -Z", fill=(166, 184, 178, 220), font=font_mono)

    # Compact legend (bottom-left ocean space, clear of Z=+400 axis tick)
    lx0, ly0, lx1, ly1 = 92, 1272, 536, 1554
    draw.rounded_rectangle([lx0, ly0, lx1, ly1], radius=8, fill=(14, 20, 22, 224), outline=(176, 188, 180, 165), width=2)
    draw.text((lx0 + 16, ly0 + 12), "AUDIT LEGEND", fill=(246, 224, 158, 255), font=font_title)

    items = [
        ("critical", "Chapter 1 Main Progression / Shrines"),
        ("lock",     "Locked Graveyard Gate (Key in Village B)"),
        ("village",  "Villages (A–E, incl. Gravekeeper Hamlet)"),
        ("lookout",  "Lookout Outposts (A, C, Optional D)"),
        ("mine",     "Quarries / Mines (A–D)"),
        ("fort",     "Stormwatch Fort (Palisade)"),
        ("special",  "Grand Ruined Chapel / Sea Cave Cove"),
        ("bridge",   "Bridges (2 Rope + Monumental Great Bridge)"),
        ("shortcut", "Cliff Shortcut Ladder"),
    ]
    y = ly0 + 40
    for cat, desc in items:
        accent, _ = PALETTE[cat]
        draw.ellipse([lx0 + 18, y + 3, lx0 + 30, y + 15], fill=accent, outline=(10, 14, 16, 255), width=1)
        draw.text((lx0 + 40, y), desc, fill=(228, 234, 230, 240), font=font_sub)
        y += 24
    # Sightline markers row (drawn vector symbols for zero font glyph fallback)
    draw.ellipse([lx0 + 18, y + 3, lx0 + 30, y + 15], outline=(255, 220, 102, 255), width=2)
    draw.text((lx0 + 40, y), "Giant Hero Tree", fill=(214, 220, 212, 230), font=font_sub)
    dx_c, dy_c = lx0 + 166, y + 9
    draw.polygon([(dx_c, dy_c - 6), (dx_c + 6, dy_c), (dx_c, dy_c + 6), (dx_c - 6, dy_c)], fill=(192, 206, 208, 235), outline=(10, 14, 16, 255))
    draw.text((dx_c + 14, y), "Standing Rock Crown", fill=(214, 220, 212, 230), font=font_sub)

    # Compass + Scale Bar (top-right ocean space)
    cx, cy = 2295, 92
    draw.rounded_rectangle([2080, 22, 2376, 162], radius=8, fill=(14, 20, 22, 224), outline=(176, 188, 180, 165), width=2)
    # North arrow
    draw.polygon([(cx, cy - 42), (cx - 12, cy - 10), (cx, cy - 18), (cx + 12, cy - 10)], fill=(255, 214, 92, 255))
    draw.line([(cx, cy - 18), (cx, cy + 28)], fill=(210, 220, 216, 220), width=2)
    draw.line([(cx - 22, cy + 4), (cx + 22, cy + 4)], fill=(210, 220, 216, 180), width=2)
    draw.text((cx, cy - 56), "N (-Z)", fill=(255, 214, 92, 255), font=font_title, anchor="mm")
    draw.text((cx, cy + 42), "S (+Z)", fill=(186, 198, 192, 210), font=font_mono, anchor="mm")
    draw.text((cx - 34, cy + 4), "W", fill=(186, 198, 192, 210), font=font_mono, anchor="mm")
    draw.text((cx + 34, cy + 4), "E", fill=(186, 198, 192, 210), font=font_mono, anchor="mm")

    # 200m scale bar inside top-right card (200m / 1560m * 2400px = 307.7px -> use 100m = 153.8px)
    bar_w = 100.0 / ORTHO_W * IMG_W
    bx0, by = 2098, 114
    draw.text((bx0, by - 26), "SCALE BAR", fill=(180, 194, 188, 220), font=font_mono)
    draw.rectangle([bx0, by, bx0 + bar_w * 0.5, by + 10], fill=(245, 228, 168, 240), outline=(20, 24, 24, 255))
    draw.rectangle([bx0 + bar_w * 0.5, by, bx0 + bar_w, by + 10], fill=(34, 44, 46, 240), outline=(245, 228, 168, 240))
    draw.text((bx0, by + 16), "0m", fill=(216, 226, 220, 230), font=font_mono)
    draw.text((bx0 + bar_w - 28, by + 16), "100m", fill=(216, 226, 220, 230), font=font_mono)


def main() -> None:
    if not SRC_PNG.exists():
        raise FileNotFoundError(f"Missing source screenshot: {SRC_PNG}")

    base = Image.open(SRC_PNG).convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))

    font_h1 = load_font(str(ROOT / "assets/fonts/cinzel.ttf"), 26)
    font_title = load_font("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 14)
    font_sub = load_font("/System/Library/Fonts/Supplemental/Arial.ttf", 12)
    font_mono = load_font("/System/Library/Fonts/Menlo.ttc", 12)

    draw_grid(overlay, font_mono)
    draw = ImageDraw.Draw(overlay, "RGBA")

    # Subtle sightline markers (Hero Trees & Rock Crowns)
    for wx, wz, _lbl in HERO_TREES:
        px, py = world_to_px(wx, wz)
        draw.ellipse([px - 10, py - 10, px + 10, py + 10], outline=(10, 14, 16, 220), width=5)
        draw.ellipse([px - 10, py - 10, px + 10, py + 10], outline=(255, 220, 102, 245), width=2)

    for wx, wz, _lbl in ROCK_CROWNS:
        px, py = world_to_px(wx, wz)
        pts = [(px, py - 9), (px + 9, py), (px, py + 9), (px - 9, py)]
        draw.polygon(pts, fill=(192, 206, 208, 225), outline=(14, 18, 20, 240))

    # Draw all POIs, Bridges & Shortcut badges
    for wx, wz, title, sub, cat, dx, dy, anchor in POIS:
        draw_badge(draw, wx, wz, title, sub, cat, dx, dy, anchor, font_title, font_sub)

    draw_header_and_legend(draw, font_h1, font_title, font_sub, font_mono)

    composed = Image.alpha_composite(base, overlay).convert("RGB")
    composed.save(OUT_PNG, format="PNG", optimize=True)
    print(f"Saved annotated Wakeshore audit PNG ({composed.width}x{composed.height}) -> {OUT_PNG}")


if __name__ == "__main__":
    main()
