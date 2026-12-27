extends SceneTree
# Generates authentic vintage PS1 32-bit dark-fantasy pixel-art UI textures & 16x16 icons
# into res://assets/ui/ — ZERO anti-aliasing, ZERO grunge noise, ZERO soft modern blur.
# Authored at 1x native PS1 pixel resolution and integer-upscaled 2x Nearest so every
# UI pixel is a crisp, unmistakable 2x2 retro block matching our PSX 3D world.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_assets.gd

const OUT_DIR := "res://assets/ui"
const ICON_DIR := "res://assets/ui/icons"

# Classic 32-bit PS1 Dark-Fantasy CLUT (Castlevania SotN / Vagrant Story / King's Field / Diablo PS1)
const PAL := {
	".": Color(0.0, 0.0, 0.0, 0.0),
	"k": Color(0.04, 0.035, 0.055, 1.0),   # Pure dark ink outline
	# Slate / Stone window tones
	"0": Color(0.06, 0.055, 0.085, 1.0),   # Deepest slate shadow
	"1": Color(0.10, 0.09, 0.135, 1.0),    # Dark twilight slate
	"2": Color(0.15, 0.135, 0.20, 1.0),    # Mid slate-indigo
	"3": Color(0.24, 0.22, 0.30, 1.0),     # Light stone bevel
	# Carved Antique Gold / Bronze
	"d": Color(0.26, 0.18, 0.08, 1.0),     # Deep oxidized umber
	"b": Color(0.48, 0.35, 0.14, 1.0),     # Aged bronze shade
	"g": Color(0.74, 0.58, 0.26, 1.0),     # Vintage gold mid
	"G": Color(0.92, 0.82, 0.50, 1.0),     # Bright burnished gold highlight
	"y": Color(0.98, 0.94, 0.74, 1.0),     # Specular glint
	# Forged Steel / Iron
	"i": Color(0.20, 0.21, 0.26, 1.0),     # Deep iron
	"s": Color(0.40, 0.42, 0.49, 1.0),     # Shadow steel
	"S": Color(0.66, 0.69, 0.76, 1.0),     # Mid forged steel
	"w": Color(0.90, 0.92, 0.96, 1.0),     # Bright steel edge
	# Leather / Oak
	"o": Color(0.22, 0.13, 0.07, 1.0),     # Dark oak
	"l": Color(0.42, 0.26, 0.14, 1.0),     # Saddle leather
	"L": Color(0.62, 0.42, 0.24, 1.0),     # Light oak/cork
	# Jewel Ruby Crimson
	"r": Color(0.40, 0.06, 0.08, 1.0),
	"R": Color(0.72, 0.14, 0.14, 1.0),
	"p": Color(0.92, 0.32, 0.28, 1.0),
	# Jewel Royal Sapphire
	"u": Color(0.10, 0.20, 0.44, 1.0),
	"U": Color(0.20, 0.40, 0.74, 1.0),
	"c": Color(0.48, 0.72, 0.96, 1.0),
	# Jewel Spirit Emerald / Jade
	"j": Color(0.10, 0.28, 0.19, 1.0),
	"J": Color(0.22, 0.54, 0.36, 1.0),
	"m": Color(0.52, 0.82, 0.62, 1.0),
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(ICON_DIR)

	_gen_hud_crest()
	_gen_minimap_parchment()
	_gen_minimap_bezel()
	_gen_window_and_subpanel()
	_gen_slot_frames()
	_gen_tabs()
	_gen_row_washes()
	_gen_currency_strip()
	_gen_banner_band()
	_gen_divider_filigree()
	_gen_keycaps()
	_gen_all_16x16_icons()

	print("Generated crisp vintage PS1 pixel-art UI textures & 16x16 icons in %s" % OUT_DIR)
	quit(0)


func _save_2x(img_1x: Image, path: String) -> void:
	var out := img_1x.duplicate() as Image
	out.resize(img_1x.get_width() * 2, img_1x.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var err := out.save_png(path)
	if err != OK:
		push_error("Failed to save %s: %d" % [path, err])


func _px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			_px(img, x, y, col)


func _hline(img: Image, x0: int, x1: int, y: int, col: Color) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		_px(img, x, y, col)


func _vline(img: Image, x: int, y0: int, y1: int, col: Color) -> void:
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		_px(img, x, y, col)


func _draw_bevel_box(img: Image, x0: int, y0: int, w: int, h: int, hi: Color, mid: Color, lo: Color, ink: Color) -> void:
	var x1 := x0 + w - 1
	var y1 := y0 + h - 1
	# Outer 1px black ink
	_hline(img, x0, x1, y0, ink)
	_hline(img, x0, x1, y1, ink)
	_vline(img, x0, y0, y1, ink)
	_vline(img, x1, y0, y1, ink)
	# Crisp 32-bit gold/bronze bevel inside
	_hline(img, x0 + 1, x1 - 1, y0 + 1, hi)
	_vline(img, x0 + 1, y0 + 1, y1 - 1, hi)
	_hline(img, x0 + 1, x1 - 1, y1 - 1, lo)
	_vline(img, x1 - 1, y0 + 1, y1 - 1, lo)
	_px(img, x1 - 1, y0 + 1, mid)
	_px(img, x0 + 1, y1 - 1, mid)


func _paint_ascii(rows: PackedStringArray, out_path: String) -> void:
	var h := rows.size()
	var w := rows[0].length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var line := rows[y]
		for x in range(mini(w, line.length())):
			var ch := line.substr(x, 1)
			if PAL.has(ch):
				img.set_pixel(x, y, PAL[ch])
	_save_2x(img, out_path)


# =============================================================================
# 1. TOP-LEFT PS1 PIXEL ARCANE CREST MEDALLION (32x32 -> 64x64 Nearest)
# =============================================================================
func _gen_hud_crest() -> void:
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var glow := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := 15.5

	for y in range(sz):
		for x in range(sz):
			var dx := absf(float(x) - c)
			var dy := absf(float(y) - c)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.72)
			var tl := (float(x) - c) + (float(y) - c) < 0.0
			if oct <= 14.5:
				if oct > 13.4:
					_px(img, x, y, PAL["k"])
				elif oct > 12.1:
					_px(img, x, y, PAL["G"] if tl else PAL["b"])
				elif oct > 10.9:
					_px(img, x, y, PAL["g"] if tl else PAL["d"])
				elif oct > 9.9:
					_px(img, x, y, PAL["k"])
				else:
					# Clean stepped 3-band dark twilight enamel interior
					var bg: Color = PAL["2"] if y < 13 else (PAL["1"] if y < 20 else PAL["0"])
					_px(img, x, y, bg)

	# 4 cardinal pixel diamond studs on rim
	for pt: Vector2i in [Vector2i(15, 1), Vector2i(16, 1), Vector2i(15, 30), Vector2i(16, 30), Vector2i(1, 15), Vector2i(1, 16), Vector2i(30, 15), Vector2i(30, 16)]:
		_px(img, pt.x, pt.y, PAL["y"])
	for pt: Vector2i in [Vector2i(15, 2), Vector2i(16, 2), Vector2i(15, 29), Vector2i(16, 29), Vector2i(2, 15), Vector2i(2, 16), Vector2i(29, 15), Vector2i(29, 16)]:
		_px(img, pt.x, pt.y, PAL["G"])

	# Crisp pixel ETERNAFALL Hourglass-Spire Sigil inside (no AA, pure 1x pixels!)
	var sigil_pts := [
		# Central vertical spire
		Vector2i(15, 7), Vector2i(16, 7), Vector2i(15, 8), Vector2i(16, 8),
		Vector2i(15, 9), Vector2i(16, 9), Vector2i(15, 10), Vector2i(16, 10),
		Vector2i(15, 11), Vector2i(16, 11), Vector2i(15, 20), Vector2i(16, 20),
		Vector2i(15, 21), Vector2i(16, 21), Vector2i(15, 22), Vector2i(16, 22),
		Vector2i(15, 23), Vector2i(16, 23), Vector2i(15, 24), Vector2i(16, 24),
		# Upper chevron arch
		Vector2i(11, 11), Vector2i(12, 10), Vector2i(13, 9), Vector2i(14, 8),
		Vector2i(17, 8), Vector2i(18, 9), Vector2i(19, 10), Vector2i(20, 11),
		# Lower chevron arch
		Vector2i(11, 20), Vector2i(12, 21), Vector2i(13, 22), Vector2i(14, 23),
		Vector2i(17, 23), Vector2i(18, 22), Vector2i(19, 21), Vector2i(20, 20),
		# Inner hourglass diagonals
		Vector2i(12, 12), Vector2i(13, 13), Vector2i(18, 13), Vector2i(19, 12),
		Vector2i(12, 19), Vector2i(13, 18), Vector2i(18, 18), Vector2i(19, 19),
	]
	for p: Vector2i in sigil_pts:
		_px(img, p.x, p.y, PAL["G"] if p.y < 16 else PAL["g"])
		_px(glow, p.x, p.y, PAL["y"])

	# Central jewel spirit-jade pixel diamond
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var manh := absi(dx) + absi(dy)
			if manh == 3:
				_px(img, 15 + dx, 15 + dy, PAL["k"])
				_px(img, 16 + dx, 16 + dy, PAL["k"])
			elif manh == 2:
				_px(img, 15 + dx, 15 + dy, PAL["J"])
				_px(img, 16 + dx, 16 + dy, PAL["j"])
				_px(glow, 15 + dx, 15 + dy, PAL["m"])
			elif manh <= 1:
				_px(img, 15 + dx, 15 + dy, PAL["m"])
				_px(img, 16 + dx, 16 + dy, PAL["J"])
				_px(glow, 15 + dx, 15 + dy, PAL["y"])
	_px(img, 15, 15, PAL["y"])

	_save_2x(img, OUT_DIR + "/hud_crest.png")
	_save_2x(glow, OUT_DIR + "/hud_crest_glow.png")


# =============================================================================
# 2. WITCHER-STYLE CIRCULAR MINIMAP IN PURE PS1 PIXEL ART
# =============================================================================
func _gen_minimap_parchment() -> void:
	var sz := 76
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(37.5, 37.5)
	var r_max := 36.5
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y)) - c
			var d := p.length()
			if d > r_max:
				continue
			# Clean stepped 3-band dark vintage map disc (ZERO grunge noise!)
			var col: Color
			if d < 20.0:
				col = Color(0.145, 0.130, 0.115, 0.92)
			elif d < 31.0:
				col = Color(0.115, 0.105, 0.095, 0.94)
			else:
				col = Color(0.080, 0.072, 0.068, 0.96)
			# Crisp 1px antique compass rose crosshairs & inner ring
			if (x == 37 or x == 38 or y == 37 or y == 38) and d > 6.0 and d < 33.0:
				if ((x + y) % 2) == 0:
					col = Color(0.32, 0.25, 0.14, 0.90)
			if absf(d - 19.5) < 0.65:
				col = Color(0.30, 0.24, 0.14, 0.90)
			_px(img, x, y, col)
	_save_2x(img, OUT_DIR + "/minimap_parchment.png")


func _gen_minimap_bezel() -> void:
	var sz := 84
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(41.5, 41.5)
	var r_out := 39.5
	var r_in := 35.5

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y)) - c
			var d := p.length()
			if d > r_out + 1.0 or d < r_in - 1.0:
				continue
			var tl := (p.x + p.y) < 0.0
			if d > r_out or d < r_in:
				_px(img, x, y, PAL["k"])
			elif d > r_out - 1.3:
				_px(img, x, y, PAL["G"] if tl else PAL["d"])
			elif d > r_in + 1.2:
				_px(img, x, y, PAL["g"] if tl else PAL["b"])
			else:
				_px(img, x, y, PAL["b"] if tl else PAL["G"])

	# 8 crisp cardinal/ordinal ticks
	for deg: int in [0, 45, 90, 135, 180, 225, 270, 315]:
		var a := deg_to_rad(float(deg))
		var dir := Vector2(cos(a), sin(a))
		for t in range(34, 41):
			var pt := Vector2i(int(roundf(c.x + dir.x * float(t))), int(roundf(c.y + dir.y * float(t))))
			_px(img, pt.x, pt.y, PAL["G"] if (deg % 90 == 0) else PAL["b"])

	# Cardinal diamond studs (E, S, W)
	for stud: Vector2i in [Vector2i(79, 41), Vector2i(41, 79), Vector2i(4, 41)]:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var m := absi(dx) + absi(dy)
				if m == 2:
					_px(img, stud.x + dx, stud.y + dy, PAL["k"])
				elif m == 1:
					_px(img, stud.x + dx, stud.y + dy, PAL["g"])
				elif m == 0:
					_px(img, stud.x + dx, stud.y + dy, PAL["y"])

	# Bold PS1 pixel North pointer arrowhead at top (12 o'clock)
	var n_rows: PackedStringArray = PackedStringArray([
		"....k....",
		"...kGk...",
		"..kGyGk..",
		".kGGyGGk.",
		"kggGyGggk",
		".kbgggbk.",
		"..kbbbk..",
		"...kkk...",
	])
	for ry in range(n_rows.size()):
		for rx in range(n_rows[ry].length()):
			var ch := n_rows[ry].substr(rx, 1)
			if ch != ".":
				_px(img, 37 + rx, 0 + ry, PAL[ch])

	_save_2x(img, OUT_DIR + "/minimap_bezel.png")


# =============================================================================
# 3. CLASSIC PS1 CARVED GOLD-BEVEL WINDOWS, SUBPANELS, SLOTS & TABS
# =============================================================================
func _gen_window_and_subpanel() -> void:
	# Main RPG Window Frame (32x32 -> 64x64 Nearest, crisp carved corners & clean 3-band slate fill)
	var sz := 32
	var win := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var bg: Color = PAL["2"] if y < 10 else (PAL["1"] if y < 22 else PAL["0"])
		bg.a = 0.96
		for x in range(sz):
			_px(win, x, y, bg)
	# Double-beveled carved brass border
	_draw_bevel_box(win, 0, 0, sz, sz, PAL["G"], PAL["g"], PAL["b"], PAL["k"])
	_draw_bevel_box(win, 2, 2, sz - 4, sz - 4, PAL["d"], PAL["b"], PAL["g"], PAL["k"])
	# Ornate 6x6 pixel corner brackets + corner gold rivets
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(sz - 6, 0), Vector2i(0, sz - 6), Vector2i(sz - 6, sz - 6)]:
		_fill_rect(win, corner.x, corner.y, 6, 6, PAL["k"])
		_fill_rect(win, corner.x + 1, corner.y + 1, 4, 4, PAL["g"])
		_px(win, corner.x + 1, corner.y + 1, PAL["y"])
		_px(win, corner.x + 2, corner.y + 1, PAL["G"])
		_px(win, corner.x + 1, corner.y + 2, PAL["G"])
		_px(win, corner.x + 4, corner.y + 4, PAL["d"])
		_px(win, corner.x + 3, corner.y + 4, PAL["b"])
		_px(win, corner.x + 4, corner.y + 3, PAL["b"])
		_px(win, corner.x + 2, corner.y + 2, PAL["y"])
	_save_2x(win, OUT_DIR + "/frame_window.png")

	# Subpanel (24x24 -> 48x48 Nearest): recessed iron-bronze inner box
	var sub := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_fill_rect(sub, 0, 0, 24, 24, Color(0.08, 0.075, 0.11, 0.94))
	_draw_bevel_box(sub, 0, 0, 24, 24, PAL["b"], PAL["d"], PAL["g"], PAL["k"])
	_save_2x(sub, OUT_DIR + "/frame_subpanel.png")


func _gen_slot_frames() -> void:
	var sz := 20
	var norm := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var sel := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	# Normal recessed PS1 inventory slot (dark top-left inset, subtle iron bottom-right catch)
	_fill_rect(norm, 0, 0, sz, sz, Color(0.08, 0.075, 0.11, 0.96))
	_draw_bevel_box(norm, 0, 0, sz, sz, PAL["d"], PAL["b"], PAL["g"], PAL["k"])
	# Tiny gold corner ticks
	for pt: Vector2i in [Vector2i(1, 1), Vector2i(sz - 2, 1), Vector2i(1, sz - 2), Vector2i(sz - 2, sz - 2)]:
		_px(norm, pt.x, pt.y, PAL["g"])

	# Selected PS1 slot (bright burnished gold raised frame + warm amber-slate interior)
	_fill_rect(sel, 0, 0, sz, sz, Color(0.24, 0.17, 0.08, 0.98))
	_draw_bevel_box(sel, 0, 0, sz, sz, PAL["y"], PAL["G"], PAL["g"], PAL["k"])
	_draw_bevel_box(sel, 2, 2, sz - 4, sz - 4, PAL["g"], PAL["b"], PAL["d"], PAL["k"])

	_save_2x(norm, OUT_DIR + "/frame_slot.png")
	_save_2x(sel, OUT_DIR + "/frame_slot_selected.png")


func _gen_tabs() -> void:
	var w := 24
	var h := 16
	var active := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var idle := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Active raised carved-gold stone tab
	for y in range(h):
		var col: Color = Color(0.26, 0.19, 0.10, 0.98) if y < 8 else Color(0.18, 0.13, 0.08, 0.98)
		_hline(active, 0, w - 1, y, col)
	_draw_bevel_box(active, 0, 0, w, h, PAL["y"], PAL["G"], PAL["b"], PAL["k"])
	# Remove bottom ink so it merges smoothly with content below
	_hline(active, 2, w - 3, h - 1, PAL["g"])

	# Idle recessed stone tab
	_fill_rect(idle, 0, 0, w, h, Color(0.09, 0.085, 0.125, 0.94))
	_draw_bevel_box(idle, 0, 0, w, h, PAL["s"], PAL["i"], PAL["d"], PAL["k"])

	_save_2x(active, OUT_DIR + "/frame_tab_active.png")
	_save_2x(idle, OUT_DIR + "/frame_tab_idle.png")


func _gen_row_washes() -> void:
	# Crisp stepped PS1 highlight bar (ZERO modern smooth CSS gradient fade!)
	var w := 64
	var h := 16
	var foc := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hov := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Focused: rich stepped burnished-amber bar + crisp gold border + pixel pointer arrow on left!
	for y in range(h):
		var fcol: Color = Color(0.32, 0.22, 0.09, 0.96) if y < 8 else Color(0.22, 0.15, 0.06, 0.96)
		_hline(foc, 0, w - 1, y, fcol)
	_draw_bevel_box(foc, 0, 0, w, h, PAL["y"], PAL["G"], PAL["b"], PAL["k"])
	# Sharp golden pixel pointer triangle (▸) inside left edge
	var tri: PackedStringArray = PackedStringArray([
		"k....",
		"kGk..",
		"kGyGk",
		"kGyGk",
		"kGk..",
		"k....",
	])
	for ry in range(tri.size()):
		for rx in range(tri[ry].length()):
			var ch := tri[ry].substr(rx, 1)
			if ch != ".":
				_px(foc, 3 + rx, 5 + ry, PAL[ch])

	# Hover: clean stepped dark-bronze highlight
	_fill_rect(hov, 0, 0, w, h, Color(0.18, 0.15, 0.14, 0.90))
	_draw_bevel_box(hov, 0, 0, w, h, PAL["g"], PAL["b"], PAL["d"], PAL["k"])

	_save_2x(foc, OUT_DIR + "/row_focus_wash.png")
	_save_2x(hov, OUT_DIR + "/row_hover_wash.png")


func _gen_currency_strip() -> void:
	var w := 80
	var h := 15
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var col: Color = Color(0.12, 0.11, 0.16, 0.94) if y < 7 else Color(0.075, 0.07, 0.105, 0.96)
		_hline(img, 0, w - 1, y, col)
	_draw_bevel_box(img, 0, 0, w, h, PAL["G"], PAL["g"], PAL["b"], PAL["k"])
	# Corner pixel studs
	for pt: Vector2i in [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]:
		_px(img, pt.x, pt.y, PAL["y"])
	_save_2x(img, OUT_DIR + "/currency_strip.png")


func _gen_banner_band() -> void:
	var w := 128
	var h := 28
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Stepped crisp PS1 obsidian-slate event ribbon (no blurry fade!)
	for y in range(2, h - 2):
		var col: Color = Color(0.11, 0.10, 0.15, 0.94) if (y < 14) else Color(0.07, 0.065, 0.10, 0.96)
		_hline(img, 0, w - 1, y, col)
	_hline(img, 0, w - 1, 1, PAL["k"])
	_hline(img, 0, w - 1, 2, PAL["G"])
	_hline(img, 0, w - 1, 3, PAL["b"])
	_hline(img, 0, w - 1, h - 4, PAL["b"])
	_hline(img, 0, w - 1, h - 3, PAL["G"])
	_hline(img, 0, w - 1, h - 2, PAL["k"])
	# Left & right ornamental end diamonds
	for cx: int in [8, w - 9]:
		_px(img, cx, 2, PAL["y"])
		_px(img, cx, h - 3, PAL["y"])
	_save_2x(img, OUT_DIR + "/banner_band.png")


func _gen_divider_filigree() -> void:
	var w := 128
	var h := 7
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_hline(img, 2, w - 3, 2, PAL["k"])
	_hline(img, 2, w - 3, 3, PAL["g"])
	_hline(img, 2, w - 3, 4, PAL["d"])
	_hline(img, 18, w - 19, 3, PAL["G"])
	# Central pixel gold diamond
	var cx := 64
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var m := absi(dx) + absi(dy)
			if m == 3:
				_px(img, cx + dx, 3 + dy, PAL["k"])
			elif m == 2:
				_px(img, cx + dx, 3 + dy, PAL["g"])
			elif m == 1:
				_px(img, cx + dx, 3 + dy, PAL["G"])
			elif m == 0:
				_px(img, cx + dx, 3 + dy, PAL["y"])
	# Flanking studs
	for fx: int in [cx - 8, cx + 8, 4, w - 5]:
		_px(img, fx, 3, PAL["y"])
		_px(img, fx, 2, PAL["k"])
		_px(img, fx, 4, PAL["k"])
	_save_2x(img, OUT_DIR + "/divider_filigree.png")


func _gen_keycaps() -> void:
	var sz := 12
	var kb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	_fill_rect(kb, 0, 0, sz, sz, Color(0.14, 0.135, 0.19, 0.98))
	_draw_bevel_box(kb, 0, 0, sz, sz, PAL["S"], PAL["s"], PAL["i"], PAL["k"])
	_hline(kb, 2, sz - 3, sz - 3, PAL["i"])

	var pad := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := 5.5
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(float(x) - c, float(y) - c).length()
			if d <= 5.6:
				if d > 4.6:
					_px(pad, x, y, PAL["k"])
				elif d > 3.6:
					_px(pad, x, y, PAL["G"] if (x + y < 11) else PAL["b"])
				else:
					_px(pad, x, y, PAL["1"])
	_save_2x(kb, OUT_DIR + "/keycap_iron.png")
	_save_2x(pad, OUT_DIR + "/keycap_pad.png")


# =============================================================================
# 4. HAND-PIXELLED 16x16 RETRO PS1 RPG ICONS (16x16 -> 32x32 Exact 2x Nearest)
# =============================================================================
func _gen_all_16x16_icons() -> void:
	# 1. Broadsword / Longsword
	_paint_ascii([
		"............kk..",
		"...........kwSk.",
		"..........kwSk..",
		".........kwSk...",
		"........kwSk....",
		".......kwSk.....",
		"......kwSk......",
		"...kkkwSk.......",
		"..kGGwSk........",
		"...kGgk.........",
		"...klkGk........",
		"..klokGGk.......",
		".kGk..kk........",
		".kGgk...........",
		"..kk............",
		"................",
	], ICON_DIR + "/icon_sword.png")

	# 2. Colossal Dragonslayer Greatsword
	_paint_ascii([
		"...........kkk..",
		"..........kwSSk.",
		".........kwSSSk.",
		"........kwSSsk..",
		".......kwSSsk...",
		"......kwSSsk....",
		".....kwSSsk.....",
		"..kkkwSSsk......",
		"..ksswSsk.......",
		"...ksssk........",
		"...klkssk.......",
		"..klokssk.......",
		".kSk..kk........",
		".kSsk...........",
		"..kk............",
		"................",
	], ICON_DIR + "/icon_greatsword.png")

	# 3. Iron Dagger
	_paint_ascii([
		"................",
		"................",
		"..........kk....",
		".........kwk....",
		"........kwSk....",
		".......kwSk.....",
		"......kwSk......",
		"....kkwSk.......",
		"....kGgk........",
		"....klkGk.......",
		"...klok.........",
		"..kGgk..........",
		"...kk...........",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_dagger.png")

	# 4. Curved Blade (Falchion / Saber / Katana)
	_paint_ascii([
		"...........kk...",
		"..........kwSk..",
		"..........kwSk..",
		".........kwSk...",
		"........kwSk....",
		".......kwSk.....",
		"......kwSk......",
		"....kkwSk.......",
		"...kGGSk........",
		"....kGgk........",
		"...klk..........",
		"..klok..........",
		".kGk............",
		"..kk............",
		"................",
		"................",
	], ICON_DIR + "/icon_curved_blade.png")

	# 5. Bearded Greataxe
	_paint_ascii([
		"........kkk.....",
		".......kwSSk....",
		"......kwSSwSk...",
		".....kSskkwSSk..",
		".....ksk.kwSSk..",
		"......kLkkwSk...",
		"......kLkkSk....",
		".....kLkk.......",
		"....kLkk........",
		"...kLkk.........",
		"..kLkk..........",
		".kLkk...........",
		".kok............",
		"..k.............",
		"................",
		"................",
	], ICON_DIR + "/icon_axe.png")

	# 6. Flanged War Mace
	_paint_ascii([
		".........kk.....",
		"........kwSk....",
		"......kkwSskk...",
		".....kwSSsswSk..",
		"......kSSssSk...",
		"......kssLsk....",
		".....kLk.kk.....",
		"....kLk.........",
		"...kLk..........",
		"..kLk...........",
		".kLk............",
		".kGk............",
		"..k.............",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_mace.png")

	# 7. Crater Wand
	_paint_ascii([
		"...........kk...",
		"..........kcck..",
		".........kcUck..",
		"..........kUk...",
		"........kkGgk...",
		".......kGk......",
		"......kLk.......",
		".....kLk........",
		"....kLk.........",
		"...kLk..........",
		"..kLk...........",
		"..kok...........",
		"...k............",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_wand.png")

	# 8. Elder Scepter / Staff
	_paint_ascii([
		".........kkk....",
		"........kGGgk...",
		".......kGcUgk...",
		".......kGUUgk...",
		"........kGgk....",
		".......kLk......",
		"......kLk.......",
		".....kLk........",
		"....kLk.........",
		"...kLk..........",
		"..kLk...........",
		".kLk............",
		".kok............",
		"..k.............",
		"................",
		"................",
	], ICON_DIR + "/icon_staff.png")

	# 9. Unarmed Iron Gauntlet
	_paint_ascii([
		"................",
		"................",
		"....kkkkkkkk....",
		"...kwSkwSkwSk...",
		"...kSSkSSkSSk...",
		"..kwSSSSSSSSk...",
		"..kSSwSSSSssk...",
		"..kSSSSSSSSsk...",
		"...kSssssssk....",
		"...kGGGGGGgk....",
		"....ksssssk.....",
		"....ksssssk.....",
		".....kkkkk......",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_unarmed.png")

	# 10. Spell: Projectile (Wither Bolt)
	_paint_ascii([
		".......kk.......",
		"......kck.......",
		".....kcUck......",
		"....kcUUUck.....",
		"...kcUyyyUck....",
		".kkcUyywyyUckk..",
		"kccUUywwwyUUcck.",
		".kkcUyywyyUckk..",
		"...kcUyyyUck....",
		"....kcUUUck.....",
		".....kcUck......",
		"......kck.......",
		".......kk.......",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_spell_proj.png")

	# 11. Spell: Area (Crater Nova)
	_paint_ascii([
		"....kkkkkkkk....",
		"..kkcUUUUUUckk..",
		".kcUkkkkkkkkUck.",
		".kUk..kkkk..kUk.",
		"kUk.kkcUUckk.kUk",
		"kUk.kUyyyyUk.kUk",
		"kUk.kUywwyUk.kUk",
		"kUk.kUyyyyUk.kUk",
		"kUk.kkcUUckk.kUk",
		".kUk..kkkk..kUk.",
		".kcUkkkkkkkkUck.",
		"..kkcUUUUUUckk..",
		"....kkkkkkkk....",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_spell_area.png")

	# 12. Spell: Cast / Hitscan (Soul Lance)
	_paint_ascii([
		".......kk.......",
		"......kcck......",
		".....kcwwck.....",
		"....kcUwwUck....",
		"....kUUwwUUk....",
		"..kkGGGGGGGGkk..",
		"..kGggcwwcggGk..",
		"....kkcwwckk....",
		".....kcwwck.....",
		".....kUwwUk.....",
		".....kUwwUk.....",
		"......kUUk......",
		"......kUUk......",
		".......kk.......",
		"................",
		"................",
	], ICON_DIR + "/icon_spell_cast.png")

	# 13. Spell: Conjure (Wither Wisp)
	_paint_ascii([
		"..........kk....",
		".........kcck...",
		"....kkkk.kUUk...",
		"..kkGggGk.kk....",
		".kGk.kkk.kGk....",
		".kGk.kmmk.kGk...",
		".kGkkmymmk.kGk..",
		".kGkkmJJmk.kGk..",
		".kGk.kJJk.kGk...",
		"..kGk.kk.kGk....",
		"...kkGggGkk.....",
		".....kkkk.......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_spell_conj.png")

	# 14. Spell: Buff (Aegis of Ash)
	_paint_ascii([
		"......kkkk......",
		"...kkkGGGGkkk...",
		"..kGggSSSSggGk..",
		"..kGSsGyyGsSGk..",
		"..kGSsGyyGsSGk..",
		"..kGGGGyyGGGGk..",
		"..kGSsGyyGsSGk..",
		"...kGsGggGsGk...",
		"...kGsGggGsGk...",
		"....kGsGgsGk....",
		".....kGggGk.....",
		"......kGGk......",
		".......kk.......",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_spell_buff.png")

	# 15. Crimson Vial (Classic PS1 Ruby Health Flask!)
	_paint_ascii([
		"......kkkk......",
		".....kLLolk.....",
		".....kGGGGk.....",
		"......kSSk......",
		".....kwSSsk.....",
		"...kkwSrrSskk...",
		"..kwSrrppRRSSk..",
		"..kSrpRRRRRRsk..",
		"..kSwRRRRRRRsk..",
		"..kSwRRRRRRRsk..",
		"..kSSRRRRRrrsk..",
		"...kSSrrrRRsk...",
		"....kkSSSSkk....",
		"......kkkk......",
		"................",
		"................",
	], ICON_DIR + "/icon_vial_crimson.png")

	# 16. Arcane Draught (Classic PS1 Sapphire Mana Flask!)
	_paint_ascii([
		"......kkkk......",
		".....kLLolk.....",
		".....kGGGGk.....",
		"......kSSk......",
		".....kwSSsk.....",
		"...kkwSuuSskk...",
		"..kwSuuccUUSSk..",
		"..kSucUUUUUUsk..",
		"..kSwUUUUUUUsk..",
		"..kSwUUUUUUUsk..",
		"..kSSUUUUUuuSk..",
		"...kSSuuuUUsk...",
		"....kkSSSSkk....",
		"......kkkk......",
		"................",
		"................",
	], ICON_DIR + "/icon_vial_arcane.png")

	# 17. Lucid Shard (Antique Gold Crystal)
	_paint_ascii([
		".......kk.......",
		"......kGyk......",
		".....kGyGgk.....",
		"....kGyyGggk....",
		"....kGyGGggk....",
		"....kGyyGggk....",
		"....kGyGGggk....",
		"....kGyGGggk....",
		".....kGGggk.....",
		".....kGggbk.....",
		"......kggk......",
		".......kk.......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_shard_lucid.png")

	# 18. Key / Quest Item
	_paint_ascii([
		"....kkkk........",
		"...kGGGGk.......",
		"..kGGkkGgk......",
		"..kGkk.kGk......",
		"..kGggggGk......",
		"...kkkkGgk......",
		".......kGgk.....",
		"........kGgk....",
		".........kGgk...",
		"........kGGgk...",
		".........kkGgk..",
		"..........kGGgk.",
		"...........kkGk.",
		".............kk.",
		"................",
		"................",
	], ICON_DIR + "/icon_key.png")

	# 19. Relic / Kite Shield
	_paint_ascii([
		".....kkkkkk.....",
		"..kkkGGGGGGkkk..",
		".kGggSSwwSSggGk.",
		".kGgSSRRRRSSgGk.",
		".kGgSRppRRRsgGk.",
		".kGgSRRRRRRsgGk.",
		"..kGgSRRRRsgGk..",
		"..kGgSSRRssgGk..",
		"...kGgSSSSgGk...",
		"....kGgSSgGk....",
		".....kGggGk.....",
		"......kGGk......",
		".......kk.......",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_relic.png")

	# 20. Knight Helm
	_paint_ascii([
		".....kkkkkk.....",
		"...kkwwSSSSkk...",
		"..kwwSSSSSSssk..",
		"..kwSSwSSSSssk..",
		"..kSSwSSSSSSsk..",
		"..kSkkkkkkkkSk..",
		"..kSSkSSSSkSsk..",
		"..kSSkSSSSkSsk..",
		"...kSSkSSkSsk...",
		"...kSSkSSkSsk...",
		"....kkSssSkk....",
		"......kkkk......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_helm.png")

	# 21. Chest Cuirass Armor
	_paint_ascii([
		"...kkk....kkk...",
		"..kwSSkkkkSSsk..",
		".kwSSwSSSSSSssk.",
		".kSSSwSSSSSSssk.",
		"..kkkSSSSSSkkk..",
		"....kSwSSSSk....",
		"....kSwSSSSk....",
		"....kGGGGGGk....",
		"....kSssssSk....",
		"....kSssssSk....",
		"....kSssssSk....",
		"....kkkkkkkk....",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_armor.png")

	# 22. Iron Greaves
	_paint_ascii([
		"...kkkk..kkkk...",
		"...kwSk..kwSk...",
		"...kSSk..kSSk...",
		"...kGGk..kGGk...",
		"...kSSk..kSSk...",
		"...kSSk..kSSk...",
		"...kSSk..kSSk...",
		"..kwSSk..kSSsk..",
		"..kSSSk..kSSsk..",
		".kwSSSk..kSSssk.",
		".kkkkkk..kkkkkk.",
		"................",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_greaves.png")

	# 23. Ring / Accessory
	_paint_ascii([
		"......kkkk......",
		".....kmmJjk.....",
		".....kmJJjk.....",
		"....kkGGGGkk....",
		"...kGGkkkkggk...",
		"..kGGk....kggk..",
		"..kGk......kGk..",
		"..kGk......kGk..",
		"..kGgk....kggk..",
		"...kGgk..kggk...",
		"....kkGgggkk....",
		"......kkkk......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_ring.png")

	# 24. Withershard (PS1 Spirit-Jade Faceted Crystal)
	_paint_ascii([
		".......kk.......",
		"......kmJk......",
		".....kmJJjk.....",
		"....kmmJJjjk....",
		"...kmJJyyJjjk...",
		"...kmJyyyyJjk...",
		"...kmJJyyJjjk...",
		"....kmJJJjjk....",
		"....kmJJjjjk....",
		".....kJJjjk.....",
		"......kJjk......",
		".......kk.......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_withershard.png")

	# 25. Gold Coin (PS1 Sovereign)
	_paint_ascii([
		"....kkkkkkkk....",
		"..kkGGGGGGGGkk..",
		".kGGyyyyyGGGggk.",
		".kGyGGGggGGGggk.",
		"kGyGGgGyyGgGGggk",
		"kGyGGgyGGygGGggk",
		"kGyGGgGyyGgGGggk",
		".kGggggGGgggggk.",
		".kGgggggggggbbk.",
		"..kkggggggbbkk..",
		"....kkkkkkkk....",
		"................",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_coin.png")

	# 26. Quest Diamond
	_paint_ascii([
		".......kk.......",
		"......kGGk......",
		".....kGggGk.....",
		"....kGgkkgGk....",
		"...kGgkyykGGk...",
		"..kGgkkyykggGk..",
		"...kGgkyykggk...",
		"....kGgkkgGk....",
		".....kGggGk.....",
		"......kGGk......",
		".......kk.......",
		"................",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_quest.png")

	# 27. Faction Heraldic Banner
	_paint_ascii([
		"..kkkkkkkkkkkk..",
		"..kGGGGGGGGGGk..",
		"...kRRRRRRRRk...",
		"...kRRpGGpRRk...",
		"...kRRGyyGRRk...",
		"...kRRGyyGRRk...",
		"...kRRRGGrrRk...",
		"...kRRRRRRrrk...",
		"....kRRRRrrk....",
		".....kRRrrk.....",
		"......kRrk......",
		".......kk.......",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_faction.png")

	# 28. Iron Weight
	_paint_ascii([
		"......kkkk......",
		".....kwSSsk.....",
		".....kSkkSk.....",
		"....kkSSSSkk....",
		"...kwSSSSSSsk...",
		"...kSwSSSSssk...",
		"..kwSwSSSSsssk..",
		"..kSSwSSSSsssk..",
		"..kSSSSSSSSssk..",
		"..kSsssssssssk..",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_weight.png")

	# 29. Hound Meat / Provisions
	_paint_ascii([
		"................",
		"......kkkkkk....",
		"....kkppppRRkk..",
		"...kppRRRRRRrkk.",
		"..kpRRRRwSRRRrk.",
		"..kRRRRwSwRRRrk.",
		"..kRRRRRSRRRrrk.",
		"...kRRRRRRRrrk..",
		"...kkRRRRrrkk...",
		"....kwwkkk......",
		"...kwSk.........",
		"..kwSk..........",
		"..kk............",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_meat.png")

	# 30. Withered Leather Hide
	_paint_ascii([
		"................",
		"...kkk....kkk...",
		"..kLLlkkkkLLlk..",
		"..kLLLLLLLLllk..",
		"...kLLLLLLllk...",
		"...kLLlLLlllk...",
		"..kLLllllllook..",
		"..kLLllllllook..",
		"...kLlllloook...",
		"...kLlllloook..",
		"..kLLllkkllook..",
		"..kllkk..kkook..",
		"...kk......kk...",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_leather.png")

	# 31. Wither / Spectral Essence
	_paint_ascii([
		".......kk.......",
		"......kmmk......",
		".....kmymmk.....",
		"....kmmyymmk....",
		"...kmmyyymJmk...",
		"...kmmyyyJJmk...",
		"..kJmmmyyJJJmk..",
		"..kJJmmmyJJJjk..",
		"...kJJmmJJJjk...",
		"...kJJJJJJjjk...",
		"....kJJJJjjk....",
		".....kJJjjk.....",
		"......kjjk......",
		".......kk.......",
		"................",
		"................",
	], ICON_DIR + "/icon_essence.png")

	# 32. Weathered Bone Shard
	_paint_ascii([
		"..........kkk...",
		".........kwwSk..",
		".........kwSSk..",
		"........kwwSk...",
		".......kwwSk....",
		"......kwwSk.....",
		".....kwwSk......",
		"....kwwSk.......",
		"...kwwSk........",
		"..kwwSk.........",
		".kwwSk..........",
		".kwSSk..........",
		"..kkk...........",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_bone.png")

	# 33. Forged Iron Ingot / Scrap
	_paint_ascii([
		"................",
		"................",
		"......kkkkkk....",
		".....kwSSSSsk...",
		"....kwSSSSSSsk..",
		"...kwSSSSSSsssk.",
		"..kwSSSSSSssssk.",
		"..kSSSSSSssssik.",
		"..kSssssssssiik.",
		"..kssssssssiiik.",
		"...ksssssiiiik..",
		"....kkkkkkkkk...",
		"................",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_ingot.png")

	# 34. Woven Linen / Tattered Shroud
	_paint_ascii([
		"................",
		"...kkkkkkkkkk...",
		"..kwwSSSSSSssk..",
		"..kwSSSSSSSSsk..",
		"..kwSSssssSSsk..",
		"..kwSSSSSSSSsk..",
		"..kSSssssssSsk..",
		"..kSSSSSSSSssk..",
		"..kSSssssssSsk..",
		"..kSSsssssssik..",
		"..kSskkSSkkssk..",
		"..ksk..kk..ksk..",
		"...k........k...",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_cloth.png")

	# 35. Arcane Scroll / Tome
	_paint_ascii([
		"....kkkkkkkk....",
		"...kGGGGGGGGk...",
		"..kGyyyyyyyyGk..",
		"...kkGyyyyGkk...",
		"....kGyyyyGk....",
		"....kGyJJyGk....",
		"....kGymmyGk....",
		"....kGyJJyGk....",
		"....kGyyyyGk....",
		"...kkGyyyyGkk...",
		"..kGggggggggGk..",
		"...kbbbbbbbbk...",
		"....kkkkkkkk....",
		"................",
		"................",
		"................",
	], ICON_DIR + "/icon_scroll.png")
