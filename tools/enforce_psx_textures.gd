extends SceneTree

# ETERNAFALL — PS1 Texture Constraint Enforcer
# Enforces authentic PlayStation 1 resolution + 4-bit/5-bit RGB555 CLUT limits across all game textures:
#   - Repeating world surfaces (assets/textures/nature/ 10 tiles & assets/textures/psx/ repeating dirs):
#       64x64 Nearest, <=16-color (4-bit) 15-bit RGB555 CLUT, zero baked dithering
#   - Focal gothic detail tiles (assets/textures/psx/gothic_detail/):
#       64x64 Nearest, <=24-color 15-bit RGB555 CLUT, zero baked dithering
#   - Multi-surface atlases (assets/textures/psx/atlases/):
#       POT 128x128 (<=32 colors) / 256x256 max page (<=64 colors) RGB555 CLUT, crisp 1-bit alpha
#   - Enemy skeleton albedo (assets/models/characters/enemy_skeleton_albedo.png):
#       128x128 Nearest, 16-color 15-bit RGB555 bone CLUT, crisp 1-bit alpha (no fringe bleed)
#   - Grass flake (32x32), stair examples (32x32/64x64), hero props (64x64/64x128):
#       Preserve exact sizes; snap colors cleanly onto 15-bit RGB555 grid (props <=32 colors)
#
# Run:
#   godot --headless --path . -s res://tools/enforce_psx_textures.gd

const REPEATING_PSX_DIRS := [
	"res://assets/textures/psx/stone_brick",
	"res://assets/textures/psx/wood_planks",
	"res://assets/textures/psx/metal_rust",
	"res://assets/textures/psx/plaster_concrete",
	"res://assets/textures/psx/ground_organic",
]


func _initialize() -> void:
	var processed := 0

	# 1. Nature repeating world surfaces: 128x128 -> 64x64 (keep psx_grass_flake at 32x32)
	for path in _list_pngs("res://assets/textures/nature"):
		if path.ends_with("psx_grass_flake.png"):
			_process_texture(path, 32, 32, 6, true, 0.0)
		else:
			_process_texture(path, 64, 64, 16, false, 0.14)
		processed += 1

	# 2. Repeating curated PSX library folders: 128x128 -> 64x64, 16-color RGB555 CLUT
	for dir_path in REPEATING_PSX_DIRS:
		for path in _list_pngs(dir_path):
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null:
				continue
			var tw := mini(img.get_width(), 64)
			var th := mini(img.get_height(), 64)
			_process_texture(path, tw, th, 16, false, 0.12)
			processed += 1

	# 3. Focal gothic detail reliefs/doors/grates: 128x128 -> 64x64, <=24-color RGB555 CLUT
	for path in _list_pngs("res://assets/textures/psx/gothic_detail"):
		_process_texture(path, 64, 64, 24, false, 0.14)
		processed += 1

	# 4. Multi-surface atlases: POT max 256x256, clean RGB555 CLUT, crisp 1-bit alpha
	for path in _list_pngs("res://assets/textures/psx/atlases"):
		if path.ends_with("medieval_bauerhaus_atlas.png"):
			_process_texture(path, 256, 256, 48, true, 0.08)
		else:
			# Normalizes medieval_market_atlas (200x200 -> 128x128 POT) & 128x128 sheets
			_process_texture(path, 128, 128, 32, true, 0.08)
		processed += 1

	# 5. Stair examples: preserve 32x32 / 64x64, snap cleanly to 16-color RGB555 CLUT
	for path in _list_pngs("res://assets/textures/psx/stairs/examples"):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			continue
		_process_texture(path, img.get_width(), img.get_height(), 16, false, 0.0)
		processed += 1

	# 6. Hero props: preserve 64x64 / 64x128, snap cleanly to RGB555 (cap window_medieval 43 -> 28 col)
	for path in _list_pngs("res://assets/textures/props"):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			continue
		var max_cols := 28 if path.ends_with("psx_window_medieval.png") else 32
		_process_texture(path, img.get_width(), img.get_height(), max_cols, false, 0.0)
		processed += 1

	# 7. Enemy Skeleton Albedo: 256x256 (5976 colors) -> 128x128, 16-color RGB555 bone CLUT, 1-bit alpha
	var skel_path := "res://assets/models/characters/enemy_skeleton_albedo.png"
	_process_texture(skel_path, 128, 128, 16, true, 0.16)
	processed += 1

	# 8. Player Eterna Albedo: 128x128, <=24-color RGB555 post-war weathered CLUT, opaque, zero dither
	var player_path := "res://assets/models/characters/player_eterna_albedo.png"
	if FileAccess.file_exists(player_path):
		_process_texture(player_path, 128, 128, 24, false, 0.0)
		processed += 1

	# 9. Anatolian Kangal Albedo: 128x128, <=24-color RGB555 Karabas short-coat & civili tasma CLUT, opaque, zero dither
	var kangal_path := "res://assets/models/characters/kangal_albedo.png"
	if FileAccess.file_exists(kangal_path):
		_process_texture(kangal_path, 128, 128, 24, false, 0.0)
		processed += 1

	print("SUCCESS: Enforced PS1 texture constraints across %d PNG assets." % processed)
	quit(0)


func _list_pngs(dir_res: String) -> PackedStringArray:
	var out := PackedStringArray()
	var da := DirAccess.open(dir_res)
	if da == null:
		return out
	da.list_dir_begin()
	var fn := da.get_next()
	while fn != "":
		if not da.current_is_dir() and fn.to_lower().ends_with(".png"):
			out.append(dir_res.path_join(fn))
		fn = da.get_next()
	da.list_dir_end()
	out.sort()
	return out


func _process_texture(res_path: String, target_w: int, target_h: int, max_colors: int, has_cutout_alpha: bool, sharpen_amt: float) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	var src := Image.load_from_file(abs_path)
	if src == null or src.is_empty():
		push_error("Cannot load: " + res_path)
		return
	src.convert(Image.FORMAT_RGBA8)

	var sw := src.get_width()
	var sh := src.get_height()
	var work: Image

	if sw == target_w and sh == target_h:
		work = src.duplicate() as Image
	elif sw == target_w * 2 and sh == target_h * 2:
		# Exact seamless 2x2 area box downscale with opaque-only RGB averaging for alpha cutout
		work = _downscale_2x_clean(src, has_cutout_alpha)
	else:
		# General clean area downscale (e.g., 200x200 -> 128x128 POT)
		work = _downscale_general_clean(src, target_w, target_h, has_cutout_alpha)

	if sharpen_amt > 0.001:
		work = _gentle_sharpen(work, sharpen_amt, has_cutout_alpha)

	# Quantize onto clean 15-bit RGB555 CLUT (zero baked dither!)
	work = _quantize_ps1_clut(work, max_colors, has_cutout_alpha)

	var err := work.save_png(abs_path)
	if err != OK:
		push_error("Failed saving: " + res_path)
		return
	print("  OK %-62s %3dx%-3d -> %3dx%-3d (<=%2d col RGB555)" % [res_path, sw, sh, target_w, target_h, max_colors])


func _downscale_2x_clean(src: Image, has_cutout_alpha: bool) -> Image:
	var tw := src.get_width() / 2
	var th := src.get_height() / 2
	var dst := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	for y in range(th):
		for x in range(tw):
			var r_sum := 0.0
			var g_sum := 0.0
			var b_sum := 0.0
			var a_sum := 0.0
			var opaque_w := 0.0
			for dy in range(2):
				for dx in range(2):
					var c := src.get_pixel(x * 2 + dx, y * 2 + dy)
					a_sum += c.a
					if not has_cutout_alpha or c.a >= 0.45:
						var w := 1.0 if not has_cutout_alpha else c.a
						r_sum += c.r * w
						g_sum += c.g * w
						b_sum += c.b * w
						opaque_w += w
			if has_cutout_alpha:
				var avg_a := a_sum * 0.25
				if avg_a < 0.42 or opaque_w <= 0.001:
					dst.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				else:
					dst.set_pixel(x, y, Color(r_sum / opaque_w, g_sum / opaque_w, b_sum / opaque_w, 1.0))
			else:
				dst.set_pixel(x, y, Color(r_sum * 0.25, g_sum * 0.25, b_sum * 0.25, 1.0))
	return dst


func _downscale_general_clean(src: Image, tw: int, th: int, has_cutout_alpha: bool) -> Image:
	var sw := src.get_width()
	var sh := src.get_height()
	var dst := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	for y in range(th):
		var sy0 := int(floor(float(y) * float(sh) / float(th)))
		var sy1 := maxi(sy0 + 1, int(ceil(float(y + 1) * float(sh) / float(th))))
		for x in range(tw):
			var sx0 := int(floor(float(x) * float(sw) / float(tw)))
			var sx1 := maxi(sx0 + 1, int(ceil(float(x + 1) * float(sw) / float(tw))))
			var r_sum := 0.0
			var g_sum := 0.0
			var b_sum := 0.0
			var a_sum := 0.0
			var cnt := 0.0
			var opaque_w := 0.0
			for sy in range(sy0, mini(sy1, sh)):
				for sx in range(sx0, mini(sx1, sw)):
					var c := src.get_pixel(sx, sy)
					a_sum += c.a
					cnt += 1.0
					if not has_cutout_alpha or c.a >= 0.45:
						var w := 1.0 if not has_cutout_alpha else c.a
						r_sum += c.r * w
						g_sum += c.g * w
						b_sum += c.b * w
						opaque_w += w
			if has_cutout_alpha:
				if (a_sum / maxf(cnt, 1.0)) < 0.42 or opaque_w <= 0.001:
					dst.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				else:
					dst.set_pixel(x, y, Color(r_sum / opaque_w, g_sum / opaque_w, b_sum / opaque_w, 1.0))
			else:
				var inv := 1.0 / maxf(cnt, 1.0)
				dst.set_pixel(x, y, Color(r_sum * inv, g_sum * inv, b_sum * inv, 1.0))
	return dst


func _gentle_sharpen(img: Image, amount: float, has_cutout_alpha: bool) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if has_cutout_alpha and c.a < 0.5:
				continue
			var n_sum := Vector3.ZERO
			var n_cnt := 0.0
			for off in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := posmod(x + off.x, w) if not has_cutout_alpha else clampi(x + off.x, 0, w - 1)
				var ny := posmod(y + off.y, h) if not has_cutout_alpha else clampi(y + off.y, 0, h - 1)
				var nc := img.get_pixel(nx, ny)
				if has_cutout_alpha and nc.a < 0.5:
					continue
				n_sum += Vector3(nc.r, nc.g, nc.b)
				n_cnt += 1.0
			if n_cnt <= 0.0:
				continue
			var avg := n_sum / n_cnt
			var cur := Vector3(c.r, c.g, c.b)
			var sh := cur + (cur - avg) * amount
			out.set_pixel(x, y, Color(clampf(sh.x, 0.0, 1.0), clampf(sh.y, 0.0, 1.0), clampf(sh.z, 0.0, 1.0), c.a))
	return out


func _snap_rgb555(v: Vector3) -> Vector3:
	return Vector3(
		floor(clampf(v.x, 0.0, 1.0) * 31.0 + 0.5) / 31.0,
		floor(clampf(v.y, 0.0, 1.0) * 31.0 + 0.5) / 31.0,
		floor(clampf(v.z, 0.0, 1.0) * 31.0 + 0.5) / 31.0
	)


func _quantize_ps1_clut(img: Image, max_colors: int, has_cutout_alpha: bool) -> Image:
	var w := img.get_width()
	var h := img.get_height()

	# Collect opaque RGB555-snapped unique colors with frequency weights
	var hist: Dictionary = {} # Vector3i (0..31) -> int count
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if has_cutout_alpha and c.a < 0.5:
				continue
			var key := Vector3i(
				int(floor(clampf(c.r, 0.0, 1.0) * 31.0 + 0.5)),
				int(floor(clampf(c.g, 0.0, 1.0) * 31.0 + 0.5)),
				int(floor(clampf(c.b, 0.0, 1.0) * 31.0 + 0.5))
			)
			hist[key] = int(hist.get(key, 0)) + 1

	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# If already within max_colors after RGB555 snap, just write exact RGB555 snapped pixels!
	if hist.size() <= max_colors:
		for y in range(h):
			for x in range(w):
				var c := img.get_pixel(x, y)
				if has_cutout_alpha and c.a < 0.5:
					out.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				else:
					var q := _snap_rgb555(Vector3(c.r, c.g, c.b))
					out.set_pixel(x, y, Color(q.x, q.y, q.z, 1.0))
		return out

	# Build weighted sample array from histogram
	var pts: Array[Vector3] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for k in hist.keys():
		var kv := k as Vector3i
		pts.append(Vector3(float(kv.x) / 31.0, float(kv.y) / 31.0, float(kv.z) / 31.0))
		weights.append(float(hist[k]))

	# Deterministic farthest-point seeding starting from the highest-weight color
	var centers: Array[Vector3] = []
	var best_idx := 0
	var best_w := -1.0
	for i in range(pts.size()):
		if weights[i] > best_w:
			best_w = weights[i]
			best_idx = i
	centers.append(pts[best_idx])

	var min_d2 := PackedFloat32Array()
	min_d2.resize(pts.size())
	for i in range(pts.size()):
		min_d2[i] = _perceptual_dist2(pts[i], centers[0])

	while centers.size() < max_colors:
		var pick := 0
		var best_score := -1.0
		for i in range(pts.size()):
			# Balance perceptual distance with cube-root pixel weight so tiny outlier speckles don't steal CLUT slots
			var score := min_d2[i] * pow(weights[i], 0.35)
			if score > best_score:
				best_score = score
				pick = i
		var nc := pts[pick]
		centers.append(nc)
		for i in range(pts.size()):
			var d2 := _perceptual_dist2(pts[i], nc)
			if d2 < min_d2[i]:
				min_d2[i] = d2

	# 10 iterations of weighted Lloyd k-means
	var assign := PackedInt32Array()
	assign.resize(pts.size())
	var sums: Array[Vector3] = []
	var wsums := PackedFloat32Array()
	sums.resize(max_colors)
	wsums.resize(max_colors)

	for _iter in range(10):
		for c_idx in range(max_colors):
			sums[c_idx] = Vector3.ZERO
			wsums[c_idx] = 0.0
		for i in range(pts.size()):
			var p := pts[i]
			var bi := 0
			var bd := INF
			for c_idx in range(max_colors):
				var d := _perceptual_dist2(p, centers[c_idx])
				if d < bd:
					bd = d
					bi = c_idx
			assign[i] = bi
			sums[bi] += p * weights[i]
			wsums[bi] += weights[i]
		for c_idx in range(max_colors):
			if wsums[c_idx] > 0.0:
				centers[c_idx] = sums[c_idx] / wsums[c_idx]

	# Snap final CLUT centers onto 15-bit RGB555 hardware grid & deduplicate
	var palette: Array[Vector3] = []
	var seen_p: Dictionary = {}
	for c_vec in centers:
		var q := _snap_rgb555(c_vec)
		var pk := Vector3i(int(round(q.x * 31.0)), int(round(q.y * 31.0)), int(round(q.z * 31.0)))
		if not seen_p.has(pk):
			seen_p[pk] = true
			palette.append(q)

	# Build fast lookup from quantized source RGB555 -> nearest CLUT color
	var lut: Dictionary = {}
	for k in hist.keys():
		var kv := k as Vector3i
		var p := Vector3(float(kv.x) / 31.0, float(kv.y) / 31.0, float(kv.z) / 31.0)
		var best_c := palette[0]
		var bd := INF
		for pc in palette:
			var d := _perceptual_dist2(p, pc)
			if d < bd:
				bd = d
				best_c = pc
		lut[kv] = Color(best_c.x, best_c.y, best_c.z, 1.0)

	# Map pixels cleanly (zero baked dithering!)
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if has_cutout_alpha and c.a < 0.5:
				out.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var key := Vector3i(
					int(floor(clampf(c.r, 0.0, 1.0) * 31.0 + 0.5)),
					int(floor(clampf(c.g, 0.0, 1.0) * 31.0 + 0.5)),
					int(floor(clampf(c.b, 0.0, 1.0) * 31.0 + 0.5))
				)
				out.set_pixel(x, y, lut[key])
	return out


func _perceptual_dist2(a: Vector3, b: Vector3) -> float:
	var dr := a.x - b.x
	var dg := a.y - b.y
	var db := a.z - b.z
	return dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11
