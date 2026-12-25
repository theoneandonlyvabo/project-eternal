extends RefCounted
class_name PsxTexturePalette

# Painterly Ghibli / Elden Ring Dark-Fantasy 64x64 Nearest PSX Pixel Textures
# Organic weathered masonry, mossy lichen cracks, and carved ancient stone/timber steps —
# preserving ULTRAKILL's crisp low-poly & Nearest texel discipline while keeping
# ETERNAFALL's mythical, melancholic dark-fantasy soul (zero sterile sci-fi grates).

static var _cache: Dictionary = {}


static func make_psx_material(
	tint: Color,
	pattern: String = "ashlar_stone",
	triplanar_scale: float = 0.45
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = tint
	mat.albedo_texture = get_texture(pattern)
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 8.0
	mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	return mat


static func get_texture(pattern: String) -> ImageTexture:
	if _cache.has(pattern):
		return _cache[pattern] as ImageTexture
	var tex: ImageTexture = null
	match pattern:
		"flagstone_floor":
			tex = _gen_weathered_flagstone()
		"ribbed_tread":
			tex = _gen_carved_ruin_steps()
		_:
			tex = _gen_mossy_ashlar_stone()
	_cache[pattern] = tex
	return tex


static func _hash(x: int, y: int, seed_v: int) -> float:
	var n := (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _qcol(c: Color) -> Color:
	# Crisp 7-step painterly PSX color quantization preserving subtle warm/cool hue shifts!
	return Color(
		clampf(floor(c.r * 7.0 + 0.5) / 7.0, 0.18, 1.0),
		clampf(floor(c.g * 7.0 + 0.5) / 7.0, 0.18, 1.0),
		clampf(floor(c.b * 7.0 + 0.5) / 7.0, 0.20, 1.0),
		1.0
	)


static func _gen_mossy_ashlar_stone() -> ImageTexture:
	# 64x64 ancient medieval castle/ruin masonry with painted indigo-umber mortar, warm bevels & subtle moss flecks
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var row_idx := y / 16
		var ly := y % 16
		var row_off := 16 if (row_idx % 2 == 1) else 0
		for x in range(64):
			var sx := (x + row_off) % 64
			var col_idx := sx / 32
			var lx := sx % 32
			var is_mortar := (ly == 0 or lx == 0)
			var is_shadow_seam := (ly == 15 or lx == 31)
			var is_bevel_hi := (ly == 1 or lx == 1) and not is_mortar

			# Subtle warm vs cool painted stone block variation (Ghibli watercolor-in-pixel feel)
			var block_warm := (_hash(col_idx, row_idx, 11) - 0.5) * 0.10
			var block_val := 0.86 + (_hash(col_idx, row_idx, 23) - 0.5) * 0.14
			var grain := (_hash(x, y, 29) - 0.5) * 0.10
			var c := Color(
				block_val + grain + block_warm * 0.6,
				block_val + grain + block_warm * 0.2,
				block_val + grain - block_warm * 0.5
			)
			if is_mortar:
				# Deep twilight-mossy mortar crevice (never sterile flat black)
				c = Color(0.26, 0.30, 0.34)
			elif is_shadow_seam:
				c = Color(c.r * 0.62, c.g * 0.66, c.b * 0.72)
			elif is_bevel_hi:
				c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.06)

			# Organic hanging moss/lichen tufts clinging near top/bottom seams of ancient stones
			var moss_n := _hash(x / 3, y / 2, 71)
			if (ly <= 3 or ly >= 13) and moss_n > 0.78:
				c = c.lerp(Color(0.56, 0.72, 0.52), 0.48)
			elif not is_mortar and _hash(x / 2, y / 2, 97) > 0.91:
				c = Color(c.r * 0.74, c.g * 0.76, c.b * 0.80)

			img.set_pixel(x, y, _qcol(c))
	return ImageTexture.create_from_image(img)


static func _gen_weathered_flagstone() -> ImageTexture:
	# 64x64 ancient courtyard flagstones (Limgrave / Spirited Away bathhouse path) with mossy grout seams
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var ty := y / 32
		var ly := y % 32
		var off := 16 if (ty == 1) else 0
		for x in range(64):
			var sx := (x + off) % 64
			var tx := sx / 32
			var lx := sx % 32
			var is_grout := (ly == 0 or lx == 0 or (ly == 16 and tx == 0))
			var is_edge_dark := (ly == 31 or lx == 31)
			var is_edge_hi := (ly == 1 or lx == 1) and not is_grout

			var tile_base := 0.85 + (_hash(tx, ty, 3) - 0.5) * 0.14
			var warm_bias := (_hash(tx, ty, 37) - 0.5) * 0.08
			var blotch := (_hash(x / 4, y / 4, 19) - 0.5) * 0.14
			var micro := (_hash(x, y, 47) - 0.5) * 0.08
			var v := tile_base + blotch + micro
			var c := Color(v + warm_bias * 0.5, v + warm_bias * 0.25, v - warm_bias * 0.35)

			if is_grout:
				# Mossy earth cracks between ancient slabs
				var mossy := _hash(x / 2, y / 2, 61) > 0.45
				c = Color(0.32, 0.44, 0.34) if mossy else Color(0.28, 0.30, 0.34)
			elif is_edge_dark:
				c = Color(c.r * 0.68, c.g * 0.70, c.b * 0.74)
			elif is_edge_hi:
				c = Color(c.r * 1.10, c.g * 1.09, c.b * 1.06)

			img.set_pixel(x, y, _qcol(c))
	return ImageTexture.create_from_image(img)


static func _gen_carved_ruin_steps() -> ImageTexture:
	# 64x64 chiselled ancient ruin steps & weathered stone-timber walkway treads (warm fantasy, zero sci-fi grates)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var slab_y := y % 16
		var slab_row := y / 16
		for x in range(64):
			var seam_x := ((x + slab_row * 20) % 32) == 0
			var border_x := (x == 0 or x == 63)
			var grain := (_hash(x, y / 2, 83) - 0.5) * 0.11
			var warm := (_hash(slab_row, x / 16, 13) - 0.5) * 0.08
			var v := 0.84 + grain
			var c := Color(v + warm * 0.6, v + warm * 0.3, v - warm * 0.3)

			if border_x or seam_x:
				c = Color(0.28, 0.31, 0.34)
			elif slab_y == 0:
				c = Color(0.32, 0.36, 0.36)
			elif slab_y == 1 or slab_y == 2:
				c = Color(c.r * 1.13, c.g * 1.11, c.b * 1.05)
			elif slab_y == 15:
				c = Color(c.r * 0.66, c.g * 0.68, c.b * 0.72)

			if (slab_y <= 2 or seam_x) and _hash(x / 3, y / 3, 59) > 0.82:
				c = c.lerp(Color(0.50, 0.66, 0.46), 0.42)

			img.set_pixel(x, y, _qcol(c))
	return ImageTexture.create_from_image(img)
