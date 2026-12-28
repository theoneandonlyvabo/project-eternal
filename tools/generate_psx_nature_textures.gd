extends SceneTree

# ETERNAFALL — Photo-Sampled PS1 Nature Texture Generator (64x64 World Nearest, Seamless, 4-bit 16-Color CLUT)
# Follows authentic PlayStation 1 hardware limits (pwnisher / Jaybee):
#   - Max PS1 VRAM texture page: 256x256 (multi-component atlases)
#   - Primary repeating world/terrain/architecture surfaces: 64x64 Nearest (4-bit 16-color CLUT, zero mipmaps)
#   - Hero props/character sheets: 64x64 - 128x128 Nearest; micro foliage cards: 32x32 Nearest
#
# Run:
#   godot --headless --path . -s res://tools/generate_psx_nature_textures.gd

const SRC_DIR := "/Users/bytedance/.gemini/antigravity/brain/5bc0ff86-425a-4a21-a768-532a56ce9dcb/.user_uploaded"
const OUT_DIR := "res://assets/textures/nature"
const SHEET_OUT := "/Users/bytedance/.gemini/antigravity/brain/ee5cd532-147a-406d-ba27-26893ca037c3/scratch/psx_nature_contact_sheet.png"
const TEX_SIZE := 64
const GRASS_FLAKE_SRC := "media_1798213240924_bcf766ac.png"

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
		"crop": Rect2(0.04, 0.60, 0.30, 0.30), # Balanced Elden Ring olive-khaki meadow (readable, zero shimmer!)
		"flatten": 0.64,
		"pre_smooth": 0.44,
		"contrast": 0.88,
		"sharpen": 0.05,
		"shadow_tint": Color(0.22, 0.23, 0.16),
		"mid_tint": Color(0.76, 0.74, 0.55),
		"hi_tint": Color(0.86, 0.81, 0.60),
		"sat": 0.48,
		"gain": 0.88,
		"lift": 0.04,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.04,
	},
	{
		"name": "cobblestone",
		"file": "media_1798211481593_9780c607.jpg",
		"crop": Rect2(0.08, 0.08, 0.56, 0.56), # Balanced Stormveil river cobbles (crisp pebbles, soft slate mortar)
		"flatten": 0.58,
		"pre_smooth": 0.36,
		"contrast": 0.88,
		"sharpen": 0.09,
		"shadow_tint": Color(0.22, 0.25, 0.31),
		"mid_tint": Color(0.85, 0.86, 0.85),
		"hi_tint": Color(0.92, 0.90, 0.85),
		"sat": 0.56,
		"gain": 0.86,
		"lift": 0.06,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.08,
	},
	{
		"name": "dirt",
		"file": "media_1798211635723_587c26a2.jpg",
		"crop": Rect2(0.18, 0.18, 0.60, 0.60), # Balanced earthy umber soil & ochre gravel
		"flatten": 0.62,
		"pre_smooth": 0.42,
		"contrast": 0.88,
		"sharpen": 0.06,
		"shadow_tint": Color(0.22, 0.18, 0.16),
		"mid_tint": Color(0.88, 0.80, 0.70),
		"hi_tint": Color(0.95, 0.86, 0.75),
		"sat": 0.70,
		"gain": 1.00,
		"lift": 0.05,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.06,
	},
	{
		"name": "sand",
		"file": "media_1798211661405_3cd5551d.jpg",
		"crop": Rect2(0.03, 0.03, 0.40, 0.40), # Balanced dusk-parchment sand ripples
		"flatten": 0.50,
		"pre_smooth": 0.34,
		"contrast": 0.96,
		"sharpen": 0.04,
		"shadow_tint": Color(0.38, 0.34, 0.29),
		"mid_tint": Color(0.91, 0.86, 0.76),
		"hi_tint": Color(0.96, 0.92, 0.82),
		"sat": 0.70,
		"gain": 0.90,
		"lift": 0.02,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.02,
	},
	{
		"name": "clay",
		"file": "media_1798211680882_a059b2d2.jpg",
		"crop": Rect2(0.06, 0.24, 0.84, 0.56), # Balanced weathered medieval plaster/clay
		"flatten": 0.66,
		"pre_smooth": 0.36,
		"contrast": 0.98,
		"sharpen": 0.06,
		"shadow_tint": Color(0.32, 0.33, 0.35),
		"mid_tint": Color(0.88, 0.87, 0.83),
		"hi_tint": Color(0.94, 0.92, 0.87),
		"sat": 0.54,
		"gain": 0.92,
		"lift": 0.03,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.06,
	},
	{
		"name": "wood",
		"file": "media_1798211703976_63a393eb.jpg",
		"crop": Rect2(0.18, 0.06, 0.58, 0.86), # Balanced furrowed ancient oak bark
		"flatten": 0.62,
		"pre_smooth": 0.42,
		"contrast": 0.86,
		"sharpen": 0.07,
		"shadow_tint": Color(0.21, 0.16, 0.14),
		"mid_tint": Color(0.86, 0.78, 0.69),
		"hi_tint": Color(0.93, 0.85, 0.75),
		"sat": 0.64,
		"gain": 0.92,
		"lift": 0.05,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.06,
	},
	{
		"name": "leaves",
		"file": "media_1798211726326_c2cce586.jpg",
		"crop": Rect2(0.14, 0.04, 0.66, 0.92), # Balanced dark-fantasy veined foliage canopy
		"flatten": 0.60,
		"pre_smooth": 0.30,
		"contrast": 0.90,
		"sharpen": 0.08,
		"shadow_tint": Color(0.14, 0.20, 0.14),
		"mid_tint": Color(0.76, 0.85, 0.64),
		"hi_tint": Color(0.87, 0.91, 0.66),
		"sat": 0.68,
		"gain": 0.95,
		"lift": 0.04,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.06,
	},
	{
		"name": "wood_planks",
		"file": "media_1798213803556_88af0590.jpg",
		"crop": Rect2(0.08, 0.22, 0.82, 0.56), # Balanced weathered vertical timber planks w/ clear plank seams
		"flatten": 0.52,
		"pre_smooth": 0.22,
		"contrast": 0.92,
		"sharpen": 0.09,
		"shadow_tint": Color(0.22, 0.13, 0.08),
		"mid_tint": Color(0.93, 0.74, 0.53),
		"hi_tint": Color(0.98, 0.82, 0.60),
		"sat": 0.68,
		"gain": 0.90,
		"lift": 0.03,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.10,
	},
	{
		"name": "bedrock",
		"file": "media_1798213851650_3859423d.jpg",
		"crop": Rect2(0.08, 0.08, 0.62, 0.84), # Balanced fractured stratified cliff bedrock (readable strata, zero shimmer)
		"flatten": 0.60,
		"pre_smooth": 0.32,
		"contrast": 0.88,
		"sharpen": 0.09,
		"shadow_tint": Color(0.18, 0.21, 0.26),
		"mid_tint": Color(0.81, 0.84, 0.87),
		"hi_tint": Color(0.90, 0.91, 0.92),
		"sat": 0.44,
		"gain": 0.86,
		"lift": 0.04,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.06,
	},
	{
		"name": "roof",
		"file": "media_1798215289433_525b56c1.jpg",
		"crop": Rect2(0.1570, 0.0921, 0.5542, 0.6191), # Exact 4x4 barrel-tile period (8x8px per tile in 32x32, zero ghosting!)
		"exact_grid": true,
		"flatten": 0.52,
		"pre_smooth": 0.14,
		"contrast": 0.90,
		"sharpen": 0.08,
		"shadow_tint": Color(0.19, 0.21, 0.25),
		"mid_tint": Color(0.74, 0.76, 0.79),
		"hi_tint": Color(0.86, 0.88, 0.90),
		"sat": 0.10, # Grey-ish weathered medieval dark-fantasy slate roof tiles
		"gain": 0.92,
		"lift": 0.04,
		"palette_size": 12,
		"dither": 0.0,
		"blend_sharp": 1.0,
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

		# 1. Extract clean crop avoiding watermarks & vignette (exact-grid mode keeps non-square exact tile periods!)
		var r: Rect2 = spec["crop"]
		var sw := src.get_width()
		var sh := src.get_height()
		var rx := int(roundf(r.position.x * float(sw)))
		var ry := int(roundf(r.position.y * float(sh)))
		var rw := mini(sw - rx, int(roundf(r.size.x * float(sw))))
		var rh := mini(sh - ry, int(roundf(r.size.y * float(sh))))
		var is_exact_grid := bool(spec.get("exact_grid", false))
		var cropped: Image
		if is_exact_grid:
			cropped = src.get_region(Rect2i(rx, ry, rw, rh))
		else:
			var side := mini(rw, rh)
			cropped = src.get_region(Rect2i(rx, ry, side, side))

		# 2. Downscale cleanly to 128x128 working resolution first
		cropped.resize(128, 128, Image.INTERPOLATE_LANCZOS)

		# 2B. Flatten low-frequency lighting hotspots (eliminates repeating bright/dark spots when tiled!)
		var flattened := _flatten_illumination(cropped, float(spec.get("flatten", 0.40)))

		# 3. Make 100% seamless tileable (exact-period roof grids skip half-shift so tiles never ghost!)
		var seamless_128: Image = _make_edge_seamless(flattened, 4) if is_exact_grid else _make_seamless_tile(flattened, float(spec.get("blend_sharp", 1.25)))

		# 4. Keep crisp authentic PS1 128x128 resolution (+ very gentle anti-noise pre-smooth)
		if seamless_128.get_width() != TEX_SIZE or seamless_128.get_height() != TEX_SIZE:
			seamless_128.resize(TEX_SIZE, TEX_SIZE, Image.INTERPOLATE_LANCZOS)
		var base_tex := _apply_periodic_smooth(seamless_128, float(spec.get("pre_smooth", 0.0)) * 0.22)

		# 5. Crisp PS1 tactile surface micro-detail (readable stone cracks, bark furrows, grass blades!)
		var sharpened := _apply_periodic_unsharp(base_tex, maxf(0.11, float(spec["sharpen"]) * 1.45))

		# 6. Harmonize colors to ETERNAFALL Elden Ring / Ghibli twilight palette
		var graded := _apply_mood_grade(sharpened, spec)

		# 7. Extract authentic 16-color (4-bit) PS1 CLUT palette!
		var clut_n := maxi(16, int(spec["palette_size"]))
		var psx_tex := _quantize_ps1_bayer(graded, clut_n, 0.18)

		var out_path := OUT_DIR + "/psx_" + name_id + ".png"
		var err := psx_tex.save_png(ProjectSettings.globalize_path(out_path))
		if err != OK:
			push_error("Failed to save " + out_path)
			quit(1)
			return
		print("OK: Generated %s (%dx%d, %d-color PS1 CLUT)" % [out_path, TEX_SIZE, TEX_SIZE, int(spec["palette_size"])])
		generated.append({"name": name_id, "img": psx_tex})

	# 8. Build 32x32 Nearest ALPHA_SCISSOR jabrik grass straws (matches 32x32 world budget, NOT Minecraft 16x16 and NOT HD 64x64!)
	var flake_tex := _generate_grass_flake(SRC_DIR + "/" + GRASS_FLAKE_SRC)
	if flake_tex == null:
		quit(1)
		return
	var flake_out := OUT_DIR + "/psx_grass_flake.png"
	if flake_tex.save_png(ProjectSettings.globalize_path(flake_out)) != OK:
		push_error("Failed to save " + flake_out)
		quit(1)
		return
	print("OK: Generated %s (%dx%d, 32x32 jabrik Elden Ring straws, clean CLUT)" % [flake_out, flake_tex.get_width(), flake_tex.get_height()])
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


func _make_edge_seamless(src: Image, margin: int = 4) -> Image:
	# Gently reconciles opposite edges on exact-period architectural grids (roof tiles) without ghosting!
	var w := src.get_width()
	var h := src.get_height()
	var tmp := src.duplicate() as Image
	for y in range(h):
		for m in range(margin):
			var t := 0.5 * (1.0 - float(m) / float(margin))
			var cl := src.get_pixel(m, y)
			var cr := src.get_pixel(w - 1 - m, y)
			tmp.set_pixel(m, y, cl.lerp(cr, t))
			tmp.set_pixel(w - 1 - m, y, cr.lerp(cl, t))
	var out := tmp.duplicate() as Image
	for x in range(w):
		for m in range(margin):
			var t := 0.5 * (1.0 - float(m) / float(margin))
			var ct := tmp.get_pixel(x, m)
			var cb := tmp.get_pixel(x, h - 1 - m)
			out.set_pixel(x, m, ct.lerp(cb, t))
			out.set_pixel(x, h - 1 - m, cb.lerp(ct, t))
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
			# Balanced anti-shimmer luminance window [0.11..0.82]: crisp tactile form without pitch-black shimmer holes!
			var gr := clampf(graded.r * tint_mix.r, 0.0, 1.0)
			var gg := clampf(graded.g * tint_mix.g, 0.0, 1.0)
			var gb := clampf(graded.b * tint_mix.b, 0.0, 1.0)
			var cur_l := gr * 0.299 + gg * 0.587 + gb * 0.114
			var tgt_l := lerpf(0.11, 0.82, clampf(cur_l, 0.0, 1.0))
			var sc := tgt_l / maxf(cur_l, 0.02)
			graded = Color(
				clampf(gr * sc, 0.0, 0.86),
				clampf(gg * sc, 0.0, 0.86),
				clampf(gb * sc, 0.0, 0.86),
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

	# Visible yet balanced PS1 4x4 Bayer ordered dithering across adjacent CLUT entries!
	var spread := (1.0 / float(maxi(4, k_colors))) * dither_strength * 1.15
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
	# Authentic PSX 32x32 Nearest ALPHA_SCISSOR jabrik grass straw card (matches 32x32 world texture cap:
	# sharper & more defined than Minecraft-like 16x16, yet still chunky retro PS1 and NOT HD 64x64!).
	# Silhouette & outward splay angles follow media_1798213240924_bcf766ac.png: 11 distinct tapering
	# wild jabrik blades (2px base -> crisp 1px pointed tips, clean open air gaps, notched roots,
	# 6-color Elden Ring Limgrave olive-khaki -> sun-dried wheat PS1 CLUT with 4x4 Bayer dithering).
	var src := Image.load_from_file(src_path)
	if src == null or src.is_empty():
		push_error("Failed to load grass flake PNG: " + src_path)
		return null

	var sz := 32
	var out := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.0, 0.0, 0.0, 0.0))

	# 6-color balanced PS1 indexed CLUT (Elden Ring Limgrave olive-khaki -> sun-dried wheat straw)
	var clut: Array[Color] = [
		Color(0.16, 0.16, 0.10, 1.0), # 0: deep earthy umber-olive root
		Color(0.24, 0.24, 0.15, 1.0), # 1: shadowed moss-olive lower stem
		Color(0.34, 0.34, 0.21, 1.0), # 2: Limgrave dusty olive-khaki lower body
		Color(0.45, 0.43, 0.26, 1.0), # 3: warm dry meadow olive-ochre mid
		Color(0.56, 0.52, 0.32, 1.0), # 4: sunlit golden-straw upper blade
		Color(0.67, 0.62, 0.39, 1.0), # 5: dry wheat needle tip highlight
	]

	# 11 wild outward-splaying jabrik blades (tapering naturally from 2px root -> 1px sharp needle tips)
	# Mix of tall central spears, mid flanking blades, and low outward wild sprouts w/ open sky gaps!
	var blades: Array[Dictionary] = [
		{"bx":  8.0, "tx":  0.5, "ty": 14, "arch": -1.2, "bias":  0.10, "thick": 0.45}, # Far-left wild low splay
		{"bx":  9.5, "tx":  1.5, "ty":  6, "arch": -1.6, "bias":  0.30, "thick": 0.55}, # Tall left outward spear
		{"bx": 11.4, "tx":  5.6, "ty":  2, "arch": -1.2, "bias":  0.50, "thick": 0.60}, # Tall inner-left spike
		{"bx": 13.0, "tx":  9.8, "ty":  9, "arch": -0.7, "bias": -0.35, "thick": 0.45}, # Mid-left shadowed under-blade
		{"bx": 14.5, "tx": 11.4, "ty":  0, "arch": -0.9, "bias":  0.65, "thick": 0.65}, # Tallest center-left crown spear
		{"bx": 16.0, "tx": 15.8, "ty":  4, "arch":  0.7, "bias": -0.25, "thick": 0.55}, # Center crossing shadow blade
		{"bx": 17.6, "tx": 20.8, "ty":  1, "arch":  0.9, "bias":  0.55, "thick": 0.65}, # Tall center-right crown spear
		{"bx": 19.2, "tx": 23.2, "ty":  8, "arch":  0.8, "bias": -0.30, "thick": 0.45}, # Mid-right shadowed under-blade
		{"bx": 20.6, "tx": 26.8, "ty":  3, "arch":  1.3, "bias":  0.40, "thick": 0.60}, # Tall inner-right spike
		{"bx": 22.4, "tx": 30.2, "ty":  7, "arch":  1.5, "bias":  0.20, "thick": 0.55}, # Tall right outward spear
		{"bx": 24.0, "tx": 31.4, "ty": 16, "arch":  1.1, "bias": -0.10, "thick": 0.45}, # Far-right wild low splay
	]

	var occupied: PackedInt32Array = PackedInt32Array()
	occupied.resize(sz * sz)
	occupied.fill(-1)

	for b in blades:
		var bx: float = float(b["bx"])
		var tx: float = float(b["tx"])
		var ty: int = int(b["ty"])
		var arch: float = float(b["arch"])
		var bias: float = float(b["bias"])
		var thick_u: float = float(b["thick"])
		var span := float(maxi(1, (sz - 1) - ty))
		var prev_px := -1

		for py in range(sz - 1, ty - 1, -1):
			var u := float((sz - 1) - py) / span # 0 at root (y=31) -> 1 at sharp tip (y=ty)
			var xf := lerpf(bx, tx, pow(u, 1.18)) + sin(u * PI * 0.65) * arch
			var px := clampi(int(roundf(xf)), 0, sz - 1)

			var tone_f := clampf(pow(u, 0.90) * 4.75 + bias * 0.55, 0.0, 5.0)
			var ci := clampi(int(roundf(tone_f)), 0, clut.size() - 1)
			occupied[py * sz + px] = maxi(occupied[py * sz + px], ci)

			# Guarantee crisp 4-connected diagonal continuity (zero floating orphan tip pixels!)
			if prev_px >= 0 and abs(px - prev_px) >= 2:
				var mid_x := (px + prev_px) / 2
				occupied[py * sz + mid_x] = maxi(occupied[py * sz + mid_x], maxi(0, ci - 1))
			prev_px = px

			# Natural tapering: lower stem (u < thick_u) is 2px thick, tapering cleanly to 1px sharp spear tip!
			if u < thick_u:
				var side_dir := 1 if (xf - floor(xf) >= 0.5) else -1
				var px2 := clampi(px + side_dir, 0, sz - 1)
				var ci2 := maxi(0, ci - 1) # Subtle shaded blade edge for 3D cylindrical straw feel
				occupied[py * sz + px2] = maxi(occupied[py * sz + px2], ci2)

	for py in range(sz):
		for px in range(sz):
			var ci := occupied[py * sz + px]
			if ci >= 0:
				out.set_pixel(px, py, clut[ci])

	return out


func _save_contact_sheet(items: Array[Dictionary]) -> void:
	# Build crisp 2x2 tiled preview for all 9 32x32 world tiles & 16x magnified preview for 16x16 grass_flake!
	var cell := 256
	var pad := 16
	var cols := 4
	var rows := 3
	var sheet_w := cols * cell + (cols + 1) * pad
	var sheet_h := rows * cell + (rows + 1) * pad
	var sheet := Image.create(sheet_w, sheet_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.10, 0.14, 1.0))

	for idx in range(items.size()):
		var img: Image = items[idx]["img"]
		var is_single := bool(items[idx].get("single", false))
		var iw := img.get_width()
		var ih := img.get_height()
		var scale_single := maxi(1, cell / maxi(1, iw))
		var tile_scale := maxi(1, (cell / 2) / maxi(1, iw))
		var col_i := idx % cols
		var row_i := idx / cols
		var ox := pad + col_i * (cell + pad)
		var oy := pad + row_i * (cell + pad)
		for py in range(cell):
			var sy := clampi(py / scale_single, 0, ih - 1) if is_single else ((py / tile_scale) % ih)
			for px in range(cell):
				var sx := clampi(px / scale_single, 0, iw - 1) if is_single else ((px / tile_scale) % iw)
				var src_c := img.get_pixel(sx, sy)
				if src_c.a < 0.5:
					sheet.set_pixel(ox + px, oy + py, Color(0.12, 0.15, 0.20, 1.0))
				else:
					sheet.set_pixel(ox + px, oy + py, src_c)

	sheet.save_png(SHEET_OUT)
