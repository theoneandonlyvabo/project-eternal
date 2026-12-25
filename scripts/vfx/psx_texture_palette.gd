extends RefCounted
class_name PsxTexturePalette

# Procedural 64x64 Nearest PSX Pixel Textures with Baked Crevices, Mortar & Stepped Shading
# Gives constrained low-poly architecture authentic ULTRAKILL / PS1 crisp pixel detail
# without relying on modern PBR normal maps, roughness maps, or screen-blur filters.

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
			tex = _gen_flagstone_floor()
		"ribbed_tread":
			tex = _gen_ribbed_tread()
		_:
			tex = _gen_ashlar_stone()
	_cache[pattern] = tex
	return tex


static func _hash(x: int, y: int, seed_v: int) -> float:
	var n := (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _quantize_tone(v: float) -> float:
	# Crisp 6-band PSX pixel value quantization
	return clampf(floor(v * 6.0 + 0.5) / 6.0, 0.22, 1.0)


static func _gen_ashlar_stone() -> ImageTexture:
	# 64x64 brutalist dark-fantasy ashlar brick masonry with baked dark mortar & top bevel highlights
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
			var block_tint := 0.84 + (_hash(col_idx, row_idx, 11) - 0.5) * 0.16
			var grain := (_hash(x, y, 29) - 0.5) * 0.14
			var v := block_tint + grain
			if is_mortar:
				v = 0.28
			elif is_shadow_seam:
				v *= 0.62
			elif is_bevel_hi:
				v = minf(1.0, v * 1.16)
			# Occasional pitted PSX stone speckle
			if not is_mortar and _hash(x / 2, y / 2, 71) > 0.90:
				v *= 0.72
			var q := _quantize_tone(v)
			img.set_pixel(x, y, Color(q, q, q, 1.0))
	return ImageTexture.create_from_image(img)


static func _gen_flagstone_floor() -> ImageTexture:
	# 64x64 chunky paved plaza flagstones with baked dark grout lines & weathered stone mottling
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
			var tile_base := 0.84 + (_hash(tx, ty, 3) - 0.5) * 0.14
			var blotch := (_hash(x / 4, y / 4, 19) - 0.5) * 0.16
			var micro := (_hash(x, y, 47) - 0.5) * 0.10
			var v := tile_base + blotch + micro
			if is_grout:
				v = 0.32
			elif is_edge_dark:
				v *= 0.68
			elif is_edge_hi:
				v = minf(1.0, v * 1.12)
			var q := _quantize_tone(v)
			img.set_pixel(x, y, Color(q, q, q, 1.0))
	return ImageTexture.create_from_image(img)


static func _gen_ribbed_tread() -> ImageTexture:
	# 64x64 stepped industrial/medieval ribbed floor & ramp plates (inspired by ULTRAKILL floor grates/stairs)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var rib_y := y % 8
		for x in range(64):
			var panel_border := (x == 0 or x == 63 or y == 0 or y == 63)
			var mid_seam := (x == 31 or x == 32)
			var grain := (_hash(x, y, 83) - 0.5) * 0.12
			var v := 0.84 + grain
			if panel_border:
				v = 0.28
			elif mid_seam:
				v = 0.42
			elif rib_y == 0:
				v = 0.38
			elif rib_y == 1:
				v = minf(1.0, v * 1.18)
			elif rib_y == 7:
				v *= 0.68
			var q := _quantize_tone(v)
			img.set_pixel(x, y, Color(q, q, q, 1.0))
	return ImageTexture.create_from_image(img)
