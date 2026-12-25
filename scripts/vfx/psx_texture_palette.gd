extends RefCounted
class_name PsxTexturePalette

# ETERNAFALL — Photo-Sampled 64x64 Nearest PSX Nature & Dark-Fantasy Architecture Texture Palette
# Loads the 7 seamless photo-sampled PSX nature textures + 1-triangle grass tuft flake from
# res://assets/textures/nature/ (generated via tools/generate_psx_nature_textures.gd), plus
# painterly architectural masonry patterns — always paired with pure PSX Gouraud PER_VERTEX
# shading, zero PBR specular, and crisp TEXTURE_FILTER_NEAREST.

const NATURE_TEX_PATHS := {
	"grass": "res://assets/textures/nature/psx_grass.png",
	"cobblestone": "res://assets/textures/nature/psx_cobblestone.png",
	"dirt": "res://assets/textures/nature/psx_dirt.png",
	"sand": "res://assets/textures/nature/psx_sand.png",
	"clay": "res://assets/textures/nature/psx_clay.png",
	"wood": "res://assets/textures/nature/psx_wood.png",
	"leaves": "res://assets/textures/nature/psx_leaves.png",
	"grass_flake": "res://assets/textures/nature/psx_grass_flake.png",
}

const GRASS_FLAKE_SHADER_PATH := "res://assets/shaders/psx_grass_flake.gdshader"
const TERRAIN_SPLAT_SHADER_PATH := "res://assets/shaders/psx_terrain_splat.gdshader"

# Strict knee-height cap for player (player height = 1.78m -> knee = 0.48m max!)
const MAX_GRASS_KNEE_HEIGHT := 0.48
const MIN_GRASS_HEIGHT := 0.17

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


static func make_grass_flake_material(wind_strength: float = 0.11, wind_speed: float = 2.0) -> ShaderMaterial:
	var sh := load(GRASS_FLAKE_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	if sh != null:
		mat.shader = sh
		mat.set_shader_parameter("flake_texture", get_texture("grass_flake"))
		mat.set_shader_parameter("wind_strength", wind_strength)
		mat.set_shader_parameter("wind_speed", wind_speed)
	return mat


static func make_terrain_splat_material() -> ShaderMaterial:
	var sh := load(TERRAIN_SPLAT_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	if sh != null:
		mat.shader = sh
		mat.set_shader_parameter("tex_grass", get_texture("grass"))
		mat.set_shader_parameter("tex_dirt", get_texture("dirt"))
		mat.set_shader_parameter("tex_stone", get_texture("cobblestone"))
	return mat


static func build_single_triangle_grass_mesh(base_width: float = 0.44, base_height: float = 0.42, tip_curl_z: float = 0.05) -> ArrayMesh:
	# Strictly 1 vertical triangle flake per blade instance!
	# UV = (0, 1) bottom-left, (1, 1) bottom-right, (0.5, 0) top tip -> matches psx_grass_flake.png 1:1.
	var hw := base_width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(0.0, 0.92, 0.39).normalized()

	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(Vector3(-hw, 0.0, 0.0))

	st.set_normal(n)
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(Vector3(hw, 0.0, 0.0))

	st.set_normal(n)
	st.set_uv(Vector2(0.5, 0.0))
	st.add_vertex(Vector3(0.0, base_height, tip_curl_z))

	return st.commit()


static func sample_natural_grass_tone(rng: RandomNumberGenerator) -> Color:
	# Subtle natural tone variety matching Limgrave / Stormveil / Ghibli meadows:
	# rich olive, deep mossy pine, weathered sage, and occasional sunlit golden-ochre tips!
	var roll := rng.randf()
	if roll < 0.11:
		# Sun-kissed golden-ochre dry meadow tuft
		return Color(rng.randf_range(1.04, 1.22), rng.randf_range(0.94, 1.08), rng.randf_range(0.62, 0.78))
	elif roll < 0.36:
		# Deep shadowed mossy pine tuft
		return Color(rng.randf_range(0.72, 0.88), rng.randf_range(0.78, 0.94), rng.randf_range(0.74, 0.90))
	elif roll < 0.72:
		# Classic rich olive-sage meadow tone
		return Color(rng.randf_range(0.88, 1.06), rng.randf_range(0.92, 1.10), rng.randf_range(0.78, 0.96))
	# Cool twilight heather-green tuft
	return Color(rng.randf_range(0.78, 0.94), rng.randf_range(0.88, 1.04), rng.randf_range(0.84, 1.02))


static func get_texture(pattern: String) -> Texture2D:
	if _cache.has(pattern):
		return _cache[pattern] as Texture2D

	if NATURE_TEX_PATHS.has(pattern):
		var p: String = str(NATURE_TEX_PATHS[pattern])
		var loaded: Texture2D = null
		if ResourceLoader.exists(p):
			loaded = load(p) as Texture2D
		if loaded == null:
			var img := Image.load_from_file(ProjectSettings.globalize_path(p))
			if img != null and not img.is_empty():
				loaded = ImageTexture.create_from_image(img)
		if loaded != null:
			_cache[pattern] = loaded
			return loaded

	var tex: Texture2D = null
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
	return Color(
		clampf(floor(c.r * 7.0 + 0.5) / 7.0, 0.18, 1.0),
		clampf(floor(c.g * 7.0 + 0.5) / 7.0, 0.18, 1.0),
		clampf(floor(c.b * 7.0 + 0.5) / 7.0, 0.20, 1.0),
		1.0
	)


static func _gen_mossy_ashlar_stone() -> ImageTexture:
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

			var block_warm := (_hash(col_idx, row_idx, 11) - 0.5) * 0.10
			var block_val := 0.86 + (_hash(col_idx, row_idx, 23) - 0.5) * 0.14
			var grain := (_hash(x, y, 29) - 0.5) * 0.10
			var c := Color(
				block_val + grain + block_warm * 0.6,
				block_val + grain + block_warm * 0.2,
				block_val + grain - block_warm * 0.5
			)
			if is_mortar:
				c = Color(0.26, 0.30, 0.34)
			elif is_shadow_seam:
				c = Color(c.r * 0.62, c.g * 0.66, c.b * 0.72)
			elif is_bevel_hi:
				c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.06)

			var moss_n := _hash(x / 3, y / 2, 71)
			if (ly <= 3 or ly >= 13) and moss_n > 0.78:
				c = c.lerp(Color(0.56, 0.72, 0.52), 0.48)
			elif not is_mortar and _hash(x / 2, y / 2, 97) > 0.91:
				c = Color(c.r * 0.74, c.g * 0.76, c.b * 0.80)

			img.set_pixel(x, y, _qcol(c))
	return ImageTexture.create_from_image(img)


static func _gen_weathered_flagstone() -> ImageTexture:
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
				var mossy := _hash(x / 2, y / 2, 61) > 0.45
				c = Color(0.32, 0.44, 0.34) if mossy else Color(0.28, 0.30, 0.34)
			elif is_edge_dark:
				c = Color(c.r * 0.68, c.g * 0.70, c.b * 0.74)
			elif is_edge_hi:
				c = Color(c.r * 1.10, c.g * 1.09, c.b * 1.06)

			img.set_pixel(x, y, _qcol(c))
	return ImageTexture.create_from_image(img)


static func _gen_carved_ruin_steps() -> ImageTexture:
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
