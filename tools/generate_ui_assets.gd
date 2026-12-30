extends SceneTree
# Generates High-Definition (HD), battle-worn Elden Ring / Dark Souls UI chrome & 64x64 icons
# into res://assets/ui/.
# Features smooth SDF anti-aliasing, subtle weathered ash/iron patina, pale desaturated war
# pigments, razor-thin tarnished bronze hairlines, and ZERO blocky pixelation or loud neon.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_assets.gd

const OUT_DIR := "res://assets/ui"
const ICON_DIR := "res://assets/ui/icons"

# Pale, Battle-Worn Ash & Tarnished Iron Palette (Elden Ring x Dark Souls)
const C_INK        := Color(0.03, 0.028, 0.026, 1.0)
const C_SOOT_DARK  := Color(0.055, 0.052, 0.048, 1.0)
const C_SOOT_MID   := Color(0.085, 0.080, 0.074, 1.0)
const C_SOOT_LIGHT := Color(0.125, 0.118, 0.108, 1.0)

const C_BRASS_DARK := Color(0.22, 0.195, 0.155, 1.0)
const C_BRASS_MID  := Color(0.42, 0.375, 0.305, 1.0)
const C_BRASS_PALE := Color(0.62, 0.56, 0.455, 1.0)
const C_BRASS_HI   := Color(0.76, 0.70, 0.58, 1.0)

const C_IRON_DARK  := Color(0.16, 0.16, 0.165, 1.0)
const C_IRON_MID   := Color(0.36, 0.365, 0.375, 1.0)
const C_IRON_LIGHT := Color(0.58, 0.585, 0.59, 1.0)
const C_STEEL_HI   := Color(0.78, 0.78, 0.76, 1.0)

const C_BONE       := Color(0.82, 0.79, 0.73, 1.0)
const C_LEATHER_DK := Color(0.18, 0.135, 0.10, 1.0)
const C_LEATHER_MD := Color(0.34, 0.26, 0.195, 1.0)
const C_LEATHER_LT := Color(0.48, 0.38, 0.29, 1.0)

const C_BLOOD_DK   := Color(0.28, 0.10, 0.095, 1.0)
const C_BLOOD_MD   := Color(0.46, 0.175, 0.165, 1.0)
const C_BLOOD_LT   := Color(0.62, 0.28, 0.26, 1.0)

const C_SLATE_DK   := Color(0.15, 0.21, 0.27, 1.0)
const C_SLATE_MD   := Color(0.26, 0.36, 0.44, 1.0)
const C_SLATE_LT   := Color(0.45, 0.56, 0.64, 1.0)

const C_SAGE_DK    := Color(0.18, 0.26, 0.21, 1.0)
const C_SAGE_MD    := Color(0.34, 0.46, 0.38, 1.0)
const C_SAGE_LT    := Color(0.56, 0.68, 0.60, 1.0)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(ICON_DIR)

	_gen_window_and_subpanel()
	_gen_slot_frames()
	_gen_tabs()
	_gen_row_washes()
	_gen_currency_strip()
	_gen_banner_band()
	_gen_divider_filigree()
	_gen_keycaps()
	_gen_hud_crest()
	_gen_minimap_parchment()
	_gen_minimap_bezel()
	_gen_all_hd_icons()

	print("Generated HD battle-worn Elden Ring / Dark Souls UI assets & 64x64 icons in %s" % OUT_DIR)
	quit(0)


# =============================================================================
# DETERMINISTIC NOISE & SMOOTH ANTI-ALIASED SDF PRIMITIVES
# =============================================================================
func _hash2(x: float, y: float) -> float:
	var h := sin(x * 127.1 + y * 311.7) * 43758.5453123
	return h - floorf(h)


func _noise2(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _hash2(ix, iy)
	var b := _hash2(ix + 1.0, iy)
	var c := _hash2(ix, iy + 1.0)
	var d := _hash2(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


func _fbm(x: float, y: float) -> float:
	var v := 0.0
	v += 0.55 * _noise2(x, y)
	v += 0.28 * _noise2(x * 2.07 + 13.7, y * 2.07 + 7.3)
	v += 0.17 * _noise2(x * 4.19 - 5.1, y * 4.19 + 19.4)
	return v


func _blend_px(img: Image, x: int, y: int, src: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height() or src.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0001:
		return
	var r := (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a
	var g := (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a
	var b := (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a
	img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), clampf(out_a, 0.0, 1.0)))


func _cov(dist: float, feather: float = 0.85) -> float:
	return clampf(0.5 - dist / maxf(feather, 0.01), 0.0, 1.0)


func _sd_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / maxf(ba.length_squared(), 0.0001), 0.0, 1.0)
	return (pa - ba * h).length()


func _sd_box(p: Vector2, center: Vector2, half_ext: Vector2) -> float:
	var q := (p - center).abs() - half_ext
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


func _sd_round_box(p: Vector2, center: Vector2, half_ext: Vector2, radius: float) -> float:
	return _sd_box(p, center, half_ext - Vector2(radius, radius)) - radius


func _sd_diamond(p: Vector2, center: Vector2, rx: float, ry: float) -> float:
	var d := (p - center).abs()
	return (d.x / maxf(rx, 0.01) + d.y / maxf(ry, 0.01) - 1.0) * minf(rx, ry) * 0.7071


func _sd_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> float:
	var e0 := b - a
	var e1 := c - b
	var e2 := a - c
	var v0 := p - a
	var v1 := p - b
	var v2 := p - c
	var pq0 := v0 - e0 * clampf(v0.dot(e0) / maxf(e0.dot(e0), 0.0001), 0.0, 1.0)
	var pq1 := v1 - e1 * clampf(v1.dot(e1) / maxf(e1.dot(e1), 0.0001), 0.0, 1.0)
	var pq2 := v2 - e2 * clampf(v2.dot(e2) / maxf(e2.dot(e2), 0.0001), 0.0, 1.0)
	var s := signf(e0.x * e2.y - e0.y * e2.x)
	var d0 := Vector2(pq0.dot(pq0), s * (v0.x * e0.y - v0.y * e0.x))
	var d1 := Vector2(pq1.dot(pq1), s * (v1.x * e1.y - v1.y * e1.x))
	var d2 := Vector2(pq2.dot(pq2), s * (v2.x * e2.y - v2.y * e2.x))
	var md := Vector2(minf(d0.x, minf(d1.x, d2.x)), minf(d0.y, minf(d1.y, d2.y)))
	return -sqrt(md.x) * signf(md.y)


func _save_hd(img: Image, path: String) -> void:
	var err := img.save_png(path)
	if err != OK:
		push_error("Failed to save %s: %d" % [path, err])


# =============================================================================
# 1. WINDOW & SUBPANEL (192x192 & 128x128 — Dark Souls / Elden Ring Worn Ash)
# =============================================================================
func _gen_window_and_subpanel() -> void:
	# Main Modal Window: 192x192, 9-slice margin 24px
	var sz := 192
	var win := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var edge_x := minf(float(x), float(sz - 1 - x))
			var edge_y := minf(float(y), float(sz - 1 - y))
			var edge := minf(edge_x, edge_y)

			# Worn stone/soot charcoal background with faint organic mottling & vignette
			var grain := _fbm(float(x) * 0.075, float(y) * 0.075) - 0.5
			var fine := (_hash2(float(x), float(y)) - 0.5) * 0.018
			var v_grad := clampf(float(y) / float(sz), 0.0, 1.0)
			var edge_vig := clampf(1.0 - (edge / 22.0), 0.0, 1.0)

			var base_l := lerpf(0.088, 0.056, v_grad) + grain * 0.028 + fine - edge_vig * 0.024
			var col := Color(base_l * 1.05, base_l * 1.00, base_l * 0.92, 0.935)

			# Subtle outer dark ink shadow (1.5px)
			if edge < 1.2:
				col = Color(0.02, 0.019, 0.018, 0.96)
			# Outer tarnished bronze hairline (at edge ~2px)
			elif absf(edge - 2.2) < 0.85:
				var wear := 0.80 + 0.35 * _fbm(float(x) * 0.18 + 4.0, float(y) * 0.18)
				var top_lit := 1.14 if (y < 6 or x < 6) else 0.78
				col = C_BRASS_MID.lerp(C_BRASS_PALE, 0.40) * (wear * top_lit)
				col.a = 0.92
			# Recessed dark channel between double lines
			elif edge < 5.2:
				col = Color(0.032, 0.030, 0.028, 0.95)
			# Fine inner etched hairline (at edge ~6px)
			elif absf(edge - 6.0) < 0.65:
				var wear2 := 0.75 + 0.40 * _fbm(float(x) * 0.22, float(y) * 0.22 + 9.0)
				col = C_BRASS_DARK.lerp(C_BRASS_MID, 0.52) * wear2
				col.a = 0.78

			# Delicate worn corner L-brackets & corner rivets inside 20px corners
			var cx := edge_x
			var cy := edge_y
			if cx < 18.0 and cy < 18.0:
				if (cx >= 5.0 and cx <= 16.0 and absf(cy - 9.5) < 0.75) or (cy >= 5.0 and cy <= 16.0 and absf(cx - 9.5) < 0.75):
					var c_col := C_BRASS_PALE * 0.86
					c_col.a = 0.68
					col = col.lerp(c_col, c_col.a)
				var d_rivet := Vector2(cx - 9.5, cy - 9.5).length()
				if d_rivet < 2.4:
					var rc := C_BRASS_HI if d_rivet < 1.1 else C_BRASS_DARK
					col = col.lerp(rc, _cov(d_rivet - 2.0, 0.7) * 0.88)

			# Subtle faded central border tick at edge midpoints
			if edge >= 1.5 and edge <= 7.0 and (absf(p.x - half) < 1.0 or absf(p.y - half) < 1.0):
				col = col.lerp(C_BRASS_PALE, 0.35)

			win.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))

	_save_hd(win, OUT_DIR + "/frame_window.png")

	# SubPanel: 128x128, 9-slice margin 14px — recessed dark charcoal with hairline iron-bronze edge
	var ssz := 128
	var sub := Image.create(ssz, ssz, false, Image.FORMAT_RGBA8)
	for y in range(ssz):
		for x in range(ssz):
			var edge := minf(minf(float(x), float(ssz - 1 - x)), minf(float(y), float(ssz - 1 - y)))
			var grain := (_fbm(float(x) * 0.09 + 7.0, float(y) * 0.09) - 0.5) * 0.020
			var top_sh := clampf(1.0 - float(y) / 14.0, 0.0, 1.0) * 0.018
			var bl := 0.056 + grain - top_sh
			var col := Color(bl * 1.04, bl * 1.00, bl * 0.94, 0.86)

			if edge < 1.0:
				col = Color(0.02, 0.019, 0.018, 0.90)
			elif absf(edge - 1.6) < 0.70:
				var wear := 0.78 + 0.35 * _fbm(float(x) * 0.24, float(y) * 0.24)
				col = C_BRASS_DARK.lerp(C_BRASS_MID, 0.45) * wear
				col.a = 0.72

			sub.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))

	_save_hd(sub, OUT_DIR + "/frame_subpanel.png")


# =============================================================================
# 2. RECESSED EQUIPMENT SLOTS (96x96 — Normal & Worn Ochre-Rust Selected)
# =============================================================================
func _gen_slot_frames() -> void:
	var sz := 96
	var norm := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var sel := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for y in range(sz):
		for x in range(sz):
			var ex := minf(float(x), float(sz - 1 - x))
			var ey := minf(float(y), float(sz - 1 - y))
			var edge := minf(ex, ey)
			var grain := (_fbm(float(x) * 0.11, float(y) * 0.11) - 0.5) * 0.022
			var v := float(y) / float(sz)

			# Normal slot: dark smoked-iron recessed plate
			var nl := lerpf(0.068, 0.048, v) + grain
			var ncol := Color(nl * 1.04, nl * 1.00, nl * 0.94, 0.90)
			if edge < 1.0:
				ncol = Color(0.02, 0.019, 0.018, 0.96)
			elif absf(edge - 1.7) < 0.75:
				var top_lit := 0.82 if (y < 4 or x < 4) else 1.10
				ncol = C_BRASS_DARK.lerp(C_BRASS_MID, 0.45) * top_lit
				ncol.a = 0.76
			elif ex < 8.0 and ey < 8.0 and absf(edge - 4.0) < 0.65:
				ncol = ncol.lerp(C_BRASS_MID, 0.45)
			norm.set_pixel(x, y, ncol)

			# Selected slot: Dark Souls 1/3 restrained worn rust-bronze frame + warm smoky edge wash
			var inner_glow := clampf(1.0 - edge / 14.0, 0.0, 1.0)
			var scol := Color(0.11 + inner_glow * 0.09 + grain, 0.09 + inner_glow * 0.055 + grain, 0.068 + inner_glow * 0.025 + grain, 0.94)
			if edge < 1.0:
				scol = Color(0.02, 0.018, 0.016, 0.98)
			elif absf(edge - 1.8) < 0.95:
				var wear := 0.86 + 0.25 * _fbm(float(x) * 0.2, float(y) * 0.2)
				scol = Color(0.64, 0.50, 0.32, 0.96) * wear
			elif absf(edge - 4.2) < 0.65:
				scol = Color(0.42, 0.34, 0.23, 0.72)
			sel.set_pixel(x, y, Color(clampf(scol.r, 0.0, 1.0), clampf(scol.g, 0.0, 1.0), clampf(scol.b, 0.0, 1.0), clampf(scol.a, 0.0, 1.0)))

	_save_hd(norm, OUT_DIR + "/frame_slot.png")
	_save_hd(sel, OUT_DIR + "/frame_slot_selected.png")


# =============================================================================
# 3. MINIMALIST DARK SOULS / ELDEN RING TABS (160x56)
# =============================================================================
func _gen_tabs() -> void:
	var w := 160
	var h := 56
	var active := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var idle := Image.create(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var vy := float(y) / float(h - 1)
		for x in range(w):
			var ex := minf(float(x), float(w - 1 - x))
			var ey := minf(float(y), float(h - 1 - y))
			var edge := minf(ex, ey)
			var grain := (_fbm(float(x) * 0.09, float(y) * 0.09) - 0.5) * 0.018

			# Active tab: subtle warm ash-bronze tint + pale antique-brass bottom highlight line
			var al := lerpf(0.115, 0.078, vy) + grain
			var acol := Color(al * 1.18, al * 1.05, al * 0.88, 0.94)
			if y >= h - 3:
				var hfade := clampf(ex / 18.0, 0.25, 1.0)
				acol = C_BRASS_PALE.lerp(C_BRASS_HI, 0.45) * hfade
				acol.a = 0.94
			elif edge < 1.0:
				acol = Color(0.025, 0.022, 0.020, 0.92)
			elif absf(edge - 1.6) < 0.70:
				acol = C_BRASS_MID.lerp(C_BRASS_PALE, 0.35)
				acol.a = 0.80
			active.set_pixel(x, y, Color(clampf(acol.r, 0.0, 1.0), clampf(acol.g, 0.0, 1.0), clampf(acol.b, 0.0, 1.0), clampf(acol.a, 0.0, 1.0)))

			# Idle tab: quiet dark slate-charcoal
			var il := lerpf(0.068, 0.052, vy) + grain
			var icol := Color(il * 1.04, il * 1.00, il * 0.95, 0.80)
			if edge < 1.0:
				icol = Color(0.02, 0.019, 0.018, 0.82)
			elif absf(edge - 1.5) < 0.65:
				icol = C_BRASS_DARK.lerp(C_IRON_MID, 0.40)
				icol.a = 0.58
			idle.set_pixel(x, y, Color(clampf(icol.r, 0.0, 1.0), clampf(icol.g, 0.0, 1.0), clampf(icol.b, 0.0, 1.0), clampf(icol.a, 0.0, 1.0)))

	_save_hd(active, OUT_DIR + "/frame_tab_active.png")
	_save_hd(idle, OUT_DIR + "/frame_tab_idle.png")


# =============================================================================
# 4. SELECTION & HOVER WASHES (256x56 — Smooth Elden Ring Fading Bronze Wash)
# =============================================================================
func _gen_row_washes() -> void:
	var w := 256
	var h := 56
	var foc := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hov := Image.create(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var cy := float(y) + 0.5
		var mid_y := float(h) * 0.5
		for x in range(w):
			var cx := float(x) + 0.5
			var u := float(x) / float(w - 1)
			var fade_r := clampf(1.0 - pow(u, 1.35) * 0.78, 0.16, 1.0)
			var grain := (_fbm(float(x) * 0.10, float(y) * 0.10) - 0.5) * 0.020

			# Focused row: restrained smoked bronze-ochre gradient fading cleanly rightward
			var fcol := Color(0.24 + grain, 0.19 + grain, 0.13 + grain, 0.62 * fade_r)
			# Crisp left tarnished-brass vertical accent bar
			if x >= 1 and x <= 3 and y >= 4 and y <= h - 5:
				fcol = Color(0.68, 0.59, 0.44, 0.90)
			# Razor-thin top & bottom antique bronze hairlines fading right
			elif (absf(cy - 1.5) < 0.75 or absf(cy - (float(h) - 1.5)) < 0.75) and x >= 1:
				var line_a := clampf(1.0 - u * 0.85, 0.12, 0.88)
				fcol = Color(0.60, 0.52, 0.39, line_a)

			# Subtle etched pale-bone diamond pointer at x = 13
			var d_dia := _sd_diamond(Vector2(cx, cy), Vector2(13.0, mid_y), 4.6, 4.6)
			var c_dia := _cov(d_dia, 0.85)
			if c_dia > 0.0:
				var d_in := _sd_diamond(Vector2(cx, cy), Vector2(13.0, mid_y), 2.2, 2.2)
				var p_col := C_BONE if d_in < 0.0 else C_BRASS_PALE
				fcol = fcol.lerp(p_col, c_dia * 0.94)
				fcol.a = maxf(fcol.a, c_dia * 0.94)
			foc.set_pixel(x, y, Color(clampf(fcol.r, 0.0, 1.0), clampf(fcol.g, 0.0, 1.0), clampf(fcol.b, 0.0, 1.0), clampf(fcol.a, 0.0, 1.0)))

			# Hover row: quiet ash-bronze mist
			var hcol := Color(0.16 + grain, 0.145 + grain, 0.12 + grain, 0.42 * fade_r)
			if absf(cy - 1.5) < 0.70 or absf(cy - (float(h) - 1.5)) < 0.70:
				hcol = Color(0.46, 0.41, 0.33, 0.48 * fade_r)
			hov.set_pixel(x, y, Color(clampf(hcol.r, 0.0, 1.0), clampf(hcol.g, 0.0, 1.0), clampf(hcol.b, 0.0, 1.0), clampf(hcol.a, 0.0, 1.0)))

	_save_hd(foc, OUT_DIR + "/row_focus_wash.png")
	_save_hd(hov, OUT_DIR + "/row_hover_wash.png")


# =============================================================================
# 5. CURRENCY STRIP & ATMOSPHERIC BANNER BAND & FILIGREE DIVIDER
# =============================================================================
func _gen_currency_strip() -> void:
	var w := 256
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var vy := float(y) / float(h - 1)
		for x in range(w):
			var ex := minf(float(x), float(w - 1 - x))
			var ey := minf(float(y), float(h - 1 - y))
			var edge := minf(ex, ey)
			var grain := (_fbm(float(x) * 0.09, float(y) * 0.09) - 0.5) * 0.018
			var bl := lerpf(0.068, 0.045, vy) + grain
			var col := Color(bl * 1.04, bl * 1.00, bl * 0.94, 0.85)
			if edge < 1.0:
				col = Color(0.02, 0.019, 0.018, 0.90)
			elif absf(edge - 1.6) < 0.70:
				col = C_BRASS_DARK.lerp(C_BRASS_MID, 0.58)
				col.a = 0.78
			elif ex < 9.0 and ey < 9.0 and Vector2(ex - 5.5, ey - 5.5).length() < 1.5:
				col = col.lerp(C_BRASS_PALE, 0.65)
			img.set_pixel(x, y, col)
	_save_hd(img, OUT_DIR + "/currency_strip.png")


func _gen_banner_band() -> void:
	var w := 512
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var ny := absf((float(y) + 0.5) / float(h) - 0.5) * 2.0 # 0 at center, 1 at edge
		var v_alpha := smoothstep(1.0, 0.22, ny)
		for x in range(w):
			var nx := absf((float(x) + 0.5) / float(w) - 0.5) * 2.0
			var h_alpha := smoothstep(1.0, 0.72, nx)
			var grain := (_fbm(float(x) * 0.06, float(y) * 0.06) - 0.5) * 0.016
			var a := v_alpha * h_alpha * 0.84
			var col := Color(0.045 + grain, 0.042 + grain, 0.038 + grain, a)

			# Hairline tarnished antique-bronze rules near top & bottom fading gracefully toward ends
			var rule_fade := smoothstep(1.0, 0.45, nx)
			var d_rule := minf(absf(float(y) - 10.5), absf(float(y) - float(h - 11.5)))
			if d_rule < 1.1:
				var ra := (1.0 - d_rule / 1.1) * rule_fade * 0.72
				col = col.lerp(C_BRASS_PALE, ra)
				col.a = maxf(col.a, ra)
			img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))
	_save_hd(img, OUT_DIR + "/banner_band.png")


func _gen_divider_filigree() -> void:
	var w := 512
	var h := 20
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var mid_x := float(w) * 0.5
	var mid_y := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var nx := absf((p.x - mid_x) / mid_x)
			var fade := smoothstep(1.0, 0.14, nx)
			var col := Color(0.0, 0.0, 0.0, 0.0)

			# Razor-thin tapering main rule
			var dy := absf(p.y - mid_y)
			var half_t := lerpf(0.95, 0.35, nx)
			if dy < half_t + 0.7 and absf(p.x - mid_x) > 7.0:
				var c := _cov(dy - half_t, 0.7) * fade
				col = Color(C_BRASS_PALE.r, C_BRASS_PALE.g, C_BRASS_PALE.b, c * 0.78)

			# Central etched hollow diamond
			var d_out := _sd_diamond(p, Vector2(mid_x, mid_y), 6.5, 6.5)
			var d_in := _sd_diamond(p, Vector2(mid_x, mid_y), 3.6, 3.6)
			var ring_c := _cov(maxf(d_out, -d_in), 0.75)
			if ring_c > 0.0:
				col = Color(C_BRASS_HI.r, C_BRASS_HI.g, C_BRASS_HI.b, maxf(col.a, ring_c * 0.90))
			var core_c := _cov(Vector2(p.x - mid_x, p.y - mid_y).length() - 1.5, 0.65)
			if core_c > 0.0:
				col = Color(C_BONE.r, C_BONE.g, C_BONE.b, maxf(col.a, core_c * 0.85))

			# Flanking pinpoint studs
			for fx: float in [mid_x - 16.0, mid_x + 16.0]:
				var sc := _cov(Vector2(p.x - fx, p.y - mid_y).length() - 1.6, 0.7)
				if sc > 0.0:
					col = Color(C_BRASS_PALE.r, C_BRASS_PALE.g, C_BRASS_PALE.b, maxf(col.a, sc * 0.78))

			img.set_pixel(x, y, col)
	_save_hd(img, OUT_DIR + "/divider_filigree.png")


# =============================================================================
# 6. HD KEYCAPS (64x64 — Dark Forged Iron Square & Gamepad Disc)
# =============================================================================
func _gen_keycaps() -> void:
	var sz := 64
	var kb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var pad := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(32.0, 32.0)

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d_box := _sd_round_box(p, center, Vector2(28.0, 28.0), 5.0)
			var c_box := _cov(d_box, 0.9)
			if c_box > 0.0:
				var col := C_SOOT_MID.lerp(C_SOOT_DARK, float(y) / float(sz))
				col.a = 0.92 * c_box
				if d_box > -3.2:
					var tl := (p.x - 32.0) + (p.y - 32.0) < 0.0
					var rim := C_BRASS_MID.lerp(C_IRON_LIGHT, 0.35) if tl else C_BRASS_DARK
					col = col.lerp(rim, _cov(absf(d_box + 1.8) - 1.0, 0.85) * 0.85)
				kb.set_pixel(x, y, col)

			var d_circ := (p - center).length() - 27.5
			var c_circ := _cov(d_circ, 0.9)
			if c_circ > 0.0:
				var pcol := C_SOOT_MID.lerp(C_SOOT_DARK, float(y) / float(sz))
				pcol.a = 0.92 * c_circ
				if d_circ > -3.6:
					var tl2 := (p.x - 32.0) + (p.y - 32.0) < 0.0
					var rim2 := C_BRASS_PALE if tl2 else C_BRASS_DARK
					pcol = pcol.lerp(rim2, _cov(absf(d_circ + 1.8) - 1.1, 0.85) * 0.88)
				pad.set_pixel(x, y, pcol)

	_save_hd(kb, OUT_DIR + "/keycap_iron.png")
	_save_hd(pad, OUT_DIR + "/keycap_pad.png")


# =============================================================================
# 7. HD BATTLE-WORN OCTAGONAL ARCANE CREST MEDALLION (192x192)
# =============================================================================
func _gen_hud_crest() -> void:
	var sz := 192
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var glow := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(96.0, 96.0)

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var rel := p - c
			var dx := absf(rel.x)
			var dy := absf(rel.y)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.70710678)
			var tl_f := clampf(0.5 - (rel.x + rel.y) / 190.0, 0.0, 1.0)
			var wear := 0.86 + 0.22 * _fbm(p.x * 0.09, p.y * 0.09)

			var outer_cov := _cov(oct - 86.0, 1.1)
			if outer_cov <= 0.0:
				continue

			var col: Color
			if oct > 83.2:
				col = Color(0.025, 0.023, 0.022, outer_cov)
			elif oct > 75.5:
				# Smooth forged weathered iron-bronze bevel
				var bevel_t := clampf((oct - 75.5) / 7.7, 0.0, 1.0)
				var rim_hi := C_BRASS_PALE.lerp(C_IRON_LIGHT, 0.20)
				var rim := C_BRASS_DARK.lerp(rim_hi, clampf(tl_f * 0.82 + (1.0 - absf(bevel_t - 0.45) * 1.4) * 0.22, 0.0, 1.0))
				col = rim * wear
				col.a = outer_cov
			elif oct > 70.5:
				# Recessed dark engraved groove
				col = C_SOOT_DARK * wear
				col.a = outer_cov
			elif oct > 68.0:
				# Fine inner tarnished brass fillet
				col = C_BRASS_DARK.lerp(C_BRASS_MID, tl_f) * wear
				col.a = outer_cov
			else:
				# Dark weathered obsidian-ash enamel face with subtle radial vignette
				var vig := clampf(oct / 67.5, 0.0, 1.0)
				var face := lerpf(0.095, 0.048, vig * vig) + (_fbm(p.x * 0.12, p.y * 0.12) - 0.5) * 0.022
				col = Color(face * 1.04, face * 1.00, face * 0.94, 0.96)

			# Cardinal antique bronze pin studs on rim
			for pt: Vector2 in [Vector2(96.0, 16.5), Vector2(96.0, 175.5), Vector2(16.5, 96.0), Vector2(175.5, 96.0)]:
				var dc := (p - pt).length()
				if dc < 4.5:
					var sc := _cov(dc - 3.6, 0.8)
					var scol := C_BRASS_HI if dc < 1.8 else C_BRASS_DARK
					col = col.lerp(scol, sc * 0.92)

			# Etched geometric ETERNAFALL Hourglass-Spire sigil inside
			var d_sig := 999.0
			d_sig = minf(d_sig, _sd_segment(p, Vector2(96.0, 40.0), Vector2(96.0, 152.0)) - 2.0)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(68.0, 62.0), Vector2(96.0, 44.0)) - 1.8)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(124.0, 62.0), Vector2(96.0, 44.0)) - 1.8)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(68.0, 130.0), Vector2(96.0, 148.0)) - 1.8)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(124.0, 130.0), Vector2(96.0, 148.0)) - 1.8)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(72.0, 66.0), Vector2(120.0, 126.0)) - 1.5)
			d_sig = minf(d_sig, _sd_segment(p, Vector2(120.0, 66.0), Vector2(72.0, 126.0)) - 1.5)
			d_sig = minf(d_sig, absf((p - c).length() - 32.0) - 1.1)

			var sig_c := _cov(d_sig, 0.95)
			if sig_c > 0.0:
				var sig_col := C_BRASS_PALE.lerp(C_BONE, 0.25) * (0.90 if p.y < 96.0 else 0.72)
				col = col.lerp(sig_col, sig_c * 0.90)
				glow.set_pixel(x, y, Color(C_BRASS_HI.r, C_BRASS_HI.g, C_BRASS_HI.b, sig_c * 0.72))

			# Central pale oxidized-verdigris stone diamond inlay
			var d_gem := _sd_diamond(p, c, 15.5, 19.5)
			var gem_c := _cov(d_gem, 0.95)
			if gem_c > 0.0:
				var gcol: Color
				if d_gem > -2.4:
					gcol = C_BRASS_MID
				else:
					var facet := 0.80 if (rel.x < 0.0 and rel.y < 0.0) else (0.52 if rel.y < 0.0 else 0.30)
					gcol = C_SAGE_DK.lerp(C_SAGE_LT, facet)
				col = col.lerp(gcol, gem_c)
				if d_gem < -2.5:
					glow.set_pixel(x, y, Color(C_SAGE_LT.r, C_SAGE_LT.g, C_SAGE_LT.b, gem_c * 0.75))

			img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))

	_save_hd(img, OUT_DIR + "/hud_crest.png")
	_save_hd(glow, OUT_DIR + "/hud_crest_glow.png")


# =============================================================================
# 8. HD BATTLE-WORN CIRCULAR MINIMAP DISC (256x256) & BEZEL (288x288)
# =============================================================================
func _gen_minimap_parchment() -> void:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(128.0, 128.0)
	var r_max := 125.0

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var rel := p - c
			var d := rel.length()
			var cov := _cov(d - r_max, 1.0)
			if cov <= 0.0:
				continue

			var rn := clampf(d / r_max, 0.0, 1.0)
			var grain := (_fbm(p.x * 0.055, p.y * 0.055) - 0.5) * 0.028
			var fine := (_hash2(p.x, p.y) - 0.5) * 0.014
			var l := lerpf(0.105, 0.058, rn * rn) + grain + fine
			var col := Color(l * 1.06, l * 1.00, l * 0.91, 0.88 * cov)

			# Delicate antique compass rings (1px anti-aliased)
			var r1 := _cov(absf(d - 64.0) - 0.55, 0.65)
			var r2 := _cov(absf(d - 104.0) - 0.45, 0.65)
			var ring_a := maxf(r1 * 0.34, r2 * 0.24)
			if ring_a > 0.0:
				col = col.lerp(C_BRASS_MID, ring_a)

			# Subtle compass crosshairs (faded near center & rim)
			if d > 18.0 and d < 114.0:
				var axis_d := minf(absf(rel.x), absf(rel.y))
				var diag_d := minf(absf(rel.x - rel.y), absf(rel.x + rel.y)) * 0.7071
				var c_ax := _cov(axis_d - 0.45, 0.65) * 0.28
				var c_dg := _cov(diag_d - 0.40, 0.65) * 0.14
				var ca := maxf(c_ax, c_dg)
				if ca > 0.0:
					col = col.lerp(C_BRASS_MID, ca)

			img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))
	_save_hd(img, OUT_DIR + "/minimap_parchment.png")


func _gen_minimap_bezel() -> void:
	var sz := 288
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(144.0, 144.0)
	var r_out := 136.5
	var r_in := 127.0

	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var rel := p - c
			var d := rel.length()
			var col := Color(0.0, 0.0, 0.0, 0.0)

			# Slim forged iron-bronze ring with smooth directional metal shading
			var d_ring := maxf(d - r_out, r_in - d)
			var ring_cov := _cov(d_ring, 0.95)
			if ring_cov > 0.0:
				var tl_f := clampf(0.5 - (rel.x + rel.y) / 310.0, 0.0, 1.0)
				var wear := 0.84 + 0.24 * _fbm(p.x * 0.09, p.y * 0.09)
				var mid_r := (r_out + r_in) * 0.5
				var ridge := clampf(1.0 - absf(d - mid_r) / 4.2, 0.0, 1.0)
				if d > r_out - 1.2 or d < r_in + 1.2:
					col = Color(0.03, 0.028, 0.025, ring_cov * 0.94)
				else:
					var metal := C_BRASS_DARK.lerp(C_BRASS_PALE, clampf(tl_f * 0.72 + ridge * 0.34, 0.0, 1.0))
					col = metal * wear
					col.a = ring_cov

			# 36 delicate engraved compass ticks along inner rim
			if d >= r_in - 4.0 and d <= r_in + 2.5:
				var ang := atan2(rel.y, rel.x)
				var step := TAU / 36.0
				var nearest := roundf(ang / step) * step
				var arc_dist := absf(ang - nearest) * d
				var is_major := (int(roundf(rad_to_deg(nearest))) % 45 == 0)
				var tick_len := 4.5 if is_major else 2.2
				if d >= r_in - tick_len:
					var tc := _cov(arc_dist - (0.75 if is_major else 0.45), 0.6)
					if tc > 0.0:
						var tcol := C_BRASS_HI if is_major else C_BRASS_MID
						col = col.lerp(tcol, tc * 0.85)
						col.a = maxf(col.a, tc * 0.85)

			# Subtle cardinal studs (East, South, West)
			for stud: Vector2 in [Vector2(144.0 + 132.0, 144.0), Vector2(144.0, 144.0 + 132.0), Vector2(144.0 - 132.0, 144.0)]:
				var sd := _sd_diamond(p, stud, 5.2, 5.2)
				var sc := _cov(sd, 0.85)
				if sc > 0.0:
					var scol := C_BRASS_HI if sd < -2.2 else C_BRASS_DARK
					col = col.lerp(scol, sc)
					col.a = maxf(col.a, sc)

			# Crisp anti-aliased etched North chevron pointer at 12 o'clock
			var d_n := _sd_triangle(p, Vector2(144.0, 1.5), Vector2(134.5, 19.0), Vector2(153.5, 19.0))
			var nc := _cov(d_n, 0.9)
			if nc > 0.0:
				var ncol := C_BRASS_DARK
				if d_n < -1.8:
					ncol = C_BONE if p.x < 144.0 else C_BRASS_PALE
				col = col.lerp(ncol, nc)
				col.a = maxf(col.a, nc)

			if col.a > 0.001:
				img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.0, 1.0)))

	_save_hd(img, OUT_DIR + "/minimap_bezel.png")


# =============================================================================
# 9. HD 64x64 ANTI-ALIASED BATTLE-WORN RPG ICONS (35 ICONS)
# =============================================================================
func _new_icon() -> Image:
	return Image.create(64, 64, false, Image.FORMAT_RGBA8)


func _paint_sdf_shape(
	img: Image,
	sdf_fn: Callable,
	fill_dark: Color,
	fill_light: Color,
	outline_col: Color = C_INK,
	outline_w: float = 0.78,
	cast_shadow: bool = true
) -> void:
	for y in range(64):
		for x in range(64):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d: float = sdf_fn.call(p)
			if d > outline_w + 2.5:
				continue
			if cast_shadow:
				var ds: float = sdf_fn.call(p - Vector2(1.4, 2.0))
				if ds < 1.4 and d > 0.0:
					var sh := _cov(ds - 0.3, 1.8) * 0.30
					_blend_px(img, x, y, Color(0.02, 0.018, 0.016, sh))

			var outer_c := _cov(d - outline_w, 0.85)
			if outer_c <= 0.0:
				continue
			var inner_c := _cov(d, 0.85) if outline_w > 0.05 else outer_c
			var lit := clampf(0.56 - ((p.x - 32.0) + (p.y - 32.0)) / 88.0, 0.0, 1.0)
			var bevel := clampf(-d / 4.8, 0.0, 1.0)
			var wear := (_fbm(p.x * 0.24, p.y * 0.24) - 0.5) * 0.09
			var body := fill_dark.lerp(fill_light, clampf(lit * 0.68 + bevel * 0.32 + wear, 0.0, 1.0))
			var final_c := outline_col.lerp(body, inner_c) if outline_w > 0.05 else body
			final_c.a = body.a * outer_c
			_blend_px(img, x, y, final_c)


func _paint_line(img: Image, a: Vector2, b: Vector2, r: float, dk: Color, lt: Color, outline_w: float = 0.72, cast_shadow: bool = true) -> void:
	_paint_sdf_shape(img, func(p: Vector2) -> float: return _sd_segment(p, a, b) - r, dk, lt, C_INK, outline_w, cast_shadow)


func _paint_circle(img: Image, center: Vector2, r: float, dk: Color, lt: Color, outline_w: float = 0.75, cast_shadow: bool = true) -> void:
	_paint_sdf_shape(img, func(p: Vector2) -> float: return (p - center).length() - r, dk, lt, C_INK, outline_w, cast_shadow)


func _paint_diamond(img: Image, center: Vector2, rx: float, ry: float, dk: Color, lt: Color, outline_w: float = 0.72, cast_shadow: bool = true) -> void:
	_paint_sdf_shape(img, func(p: Vector2) -> float: return _sd_diamond(p, center, rx, ry), dk, lt, C_INK, outline_w, cast_shadow)


func _paint_box(img: Image, center: Vector2, half_ext: Vector2, radius: float, dk: Color, lt: Color, outline_w: float = 0.75, cast_shadow: bool = true) -> void:
	_paint_sdf_shape(img, func(p: Vector2) -> float: return _sd_round_box(p, center, half_ext, radius), dk, lt, C_INK, outline_w, cast_shadow)


func _paint_tri(img: Image, a: Vector2, b: Vector2, c: Vector2, dk: Color, lt: Color, outline_w: float = 0.75, cast_shadow: bool = true) -> void:
	_paint_sdf_shape(img, func(p: Vector2) -> float: return _sd_triangle(p, a, b, c), dk, lt, C_INK, outline_w, cast_shadow)


func _paint_tapered_blade(img: Image, base_pt: Vector2, tip_pt: Vector2, base_w: float, tip_start: float, dk: Color, lt: Color) -> void:
	var dir := (tip_pt - base_pt)
	var total_len := dir.length()
	var fwd := dir / maxf(total_len, 0.001)
	var perp := Vector2(-fwd.y, fwd.x)
	for y in range(64):
		for x in range(64):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var rel := p - base_pt
			var proj := rel.dot(fwd)
			var side := rel.dot(perp)
			var t := clampf(proj / total_len, 0.0, 1.0)
			var hw := base_w * lerpf(1.0, 0.72, clampf(t / maxf(tip_start, 0.01), 0.0, 1.0))
			if t > tip_start:
				hw *= clampf(1.0 - (t - tip_start) / maxf(1.0 - tip_start, 0.01), 0.0, 1.0)
			var d := maxf(absf(side) - hw, maxf(-proj, proj - total_len))
			if d > 2.2:
				continue
			var outer_c := _cov(d - 0.72, 0.8)
			if outer_c <= 0.0:
				continue
			var inner_c := _cov(d, 0.8)
			# Faceted central blade ridge: upper-left edge catches light, lower-right falls into dark steel shade
			var facet := 0.84 if side < 0.0 else 0.30
			var ridge_hi := clampf(1.0 - absf(side) / 1.4, 0.0, 1.0) * 0.16
			var wear := (_fbm(p.x * 0.25, p.y * 0.25) - 0.5) * 0.08
			var bcol := dk.lerp(lt, clampf(facet + ridge_hi + wear, 0.0, 1.0))
			var col := C_INK.lerp(bcol, inner_c)
			col.a = outer_c
			_blend_px(img, x, y, col)


func _paint_vial(liquid_dk: Color, liquid_lt: Color, out_path: String) -> void:
	var img := _new_icon()
	# Cork & bronze collar & slender neck
	_paint_box(img, Vector2(32.0, 11.5), Vector2(4.6, 4.0), 1.2, C_LEATHER_DK, C_LEATHER_LT)
	_paint_box(img, Vector2(32.0, 16.5), Vector2(7.0, 2.0), 0.8, C_BRASS_DARK, C_BRASS_PALE)
	_paint_box(img, Vector2(32.0, 22.0), Vector2(4.4, 4.8), 0.8, C_IRON_DARK, C_IRON_LIGHT)
	# Dark smoked-glass flask body
	_paint_circle(img, Vector2(32.0, 40.5), 16.0, Color(0.11, 0.11, 0.105, 1.0), Color(0.32, 0.315, 0.30, 1.0), 0.85)
	# Worn desaturated liquid filling bottom 66%
	_paint_sdf_shape(img, func(p: Vector2) -> float:
		var dc := (p - Vector2(32.0, 40.5)).length() - 13.4
		var top_cut := 34.5 - p.y
		return maxf(dc, top_cut)
	, liquid_dk, liquid_lt, liquid_dk, 0.0, false)
	# Pale meniscus rim on liquid surface
	_paint_line(img, Vector2(21.0, 34.8), Vector2(43.0, 34.8), 0.65, liquid_lt, liquid_lt.lerp(C_BONE, 0.35), 0.0, false)
	# Curved subtle glass specular highlight (ZERO outline, ZERO shadow!)
	_paint_sdf_shape(img, func(p: Vector2) -> float:
		var c := Vector2(32.0, 40.5)
		var r := (p - c).length()
		var ang := atan2(p.y - c.y, p.x - c.x)
		var d_arc := absf(r - 11.2) - 0.85
		if ang >= -2.75 and ang <= -1.95:
			return d_arc
		return 10.0
	, Color(0.84, 0.82, 0.78, 0.36), Color(0.92, 0.90, 0.86, 0.48), C_INK, 0.0, false)
	_save_hd(img, out_path)


func _gen_all_hd_icons() -> void:
	# 1. Broadsword / Longsword (sharp pointed faceted steel blade + slender crossguard)
	var im := _new_icon()
	_paint_tapered_blade(im, Vector2(21.5, 42.5), Vector2(54.5, 9.5), 3.6, 0.78, C_IRON_DARK, C_STEEL_HI)
	_paint_line(im, Vector2(12.5, 51.5), Vector2(22.0, 42.0), 2.0, C_LEATHER_DK, C_LEATHER_LT)
	_paint_tri(im, Vector2(14.0, 33.5), Vector2(23.5, 40.5), Vector2(21.5, 43.0), C_BRASS_DARK, C_BRASS_HI)
	_paint_tri(im, Vector2(30.5, 50.0), Vector2(23.5, 40.5), Vector2(21.5, 43.0), C_BRASS_DARK, C_BRASS_PALE)
	_paint_diamond(im, Vector2(11.0, 53.0), 3.6, 3.6, C_BRASS_DARK, C_BRASS_HI)
	_save_hd(im, ICON_DIR + "/icon_sword.png")

	# 2. Colossal Dragonslayer Greatsword (massive pointed iron slab)
	im = _new_icon()
	_paint_tapered_blade(im, Vector2(20.0, 44.0), Vector2(56.0, 8.0), 7.2, 0.80, C_SOOT_LIGHT, C_IRON_LIGHT)
	_paint_line(im, Vector2(22.5, 41.5), Vector2(49.5, 14.5), 1.0, C_SOOT_DARK, C_IRON_DARK, 0.0, false)
	_paint_line(im, Vector2(9.5, 54.5), Vector2(20.5, 43.5), 2.1, C_LEATHER_DK, C_LEATHER_MD)
	_paint_line(im, Vector2(14.5, 36.0), Vector2(28.0, 49.5), 2.2, C_IRON_DARK, C_IRON_LIGHT)
	_paint_diamond(im, Vector2(8.5, 55.5), 3.4, 3.4, C_IRON_DARK, C_IRON_LIGHT)
	_save_hd(im, ICON_DIR + "/icon_greatsword.png")

	# 3. Iron Dagger (needle-sharp stiletto blade)
	im = _new_icon()
	_paint_tapered_blade(im, Vector2(25.5, 38.5), Vector2(51.0, 13.0), 3.0, 0.55, C_IRON_DARK, C_STEEL_HI)
	_paint_line(im, Vector2(16.5, 47.5), Vector2(26.0, 38.0), 1.8, C_LEATHER_DK, C_LEATHER_LT)
	_paint_line(im, Vector2(21.5, 32.5), Vector2(31.5, 42.5), 1.6, C_BRASS_DARK, C_BRASS_PALE)
	_paint_diamond(im, Vector2(15.0, 49.0), 2.8, 2.8, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_dagger.png")

	# 4. Curved Blade (Falchion / Saber / Katana)
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var c := Vector2(16.0, 12.0)
		var r := (p - c).length()
		var ang := atan2(p.y - c.y, p.x - c.x)
		var d_arc := absf(r - 36.0) - 2.6
		var in_span := ang >= 0.08 and ang <= 1.15
		if in_span:
			return d_arc
		var p0 := c + Vector2(cos(0.08), sin(0.08)) * 36.0
		var p1 := c + Vector2(cos(1.15), sin(1.15)) * 36.0
		return minf((p - p0).length(), (p - p1).length()) - 2.4
	, C_IRON_MID, C_STEEL_HI)
	_paint_line(im, Vector2(17.0, 51.0), Vector2(29.0, 44.0), 2.4, C_LEATHER_DK, C_LEATHER_LT)
	_paint_circle(im, Vector2(29.0, 44.0), 3.8, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_curved_blade.png")

	# 5. Bearded Greataxe
	im = _new_icon()
	_paint_line(im, Vector2(13.0, 52.0), Vector2(45.0, 16.0), 2.8, C_LEATHER_DK, C_LEATHER_LT)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var d1 := (p - Vector2(42.0, 22.0)).length() - 14.0
		var d2 := (p - Vector2(32.0, 31.0)).length() - 12.5
		return maxf(d1, -d2)
	, C_IRON_DARK, C_STEEL_HI)
	_paint_circle(im, Vector2(44.5, 16.5), 3.5, C_IRON_DARK, C_IRON_LIGHT)
	_save_hd(im, ICON_DIR + "/icon_axe.png")

	# 6. Flanged War Mace
	im = _new_icon()
	_paint_line(im, Vector2(14.0, 50.0), Vector2(40.0, 24.0), 2.6, C_LEATHER_DK, C_LEATHER_LT)
	_paint_diamond(im, Vector2(43.0, 21.0), 12.0, 12.0, C_IRON_DARK, C_STEEL_HI)
	_paint_circle(im, Vector2(43.0, 21.0), 7.2, C_IRON_MID, C_STEEL_HI)
	_paint_circle(im, Vector2(13.0, 51.0), 3.4, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_mace.png")

	# 7. Crater Wand
	im = _new_icon()
	_paint_line(im, Vector2(15.0, 51.0), Vector2(44.0, 22.0), 2.2, C_LEATHER_DK, C_LEATHER_LT)
	_paint_circle(im, Vector2(45.0, 21.0), 3.8, C_BRASS_DARK, C_BRASS_PALE)
	_paint_diamond(im, Vector2(48.0, 16.0), 6.2, 7.6, C_SLATE_DK, C_SLATE_LT)
	_save_hd(im, ICON_DIR + "/icon_wand.png")

	# 8. Elder Scepter / Staff
	im = _new_icon()
	_paint_line(im, Vector2(14.0, 53.0), Vector2(42.0, 24.0), 2.6, C_LEATHER_DK, C_LEATHER_LT)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		return absf((p - Vector2(45.0, 19.0)).length() - 9.0) - 2.2
	, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(45.0, 19.0), 4.8, 6.2, C_SLATE_DK, C_SLATE_LT)
	_save_hd(im, ICON_DIR + "/icon_staff.png")

	# 9. Unarmed Iron Gauntlet
	im = _new_icon()
	_paint_box(im, Vector2(32.0, 36.0), Vector2(13.0, 11.0), 4.0, C_IRON_DARK, C_IRON_LIGHT)
	for kx: float in [22.0, 28.5, 35.5, 42.0]:
		_paint_box(im, Vector2(kx, 22.0), Vector2(3.0, 6.5), 2.2, C_IRON_MID, C_STEEL_HI)
	_paint_box(im, Vector2(32.0, 48.0), Vector2(10.0, 4.0), 1.5, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_unarmed.png")

	# 10. Spell: Projectile (Wither Bolt)
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		return minf(_sd_diamond(p, Vector2(32.0, 32.0), 20.0, 7.5), _sd_diamond(p, Vector2(32.0, 32.0), 7.5, 20.0))
	, C_SLATE_DK, C_SLATE_LT)
	_paint_circle(im, Vector2(32.0, 32.0), 6.0, C_SLATE_MD, C_BONE)
	_save_hd(im, ICON_DIR + "/icon_spell_proj.png")

	# 11. Spell: Area (Crater Nova)
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 32.0)).length() - 20.0) - 2.4, C_SLATE_DK, C_SLATE_LT)
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 32.0)).length() - 12.0) - 1.8, C_BRASS_DARK, C_BRASS_PALE)
	_paint_diamond(im, Vector2(32.0, 32.0), 6.5, 6.5, C_SLATE_MD, C_BONE)
	_save_hd(im, ICON_DIR + "/icon_spell_area.png")

	# 12. Spell: Cast / Hitscan (Soul Lance)
	im = _new_icon()
	_paint_tri(im, Vector2(32.0, 8.0), Vector2(24.0, 26.0), Vector2(40.0, 26.0), C_SLATE_DK, C_BONE)
	_paint_line(im, Vector2(32.0, 24.0), Vector2(32.0, 54.0), 2.8, C_SLATE_DK, C_SLATE_LT)
	_paint_line(im, Vector2(18.0, 29.0), Vector2(46.0, 29.0), 2.0, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_spell_cast.png")

	# 13. Spell: Conjure (Wither Wisp / Lantern)
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 34.0)).length() - 16.5) - 1.8, C_BRASS_DARK, C_BRASS_PALE)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var d1 := (p - Vector2(32.0, 36.0)).length() - 9.0
		var d2 := _sd_triangle(p, Vector2(32.0, 17.0), Vector2(23.5, 35.0), Vector2(40.5, 35.0))
		return minf(d1, d2)
	, C_SAGE_DK, C_SAGE_LT)
	_paint_circle(im, Vector2(32.0, 36.0), 4.0, C_SAGE_MD, C_BONE)
	_save_hd(im, ICON_DIR + "/icon_spell_conj.png")

	# 14. Spell: Buff (Aegis of Ash)
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var top := _sd_round_box(p, Vector2(32.0, 26.0), Vector2(16.0, 14.0), 3.0)
		var bot := _sd_triangle(p, Vector2(16.0, 32.0), Vector2(48.0, 32.0), Vector2(32.0, 55.0))
		return minf(top, bot)
	, C_IRON_DARK, C_IRON_LIGHT)
	_paint_line(im, Vector2(32.0, 17.0), Vector2(32.0, 47.0), 2.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_line(im, Vector2(21.0, 30.0), Vector2(43.0, 30.0), 2.0, C_BRASS_DARK, C_BRASS_HI)
	_save_hd(im, ICON_DIR + "/icon_spell_buff.png")

	# 15 & 16. Crimson Vial & Arcane Draught (desaturated dried-blood & cold-slate liquids)
	_paint_vial(C_BLOOD_DK, C_BLOOD_LT, ICON_DIR + "/icon_vial_crimson.png")
	_paint_vial(C_SLATE_DK, C_SLATE_LT, ICON_DIR + "/icon_vial_arcane.png")

	# 17. Lucid Shard (Pale Aged-Brass Crystal)
	im = _new_icon()
	_paint_diamond(im, Vector2(32.0, 32.0), 13.0, 22.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(30.0, 29.0), 5.5, 11.0, C_BRASS_PALE, C_BONE, 0.0)
	_save_hd(im, ICON_DIR + "/icon_shard_lucid.png")

	# 18. Key / Quest Item
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(21.0, 21.0)).length() - 9.5) - 2.8, C_BRASS_DARK, C_BRASS_HI)
	_paint_line(im, Vector2(28.0, 28.0), Vector2(51.0, 51.0), 2.6, C_BRASS_DARK, C_BRASS_PALE)
	_paint_line(im, Vector2(44.0, 44.0), Vector2(39.0, 49.0), 2.2, C_BRASS_DARK, C_BRASS_PALE)
	_paint_line(im, Vector2(49.0, 49.0), Vector2(44.0, 54.0), 2.2, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_key.png")

	# 19. Relic / Kite Shield
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var top := _sd_round_box(p, Vector2(32.0, 24.0), Vector2(17.5, 13.0), 3.0)
		var bot := _sd_triangle(p, Vector2(14.5, 29.0), Vector2(49.5, 29.0), Vector2(32.0, 55.0))
		return minf(top, bot)
	, C_BRASS_DARK, C_BRASS_PALE)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var top := _sd_round_box(p, Vector2(32.0, 24.5), Vector2(13.0, 10.0), 2.0)
		var bot := _sd_triangle(p, Vector2(19.0, 29.0), Vector2(45.0, 29.0), Vector2(32.0, 49.0))
		return minf(top, bot)
	, C_BLOOD_DK, C_BLOOD_MD, C_INK, 0.8)
	_paint_diamond(im, Vector2(32.0, 29.0), 4.5, 6.0, C_IRON_MID, C_STEEL_HI, 0.8)
	_save_hd(im, ICON_DIR + "/icon_relic.png")

	# 20. Knight Helm
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var dome := (p - Vector2(32.0, 28.0)).length() - 16.5
		var jaw := _sd_round_box(p, Vector2(32.0, 39.0), Vector2(14.5, 11.0), 3.0)
		return minf(dome, jaw)
	, C_IRON_DARK, C_STEEL_HI)
	_paint_box(im, Vector2(32.0, 31.0), Vector2(12.0, 2.0), 0.5, C_INK, C_SOOT_DARK, 0.4)
	_paint_box(im, Vector2(32.0, 39.0), Vector2(2.0, 8.0), 0.5, C_INK, C_SOOT_DARK, 0.4)
	_save_hd(im, ICON_DIR + "/icon_helm.png")

	# 21. Chest Cuirass Armor
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var chest := _sd_round_box(p, Vector2(32.0, 31.0), Vector2(14.0, 17.5), 4.0)
		var sh_l := (p - Vector2(16.0, 21.0)).length() - 7.5
		var sh_r := (p - Vector2(48.0, 21.0)).length() - 7.5
		var neck := (p - Vector2(32.0, 12.0)).length() - 6.8
		return maxf(minf(chest, minf(sh_l, sh_r)), -neck)
	, C_IRON_DARK, C_STEEL_HI)
	_paint_box(im, Vector2(32.0, 38.0), Vector2(13.0, 2.5), 0.8, C_BRASS_DARK, C_BRASS_PALE)
	_save_hd(im, ICON_DIR + "/icon_armor.png")

	# 22. Iron Greaves
	im = _new_icon()
	for gx: float in [22.0, 42.0]:
		_paint_box(im, Vector2(gx, 32.0), Vector2(6.0, 17.0), 2.5, C_IRON_DARK, C_STEEL_HI)
		_paint_box(im, Vector2(gx, 27.0), Vector2(6.5, 3.0), 1.5, C_BRASS_DARK, C_BRASS_PALE)
		_paint_box(im, Vector2(gx + (2.0 if gx > 32.0 else -2.0), 49.0), Vector2(7.5, 4.0), 2.0, C_IRON_DARK, C_IRON_LIGHT)
	_save_hd(im, ICON_DIR + "/icon_greaves.png")

	# 23. Ring / Accessory
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 37.0)).length() - 14.0) - 3.6, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(32.0, 20.0), 7.5, 7.5, C_SAGE_DK, C_SAGE_LT)
	_save_hd(im, ICON_DIR + "/icon_ring.png")

	# 24. Withershard (Pale Oxidized Verdigris Faceted Crystal)
	im = _new_icon()
	_paint_diamond(im, Vector2(32.0, 32.0), 14.0, 23.0, C_SAGE_DK, C_SAGE_LT)
	_paint_tri(im, Vector2(32.0, 11.0), Vector2(21.0, 32.0), Vector2(32.0, 32.0), C_SAGE_MD, C_BONE, 0.0)
	_paint_diamond(im, Vector2(32.0, 32.0), 4.5, 8.5, C_SAGE_LT, C_BONE, 0.0)
	_save_hd(im, ICON_DIR + "/icon_withershard.png")

	# 25. Hammered Worn Coin
	im = _new_icon()
	_paint_circle(im, Vector2(32.0, 32.0), 18.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 32.0)).length() - 13.0) - 1.1, C_BRASS_DARK, C_BRASS_MID, C_BRASS_DARK, 0.0)
	_paint_diamond(im, Vector2(32.0, 32.0), 5.5, 7.5, C_BRASS_DARK, C_BONE, 0.6)
	_save_hd(im, ICON_DIR + "/icon_coin.png")

	# 26. Quest Diamond (Etched Tarnished Brass Star)
	im = _new_icon()
	_paint_diamond(im, Vector2(32.0, 32.0), 16.5, 16.5, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(32.0, 32.0), 8.5, 8.5, C_SOOT_DARK, C_SOOT_MID, 0.8)
	_paint_diamond(im, Vector2(32.0, 32.0), 4.2, 4.2, C_BRASS_PALE, C_BONE, 0.0)
	_save_hd(im, ICON_DIR + "/icon_quest.png")

	# 27. Faction Heraldic Banner
	im = _new_icon()
	_paint_line(im, Vector2(14.0, 14.0), Vector2(50.0, 14.0), 2.2, C_BRASS_DARK, C_BRASS_HI)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var top := _sd_box(p, Vector2(32.0, 29.0), Vector2(14.0, 14.0))
		var tip := _sd_triangle(p, Vector2(18.0, 42.0), Vector2(46.0, 42.0), Vector2(32.0, 55.0))
		return minf(top, tip)
	, C_BLOOD_DK, C_BLOOD_MD)
	_paint_diamond(im, Vector2(32.0, 31.0), 5.8, 7.5, C_BRASS_MID, C_BRASS_HI, 0.8)
	_save_hd(im, ICON_DIR + "/icon_faction.png")

	# 28. Iron Weight
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float: return absf((p - Vector2(32.0, 17.5)).length() - 6.0) - 2.2, C_IRON_DARK, C_IRON_LIGHT)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var half_w := lerpf(11.0, 17.5, clampf((p.y - 23.0) / 27.0, 0.0, 1.0))
		return maxf(absf(p.x - 32.0) - half_w, maxf(23.0 - p.y, p.y - 50.0))
	, C_IRON_DARK, C_STEEL_HI)
	_save_hd(im, ICON_DIR + "/icon_weight.png")

	# 29. Hound Meat / Provisions
	im = _new_icon()
	_paint_line(im, Vector2(15.0, 49.0), Vector2(34.0, 30.0), 3.2, C_IRON_MID, C_BONE)
	_paint_circle(im, Vector2(37.0, 27.0), 14.0, C_BLOOD_DK, C_BLOOD_LT)
	_paint_circle(im, Vector2(37.0, 27.0), 4.5, C_IRON_MID, C_BONE, 0.8)
	_save_hd(im, ICON_DIR + "/icon_meat.png")

	# 30. Withered Leather Hide
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var body := _sd_round_box(p, Vector2(32.0, 32.0), Vector2(14.5, 16.5), 4.0)
		var l1 := _sd_segment(p, Vector2(18.0, 16.0), Vector2(12.0, 11.0)) - 3.5
		var r1 := _sd_segment(p, Vector2(46.0, 16.0), Vector2(52.0, 11.0)) - 3.5
		var l2 := _sd_segment(p, Vector2(18.0, 48.0), Vector2(12.0, 53.0)) - 3.5
		var r2 := _sd_segment(p, Vector2(46.0, 48.0), Vector2(52.0, 53.0)) - 3.5
		return minf(body, minf(minf(l1, r1), minf(l2, r2)))
	, C_LEATHER_DK, C_LEATHER_LT)
	_save_hd(im, ICON_DIR + "/icon_leather.png")

	# 31. Wither / Spectral Essence
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var d1 := (p - Vector2(32.0, 38.0)).length() - 13.0
		var d2 := _sd_triangle(p, Vector2(32.0, 11.0), Vector2(19.5, 36.0), Vector2(44.5, 36.0))
		return minf(d1, d2)
	, C_SAGE_DK, C_SAGE_LT)
	_paint_circle(im, Vector2(32.0, 38.0), 5.5, C_SAGE_MD, C_BONE, 0.0)
	_save_hd(im, ICON_DIR + "/icon_essence.png")

	# 32. Weathered Bone Shard
	im = _new_icon()
	_paint_line(im, Vector2(17.0, 47.0), Vector2(47.0, 17.0), 4.2, C_IRON_MID, C_BONE)
	for ep: Vector2 in [Vector2(14.0, 44.0), Vector2(20.0, 50.0), Vector2(44.0, 14.0), Vector2(50.0, 20.0)]:
		_paint_circle(im, ep, 4.5, C_IRON_MID, C_BONE, 1.2)
	_save_hd(im, ICON_DIR + "/icon_bone.png")

	# 33. Forged Iron Ingot / Scrap
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var half_w := lerpf(15.0, 22.0, clampf((p.y - 24.0) / 20.0, 0.0, 1.0))
		return maxf(absf(p.x - 32.0) - half_w, maxf(24.0 - p.y, p.y - 44.0))
	, C_IRON_DARK, C_STEEL_HI)
	_paint_box(im, Vector2(32.0, 29.0), Vector2(13.5, 3.5), 1.0, C_IRON_LIGHT, C_STEEL_HI, 0.0)
	_save_hd(im, ICON_DIR + "/icon_ingot.png")

	# 34. Woven Linen / Tattered Shroud
	im = _new_icon()
	_paint_box(im, Vector2(32.0, 30.0), Vector2(16.0, 16.0), 3.0, C_IRON_MID, C_BONE)
	_paint_line(im, Vector2(21.0, 25.0), Vector2(43.0, 25.0), 1.2, C_IRON_DARK, C_IRON_MID, 0.0)
	_paint_line(im, Vector2(21.0, 35.0), Vector2(43.0, 35.0), 1.2, C_IRON_DARK, C_IRON_MID, 0.0)
	for tx: float in [20.0, 32.0, 44.0]:
		_paint_tri(im, Vector2(tx - 5.0, 44.0), Vector2(tx + 5.0, 44.0), Vector2(tx, 54.0), C_IRON_MID, C_BONE, 1.0)
	_save_hd(im, ICON_DIR + "/icon_cloth.png")

	# 35. Arcane Scroll / Tome
	im = _new_icon()
	_paint_box(im, Vector2(32.0, 32.0), Vector2(14.5, 18.0), 2.5, C_LEATHER_MD, C_BONE)
	_paint_box(im, Vector2(32.0, 14.5), Vector2(18.5, 3.5), 2.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_box(im, Vector2(32.0, 49.5), Vector2(18.5, 3.5), 2.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(32.0, 32.0), 6.0, 8.0, C_SAGE_DK, C_SAGE_LT, 0.8)
	_save_hd(im, ICON_DIR + "/icon_scroll.png")

	# 36. Footwear / Armored Leather Boots
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var shaft := _sd_round_box(p, Vector2(26.0, 29.0), Vector2(8.5, 16.5), 3.0)
		var foot := _sd_round_box(p, Vector2(36.0, 45.5), Vector2(16.0, 6.8), 3.2)
		return minf(shaft, foot)
	, C_LEATHER_DK, C_LEATHER_LT)
	_paint_box(im, Vector2(26.0, 16.5), Vector2(9.2, 3.0), 1.2, C_BRASS_DARK, C_BRASS_PALE)
	_paint_box(im, Vector2(26.0, 36.0), Vector2(8.5, 2.2), 1.0, C_IRON_DARK, C_IRON_LIGHT)
	_paint_box(im, Vector2(36.0, 51.0), Vector2(16.5, 2.0), 0.8, C_SOOT_DARK, C_IRON_MID)
	_save_hd(im, ICON_DIR + "/icon_boots.png")

	# 37. Talisman / Engraved Medallion Amulet
	im = _new_icon()
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		return absf((p - Vector2(32.0, 18.0)).length() - 10.0) - 1.6
	, C_BRASS_DARK, C_BRASS_PALE, C_INK, 0.7)
	_paint_sdf_shape(im, func(p: Vector2) -> float:
		var d_oct := maxf(maxf(absf(p.x - 32.0), absf(p.y - 37.0)), (absf(p.x - 32.0) + absf(p.y - 37.0)) * 0.7071)
		return d_oct - 15.5
	, C_BRASS_DARK, C_BRASS_HI)
	_paint_circle(im, Vector2(32.0, 37.0), 10.5, C_SOOT_DARK, C_SOOT_LIGHT, 0.9)
	_paint_diamond(im, Vector2(32.0, 37.0), 6.2, 8.2, C_SAGE_DK, C_SAGE_LT, 0.7)
	_save_hd(im, ICON_DIR + "/icon_talisman.png")

	# 38. Sworn Path Crest Emblem
	im = _new_icon()
	_paint_diamond(im, Vector2(32.0, 32.0), 21.0, 21.0, C_BRASS_DARK, C_BRASS_HI)
	_paint_diamond(im, Vector2(32.0, 32.0), 14.5, 14.5, C_SOOT_DARK, C_SOOT_MID, 0.9)
	_paint_line(im, Vector2(32.0, 14.0), Vector2(32.0, 50.0), 1.8, C_BRASS_MID, C_BONE, 0.5)
	_paint_line(im, Vector2(18.0, 32.0), Vector2(46.0, 32.0), 1.8, C_BRASS_MID, C_BONE, 0.5)
	_paint_diamond(im, Vector2(32.0, 32.0), 5.5, 7.5, C_SAGE_DK, C_SAGE_LT, 0.7)
	_save_hd(im, ICON_DIR + "/icon_path.png")

	# 39. Utility Spell (Lantern / Light Orb)
	im = _new_icon()
	_paint_circle(im, Vector2(32.0, 32.0), 18.0, C_SAGE_DK, C_BRASS_PALE, 1.0)
	_paint_circle(im, Vector2(32.0, 32.0), 11.0, C_SAGE_MD, C_BONE, 0.0)
	_paint_diamond(im, Vector2(32.0, 32.0), 5.5, 5.5, C_BONE, Color(0.96, 0.95, 0.88, 1.0), 0.0)
	_save_hd(im, ICON_DIR + "/icon_spell_util.png")
