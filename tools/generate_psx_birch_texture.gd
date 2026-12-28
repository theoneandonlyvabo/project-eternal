extends SceneTree

# ETERNAFALL — Deterministic 64x64 Seamless PS1 Silver Birch Bark Texture Generator
# Outputs assets/textures/nature/psx_birch_bark.png (16-color 15-bit RGB555 CLUT, zero dither shimmer).
# Authentic papery silver-birch bark: pale warm ash-ivory horizontal peel strips with crisp irregular
# broken dark-umber lenticel dashes & subtle weathered bark crevices (zero harsh full-wrap black rings).
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/generate_psx_birch_texture.gd

const OUT_PATH := "res://assets/textures/nature/psx_birch_bark.png"
const SZ := 64

# 16-color authentic RGB555 weathered silver-birch CLUT (Limgrave parchment-ash -> dark umber fissures)
const CLUT: Array[Color] = [
	Color(0.161, 0.129, 0.129, 1.0), #  0: deep fissure core
	Color(0.226, 0.194, 0.161, 1.0), #  1: dark umber lenticel
	Color(0.290, 0.258, 0.226, 1.0), #  2: dark weathered bark patch
	Color(0.355, 0.323, 0.258, 1.0), #  3: warm brown crevice
	Color(0.419, 0.387, 0.323, 1.0), #  4: shadowed peel edge
	Color(0.484, 0.419, 0.355, 1.0), #  5: warm inner bark tan
	Color(0.516, 0.484, 0.419, 1.0), #  6: muted grey-taupe bark
	Color(0.581, 0.516, 0.452, 1.0), #  7: warm papery undertone
	Color(0.581, 0.548, 0.484, 1.0), #  8: weathered ash mid-dark
	Color(0.613, 0.581, 0.516, 1.0), #  9: weathered silver-ash
	Color(0.645, 0.613, 0.548, 1.0), # 10: papery birch midtone A
	Color(0.677, 0.645, 0.581, 1.0), # 11: papery birch midtone B
	Color(0.710, 0.677, 0.613, 1.0), # 12: pale parchment birch A
	Color(0.742, 0.710, 0.645, 1.0), # 13: pale parchment birch B
	Color(0.774, 0.742, 0.677, 1.0), # 14: sunlit ivory-birch highlight
	Color(0.806, 0.774, 0.710, 1.0), # 15: crisp pale peel highlight
]


func _initialize() -> void:
	_generate()
	quit(0)


func _hash(x: int, y: int, seed_v: int) -> float:
	var n := (posmod(x, SZ) * 374761393 + posmod(y, SZ) * 668265263 + seed_v * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _smooth_periodic(fx: float, fy: float, freq_x: int, freq_y: int, seed_v: int) -> float:
	var u := fx * float(freq_x)
	var v := fy * float(freq_y)
	var ix := int(floor(u))
	var iy := int(floor(v))
	var tx := u - float(ix)
	var ty := v - float(iy)
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var x0 := posmod(ix, freq_x)
	var x1 := posmod(ix + 1, freq_x)
	var y0 := posmod(iy, freq_y)
	var y1 := posmod(iy + 1, freq_y)
	var a := _hash(x0, y0, seed_v)
	var b := _hash(x1, y0, seed_v)
	var c := _hash(x0, y1, seed_v)
	var d := _hash(x1, y1, seed_v)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


func _nearest_clut(c: Color) -> Color:
	var best := CLUT[0]
	var best_d := INF
	for p in CLUT:
		var dr := c.r - p.r
		var dg := c.g - p.g
		var db := c.b - p.b
		var d := dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11
		if d < best_d:
			best_d = d
			best = p
	return best


func _generate() -> void:
	var buf: Array[Color] = []
	buf.resize(SZ * SZ)

	for y in range(SZ):
		var fy := float(y) / float(SZ)
		for x in range(SZ):
			var fx := float(x) / float(SZ)
			# Authentic papery birch sheet grain: elongated horizontal fibrous texture + soft mottled ash patches
			var macro_n := _smooth_periodic(fx, fy, 3, 5, 17)
			var peel_band := _smooth_periodic(fx, fy, 2, 16, 43)
			var fiber_h := _smooth_periodic(fx, fy, 6, 32, 71)
			var grain_v := _smooth_periodic(fx, fy, 16, 8, 109)
			var micro := (_hash(x, y, 97) - 0.5) * 0.045
			var warm_peel := _smooth_periodic(fx, fy, 2, 10, 131)

			var val := 0.66 + (macro_n - 0.5) * 0.14 + (peel_band - 0.5) * 0.13 + (fiber_h - 0.5) * 0.09 + (grain_v - 0.5) * 0.05 + micro
			var tan_w := smoothstep(0.62, 0.88, warm_peel) * 0.28
			var base_c := Color(val + 0.022, val + 0.005, val - 0.036, 1.0)
			var tan_c := Color(val * 0.82, val * 0.72, val * 0.58, 1.0)
			buf[y * SZ + x] = base_c.lerp(tan_c, tan_w)

	var blend_px := func(px: int, py: int, col: Color, w: float) -> void:
		var wx := posmod(px, SZ)
		var wy := posmod(py, SZ)
		var idx := wy * SZ + wx
		buf[idx] = buf[idx].lerp(col, clampf(w, 0.0, 1.0))

	# 1. Crisp papery horizontal bark peel seams (overlapping sheets with pale top edge + warm shadowed curl)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331
	for _i in range(28):
		var sx := rng.randi_range(0, SZ - 1)
		var sy := rng.randi_range(0, SZ - 1)
		var seg_len := rng.randi_range(8, 20)
		for dx in range(seg_len):
			var edge_f := sin((float(dx) + 0.5) / float(seg_len) * PI)
			var n_jag := 0.72 + _hash(sx + dx, sy, 211) * 0.28
			blend_px.call(sx + dx, sy, Color(0.80, 0.77, 0.70, 1.0), 0.34 * edge_f * n_jag)
			blend_px.call(sx + dx, sy + 1, Color(0.46, 0.41, 0.34, 1.0), 0.42 * edge_f * n_jag)

	# 2. Straight, crisp, irregular horizontal silver-birch lenticel dashes (real birch texture, zero V-shapes!)
	var lenticels: Array = [
		[ 3,  3,  9, 1, 0.82],
		[22,  5,  6, 1, 0.72],
		[41,  4, 12, 1, 0.88],
		[57,  8,  8, 1, 0.76],
		[11, 11, 11, 1, 0.86],
		[31, 13,  7, 1, 0.74],
		[48, 15,  9, 1, 0.82],
		[ 1, 18, 13, 1, 0.90],
		[24, 21,  8, 1, 0.78],
		[39, 23, 11, 1, 0.86],
		[55, 25,  7, 1, 0.75],
		[ 8, 28, 10, 1, 0.84],
		[27, 31, 14, 1, 0.90],
		[49, 34,  8, 1, 0.78],
		[ 4, 37,  7, 1, 0.76],
		[18, 39, 12, 1, 0.88],
		[36, 42,  9, 1, 0.82],
		[58, 44, 10, 1, 0.84],
		[12, 47,  8, 1, 0.78],
		[29, 50, 11, 1, 0.88],
		[46, 53, 13, 1, 0.86],
		[ 6, 56, 10, 1, 0.82],
		[22, 59,  7, 1, 0.74],
		[38, 61, 11, 1, 0.86],
	]
	for l in lenticels:
		var lx: int = int(l[0])
		var ly: int = int(l[1])
		var lw: int = int(l[2])
		var strength: float = float(l[4])
		for dx in range(lw):
			var u := (float(dx) + 0.5) / float(lw)
			var taper := clampf(sin(u * PI) * 1.35, 0.20, 1.0)
			var speck := 0.80 + _hash(lx + dx, ly, 313) * 0.25
			# Subtle pale bark ridge above the lenticel slit
			blend_px.call(lx + dx, ly - 1, Color(0.77, 0.74, 0.67, 1.0), 0.22 * taper)
			# Crisp straight horizontal dark-umber lenticel slit
			var c_dark := Color(0.22, 0.18, 0.15, 1.0).lerp(Color(0.45, 0.40, 0.33, 1.0), 1.0 - taper)
			blend_px.call(lx + dx, ly, c_dark, strength * taper * speck)
			# Soft warm shadow underside on middle third of thicker lenticels
			if lw >= 11 and u > 0.26 and u < 0.74:
				blend_px.call(lx + dx, ly + 1, Color(0.38, 0.33, 0.27, 1.0), 0.52 * taper * speck)

	# 3. Three weathered irregular dark-bark horizontal rough patches (classic silver-birch bark clefts)
	var patches: Array = [
		[15, 20, 10, 3],
		[45, 38, 12, 3],
		[ 9, 52,  9, 3],
	]
	for p in patches:
		var px0: int = int(p[0])
		var py0: int = int(p[1])
		var pw: int = int(p[2])
		var ph: int = int(p[3])
		for dy in range(ph):
			var row_trim := 2 if (dy == 0 or dy == ph - 1) else 0
			for dx in range(row_trim, pw - row_trim):
				var u := float(dx - row_trim) / float(maxi(1, pw - row_trim * 2 - 1))
				var edge_t := clampf(sin(u * PI) * 1.4, 0.25, 1.0)
				var noise_v := _hash(px0 + dx, py0 + dy, 509)
				var c_patch := Color(0.20, 0.16, 0.14, 1.0) if (dy == 1 and noise_v > 0.28) else Color(0.36, 0.31, 0.25, 1.0)
				blend_px.call(px0 + dx, py0 + dy, c_patch, 0.82 * edge_t)

	# Quantize cleanly onto 16-color RGB555 CLUT (zero baked dither!)
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	for y in range(SZ):
		for x in range(SZ):
			img.set_pixel(x, y, _nearest_clut(buf[y * SZ + x]))

	var abs_out := ProjectSettings.globalize_path(OUT_PATH)
	var err := img.save_png(abs_out)
	if err != OK:
		push_error("Failed to save birch bark texture: " + abs_out)
		quit(1)
		return
	print("OK: Generated %s (%dx%d, 16-color RGB555 seamless PS1 silver birch bark)" % [OUT_PATH, SZ, SZ])
