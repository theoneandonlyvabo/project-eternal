extends SceneTree
# Generates bespoke medieval dark-fantasy UI textures & 32x32 icons into res://assets/ui/
# Inspired by Elden Ring, The Witcher 3, and Skyrim/SkyUI: tarnished iron, aged bronze,
# weathered parchment, alchemical pigments — zero neon, zero rounded web-dev pills.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_assets.gd

const OUT_DIR := "res://assets/ui"
const ICON_DIR := "res://assets/ui/icons"

# Core medieval palette
const COL_IRON_DARK := Color(0.085, 0.075, 0.068, 1.0)
const COL_IRON_MID := Color(0.18, 0.165, 0.15, 1.0)
const COL_IRON_LIGHT := Color(0.38, 0.36, 0.33, 1.0)
const COL_STEEL_HI := Color(0.76, 0.74, 0.70, 1.0)
const COL_STEEL_MID := Color(0.52, 0.51, 0.49, 1.0)
const COL_STEEL_DARK := Color(0.28, 0.27, 0.26, 1.0)

const COL_BRASS_DARK := Color(0.32, 0.26, 0.17, 1.0)
const COL_BRASS_MID := Color(0.58, 0.49, 0.33, 1.0)
const COL_BRASS_HI := Color(0.82, 0.71, 0.48, 1.0)
const COL_GOLD_PALE := Color(0.92, 0.84, 0.62, 1.0)

const COL_LEATHER_DARK := Color(0.20, 0.14, 0.10, 1.0)
const COL_LEATHER_MID := Color(0.36, 0.25, 0.17, 1.0)
const COL_CRIMSON_DARK := Color(0.36, 0.07, 0.07, 1.0)
const COL_CRIMSON_MID := Color(0.62, 0.14, 0.14, 1.0)
const COL_CRIMSON_HI := Color(0.82, 0.26, 0.24, 1.0)

const COL_SAPPHIRE_DARK := Color(0.09, 0.18, 0.32, 1.0)
const COL_SAPPHIRE_MID := Color(0.18, 0.38, 0.62, 1.0)
const COL_SAPPHIRE_HI := Color(0.46, 0.68, 0.86, 1.0)

const COL_JADE_DARK := Color(0.14, 0.28, 0.22, 1.0)
const COL_JADE_MID := Color(0.32, 0.58, 0.46, 1.0)
const COL_JADE_HI := Color(0.62, 0.82, 0.70, 1.0)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(ICON_DIR)

	_gen_hud_crest()
	_gen_minimap_parchment()
	_gen_minimap_bezel()
	_gen_slot_frames()
	_gen_row_washes()
	_gen_currency_strip()
	_gen_banner_band()
	_gen_divider_filigree()
	_gen_keycaps()

	# 32x32 Medieval Dark-Fantasy Icons
	_gen_icon_sword()
	_gen_icon_greatsword()
	_gen_icon_dagger()
	_gen_icon_curved_blade()
	_gen_icon_axe()
	_gen_icon_mace()
	_gen_icon_wand()
	_gen_icon_staff()
	_gen_icon_unarmed()
	_gen_icon_spells()
	_gen_icon_vials_and_items()
	_gen_icon_armor_and_relics()
	_gen_icon_currencies_and_misc()

	print("Generated all medieval dark-fantasy UI textures & icons in %s" % OUT_DIR)
	quit(0)


func _save(img: Image, path: String) -> void:
	var err := img.save_png(path)
	if err != OK:
		push_error("Failed to save %s: %d" % [path, err])


func _hash(x: int, y: int, seed_val: int = 17) -> float:
	var n := (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


func _blend_px(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if col.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := col.a + dst.a * (1.0 - col.a)
	if out_a <= 0.001:
		return
	var r := (col.r * col.a + dst.r * dst.a * (1.0 - col.a)) / out_a
	var g := (col.g * col.a + dst.g * dst.a * (1.0 - col.a)) / out_a
	var b := (col.b * col.a + dst.b * dst.a * (1.0 - col.a)) / out_a
	img.set_pixel(x, y, Color(r, g, b, out_a))


func _draw_line_aa(img: Image, p0: Vector2, p1: Vector2, width: float, col: Color) -> void:
	var min_x := maxi(0, int(floorf(minf(p0.x, p1.x) - width - 2.0)))
	var max_x := mini(img.get_width() - 1, int(ceilf(maxf(p0.x, p1.x) + width + 2.0)))
	var min_y := maxi(0, int(floorf(minf(p0.y, p1.y) - width - 2.0)))
	var max_y := mini(img.get_height() - 1, int(ceilf(maxf(p0.y, p1.y) + width + 2.0)))
	var seg := p1 - p0
	var len_sq := maxf(0.0001, seg.length_squared())
	var half_w := width * 0.5
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var t := clampf((p - p0).dot(seg) / len_sq, 0.0, 1.0)
			var d := p.distance_to(p0 + seg * t)
			if d <= half_w + 1.0:
				var a := clampf(half_w + 0.65 - d, 0.0, 1.0) * col.a
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))


func _draw_disc_aa(img: Image, center: Vector2, radius: float, col: Color) -> void:
	var min_x := maxi(0, int(floorf(center.x - radius - 2.0)))
	var max_x := mini(img.get_width() - 1, int(ceilf(center.x + radius + 2.0)))
	var min_y := maxi(0, int(floorf(center.y - radius - 2.0)))
	var max_y := mini(img.get_height() - 1, int(ceilf(center.y + radius + 2.0)))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center)
			if d <= radius + 1.0:
				var a := clampf(radius + 0.55 - d, 0.0, 1.0) * col.a
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))


func _draw_ring_aa(img: Image, center: Vector2, radius: float, thickness: float, col: Color) -> void:
	var half_t := thickness * 0.5
	var min_x := maxi(0, int(floorf(center.x - radius - half_t - 2.0)))
	var max_x := mini(img.get_width() - 1, int(ceilf(center.x + radius + half_t + 2.0)))
	var min_y := maxi(0, int(floorf(center.y - radius - half_t - 2.0)))
	var max_y := mini(img.get_height() - 1, int(ceilf(center.y + radius + half_t + 2.0)))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var d := absf(Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center) - radius)
			if d <= half_t + 1.0:
				var a := clampf(half_t + 0.55 - d, 0.0, 1.0) * col.a
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))


func _draw_diamond_aa(img: Image, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var min_x := maxi(0, int(floorf(center.x - rx - 2.0)))
	var max_x := mini(img.get_width() - 1, int(ceilf(center.x + rx + 2.0)))
	var min_y := maxi(0, int(floorf(center.y - ry - 2.0)))
	var max_y := mini(img.get_height() - 1, int(ceilf(center.y + ry + 2.0)))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - center
			var norm := absf(p.x) / maxf(0.5, rx) + absf(p.y) / maxf(0.5, ry)
			var px_dist := (norm - 1.0) * minf(rx, ry) * 0.72
			if px_dist <= 1.0:
				var a := clampf(0.6 - px_dist, 0.0, 1.0) * col.a
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))


func _draw_poly_aa(img: Image, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	var min_p := pts[0]
	var max_p := pts[0]
	for p in pts:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var x0 := maxi(0, int(floorf(min_p.x - 1.0)))
	var x1 := mini(img.get_width() - 1, int(ceilf(max_p.x + 1.0)))
	var y0 := maxi(0, int(floorf(min_p.y - 1.0)))
	var y1 := mini(img.get_height() - 1, int(ceilf(max_p.y + 1.0)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cov := 0.0
			for sy: float in [0.25, 0.75]:
				for sx: float in [0.25, 0.75]:
					var sample := Vector2(float(x) + sx, float(y) + sy)
					if Geometry2D.is_point_in_polygon(sample, pts):
						cov += 0.25
			if cov > 0.0:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, col.a * cov))


func _add_dark_outline(img: Image, outline_col: Color = Color(0.04, 0.03, 0.025, 0.90)) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var copy := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			if copy.get_pixel(x, y).a > 0.25:
				continue
			var max_n := 0.0
			for oy: int in [-1, 0, 1]:
				for ox: int in [-1, 0, 1]:
					if ox == 0 and oy == 0:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx >= 0 and nx < w and ny >= 0 and ny < h:
						var weight := 1.0 if (ox == 0 or oy == 0) else 0.65
						max_n = maxf(max_n, copy.get_pixel(nx, ny).a * weight)
			if max_n > 0.12:
				_blend_px(img, x, y, Color(outline_col.r, outline_col.g, outline_col.b, outline_col.a * clampf(max_n, 0.0, 1.0)))


# =============================================================================
# 1. TOP-LEFT ARCANE CREST MEDALLION (Elden Ring Great Rune x Witcher Medallion)
# =============================================================================
func _gen_hud_crest() -> void:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var glow := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(32.0, 32.0)

	# Soft outer drop shadow + hammered octagonal shield body
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - c
			# Octagonal medieval medallion SDF
			var d_oct := maxf(maxf(absf(p.x), absf(p.y)), (absf(p.x) + absf(p.y)) * 0.72)
			var n := (_hash(x, y, 31) - 0.5) * 0.055
			# Subtle drop shadow
			if d_oct <= 28.5 and d_oct > 24.5:
				var sa := clampf(1.0 - (d_oct - 24.5) / 4.0, 0.0, 1.0) * 0.55
				img.set_pixel(x, y, Color(0.02, 0.015, 0.01, sa))
			if d_oct <= 25.0:
				var bevel := clampf(1.0 - (p.x + p.y) / 42.0, 0.0, 1.0)
				if d_oct > 22.8:
					# Outer dark forged iron edge
					var col := COL_IRON_DARK.lerp(COL_IRON_LIGHT, bevel * 0.6)
					img.set_pixel(x, y, Color(col.r + n, col.g + n, col.b + n, 1.0))
				elif d_oct > 20.0:
					# Tarnished antique-brass bezel ring
					var col := COL_BRASS_DARK.lerp(COL_BRASS_HI, bevel * 0.85)
					img.set_pixel(x, y, Color(col.r + n, col.g + n, col.b + n, 1.0))
				elif d_oct > 18.6:
					# Inner recessed iron groove
					img.set_pixel(x, y, Color(0.05, 0.045, 0.04, 1.0))
				else:
					# Deep hammered charcoal-obsidian face with radial depth
					var radial := clampf(1.0 - p.length() / 22.0, 0.0, 1.0)
					var bg := Color(0.065, 0.058, 0.052).lerp(Color(0.145, 0.130, 0.112), radial * 0.75)
					img.set_pixel(x, y, Color(clampf(bg.r + n * 0.6, 0.0, 1.0), clampf(bg.g + n * 0.6, 0.0, 1.0), clampf(bg.b + n * 0.6, 0.0, 1.0), 0.96))

	# Fine inner antique-gold ring & gothic corner filigree
	_draw_ring_aa(img, c, 15.8, 1.2, Color(0.56, 0.47, 0.30, 0.55))

	# 4 cardinal forged brass diamond rivets around bezel
	for dir: Vector2 in [Vector2(0, -22.5), Vector2(22.5, 0), Vector2(0, 22.5), Vector2(-22.5, 0)]:
		_draw_diamond_aa(img, c + dir, 4.4, 4.4, COL_IRON_DARK)
		_draw_diamond_aa(img, c + dir, 3.3, 3.3, COL_BRASS_MID)
		_draw_diamond_aa(img, c + dir + Vector2(-0.5, -0.5), 1.6, 1.6, COL_GOLD_PALE)

	# Center ETERNAFALL Sigil: fractured Time-Loop hourglass spire + crescent arc
	var sigil_base := Color(0.76, 0.69, 0.52, 0.94)
	var sigil_hi := Color(0.94, 0.88, 0.70, 0.98)
	var sigil_glow := Color(0.74, 0.92, 0.78, 0.95)

	# Vertical spine / blade axis
	_draw_line_aa(img, c + Vector2(0, -13.5), c + Vector2(0, 13.5), 1.9, sigil_base)
	_draw_line_aa(glow, c + Vector2(0, -13.5), c + Vector2(0, 13.5), 3.0, Color(sigil_glow.r, sigil_glow.g, sigil_glow.b, 0.55))
	# Upper & lower crescent-chevron wings (Time Loop motif)
	_draw_line_aa(img, c + Vector2(-9.5, -6.5), c + Vector2(0, -12.0), 1.6, sigil_base)
	_draw_line_aa(img, c + Vector2(9.5, -6.5), c + Vector2(0, -12.0), 1.6, sigil_base)
	_draw_line_aa(img, c + Vector2(-9.5, 6.5), c + Vector2(0, 12.0), 1.6, sigil_base)
	_draw_line_aa(img, c + Vector2(9.5, 6.5), c + Vector2(0, 12.0), 1.6, sigil_base)
	# Inner crossed hourglass diamond
	_draw_line_aa(img, c + Vector2(-7.5, -5.0), c + Vector2(7.5, 5.0), 1.35, sigil_base)
	_draw_line_aa(img, c + Vector2(7.5, -5.0), c + Vector2(-7.5, 5.0), 1.35, sigil_base)
	_draw_line_aa(glow, c + Vector2(-8.0, -5.5), c + Vector2(8.0, 5.5), 2.4, Color(sigil_glow.r, sigil_glow.g, sigil_glow.b, 0.45))
	_draw_line_aa(glow, c + Vector2(8.0, -5.5), c + Vector2(-8.0, 5.5), 2.4, Color(sigil_glow.r, sigil_glow.g, sigil_glow.b, 0.45))
	# Central fractured Soul Shrine diamond gem
	_draw_diamond_aa(img, c, 5.2, 5.2, COL_IRON_DARK)
	_draw_diamond_aa(img, c, 4.0, 4.0, COL_JADE_DARK)
	_draw_diamond_aa(img, c, 2.7, 2.7, COL_JADE_MID)
	_draw_diamond_aa(img, c + Vector2(-0.5, -0.5), 1.4, 1.4, sigil_hi)

	_draw_diamond_aa(glow, c, 6.5, 6.5, Color(0.62, 0.88, 0.72, 0.55))
	_draw_diamond_aa(glow, c, 3.6, 3.6, Color(0.95, 0.90, 0.72, 0.90))
	_draw_ring_aa(glow, c, 15.8, 2.0, Color(0.84, 0.72, 0.44, 0.45))

	_save(img, OUT_DIR + "/hud_crest.png")
	_save(glow, OUT_DIR + "/hud_crest_glow.png")


# =============================================================================
# 2. WITCHER 3-STYLE CIRCULAR MINIMAP PARCHMENT & BEZEL
# =============================================================================
func _gen_minimap_parchment() -> void:
	var sz := 156
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	var r_max := sz * 0.5 - 3.0
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var d := p.length()
			if d > r_max + 0.8:
				continue
			var edge_a := clampf(r_max + 0.5 - d, 0.0, 1.0)
			var norm_r := d / r_max
			# Subtle aged dark parchment / sepia-slate cartography wash
			var grain := (_hash(x, y, 71) - 0.5) * 0.032 + (_hash(x >> 2, y >> 2, 13) - 0.5) * 0.045
			var center_col := Color(0.145, 0.130, 0.106, 0.86)
			var edge_col := Color(0.068, 0.060, 0.049, 0.93)
			var col := center_col.lerp(edge_col, norm_r * norm_r)
			# Subtle weathered concentric map rings & faint rhumb lines
			var ang := atan2(p.y, p.x)
			var rhumb := absf(sin(ang * 4.0))
			if rhumb < 0.018 and norm_r > 0.18 and norm_r < 0.92:
				col = col.lerp(COL_BRASS_DARK, 0.20)
			if absf(norm_r - 0.52) < 0.012:
				col = col.lerp(COL_BRASS_DARK, 0.24)
			img.set_pixel(x, y, Color(
				clampf(col.r + grain, 0.0, 1.0),
				clampf(col.g + grain * 0.92, 0.0, 1.0),
				clampf(col.b + grain * 0.80, 0.0, 1.0),
				col.a * edge_a
			))
	_save(img, OUT_DIR + "/minimap_parchment.png")


func _gen_minimap_bezel() -> void:
	var sz := 168
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	var r_outer := 77.5
	var r_inner := 72.0

	# Soft outer ambient shadow ring + hammered dark-iron & aged-brass circular frame
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var d := p.length()
			if d > r_outer + 3.5 or d < r_inner - 2.5:
				continue
			var n := (_hash(x, y, 53) - 0.5) * 0.05
			var bevel := clampf(0.5 - (p.x * 0.6 + p.y * 0.8) / 140.0, 0.0, 1.0)
			if d > r_outer:
				var sa := clampf(1.0 - (d - r_outer) / 3.5, 0.0, 1.0) * 0.52
				_blend_px(img, x, y, Color(0.02, 0.015, 0.01, sa))
			elif d >= r_outer - 1.5:
				var col := COL_IRON_DARK.lerp(COL_IRON_LIGHT, bevel * 0.5)
				img.set_pixel(x, y, Color(col.r + n, col.g + n, col.b + n, 1.0))
			elif d >= r_inner + 1.4:
				# Tarnished hammered bronze rim
				var col := COL_BRASS_DARK.lerp(COL_BRASS_HI, bevel * 0.85)
				img.set_pixel(x, y, Color(col.r + n, col.g + n, col.b + n, 1.0))
			elif d >= r_inner:
				# Inner dark shadow ridge
				img.set_pixel(x, y, Color(0.06, 0.05, 0.04, 0.98))
			else:
				# Soft inner vignette shadow into map
				var ia := clampf(1.0 - (r_inner - d) / 2.5, 0.0, 1.0) * 0.48
				_blend_px(img, x, y, Color(0.02, 0.015, 0.01, ia))

	# 8 subtle engraved compass ticks
	for i in range(8):
		var a := float(i) * PI * 0.25
		var dir := Vector2(cos(a), sin(a))
		var is_cardinal := (i % 2 == 0)
		var r0 := r_inner - (3.5 if is_cardinal else 1.8)
		var r1 := r_outer + (1.2 if is_cardinal else 0.0)
		_draw_line_aa(img, c + dir * r0, c + dir * r1, 1.6 if is_cardinal else 1.0, COL_BRASS_MID if is_cardinal else COL_BRASS_DARK)

	# Cardinal rivets (E, S, W)
	for pos_dir: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		var stud: Vector2 = c + pos_dir * ((r_inner + r_outer) * 0.5)
		_draw_diamond_aa(img, stud, 3.8, 3.8, COL_IRON_DARK)
		_draw_diamond_aa(img, stud, 2.6, 2.6, COL_BRASS_HI)

	# Prominent North ornate brass pointer finial at top (12 o'clock)
	var n_tip := PackedVector2Array([
		c + Vector2(0.0, -r_outer - 5.5),
		c + Vector2(6.5, -r_inner + 1.5),
		c + Vector2(0.0, -r_inner + 5.0),
		c + Vector2(-6.5, -r_inner + 1.5),
	])
	var n_inner := PackedVector2Array([
		c + Vector2(0.0, -r_outer - 3.2),
		c + Vector2(4.2, -r_inner + 1.5),
		c + Vector2(0.0, -r_inner + 3.2),
		c + Vector2(-4.2, -r_inner + 1.5),
	])
	_draw_poly_aa(img, n_tip, COL_IRON_DARK)
	_draw_poly_aa(img, n_inner, COL_BRASS_HI)
	_draw_diamond_aa(img, c + Vector2(0.0, -r_inner - 2.0), 1.8, 1.8, COL_GOLD_PALE)

	_save(img, OUT_DIR + "/minimap_bezel.png")


# =============================================================================
# 3. 9-SLICE RECESSED IRON/BRASS SLOTS & ROW HIGHLIGHT WASHES
# =============================================================================
func _gen_slot_frames() -> void:
	var sz := 36
	var normal := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var selected := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for y in range(sz):
		for x in range(sz):
			var n := (_hash(x, y, 101) - 0.5) * 0.03
			var edge := mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y))
			var corner_dist := mini(x, sz - 1 - x) + mini(y, sz - 1 - y)
			# Normal recessed iron slot
			if edge == 0:
				normal.set_pixel(x, y, Color(0.05, 0.04, 0.035, 0.92))
			elif edge == 1:
				var bc := COL_BRASS_MID if corner_dist <= 6 else Color(0.32, 0.28, 0.22, 0.85)
				normal.set_pixel(x, y, Color(bc.r + n, bc.g + n, bc.b + n, bc.a))
			elif edge == 2:
				var top_shade := 0.04 if (y == 2 or x == 2) else 0.11
				normal.set_pixel(x, y, Color(top_shade, top_shade * 0.92, top_shade * 0.82, 0.86))
			else:
				var v_grad := float(y) / float(sz)
				var base := Color(0.085, 0.076, 0.066, 0.82).lerp(Color(0.125, 0.112, 0.095, 0.84), v_grad)
				normal.set_pixel(x, y, Color(clampf(base.r + n * 0.5, 0.0, 1.0), clampf(base.g + n * 0.5, 0.0, 1.0), clampf(base.b + n * 0.5, 0.0, 1.0), base.a))

			# Selected antique-gold illuminated slot (Elden Ring style)
			if edge == 0:
				selected.set_pixel(x, y, Color(0.14, 0.11, 0.06, 0.96))
			elif edge == 1:
				var sc := COL_GOLD_PALE if corner_dist <= 6 else COL_BRASS_HI
				selected.set_pixel(x, y, Color(sc.r, sc.g, sc.b, 0.96))
			elif edge == 2:
				selected.set_pixel(x, y, Color(0.54, 0.44, 0.26, 0.72))
			else:
				var dist_e := float(edge) / 14.0
				var glow_in := clampf(1.0 - dist_e, 0.0, 1.0)
				var base := Color(0.15, 0.125, 0.085, 0.88).lerp(Color(0.32, 0.25, 0.14, 0.92), glow_in * 0.65)
				selected.set_pixel(x, y, Color(clampf(base.r + n * 0.4, 0.0, 1.0), clampf(base.g + n * 0.4, 0.0, 1.0), clampf(base.b + n * 0.4, 0.0, 1.0), base.a))

	_save(normal, OUT_DIR + "/frame_slot.png")
	_save(selected, OUT_DIR + "/frame_slot_selected.png")


func _gen_row_washes() -> void:
	var w := 256
	var h := 32
	var focus_img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hover_img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var u := float(x) / float(w - 1)
			# Smooth horizontal fade strongest on left, dissolving right (Elden Ring / SkyUI signature)
			var fade_x := clampf(1.0 - pow(u, 1.35), 0.0, 1.0)
			var fade_edge := smoothstep(0.0, 0.04, u) * clampf(1.0 - pow(u, 1.6), 0.0, 1.0)
			var is_top_bot := (y == 0 or y == h - 1)
			var is_left_bar := (x < 3 and y >= 2 and y <= h - 3)

			if is_left_bar:
				focus_img.set_pixel(x, y, Color(0.84, 0.72, 0.46, 0.94))
				hover_img.set_pixel(x, y, Color(0.64, 0.55, 0.36, 0.62))
			elif is_top_bot:
				focus_img.set_pixel(x, y, Color(0.76, 0.65, 0.42, 0.76 * fade_edge))
				hover_img.set_pixel(x, y, Color(0.58, 0.50, 0.34, 0.38 * fade_edge))
			else:
				focus_img.set_pixel(x, y, Color(0.42, 0.33, 0.18, 0.34 * fade_x))
				hover_img.set_pixel(x, y, Color(0.32, 0.26, 0.16, 0.20 * fade_x))

	_save(focus_img, OUT_DIR + "/row_focus_wash.png")
	_save(hover_img, OUT_DIR + "/row_hover_wash.png")


func _gen_currency_strip() -> void:
	var w := 176
	var h := 28
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var u := float(x) / float(w - 1)
			# Fades smoothly from left into dark smoked ink toward right (Elden Ring rune counter)
			var alpha_x := smoothstep(0.0, 0.28, u)
			if y == 0 or y == h - 1:
				var line_a := smoothstep(0.06, 0.34, u) * smoothstep(1.0, 0.96, u)
				img.set_pixel(x, y, Color(0.58, 0.49, 0.33, 0.68 * line_a))
			elif x == w - 1 and y >= 2 and y <= h - 3:
				img.set_pixel(x, y, Color(0.58, 0.49, 0.33, 0.64))
			else:
				img.set_pixel(x, y, Color(0.055, 0.048, 0.042, 0.72 * alpha_x))
	# Tiny right-side corner brass notches
	for py: int in [1, h - 2]:
		for px in range(w - 6, w - 1):
			_blend_px(img, px, py, Color(0.76, 0.65, 0.44, 0.55))
	_save(img, OUT_DIR + "/currency_strip.png")


func _gen_banner_band() -> void:
	var w := 512
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var vy := absf((float(y) + 0.5) / float(h) - 0.5) * 2.0
		for x in range(w):
			var vx := absf((float(x) + 0.5) / float(w) - 0.5) * 2.0
			var fade_x := clampf(1.0 - pow(vx, 2.2), 0.0, 1.0)
			var fade_y := clampf(1.0 - pow(vy, 2.8), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.04, 0.035, 0.03, 0.78 * fade_x * fade_y))
			if y == 5 or y == h - 6:
				var rule_a := clampf(1.0 - pow(vx, 1.7), 0.0, 1.0) * 0.78
				_blend_px(img, x, y, Color(0.76, 0.65, 0.42, rule_a))
	_save(img, OUT_DIR + "/banner_band.png")


func _gen_divider_filigree() -> void:
	var w := 256
	var h := 11
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cy := 5
	for x in range(w):
		var vx := absf((float(x) + 0.5) / float(w) - 0.5) * 2.0
		var a := clampf(1.0 - pow(vx, 1.8), 0.0, 1.0)
		img.set_pixel(x, cy, Color(0.68, 0.58, 0.39, 0.84 * a))
		if vx < 0.75:
			_blend_px(img, x, cy + 1, Color(0.05, 0.04, 0.03, 0.55 * a))
	# Central antique-gold diamond knot + twin flanking studs
	_draw_diamond_aa(img, Vector2(w * 0.5, float(cy) + 0.5), 4.6, 4.6, COL_IRON_DARK)
	_draw_diamond_aa(img, Vector2(w * 0.5, float(cy) + 0.5), 3.3, 3.3, COL_BRASS_HI)
	_draw_diamond_aa(img, Vector2(w * 0.5, float(cy) + 0.5), 1.4, 1.4, COL_GOLD_PALE)
	_draw_diamond_aa(img, Vector2(w * 0.5 - 12.0, float(cy) + 0.5), 2.0, 2.0, COL_BRASS_MID)
	_draw_diamond_aa(img, Vector2(w * 0.5 + 12.0, float(cy) + 0.5), 2.0, 2.0, COL_BRASS_MID)
	_save(img, OUT_DIR + "/divider_filigree.png")


func _gen_keycaps() -> void:
	var sz := 24
	var kb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var pad := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(12.0, 12.0)
	for y in range(sz):
		for x in range(sz):
			var edge := mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y))
			if edge == 0:
				kb.set_pixel(x, y, Color(0.04, 0.035, 0.03, 0.92))
			elif edge == 1:
				var col := COL_BRASS_MID if y < sz - 2 else COL_BRASS_DARK
				kb.set_pixel(x, y, Color(col.r, col.g, col.b, 0.88))
			else:
				var t := float(y) / float(sz)
				var bg := Color(0.14, 0.125, 0.108, 0.90).lerp(Color(0.08, 0.072, 0.062, 0.92), t)
				kb.set_pixel(x, y, bg)

			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c)
			if d <= 11.2:
				var aa := clampf(11.2 - d, 0.0, 1.0)
				if d >= 9.6:
					pad.set_pixel(x, y, Color(COL_BRASS_HI.r, COL_BRASS_HI.g, COL_BRASS_HI.b, 0.92 * aa))
				else:
					var bg := Color(0.14, 0.125, 0.105, 0.92).lerp(Color(0.07, 0.06, 0.05, 0.94), d / 10.0)
					pad.set_pixel(x, y, bg)
	_save(kb, OUT_DIR + "/keycap_iron.png")
	_save(pad, OUT_DIR + "/keycap_pad.png")


# =============================================================================
# 4. 32x32 MEDIEVAL DARK-FANTASY ICON SET
# =============================================================================
func _new_icon() -> Image:
	return Image.create(32, 32, false, Image.FORMAT_RGBA8)


func _gen_icon_sword() -> void:
	var img := _new_icon()
	# Diagonal double-edged medieval broadsword (bottom-left hilt -> top-right tip)
	var blade := PackedVector2Array([
		Vector2(27.0, 5.0), Vector2(24.0, 10.5), Vector2(12.5, 22.0),
		Vector2(10.0, 19.5), Vector2(21.5, 8.0)
	])
	var blade_hi := PackedVector2Array([
		Vector2(27.0, 5.0), Vector2(21.5, 8.0), Vector2(10.5, 19.0), Vector2(11.6, 20.4)
	])
	_draw_poly_aa(img, blade, COL_STEEL_MID)
	_draw_poly_aa(img, blade_hi, COL_STEEL_HI)
	_draw_line_aa(img, Vector2(12.2, 19.8), Vector2(23.5, 8.5), 1.0, COL_STEEL_DARK)
	# Brass crossguard
	_draw_line_aa(img, Vector2(7.0, 17.5), Vector2(14.5, 25.0), 2.8, COL_BRASS_MID)
	_draw_line_aa(img, Vector2(7.2, 17.3), Vector2(14.0, 24.1), 1.1, COL_GOLD_PALE)
	# Leather grip + pommel
	_draw_line_aa(img, Vector2(10.5, 21.5), Vector2(5.5, 26.5), 2.4, COL_LEATHER_MID)
	_draw_disc_aa(img, Vector2(5.0, 27.0), 2.4, COL_BRASS_HI)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_sword.png")


func _gen_icon_greatsword() -> void:
	var img := _new_icon()
	# Colossal thick Dragonslayer iron slab
	var blade := PackedVector2Array([
		Vector2(28.5, 3.5), Vector2(27.0, 10.0), Vector2(14.0, 23.0),
		Vector2(9.0, 18.0), Vector2(22.0, 5.0)
	])
	var edge := PackedVector2Array([
		Vector2(28.5, 3.5), Vector2(22.0, 5.0), Vector2(9.2, 17.8), Vector2(11.4, 20.0)
	])
	_draw_poly_aa(img, blade, COL_IRON_LIGHT)
	_draw_poly_aa(img, edge, COL_STEEL_HI)
	_draw_line_aa(img, Vector2(12.0, 20.0), Vector2(25.0, 7.0), 1.8, COL_IRON_DARK)
	_draw_line_aa(img, Vector2(7.5, 16.5), Vector2(15.5, 24.5), 3.4, COL_IRON_MID)
	_draw_line_aa(img, Vector2(10.5, 21.5), Vector2(4.5, 27.5), 2.8, COL_LEATHER_DARK)
	_draw_disc_aa(img, Vector2(4.2, 27.8), 2.5, COL_STEEL_MID)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_greatsword.png")


func _gen_icon_dagger() -> void:
	var img := _new_icon()
	var blade := PackedVector2Array([
		Vector2(24.5, 7.5), Vector2(14.5, 19.5), Vector2(12.5, 17.5)
	])
	_draw_poly_aa(img, blade, COL_STEEL_HI)
	_draw_line_aa(img, Vector2(13.5, 18.5), Vector2(24.0, 8.0), 1.0, COL_STEEL_DARK)
	_draw_line_aa(img, Vector2(9.5, 16.5), Vector2(15.5, 22.5), 2.3, COL_BRASS_MID)
	_draw_line_aa(img, Vector2(12.0, 20.0), Vector2(7.5, 24.5), 2.0, COL_LEATHER_MID)
	_draw_disc_aa(img, Vector2(7.0, 25.0), 1.8, COL_BRASS_HI)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_dagger.png")


func _gen_icon_curved_blade() -> void:
	var img := _new_icon()
	# Curved saber/katana/falchion arc
	var pts := PackedVector2Array([
		Vector2(27.0, 5.0), Vector2(24.5, 11.0), Vector2(19.5, 17.0), Vector2(12.5, 22.5),
		Vector2(10.5, 20.5), Vector2(17.5, 14.8), Vector2(22.5, 9.2)
	])
	_draw_poly_aa(img, pts, COL_STEEL_HI)
	_draw_line_aa(img, Vector2(11.8, 21.5), Vector2(23.2, 10.0), 1.2, COL_STEEL_DARK)
	_draw_line_aa(img, Vector2(8.5, 18.5), Vector2(14.0, 24.0), 2.4, COL_BRASS_HI)
	_draw_line_aa(img, Vector2(10.5, 21.5), Vector2(5.5, 26.5), 2.2, COL_LEATHER_DARK)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_curved_blade.png")


func _gen_icon_axe() -> void:
	var img := _new_icon()
	# Shaft
	_draw_line_aa(img, Vector2(6.0, 26.5), Vector2(23.5, 7.5), 2.5, COL_LEATHER_MID)
	_draw_line_aa(img, Vector2(5.6, 26.2), Vector2(23.0, 7.2), 1.0, COL_BRASS_MID)
	# Twin-bearded axe head
	var head := PackedVector2Array([
		Vector2(17.0, 9.0), Vector2(23.0, 5.0), Vector2(27.5, 10.5),
		Vector2(26.5, 17.0), Vector2(20.5, 18.5), Vector2(18.0, 14.0)
	])
	var edge := PackedVector2Array([
		Vector2(23.0, 5.0), Vector2(27.5, 10.5), Vector2(26.5, 17.0),
		Vector2(24.2, 15.8), Vector2(25.0, 11.2), Vector2(21.8, 7.4)
	])
	_draw_poly_aa(img, head, COL_STEEL_DARK)
	_draw_poly_aa(img, edge, COL_STEEL_HI)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_axe.png")


func _gen_icon_mace() -> void:
	var img := _new_icon()
	_draw_line_aa(img, Vector2(6.0, 26.0), Vector2(21.0, 11.0), 2.4, COL_LEATHER_MID)
	_draw_disc_aa(img, Vector2(22.5, 9.5), 5.2, COL_STEEL_MID)
	# Flanges
	for ang: float in [0.0, 0.785, 1.57, 2.356]:
		var d := Vector2(cos(ang), sin(ang)) * 7.2
		_draw_line_aa(img, Vector2(22.5, 9.5) - d, Vector2(22.5, 9.5) + d, 2.0, COL_STEEL_HI)
	_draw_disc_aa(img, Vector2(22.5, 9.5), 3.0, COL_IRON_LIGHT)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_mace.png")


func _gen_icon_wand() -> void:
	var img := _new_icon()
	_draw_line_aa(img, Vector2(6.0, 26.0), Vector2(22.5, 9.5), 2.3, COL_LEATHER_MID)
	_draw_line_aa(img, Vector2(18.0, 14.0), Vector2(22.5, 9.5), 2.8, COL_BRASS_MID)
	_draw_diamond_aa(img, Vector2(24.5, 7.5), 4.8, 4.8, COL_SAPPHIRE_MID)
	_draw_diamond_aa(img, Vector2(24.5, 7.5), 2.6, 2.6, COL_SAPPHIRE_HI)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_wand.png")


func _gen_icon_staff() -> void:
	var img := _new_icon()
	_draw_line_aa(img, Vector2(5.5, 27.5), Vector2(22.0, 11.0), 2.4, COL_LEATHER_DARK)
	_draw_line_aa(img, Vector2(17.0, 16.0), Vector2(22.0, 11.0), 2.8, COL_BRASS_MID)
	# Crescent cradle
	_draw_ring_aa(img, Vector2(23.5, 8.5), 5.2, 1.8, COL_BRASS_HI)
	_draw_diamond_aa(img, Vector2(23.5, 8.5), 3.4, 3.4, COL_SAPPHIRE_MID)
	_draw_diamond_aa(img, Vector2(23.2, 8.2), 1.8, 1.8, COL_SAPPHIRE_HI)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_staff.png")


func _gen_icon_unarmed() -> void:
	var img := _new_icon()
	# Iron gauntlet silhouette
	var fist := PackedVector2Array([
		Vector2(9.0, 13.0), Vector2(23.0, 12.0), Vector2(24.0, 20.0),
		Vector2(20.0, 26.0), Vector2(11.0, 26.0), Vector2(8.0, 20.0)
	])
	_draw_poly_aa(img, fist, COL_STEEL_MID)
	_draw_line_aa(img, Vector2(10.0, 15.0), Vector2(22.0, 14.5), 1.8, COL_STEEL_HI)
	_draw_line_aa(img, Vector2(11.0, 22.0), Vector2(20.5, 22.0), 2.0, COL_BRASS_MID)
	_add_dark_outline(img)
	_save(img, ICON_DIR + "/icon_unarmed.png")


func _gen_icon_spells() -> void:
	# 1. Projectile (Wither Bolt — jagged star-rune)
	var p := _new_icon()
	_draw_ring_aa(p, Vector2(16, 16), 10.5, 1.2, Color(COL_BRASS_MID.r, COL_BRASS_MID.g, COL_BRASS_MID.b, 0.72))
	_draw_diamond_aa(p, Vector2(16, 16), 9.0, 3.2, COL_SAPPHIRE_MID)
	_draw_diamond_aa(p, Vector2(16, 16), 3.2, 9.0, COL_SAPPHIRE_MID)
	_draw_diamond_aa(p, Vector2(16, 16), 4.6, 4.6, COL_SAPPHIRE_HI)
	_draw_diamond_aa(p, Vector2(16, 16), 2.0, 2.0, COL_GOLD_PALE)
	_add_dark_outline(p)
	_save(p, ICON_DIR + "/icon_spell_proj.png")

	# 2. Area (Crater Nova — concentric shock rings)
	var a := _new_icon()
	_draw_ring_aa(a, Vector2(16, 16), 11.2, 1.7, COL_SAPPHIRE_MID)
	_draw_ring_aa(a, Vector2(16, 16), 6.8, 1.8, COL_SAPPHIRE_HI)
	_draw_diamond_aa(a, Vector2(16, 16), 3.6, 3.6, COL_GOLD_PALE)
	_add_dark_outline(a)
	_save(a, ICON_DIR + "/icon_spell_area.png")

	# 3. Cast / Hitscan (Soul Lance — piercing vertical beam-spear)
	var c := _new_icon()
	var spear := PackedVector2Array([Vector2(16, 3), Vector2(20, 12), Vector2(17.5, 28), Vector2(14.5, 28), Vector2(12, 12)])
	_draw_poly_aa(c, spear, COL_SAPPHIRE_MID)
	_draw_line_aa(c, Vector2(16, 4.5), Vector2(16, 27), 1.8, COL_SAPPHIRE_HI)
	_draw_line_aa(c, Vector2(9, 13), Vector2(23, 13), 1.6, COL_BRASS_HI)
	_add_dark_outline(c)
	_save(c, ICON_DIR + "/icon_spell_cast.png")

	# 4. Conjure (Wither Wisp — crescent + orbiting jade-violet spirit)
	var j := _new_icon()
	_draw_ring_aa(j, Vector2(16, 16), 9.5, 1.4, COL_BRASS_MID)
	_draw_disc_aa(j, Vector2(16, 16), 5.0, COL_JADE_MID)
	_draw_disc_aa(j, Vector2(15.5, 15.2), 2.6, COL_JADE_HI)
	_draw_disc_aa(j, Vector2(23.5, 9.5), 2.5, COL_SAPPHIRE_HI)
	_add_dark_outline(j)
	_save(j, ICON_DIR + "/icon_spell_conj.png")

	# 5. Buff (Aegis of Ash — ward shield rune)
	var b := _new_icon()
	var ward := PackedVector2Array([
		Vector2(16, 4), Vector2(25, 8.5), Vector2(23.5, 19.5), Vector2(16, 27.5), Vector2(8.5, 19.5), Vector2(7, 8.5)
	])
	_draw_poly_aa(b, ward, COL_IRON_MID)
	_draw_line_aa(b, Vector2(16, 7), Vector2(16, 24), 1.8, COL_BRASS_HI)
	_draw_line_aa(b, Vector2(10.5, 13.5), Vector2(21.5, 13.5), 1.8, COL_BRASS_HI)
	_draw_diamond_aa(b, Vector2(16, 13.5), 3.4, 3.4, COL_GOLD_PALE)
	_add_dark_outline(b)
	_save(b, ICON_DIR + "/icon_spell_buff.png")


func _gen_icon_vials_and_items() -> void:
	# Crimson Vial & Arcane Draught
	for spec in [
		{"path": ICON_DIR + "/icon_vial_crimson.png", "dark": COL_CRIMSON_DARK, "mid": COL_CRIMSON_MID, "hi": COL_CRIMSON_HI},
		{"path": ICON_DIR + "/icon_vial_arcane.png", "dark": COL_SAPPHIRE_DARK, "mid": COL_SAPPHIRE_MID, "hi": COL_SAPPHIRE_HI},
	]:
		var img := _new_icon()
		# Cork stopper + bottle neck
		_draw_line_aa(img, Vector2(16, 5.5), Vector2(16, 9.0), 4.6, COL_LEATHER_MID)
		_draw_line_aa(img, Vector2(16, 8.5), Vector2(16, 13.0), 5.6, COL_STEEL_MID)
		_draw_line_aa(img, Vector2(13.0, 9.2), Vector2(19.0, 9.2), 1.8, COL_BRASS_HI)
		# Flask bulb
		_draw_disc_aa(img, Vector2(16, 19.8), 8.2, COL_IRON_LIGHT)
		_draw_disc_aa(img, Vector2(16, 20.2), 6.9, spec["dark"])
		# Liquid fill (lower 2/3)
		for y in range(17, 28):
			for x in range(8, 25):
				if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(16.0, 20.2)) <= 6.4:
					var c_liq: Color = spec["hi"] if y < 20 else spec["mid"]
					img.set_pixel(x, y, c_liq)
		# Glass highlight gleam
		_draw_line_aa(img, Vector2(11.8, 16.5), Vector2(11.2, 21.5), 1.4, Color(0.95, 0.93, 0.88, 0.72))
		_add_dark_outline(img)
		_save(img, spec["path"])

	# Lucid Shard (faceted antique gold crystal)
	var sh := _new_icon()
	var crys := PackedVector2Array([
		Vector2(16, 4), Vector2(22.5, 13), Vector2(19.5, 26), Vector2(12.5, 26), Vector2(9.5, 13)
	])
	var facet := PackedVector2Array([Vector2(16, 4), Vector2(16, 26), Vector2(12.5, 26), Vector2(9.5, 13)])
	_draw_poly_aa(sh, crys, COL_BRASS_MID)
	_draw_poly_aa(sh, facet, COL_GOLD_PALE)
	_draw_line_aa(sh, Vector2(16, 5), Vector2(16, 25), 1.2, COL_BRASS_DARK)
	_add_dark_outline(sh)
	_save(sh, ICON_DIR + "/icon_shard_lucid.png")

	# Key / Quest item (Shrine Bell / Iron Key)
	var ky := _new_icon()
	_draw_ring_aa(ky, Vector2(11.5, 11.5), 5.2, 2.2, COL_BRASS_HI)
	_draw_line_aa(ky, Vector2(15.2, 15.2), Vector2(25.5, 25.5), 2.4, COL_BRASS_MID)
	_draw_line_aa(ky, Vector2(21.5, 21.5), Vector2(19.0, 24.5), 2.2, COL_BRASS_HI)
	_draw_line_aa(ky, Vector2(24.2, 24.2), Vector2(21.8, 27.0), 2.2, COL_BRASS_HI)
	_add_dark_outline(ky)
	_save(ky, ICON_DIR + "/icon_key.png")


func _gen_icon_armor_and_relics() -> void:
	# Relic / Shield
	var rel := _new_icon()
	var sh := PackedVector2Array([
		Vector2(16, 4.5), Vector2(25, 8.5), Vector2(23.5, 19), Vector2(16, 27.5), Vector2(8.5, 19), Vector2(7, 8.5)
	])
	var sh_in := PackedVector2Array([
		Vector2(16, 7), Vector2(22.5, 10), Vector2(21.3, 18), Vector2(16, 24.5), Vector2(10.7, 18), Vector2(9.5, 10)
	])
	_draw_poly_aa(rel, sh, COL_BRASS_MID)
	_draw_poly_aa(rel, sh_in, COL_IRON_MID)
	_draw_diamond_aa(rel, Vector2(16, 14.5), 4.0, 4.8, COL_CRIMSON_MID)
	_draw_diamond_aa(rel, Vector2(16, 14.5), 2.0, 2.4, COL_GOLD_PALE)
	_add_dark_outline(rel)
	_save(rel, ICON_DIR + "/icon_relic.png")

	# Helm
	var helm := _new_icon()
	var dome := PackedVector2Array([
		Vector2(16, 5), Vector2(23.5, 9), Vector2(25, 21), Vector2(21, 26),
		Vector2(11, 26), Vector2(7, 21), Vector2(8.5, 9)
	])
	_draw_poly_aa(helm, dome, COL_STEEL_MID)
	_draw_line_aa(helm, Vector2(16, 5.5), Vector2(16, 24.5), 1.8, COL_STEEL_HI)
	_draw_line_aa(helm, Vector2(9.5, 16.5), Vector2(22.5, 16.5), 2.2, COL_IRON_DARK)
	_draw_line_aa(helm, Vector2(16, 16.5), Vector2(16, 24.0), 1.8, COL_IRON_DARK)
	_add_dark_outline(helm)
	_save(helm, ICON_DIR + "/icon_helm.png")

	# Chest Armor
	var chest := _new_icon()
	var body := PackedVector2Array([
		Vector2(10, 6), Vector2(22, 6), Vector2(26, 11), Vector2(23, 16),
		Vector2(22, 26), Vector2(10, 26), Vector2(9, 16), Vector2(6, 11)
	])
	_draw_poly_aa(chest, body, COL_STEEL_MID)
	_draw_line_aa(chest, Vector2(16, 7), Vector2(16, 25), 1.5, COL_STEEL_HI)
	_draw_line_aa(chest, Vector2(10.5, 19.5), Vector2(21.5, 19.5), 2.0, COL_BRASS_MID)
	_add_dark_outline(chest)
	_save(chest, ICON_DIR + "/icon_armor.png")

	# Leg Greaves / Boots
	var legs := _new_icon()
	var left_l := PackedVector2Array([Vector2(9, 6), Vector2(14.5, 6), Vector2(14, 24), Vector2(7.5, 26), Vector2(7.5, 22)])
	var right_l := PackedVector2Array([Vector2(17.5, 6), Vector2(23, 6), Vector2(24.5, 22), Vector2(24.5, 26), Vector2(18, 24)])
	_draw_poly_aa(legs, left_l, COL_STEEL_MID)
	_draw_poly_aa(legs, right_l, COL_STEEL_MID)
	_draw_line_aa(legs, Vector2(9.5, 14), Vector2(14, 14), 1.8, COL_BRASS_MID)
	_draw_line_aa(legs, Vector2(18, 14), Vector2(22.5, 14), 1.8, COL_BRASS_MID)
	_add_dark_outline(legs)
	_save(legs, ICON_DIR + "/icon_greaves.png")

	# Accessory Ring
	var ring := _new_icon()
	_draw_ring_aa(ring, Vector2(16, 18), 8.0, 2.8, COL_BRASS_HI)
	_draw_diamond_aa(ring, Vector2(16, 9.2), 4.2, 4.2, COL_JADE_MID)
	_draw_diamond_aa(ring, Vector2(15.6, 8.8), 2.1, 2.1, COL_JADE_HI)
	_add_dark_outline(ring)
	_save(ring, ICON_DIR + "/icon_ring.png")


func _gen_icon_currencies_and_misc() -> void:
	# Withershard (jagged ancient moss-jade & bone rune crystal)
	var ws := _new_icon()
	var shard := PackedVector2Array([
		Vector2(16.5, 3.5), Vector2(23.0, 12.5), Vector2(20.5, 24.0),
		Vector2(15.5, 28.5), Vector2(10.5, 21.5), Vector2(9.5, 11.5)
	])
	var left_facet := PackedVector2Array([
		Vector2(16.5, 3.5), Vector2(16.0, 28.0), Vector2(10.5, 21.5), Vector2(9.5, 11.5)
	])
	_draw_poly_aa(ws, shard, COL_JADE_DARK)
	_draw_poly_aa(ws, left_facet, COL_JADE_MID)
	_draw_line_aa(ws, Vector2(16.2, 5.0), Vector2(15.8, 26.5), 1.3, COL_JADE_HI)
	_draw_diamond_aa(ws, Vector2(16.0, 14.5), 2.8, 4.2, COL_GOLD_PALE)
	_add_dark_outline(ws)
	_save(ws, ICON_DIR + "/icon_withershard.png")

	# Gold Coin (hammered antique medieval sovereign)
	var cn := _new_icon()
	_draw_disc_aa(cn, Vector2(16, 16), 10.2, COL_BRASS_DARK)
	_draw_disc_aa(cn, Vector2(16, 16), 8.6, COL_BRASS_MID)
	_draw_ring_aa(cn, Vector2(16, 16), 7.2, 1.3, COL_GOLD_PALE)
	_draw_diamond_aa(cn, Vector2(16, 16), 3.6, 4.6, COL_GOLD_PALE)
	_draw_diamond_aa(cn, Vector2(16, 16), 1.8, 2.2, COL_BRASS_DARK)
	_add_dark_outline(cn)
	_save(cn, ICON_DIR + "/icon_coin.png")

	# Quest Compass Diamond
	var q := _new_icon()
	_draw_diamond_aa(q, Vector2(16, 16), 9.5, 9.5, COL_BRASS_MID)
	_draw_diamond_aa(q, Vector2(16, 16), 6.2, 6.2, COL_IRON_DARK)
	_draw_diamond_aa(q, Vector2(16, 16), 3.6, 3.6, COL_GOLD_PALE)
	_add_dark_outline(q)
	_save(q, ICON_DIR + "/icon_quest.png")

	# Faction Heraldic Banner
	var fac := _new_icon()
	var flag := PackedVector2Array([
		Vector2(9, 5), Vector2(23, 5), Vector2(23, 21), Vector2(16, 27), Vector2(9, 21)
	])
	_draw_poly_aa(fac, flag, COL_CRIMSON_DARK)
	_draw_line_aa(fac, Vector2(7.5, 5.5), Vector2(24.5, 5.5), 2.4, COL_BRASS_HI)
	_draw_diamond_aa(fac, Vector2(16, 14), 4.0, 4.8, COL_BRASS_HI)
	_add_dark_outline(fac)
	_save(fac, ICON_DIR + "/icon_faction.png")

	# Weight / Encumbrance Icon (Medieval iron weight bell)
	var wt := _new_icon()
	_draw_ring_aa(wt, Vector2(16, 9), 3.2, 1.8, COL_STEEL_HI)
	var bell := PackedVector2Array([
		Vector2(11.5, 12), Vector2(20.5, 12), Vector2(23.5, 25), Vector2(8.5, 25)
	])
	_draw_poly_aa(wt, bell, COL_STEEL_MID)
	_draw_line_aa(wt, Vector2(12, 14), Vector2(10.5, 23.5), 1.6, COL_STEEL_HI)
	_add_dark_outline(wt)
	_save(wt, ICON_DIR + "/icon_weight.png")
