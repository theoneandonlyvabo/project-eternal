extends RefCounted
class_name PsxTexturePalette

# ETERNAFALL — Context-Driven PSX World (64x64) & Hero Prop (64x64/64x128) Texture Palette (Clean Nearest, Zero Dither)
#   - Repeating world / terrain / architecture textures: 64x64 Nearest (<=16-color RGB555 CLUT); grass flake: 32x32 Nearest
#   - Identity-critical micro-detail props & focal gothic reliefs: 64x64 / 64x128 Nearest (<=24-32 color RGB555 CLUT)

const NATURE_TEX_PATHS := {
	"grass": "res://assets/textures/nature/psx_grass.png",
	"cobblestone": "res://assets/textures/nature/psx_cobblestone.png",
	"dirt": "res://assets/textures/nature/psx_dirt.png",
	"sand": "res://assets/textures/nature/psx_sand.png",
	"clay": "res://assets/textures/nature/psx_clay.png",
	"wood": "res://assets/textures/nature/psx_wood.png",
	"wood_planks": "res://assets/textures/nature/psx_wood_planks.png",
	"leaves": "res://assets/textures/nature/psx_leaves.png",
	"bedrock": "res://assets/textures/nature/psx_bedrock.png",
	"roof": "res://assets/textures/nature/psx_roof.png",
	"grass_flake": "res://assets/textures/nature/psx_grass_flake.png",
	"door_medieval": "res://assets/textures/props/psx_door_medieval.png",
	"chest_medieval": "res://assets/textures/props/psx_chest_medieval.png",
	"gate_portcullis": "res://assets/textures/props/psx_gate_portcullis.png",
	"shrine_carved": "res://assets/textures/props/psx_shrine_carved.png",
	"crate_medieval": "res://assets/textures/props/psx_crate_medieval.png",
	"barrel_medieval": "res://assets/textures/props/psx_barrel_medieval.png",
	"window_medieval": "res://assets/textures/props/psx_window_medieval.png",
	"blade_steel": "res://assets/textures/props/psx_blade_steel.png",
	"hilt_wrapped": "res://assets/textures/props/psx_hilt_wrapped.png",
	"shield_kite": "res://assets/textures/props/psx_shield_kite.png",
	"armor_plate": "res://assets/textures/props/psx_armor_plate.png",
	"tunic_cloth": "res://assets/textures/props/psx_tunic_cloth.png",
	"spawn_cloth": "res://assets/textures/props/psx_spawn_cloth.png",
	"woven_cloth": "res://assets/textures/props/psx_woven_cloth.png",
	# Curated PSX texture library (assets/textures/psx/ — 64x64 repeated world & focal gothic detail, 32x32/64x64 stairs)
	"psx_moss_ground": "res://assets/textures/psx/ground_organic/dark_moss_forest_ground.png",
	"psx_sandstone_dirt": "res://assets/textures/psx/ground_organic/rough_sandstone_dirt.png",
	"psx_cliff_rock": "res://assets/textures/psx/stone_brick/cracked_cliff_rock.png",
	"psx_cracked_ashlar": "res://assets/textures/psx/stone_brick/cracked_grey_ashlar.png",
	"psx_slate_bricks": "res://assets/textures/psx/stone_brick/dark_slate_dungeon_bricks.png",
	"psx_mossy_teal_bricks": "res://assets/textures/psx/stone_brick/mossy_teal_bricks.png",
	"psx_mossy_ashlar": "res://assets/textures/psx/stone_brick/mossy_stone_ashlar.png",
	"psx_mossy_cobble": "res://assets/textures/psx/stone_brick/mossy_cobblestone.png",
	"psx_mossy_flagstone": "res://assets/textures/psx/stone_brick/mossy_green_flagstone.png",
	"psx_stair_stone": "res://assets/textures/psx/stairs/examples/stone_01_stairs.png",
	"psx_stair_stone_02": "res://assets/textures/psx/stairs/examples/stone_02_stairs.png",
	"psx_stair_bricks": "res://assets/textures/psx/stairs/examples/bricks_01_stairs.png",
	"psx_stair_carpet_red": "res://assets/textures/psx/stairs/examples/carpet_red_stairs.png",
	"psx_dirty_brick": "res://assets/textures/psx/stone_brick/dirty_red_brick.png",
	"psx_old_planks": "res://assets/textures/psx/wood_planks/old_weathered_planks.png",
	"psx_medieval_wood": "res://assets/textures/psx/wood_planks/medieval_generic_wood.png",
	"psx_medieval_planks": "res://assets/textures/psx/wood_planks/medieval_wood_planks.png",
	"psx_dirty_wood": "res://assets/textures/psx/wood_planks/dirty_rough_wood.png",
	"psx_dark_planks": "res://assets/textures/psx/wood_planks/dark_dungeon_planks.png",
	"psx_mossy_wood": "res://assets/textures/psx/wood_planks/derelict_mossy_wood.png",
	"psx_damp_plaster": "res://assets/textures/psx/plaster_concrete/damp_moldy_plaster.png",
	"psx_cracked_plaster": "res://assets/textures/psx/plaster_concrete/cracked_plaster_brick.png",
	"psx_riveted_iron": "res://assets/textures/psx/metal_rust/dark_riveted_iron.png",
	"psx_ornate_rug": "res://assets/textures/psx/ground_organic/ornate_crimson_rug.png",
	"psx_worn_curtain": "res://assets/textures/psx/ground_organic/worn_dark_curtain.png",
	"psx_stained_linen": "res://assets/textures/psx/ground_organic/derelict_stained_linen.png",
	"psx_gothic_frieze": "res://assets/textures/psx/gothic_detail/gothic_arch_frieze.png",
	"psx_crypt_skull": "res://assets/textures/psx/gothic_detail/crypt_skull_arch.png",
	"psx_crypt_chevron": "res://assets/textures/psx/gothic_detail/crypt_skull_chevron.png",
	"psx_diamond_grate": "res://assets/textures/psx/gothic_detail/portcullis_diamond_grate.png",
	"psx_rust_grate": "res://assets/textures/psx/gothic_detail/iron_rust_grate.png",
	"psx_iron_door": "res://assets/textures/psx/gothic_detail/dark_double_iron_door.png",
	"psx_prison_bars": "res://assets/textures/psx/gothic_detail/prison_bar_window.png",
	"psx_blood_wall": "res://assets/textures/psx/gothic_detail/blood_stained_wall.png",
	"psx_stained_glass": "res://assets/textures/psx/gothic_detail/psx_stained_glass.png",
	"psx_rose_window": "res://assets/textures/psx/gothic_detail/psx_rose_window.png",
	# Curated Dark Souls / Catacombs 64x64 PSX landscape textures (RGB555 CLUT enforced)
	"ds_limgrave_grass": "res://assets/textures/psx/ground_organic/ds_limgrave_grass.png",
	"ds_forest_moss": "res://assets/textures/psx/ground_organic/ds_forest_moss.png",
	"ds_earth_path": "res://assets/textures/psx/ground_organic/ds_earth_path.png",
	"ds_dark_loam": "res://assets/textures/psx/ground_organic/ds_dark_loam.png",
	"ds_coastal_sand": "res://assets/textures/psx/ground_organic/ds_coastal_sand.png",
	"ds_cliff_strata": "res://assets/textures/psx/stone_brick/ds_cliff_strata.png",
	"ds_mossy_cliff": "res://assets/textures/psx/stone_brick/ds_mossy_cliff.png",
	"ds_mossy_flagstone": "res://assets/textures/psx/stone_brick/ds_mossy_flagstone.png",
	"ds_pebble_riverbed": "res://assets/textures/psx/stone_brick/ds_pebble_riverbed.png",
	"ds_dark_bark": "res://assets/textures/psx/wood_planks/ds_dark_bark.png",
	"cat_woven_rope": "res://assets/textures/psx/ground_organic/cat_woven_rope.png",
	# Additional existing 64x64 PSX medieval house textures (thatch, burlap, weathered stone & timber)
	"psx_thatch": "res://assets/textures/psx/ground_organic/medieval_hay.png",
	"psx_thatch_dried": "res://assets/textures/psx/ground_organic/medieval_hay_dried.png",
	"psx_jute": "res://assets/textures/psx/ground_organic/medieval_jute.png",
	"psx_derelict_wood": "res://assets/textures/psx/wood_planks/derelict_dark_wood.png",
	"psx_studded_planks": "res://assets/textures/psx/wood_planks/dark_studded_planks.png",
	"psx_weathered_ashlar": "res://assets/textures/psx/stone_brick/weathered_ashlar_blocks.png",
	"psx_brown_bricks": "res://assets/textures/psx/stone_brick/brown_dungeon_bricks.png",
	"psx_terracotta": "res://assets/textures/psx/stone_brick/medieval_terracotta.png",
	"psx_worn_concrete": "res://assets/textures/psx/plaster_concrete/worn_stone_concrete.png",
}

const GRASS_FLAKE_SHADER_PATH := "res://assets/shaders/psx_grass_flake.gdshader"
const TERRAIN_SPLAT_SHADER_PATH := "res://assets/shaders/psx_terrain_splat.gdshader"

# Tall wild Elden Ring Limgrave / Dark Fantasy Island meadow grass height range (player height = 1.78m)
const MAX_GRASS_HEIGHT := 0.76
const MIN_GRASS_HEIGHT := 0.34

static var _cache: Dictionary = {}
static var _grass_mats: Array[ShaderMaterial] = []


static func make_psx_material(
	tint: Color,
	pattern: String = "ashlar_stone",
	triplanar_scale: float = 0.45,
	world_triplanar: bool = false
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
	mat.uv1_world_triplanar = world_triplanar
	mat.uv1_triplanar_sharpness = 16.0 if world_triplanar else 8.0
	mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	return mat


static func make_psx_prop_material(tint: Color, pattern: String) -> StandardMaterial3D:
	# Dedicated 1:1 UV-mapped material for identity-critical props (e.g. 64x128 medieval doors)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = tint
	mat.albedo_texture = get_texture(pattern)
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.uv1_triplanar = false
	return mat


static func make_psx_uv_material(tint: Color, pattern: String, uv_repeat: Vector2 = Vector2(2.0, 2.0)) -> StandardMaterial3D:
	# Seamless UV-mapped Gouraud PSX material for cylindrical bark trunks, timber logs & organic foliage canopies
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = tint
	mat.albedo_texture = get_texture(pattern)
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.uv1_triplanar = false
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	return mat


static func make_psx_stair_material(tint: Color, pattern: String = "psx_stair_stone") -> StandardMaterial3D:
	# Dedicated slope-UV Gouraud PSX stair material (uv1_triplanar = false, scale = 1 so vertex UVs control exact tread count)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = tint
	mat.albedo_texture = get_texture(pattern)
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.uv1_triplanar = false
	mat.uv1_scale = Vector3.ONE
	return mat


static func make_grass_flake_material(wind_strength: float = 0.14, wind_speed: float = 2.1) -> ShaderMaterial:
	var sh := load(GRASS_FLAKE_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	if sh != null:
		mat.shader = sh
		mat.set_shader_parameter("flake_texture", get_texture("grass_flake"))
		mat.set_shader_parameter("wind_strength", wind_strength)
		mat.set_shader_parameter("wind_speed", wind_speed)
		_grass_mats.append(mat)
		if _grass_mats.size() > 32:
			_grass_mats.pop_front()
	return mat


static func set_grass_interactor_pos(world_pos: Vector3) -> void:
	for i in range(_grass_mats.size() - 1, -1, -1):
		var m := _grass_mats[i]
		if m == null or not is_instance_valid(m):
			_grass_mats.remove_at(i)
		else:
			m.set_shader_parameter("player_world_pos", world_pos)


static func make_terrain_splat_material(
	grass_pat: String = "grass",
	dirt_pat: String = "dirt",
	stone_pat: String = "bedrock",
	grass_tint: Color = Color(0.84, 0.88, 0.62),
	dirt_tint: Color = Color(0.96, 0.86, 0.72),
	stone_tint: Color = Color(0.84, 0.88, 0.90),
	pavement_pat: String = "psx_mossy_cobble",
	pavement_tint: Color = Color(1.66, 1.60, 1.44),
	uv_scale: float = 0.46
) -> ShaderMaterial:
	var sh := load(TERRAIN_SPLAT_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	if sh != null:
		mat.shader = sh
		mat.set_shader_parameter("tex_grass", get_texture(grass_pat))
		mat.set_shader_parameter("tex_dirt", get_texture(dirt_pat))
		mat.set_shader_parameter("tex_stone", get_texture(stone_pat))
		mat.set_shader_parameter("tex_pavement", get_texture(pavement_pat))
		mat.set_shader_parameter("grass_tint", Vector3(grass_tint.r, grass_tint.g, grass_tint.b))
		mat.set_shader_parameter("dirt_tint", Vector3(dirt_tint.r, dirt_tint.g, dirt_tint.b))
		mat.set_shader_parameter("stone_tint", Vector3(stone_tint.r, stone_tint.g, stone_tint.b))
		mat.set_shader_parameter("pavement_tint", Vector3(pavement_tint.r, pavement_tint.g, pavement_tint.b))
		mat.set_shader_parameter("uv_scale", uv_scale)
	return mat


static func build_single_triangle_grass_mesh(base_width: float = 1.0, base_height: float = 1.0, tip_curl_z: float = 0.10) -> ArrayMesh:
	# Strictly 1 vertical triangle (3 vertices!) per blade instance using oversized bounding UVs:
	#   V0=(-W, 0, 0) UV(-0.5, 1.0) | V1=(+W, 0, 0) UV(1.5, 1.0) | V2=(0, 2*H, 2*curl) UV(0.5, -1.0)
	# Contains the ENTIRE [0..1]x[0..1] 32x32 jabrik straw card unclipped in [-W/2..+W/2] x [0..H]!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(0.0, 0.92, 0.39).normalized()

	st.set_normal(n)
	st.set_uv(Vector2(-0.5, 1.0))
	st.add_vertex(Vector3(-base_width, 0.0, 0.0))

	st.set_normal(n)
	st.set_uv(Vector2(1.5, 1.0))
	st.add_vertex(Vector3(base_width, 0.0, 0.0))

	st.set_normal(n)
	st.set_uv(Vector2(0.5, -1.0))
	st.add_vertex(Vector3(0.0, base_height * 2.0, tip_curl_z * 2.0))

	return st.commit()


static func sample_natural_grass_tone(rng: RandomNumberGenerator) -> Color:
	# Desaturated Elden Ring (Limgrave / Stormveil / Altus) grass tones — NOT bright green!
	# Mixes dusty dried olive-khaki, shadowed umber-moss, storm-sage, and dry golden-wheat stalks.
	var roll := rng.randf()
	if roll < 0.24:
		# Sun-dried Altus/Limgrave golden-wheat & ochre straw
		return Color(rng.randf_range(1.10, 1.28), rng.randf_range(0.96, 1.10), rng.randf_range(0.68, 0.82))
	elif roll < 0.50:
		# Deep weathered mossy-umber shadow clump
		return Color(rng.randf_range(0.74, 0.90), rng.randf_range(0.74, 0.88), rng.randf_range(0.68, 0.82))
	elif roll < 0.80:
		# Classic desaturated Limgrave dusty olive-khaki
		return Color(rng.randf_range(0.94, 1.12), rng.randf_range(0.90, 1.06), rng.randf_range(0.74, 0.88))
	# Cool misty Stormveil sage-grey
	return Color(rng.randf_range(0.82, 0.96), rng.randf_range(0.86, 0.98), rng.randf_range(0.82, 0.96))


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


static func _qcol(c: Color, _x: int = 0, _y: int = 0) -> Color:
	# Clean quantized PS1 15-bit palette steps (no dither checker grain)
	return Color(
		clampf(floor(c.r * 10.0 + 0.5) / 10.0, 0.16, 0.94),
		clampf(floor(c.g * 10.0 + 0.5) / 10.0, 0.16, 0.94),
		clampf(floor(c.b * 10.0 + 0.5) / 10.0, 0.18, 0.94),
		1.0
	)


static func _gen_mossy_ashlar_stone() -> ImageTexture:
	# 64x64 PS1 masonry fallback (4 courses x 2 blocks, 2px mortar, bevel + seam shading)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var row_idx := y / 16
		var ly := y % 16
		var row_off := 16 if (row_idx % 2 == 1) else 0
		for x in range(64):
			var sx := (x + row_off) % 64
			var col_idx := sx / 32
			var lx := sx % 32
			var is_mortar := (ly <= 1 or lx <= 1)
			var is_shadow_seam := (ly >= 14 or lx >= 30)
			var is_bevel_hi := (ly == 2 or lx == 2) and not is_mortar

			var block_warm := (_hash(col_idx, row_idx, 11) - 0.5) * 0.07
			var block_val := 0.80 + (_hash(col_idx, row_idx, 23) - 0.5) * 0.11
			var grain := (_hash(x / 2, y / 2, 29) - 0.5) * 0.05 + (_hash(x, y, 31) - 0.5) * 0.03
			var c := Color(
				block_val + grain + block_warm * 0.5,
				block_val + grain + block_warm * 0.2,
				block_val + grain - block_warm * 0.4
			)
			if is_mortar:
				c = Color(0.46, 0.49, 0.53)
			elif is_shadow_seam:
				c = Color(c.r * 0.78, c.g * 0.80, c.b * 0.83)
			elif is_bevel_hi:
				c = Color(c.r * 1.08, c.g * 1.06, c.b * 1.03)
			# Hairline crack through some blocks
			if not is_mortar and _hash(col_idx, row_idx, 97) > 0.6 and absi(lx - 8 - ly) == 0:
				c = Color(c.r * 0.74, c.g * 0.76, c.b * 0.80)

			var moss_n := _hash(x / 3, y / 3, 71)
			if (ly <= 3 or ly >= 13) and moss_n > 0.76:
				c = c.lerp(Color(0.64, 0.70, 0.56), 0.30)

			img.set_pixel(x, y, _qcol(c, x, y))
	return ImageTexture.create_from_image(img)


static func _gen_weathered_flagstone() -> ImageTexture:
	# 64x64 PS1 weathered flagstone fallback (2x2 offset slabs, mossy grout)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var ty := y / 32
		var ly := y % 32
		var off := 16 if (ty == 1) else 0
		for x in range(64):
			var sx := (x + off) % 64
			var tx := sx / 32
			var lx := sx % 32
			var is_grout := (ly <= 1 or lx <= 1 or (ly >= 16 and ly <= 17 and tx == 0))
			var is_edge_dark := (ly >= 30 or lx >= 30)
			var is_edge_hi := (ly == 2 or lx == 2) and not is_grout

			var tile_base := 0.80 + (_hash(tx, ty, 3) - 0.5) * 0.10
			var warm_bias := (_hash(tx, ty, 37) - 0.5) * 0.06
			var blotch := (_hash(x / 4, y / 4, 19) - 0.5) * 0.07 + (_hash(x, y, 21) - 0.5) * 0.03
			var v := tile_base + blotch
			var c := Color(v + warm_bias * 0.5, v + warm_bias * 0.25, v - warm_bias * 0.3)

			if is_grout:
				var mossy := _hash(x / 3, y / 3, 61) > 0.45
				c = Color(0.46, 0.53, 0.44) if mossy else Color(0.48, 0.50, 0.53)
			elif is_edge_dark:
				c = Color(c.r * 0.80, c.g * 0.82, c.b * 0.84)
			elif is_edge_hi:
				c = Color(c.r * 1.07, c.g * 1.06, c.b * 1.03)

			img.set_pixel(x, y, _qcol(c, x, y))
	return ImageTexture.create_from_image(img)


static func _gen_carved_ruin_steps() -> ImageTexture:
	# 64x64 PS1 carved stone steps fallback (4 treads, offset slab seams, lit nosing + shadowed riser)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var slab_y := y % 16
		var slab_row := y / 16
		for x in range(64):
			var seam_x := ((x + slab_row * 20) % 32) <= 1
			var border_x := (x <= 1 or x >= 62)
			var grain := (_hash(x / 2, y / 2, 83) - 0.5) * 0.05 + (_hash(x, y, 85) - 0.5) * 0.03
			var warm := (_hash(slab_row, x / 16, 13) - 0.5) * 0.055
			var v := 0.80 + grain
			var c := Color(v + warm * 0.5, v + warm * 0.25, v - warm * 0.25)

			if border_x or seam_x:
				c = Color(0.48, 0.50, 0.53)
			elif slab_y <= 1:
				c = Color(0.50, 0.53, 0.52)
			elif slab_y <= 3:
				c = Color(c.r * 1.08, c.g * 1.07, c.b * 1.04)
			elif slab_y >= 13:
				c = Color(c.r * 0.80, c.g * 0.82, c.b * 0.84)

			if (slab_y <= 3 or seam_x) and _hash(x / 3, y / 3, 59) > 0.80:
				c = c.lerp(Color(0.62, 0.68, 0.56), 0.26)

			img.set_pixel(x, y, _qcol(c, x, y))
	return ImageTexture.create_from_image(img)
