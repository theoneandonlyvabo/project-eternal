extends SceneTree

# ETERNAFALL — Photo-Sampled PSX Nature Texture Generator (64x64 Nearest, Seamless, CLUT-Quantized)
# Samples the 7 user-supplied nature reference photographs cleanly (cropping out watermarks/vignettes),
# synthesizes 100% seamless tileable 64x64 textures, boosts PSX baked-crevice micro-contrast,
# harmonizes hues to the Elden Ring / Ghibli mythical dark-fantasy mood references, and quantizes
# with 4x4 Bayer ordered dithering onto a crisp 12..14-color PS1 palette.
#
# Run:
#   godot --headless --path . -s res://tools/generate_psx_nature_textures.gd

const SRC_DIR := "/Users/bytedance/.gemini/antigravity/brain/5bc0ff86-425a-4a21-a768-532a56ce9dcb/.user_uploaded"
const OUT_DIR := "res://assets/textures/nature"
const SHEET_OUT := "/Users/bytedance/.gemini/antigravity/brain/5bc0ff86-425a-4a21-a768-532a56ce9dcb/scratch/psx_nature_contact_sheet.png"
const TEX_SIZE := 64
const GRASS_FLAKE_SRC := "media_1798212012193_df8c85ae.jpg"

const BAYER4 := [
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0,
]

# Each spec defines:
#   file: source photo filename
#   crop: normalized Rect2(x, y, w, h) avoiding watermarks/vignettes & framing ideal feature scale
#   contrast: local contrast punch for Gouraud-lit readability without normal maps
#   sharpen: micro-crevice sharpen weight
#   shadow_tint / mid_tint / hi_tint: Elden Ring + Ghibli twilight color harmonization
#   sat: saturation multiplier
#   gain / lift: brightness calibration
#   palette_size: crisp PS1 indexed color count (12..14)
#   dither: 4x4 Bayer dither strength
const SPECS := [
	{
		"name": "grass",
		"file": "media_1798211463390_e8374c74.jpg",
		"crop": Rect2(0.04, 0.60, 0.30, 0.30), # Tighter watermark-free crop -> chunky painterly grass blades
		"flatten": 0.45,
		"pre_smooth": 0.35,
		"contrast": 1.18,
		"sharpen": 0.28,
		"shadow_tint": Color(0.11, 0.18, 0.15),
		"mid_tint": Color(0.86, 0.93, 0.70),
		"hi_tint": Color(0.98, 0.95, 0.64),
		"sat": 0.80,
		"gain": 0.90,
		"lift": -0.02,
		"palette_size": 12,
		"dither": 0.55,
		"blend_sharp": 1.20,
	},
	{
		"name": "cobblestone",
		"file": "media_1798211481593_9780c607.jpg",
		"crop": Rect2(0.08, 0.08, 0.56, 0.56), # Chunky readable Stormveil/Liurnia river cobbles
		"flatten": 0.35,
		"pre_smooth": 0.10,
		"contrast": 1.34,
		"sharpen": 0.62,
		"shadow_tint": Color(0.09, 0.12, 0.17),
		"mid_tint": Color(0.88, 0.89, 0.87),
		"hi_tint": Color(0.98, 0.94, 0.86),
		"sat": 0.76,
		"gain": 0.92,
		"lift": -0.03,
		"palette_size": 14,
		"dither": 0.52,
		"blend_sharp": 1.35,
	},
	{
		"name": "dirt",
		"file": "media_1798211635723_587c26a2.jpg",
		"crop": Rect2(0.18, 0.18, 0.60, 0.60), # Clean rich peat & ochre pebbles
		"flatten": 0.45,
		"pre_smooth": 0.15,
		"contrast": 1.28,
		"sharpen": 0.52,
		"shadow_tint": Color(0.14, 0.11, 0.13),
		"mid_tint": Color(0.94, 0.84, 0.72),
		"hi_tint": Color(1.0, 0.90, 0.74),
		"sat": 0.86,
		"gain": 1.08,
		"lift": 0.01,
		"palette_size": 14,
		"dither": 0.58,
		"blend_sharp": 1.25,
	},
	{
		"name": "sand",
		"file": "media_1798211661405_3cd5551d.jpg",
		"crop": Rect2(0.03, 0.03, 0.40, 0.40), # Watermark-free upper-left diagonal ripples
		"flatten": 0.40,
		"pre_smooth": 0.20,
		"contrast": 1.36,
		"sharpen": 0.35,
		"shadow_tint": Color(0.28, 0.25, 0.24),
		"mid_tint": Color(0.95, 0.89, 0.78),
		"hi_tint": Color(1.0, 0.96, 0.84),
		"sat": 0.82,
		"gain": 0.90,
		"lift": -0.04,
		"palette_size": 12,
		"dither": 0.74,
		"blend_sharp": 1.00,
	},
	{
		"name": "clay",
		"file": "media_1798211680882_a059b2d2.jpg",
		"crop": Rect2(0.06, 0.24, 0.84, 0.56), # Evenly-lit weathered castle plaster/clay
		"flatten": 0.58,
		"pre_smooth": 0.15,
		"contrast": 1.50,
		"sharpen": 0.62,
		"shadow_tint": Color(0.22, 0.24, 0.28),
		"mid_tint": Color(0.90, 0.89, 0.84),
		"hi_tint": Color(0.98, 0.96, 0.89),
		"sat": 0.66,
		"gain": 0.94,
		"lift": -0.02,
		"palette_size": 12,
		"dither": 0.68,
		"blend_sharp": 1.15,
	},
	{
		"name": "wood",
		"file": "media_1798211703976_63a393eb.jpg",
		"crop": Rect2(0.18, 0.06, 0.58, 0.86), # Bold ancient oak bark furrows
		"flatten": 0.40,
		"pre_smooth": 0.18,
		"contrast": 1.32,
		"sharpen": 0.48,
		"shadow_tint": Color(0.12, 0.10, 0.12),
		"mid_tint": Color(0.92, 0.82, 0.72),
		"hi_tint": Color(0.98, 0.90, 0.78),
		"sat": 0.78,
		"gain": 0.94,
		"lift": -0.02,
		"palette_size": 14,
		"dither": 0.56,
		"blend_sharp": 1.25,
	},
	{
		"name": "leaves",
		"file": "media_1798211726326_c2cce586.jpg",
		"crop": Rect2(0.14, 0.04, 0.66, 0.92), # Dense overlapping dark-shadowed veined foliage
		"flatten": 0.48,
		"pre_smooth": 0.12,
		"contrast": 1.26,
		"sharpen": 0.52,
		"shadow_tint": Color(0.07, 0.14, 0.13),
		"mid_tint": Color(0.78, 0.92, 0.68),
		"hi_tint": Color(0.92, 0.96, 0.66),
		"sat": 0.82,
		"gain": 0.96,
		"lift": -0.01,
		"palette_size": 14,
		"dither": 0.58,
		"blend_sharp": 1.25,
	},
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var generated: Array[Dictionary] = []

	for spec_v in SPECS:
		var spec: Dictionary = spec_v
		var name_id: String = str(spec["name"])
		var src_path: String = SRC_DIR + "/" + str(spec["file"])
		var src := Image.load_from_file(src_path)
		if src == null or src.is_empty():
			push_error("Failed to load source texture: " + src_path)
			quit(1)
			return
		src.convert(Image.FORMAT_RGBA8)

		# 1. Extract clean square crop avoiding watermarks & vignette
		var r: Rect2 = spec["crop"]
		var sw := src.get_width()
		var sh := src.get_height()
		var rx := int(roundf(r.position.x * float(sw)))
		var ry := int(roundf(r.position.y * float(sh)))
		var rw := int(roundf(r.size.x * float(sw)))
		var rh := int(roundf(r.size.y * float(sh)))
		var side := mini(rw, rh)
		side = mini(side, mini(sw - rx, sh - ry))
		var cropped := src.get_region(Rect2i(rx, ry, side, side))

		# 2. Downscale cleanly to 128x128 working resolution first
		cropped.resize(128, 128, Image.INTERPOLATE_LANCZOS)

		# 2B. Flatten low-frequency lighting hotspots (eliminates repeating bright/dark spots when tiled!)
		var flattened := _flatten_illumination(cropped, float(spec.get("flatten", 0.40)))

		# 3. Make 100% seamless tileable via diamond-weighted half-shift cross-blending!
		var seamless_128 := _make_seamless_tile(flattened, float(spec.get("blend_sharp", 1.25)))

		# 4. Downscale to authentic PSX 64x64 target resolution (+ optional painterly clump pre-smooth)
		seamless_128.resize(TEX_SIZE, TEX_SIZE, Image.INTERPOLATE_LANCZOS)
		var base_64 := _apply_periodic_smooth(seamless_128, float(spec.get("pre_smooth", 0.0)))

		# 5. Unsharp micro-contrast boost (bakes dark crevices/veins/furrows crisply!)
		var sharpened := _apply_periodic_unsharp(base_64, float(spec["sharpen"]))

		# 6. Harmonize colors to ETERNAFALL Elden Ring / Ghibli twilight palette
		var graded := _apply_mood_grade(sharpened, spec)

		# 7. Extract crisp 12..14-color PS1 CLUT palette & apply 4x4 Bayer ordered dithering!
		var psx_tex := _quantize_ps1_bayer(graded, int(spec["palette_size"]), float(spec["dither"]))

		var out_path := OUT_DIR + "/psx_" + name_id + ".png"
		var err := psx_tex.save_png(ProjectSettings.globalize_path(out_path))
		if err != OK:
			push_error("Failed to save " + out_path)
			quit(1)
			return
		print("OK: Generated %s (%dx%d, %d-color PS1 CLUT)" % [out_path, TEX_SIZE, TEX_SIZE, int(spec["palette_size"])])
		generated.append({"name": name_id, "img": psx_tex})

	# 8. Sample user's grass tuft photo into a crisp 64x64 RGBA8 ALPHA_SCISSOR 1-triangle vertical flake!
	var flake_tex := _generate_grass_flake(SRC_DIR + "/" + GRASS_FLAKE_SRC)
	if flake_tex == null:
		quit(1)
		return
	var flake_out := OUT_DIR + "/psx_grass_flake.png"
	if flake_tex.save_png(ProjectSettings.globalize_path(flake_out)) != OK:
		push_error("Failed to save " + flake_out)
		quit(1)
		return
	print("OK: Generated %s (%dx%d, RGBA8 ALPHA_SCISSOR 1-triangle flake)" % [flake_out, TEX_SIZE, TEX_SIZE])
	generated.append({"name": "grass_flake", "img": flake_tex, "single": true})

	_save_contact_sheet(generated)
	print("Saved visual contact sheet -> " + SHEET_OUT)
	quit(0)


func _flatten_illumination(src: Image, strength: float) -> Image:
	if strength <= 0.01:
		return src
	var w := src.get_width()
	var h := src.get_height()
	# Low-frequency illumination map via 8x8 downscale + bilinear upscale
	var low := src.duplicate() as Image
	low.resize(8, 8, Image.INTERPOLATE_BILINEAR)
	low.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var mean_r := 0.0
	var mean_g := 0.0
	var mean_b := 0.0
	for y in range(h):
		for x in range(w):
			var c := low.get_pixel(x, y)
			mean_r += c.r
			mean_g += c.g
			mean_b += c.b
	var inv := 1.0 / float(w * h)
	mean_r *= inv
	mean_g *= inv
	mean_b *= inv

	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := src.get_pixel(x, y)
			var lc := low.get_pixel(x, y)
			var r := clampf(c.r + (mean_r - lc.r) * strength, 0.0, 1.0)
			var g := clampf(c.g + (mean_g - lc.g) * strength, 0.0, 1.0)
			var b := clampf(c.b + (mean_b - lc.b) * strength, 0.0, 1.0)
			out.set_pixel(x, y, Color(r, g, b, 1.0))
	return out


func _apply_periodic_smooth(img: Image, amount: float) -> Image:
	if amount <= 0.01:
		return img
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var n := img.get_pixel(x, (y - 1 + h) % h)
			var s := img.get_pixel(x, (y + 1) % h)
			var l := img.get_pixel((x - 1 + w) % w, y)
			var r := img.get_pixel((x + 1) % w, y)
			var avg := Color((n.r + s.r + l.r + r.r) * 0.25, (n.g + s.g + l.g + r.g) * 0.25, (n.b + s.b + l.b + r.b) * 0.25)
			out.set_pixel(x, y, c.lerp(avg, amount))
	return out


func _make_seamless_tile(src: Image, blend_sharp: float = 1.25) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var half_w := w / 2
	var half_h := h / 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var dy := absf((float(y) + 0.5) / float(h) - 0.5) * 2.0
		var wy := clampf(1.0 - dy, 0.0, 1.0)
		wy = wy * wy * (3.0 - 2.0 * wy)
		for x in range(w):
			var dx := absf((float(x) + 0.5) / float(w) - 0.5) * 2.0
			var wx := clampf(1.0 - dx, 0.0, 1.0)
			wx = wx * wx * (3.0 - 2.0 * wx)

			var wa := wx * wy
			var sx := (x + half_w) % w
			var sy := (y + half_h) % h
			var dxb := absf((float(sx) + 0.5) / float(w) - 0.5) * 2.0
			var dyb := absf((float(sy) + 0.5) / float(h) - 0.5) * 2.0
			var wxb := clampf(1.0 - dxb, 0.0, 1.0)
			wxb = wxb * wxb * (3.0 - 2.0 * wxb)
			var wyb := clampf(1.0 - dyb, 0.0, 1.0)
			wyb = wyb * wyb * (3.0 - 2.0 * wyb)
			var wb := wxb * wyb

			var sum_w := maxf(0.0001, wa + wb)
			var ca := src.get_pixel(x, y)
			var cb := src.get_pixel(sx, sy)
			var fa := clampf((wa / sum_w - 0.5) * blend_sharp + 0.5, 0.0, 1.0)
			var col := cb.lerp(ca, fa)
			out.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	return out


func _apply_periodic_unsharp(img: Image, amount: float) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var n := img.get_pixel(x, (y - 1 + h) % h)
			var s := img.get_pixel(x, (y + 1) % h)
			var l := img.get_pixel((x - 1 + w) % w, y)
			var r := img.get_pixel((x + 1) % w, y)
			var avg := Color(
				(n.r + s.r + l.r + r.r) * 0.25,
				(n.g + s.g + l.g + r.g) * 0.25,
				(n.b + s.b + l.b + r.b) * 0.25
			)
			var rr := clampf(c.r + (c.r - avg.r) * amount, 0.0, 1.0)
			var gg := clampf(c.g + (c.g - avg.g) * amount, 0.0, 1.0)
			var bb := clampf(c.b + (c.b - avg.b) * amount, 0.0, 1.0)
			out.set_pixel(x, y, Color(rr, gg, bb, 1.0))
	return out


func _apply_mood_grade(img: Image, spec: Dictionary) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Compute mean luma so contrast pivot centers cleanly on the texture's actual midtone
	var mean_luma := 0.0
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			mean_luma += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	mean_luma /= float(w * h)

	var contrast: float = float(spec["contrast"])
	var sat: float = float(spec["sat"])
	var gain: float = float(spec["gain"])
	var lift: float = float(spec["lift"])
	var shadow_tint: Color = spec["shadow_tint"]
	var mid_tint: Color = spec["mid_tint"]
	var hi_tint: Color = spec["hi_tint"]

	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			# Contrast around texture mean + lift/gain
			var r := clampf((c.r - mean_luma) * contrast + mean_luma * gain + lift, 0.0, 1.0)
			var g := clampf((c.g - mean_luma) * contrast + mean_luma * gain + lift, 0.0, 1.0)
			var b := clampf((c.b - mean_luma) * contrast + mean_luma * gain + lift, 0.0, 1.0)

			var luma := clampf(r * 0.299 + g * 0.587 + b * 0.114, 0.0, 1.0)
			r = lerpf(luma, r, sat)
			g = lerpf(luma, g, sat)
			b = lerpf(luma, b, sat)

			# Split-tone mood harmonization: twilight shadow tint + painterly midtone/highlight
			var graded := Color(r, g, b)
			var dark_w := pow(1.0 - luma, 2.2) * 0.42
			graded = graded.lerp(shadow_tint, dark_w)
			var tint_mix := mid_tint.lerp(hi_tint, clampf(luma * 1.25, 0.0, 1.0))
			graded = Color(
				clampf(graded.r * tint_mix.r, 0.0, 1.0),
				clampf(graded.g * tint_mix.g, 0.0, 1.0),
				clampf(graded.b * tint_mix.b, 0.0, 1.0),
				1.0
			)
			out.set_pixel(x, y, graded)
	return out


func _quantize_ps1_bayer(img: Image, k_colors: int, dither_strength: float) -> Image:
	# Deterministic k-means (luminance-stratified init -> 10 iterations) builds a crisp PS1 CLUT,
	# snapped to 15-bit RGB555, then applied with 4x4 Bayer ordered dithering!
	var w := img.get_width()
	var h := img.get_height()
	var pixels: Array[Color] = []
	pixels.resize(w * h)
	var sorted_idx: Array[Dictionary] = []
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var idx := y * w + x
			pixels[idx] = c
			var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			sorted_idx.append({"l": lum, "c": c})

	sorted_idx.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["l"]) < float(b["l"]))

	var centroids: Array[Color] = []
	for k in range(k_colors):
		var pos := int(floor((float(k) + 0.5) / float(k_colors) * float(sorted_idx.size())))
		pos = clampi(pos, 0, sorted_idx.size() - 1)
		centroids.append(sorted_idx[pos]["c"])

	# 10 deterministic k-means iterations
	for _iter in range(10):
		var sums_r: PackedFloat32Array = PackedFloat32Array()
		var sums_g: PackedFloat32Array = PackedFloat32Array()
		var sums_b: PackedFloat32Array = PackedFloat32Array()
		var counts: PackedInt32Array = PackedInt32Array()
		sums_r.resize(k_colors)
		sums_g.resize(k_colors)
		sums_b.resize(k_colors)
		counts.resize(k_colors)
		for p in pixels:
			var best_k := _nearest_color_idx(p, centroids)
			sums_r[best_k] += p.r
			sums_g[best_k] += p.g
			sums_b[best_k] += p.b
			counts[best_k] += 1
		for k in range(k_colors):
			if counts[k] > 0:
				var inv := 1.0 / float(counts[k])
				centroids[k] = Color(sums_r[k] * inv, sums_g[k] * inv, sums_b[k] * inv, 1.0)

	# Snap palette entries to true 15-bit PS1 RGB555 (31 steps per channel)
	for k in range(k_colors):
		var c := centroids[k]
		centroids[k] = Color(
			floor(c.r * 31.0 + 0.5) / 31.0,
			floor(c.g * 31.0 + 0.5) / 31.0,
			floor(c.b * 31.0 + 0.5) / 31.0,
			1.0
		)

	# Estimate average inter-palette step for well-scaled 4x4 Bayer dithering
	var spread := (1.0 / float(maxi(4, k_colors))) * dither_strength * 0.85
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := pixels[y * w + x]
			var b_val: float = (float(BAYER4[(y % 4) * 4 + (x % 4)]) + 0.5) / 16.0 - 0.5
			var dc := Color(
				clampf(c.r + b_val * spread, 0.0, 1.0),
				clampf(c.g + b_val * spread, 0.0, 1.0),
				clampf(c.b + b_val * spread, 0.0, 1.0),
				1.0
			)
			var pick := centroids[_nearest_color_idx(dc, centroids)]
			out.set_pixel(x, y, pick)
	return out


func _nearest_color_idx(c: Color, pal: Array[Color]) -> int:
	var best_i := 0
	var best_d := INF
	for i in range(pal.size()):
		var p := pal[i]
		var dr := c.r - p.r
		var dg := c.g - p.g
		var db := c.b - p.b
		# Perceptual RGB distance
		var d := dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11
		if d < best_d:
			best_d = d
			best_i = i
	return best_i


func _generate_grass_flake(src_path: String) -> Image:
	var src := Image.load_from_file(src_path)
	if src == null or src.is_empty():
		push_error("Failed to load grass flake reference: " + src_path)
		return null
	src.convert(Image.FORMAT_RGBA8)
	var sw := src.get_width()
	var sh := src.get_height()

	# Sample real grass blade tones directly from the user's grass photo (ignoring white background)
	# across 8 vertical height bands so our spiky 1-triangle tuft carries the exact organic pigment gradient!
	var band_cols: Array[Color] = []
	for band in range(8):
		var y0 := int((float(band) / 8.0) * float(sh))
		var y1 := mini(sh, int((float(band + 1) / 8.0) * float(sh)))
		var sr := 0.0
		var sg := 0.0
		var sb := 0.0
		var cnt := 0
		for sy in range(y0, y1, 3):
			for sx in range(int(sw * 0.14), int(sw * 0.86), 3):
				var c := src.get_pixel(sx, sy)
				var whiteness := minf(c.r, minf(c.g, c.b))
				if whiteness < 0.65 and c.g > c.r * 0.92:
					sr += c.r
					sg += c.g
					sb += c.b
					cnt += 1
		if cnt > 0:
			var avg := Color(sr / float(cnt), sg / float(cnt), sb / float(cnt))
			# Harmonize sampled photo tone to ETERNAFALL Limgrave/Ghibli olive-sage grass
			var v_t := float(band) / 7.0 # 0 = top tips, 1 = dark root base
			var root_ao := lerpf(1.18, 0.44, pow(v_t, 1.5))
			band_cols.append(Color(
				clampf((avg.r * 0.85 + avg.g * 0.34) * root_ao, 0.06, 0.86),
				clampf((avg.g * 0.92 + avg.r * 0.14) * root_ao, 0.10, 0.90),
				clampf((avg.b * 0.72 + avg.g * 0.18) * root_ao, 0.05, 0.62),
				1.0
			))
		else:
			band_cols.append(Color(0.24, 0.38, 0.18, 1.0))

	# Render 13 distinct fanning individual grass blades strictly inside the 1-triangle UV silhouette
	# (base u in [0..1] at v=1, apex at (0.5, 0)) with crisp open air gaps between blades!
	# Each blade: [base_u, tip_u, tip_v, base_half_w, curve_bend, shade_bias]
	var blades := [
		[0.14, 0.25, 0.56, 0.036, -0.025, 0.84],
		[0.21, 0.31, 0.44, 0.038, -0.022, 0.96],
		[0.28, 0.35, 0.34, 0.040, -0.018, 0.88],
		[0.34, 0.39, 0.24, 0.042, -0.015, 1.04],
		[0.40, 0.44, 0.14, 0.042, -0.012, 0.92],
		[0.46, 0.47, 0.07, 0.044, -0.008, 1.08],
		[0.50, 0.50, 0.02, 0.045,  0.006, 1.12],
		[0.54, 0.53, 0.08, 0.044,  0.010, 0.94],
		[0.60, 0.56, 0.15, 0.042,  0.014, 1.06],
		[0.66, 0.61, 0.25, 0.042,  0.018, 0.90],
		[0.72, 0.65, 0.35, 0.040,  0.020, 1.02],
		[0.79, 0.69, 0.45, 0.038,  0.024, 0.86],
		[0.86, 0.75, 0.57, 0.036,  0.026, 0.95],
		# Shorter foreground filler blades near roots for natural tuft fullness without blocking upper air gaps
		[0.24, 0.28, 0.62, 0.034, -0.012, 0.78],
		[0.43, 0.45, 0.46, 0.036, -0.010, 0.80],
		[0.57, 0.55, 0.48, 0.036,  0.010, 0.82],
		[0.76, 0.72, 0.63, 0.034,  0.014, 0.76],
	]

	var out := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.0, 0.0, 0.0, 0.0))

	for y in range(TEX_SIZE):
		var v := (float(y) + 0.5) / float(TEX_SIZE) # 0 top, 1 bottom
		var tri_hw := clampf(v * 0.49, 0.012, 0.49)
		var band_f := clampf(v * 7.0, 0.0, 6.999)
		var bi := int(band_f)
		var base_col := band_cols[bi].lerp(band_cols[mini(7, bi + 1)], band_f - float(bi))

		for x in range(TEX_SIZE):
			var u := (float(x) + 0.5) / float(TEX_SIZE)
			if absf(u - 0.5) > tri_hw:
				continue

			var hit := false
			var best_shade := 0.0
			var best_edge := 0.0
			for b_v in blades:
				var b: Array = b_v
				var bu: float = float(b[0])
				var tu: float = float(b[1])
				var tv: float = float(b[2])
				var hw0: float = float(b[3])
				var bend: float = float(b[4])
				var sbias: float = float(b[5])
				if v < tv:
					continue
				var t := clampf((1.0 - v) / maxf(0.05, 1.0 - tv), 0.0, 1.0) # 0 at root, 1 at blade tip
				# Arching grass blade centerline + sharp needle taper at tip!
				var cx := lerpf(bu, tu, pow(t, 0.88)) + bend * sin(t * PI)
				var hw := hw0 * pow(1.0 - t, 0.78) + 0.004
				var dist := absf(u - cx)
				if dist <= hw:
					var center_hi := lerpf(0.84, 1.12, 1.0 - (dist / maxf(0.005, hw)))
					var cand_shade := sbias * center_hi
					if not hit or cand_shade > best_shade:
						hit = true
						best_shade = cand_shade
						best_edge = 1.0 - (dist / maxf(0.005, hw))

			if not hit:
				continue

			var bv: float = (float(BAYER4[(y % 4) * 4 + (x % 4)]) + 0.5) / 16.0 - 0.5
			var q := 8.0
			var rr := clampf(floor((base_col.r * best_shade + bv * 0.05) * q + 0.5) / q, 0.05, 0.86)
			var gg := clampf(floor((base_col.g * best_shade + bv * 0.05) * q + 0.5) / q, 0.09, 0.92)
			var bb := clampf(floor((base_col.b * best_shade + bv * 0.05) * q + 0.5) / q, 0.05, 0.66)
			# Subtle sunlit blade-rib highlight near tips
			if v < 0.35 and best_edge > 0.45:
				rr = minf(0.90, rr + 0.08)
				gg = minf(0.94, gg + 0.08)
			out.set_pixel(x, y, Color(rr, gg, bb, 1.0))

	return out


func _save_contact_sheet(items: Array[Dictionary]) -> void:
	# Build crisp 2x2 tiled preview for the 7 tileables & 4x magnified centered preview for grass_flake!
	var cell := 256
	var pad := 16
	var cols := 4
	var rows := 2
	var sheet_w := cols * cell + (cols + 1) * pad
	var sheet_h := rows * cell + (rows + 1) * pad
	var sheet := Image.create(sheet_w, sheet_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.10, 0.14, 1.0))

	for idx in range(items.size()):
		var img: Image = items[idx]["img"]
		var is_single := bool(items[idx].get("single", false))
		var col_i := idx % cols
		var row_i := idx / cols
		var ox := pad + col_i * (cell + pad)
		var oy := pad + row_i * (cell + pad)
		for py in range(cell):
			var sy := (py / 4) if is_single else ((py / 2) % TEX_SIZE)
			for px in range(cell):
				var sx := (px / 4) if is_single else ((px / 2) % TEX_SIZE)
				var src_c := img.get_pixel(sx, sy)
				if src_c.a < 0.5:
					sheet.set_pixel(ox + px, oy + py, Color(0.12, 0.15, 0.20, 1.0))
				else:
					sheet.set_pixel(ox + px, oy + py, src_c)

	sheet.save_png(SHEET_OUT)
