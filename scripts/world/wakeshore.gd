@tool
extends Node3D

# ETERNAFALL — Chapter 1: WAKESHORE (Full-Scale 1440m x 928m Open-World Island)
# Built 1:1 from docs/assets/wakeshore_refs/ref_13_wakeshore_island_map_v2.jpg
# Engineering rules applied from Coding Quests ("The Hidden Rules That Make Open Worlds Look Natural"):
#   1. River-First Valley Drainage + 3-Layer Stacked Noise + 3-Tier Slope Splatting (Flat=Grass, Moderate=Earth, Steep=Rock)
#   2. Rule-Based Multi-Species Forest (`ChunkedForestLOD`):
#        - Grid light-competition spacing (max 1 large tree per 7.4m cell)
#        - Hard exclusion masks (roads, river edges, beaches, cliffs, alpine summits)
#        - FastNoiseLite density map + soft probabilistic edge thinning (zero scissor-cut forest borders!)
#        - 3 species (Tall Coastal Pine, Broadleaf Valley Oak, Pale Wind Birch) + 3-Tier LODs (3D -> Simple 3D -> 2D Billboard!)
#   3. Player-Centered Performance Bubbles:
#        - `DynamicGrassBubble`: 68m lush moving grass rug + 104m outer thin ring (world-grid hashed -> zero jitter!)
#        - Dynamic Terrain Collision Bubble (~260m chunk radius = >130m solid floor around player!)
#        - Dynamic Tree Trunk Collider Pool (64 nearest trunks within ~55m of player)
#   4. The Light & The Air: low side-angled sun + sky-sphere ground-bounce ambient cheat + balanced horizon fog (740m)
#   5. Natural Horizon Sightlines ("Somewhere to Go"): Giant Lone Hero Trees & Standing Rock Crowns on ridges

@export var landscape_only: bool = true:
	set(v):
		if landscape_only == v:
			return
		landscape_only = v
		if is_inside_tree():
			_rebuild_world()
@export var show_dirt_trails: bool = true:
	set(v):
		if show_dirt_trails == v:
			return
		show_dirt_trails = v
		if is_inside_tree():
			_rebuild_world()
@export var show_bridges: bool = true:
	set(v):
		if show_bridges == v:
			return
		show_bridges = v
		if is_inside_tree():
			_rebuild_world()
@export var show_fog_and_mist: bool = false:
	set(v):
		if show_fog_and_mist == v:
			return
		show_fog_and_mist = v
		if is_inside_tree():
			_rebuild_world()

@export var cell_size: float = 4.0
@export var chunk_cols_x: int = 6
@export var chunk_cols_z: int = 4
@export var forest_grid_spacing: float = 7.4
@export var bush_count: int = 1600
@export var fern_count: int = 2400
@export var rock_count: int = 750
@export var world_seed: int = 2026

const GENERATED_CONTAINER_NAME := "_GeneratedWakeshore"
const HEIGHTMAP_PATH := "res://assets/terrain/wakeshore_heightmap.png"
const FEATURES_PATH := "res://assets/terrain/wakeshore_features.png"

const WORLD_MIN_X: float = -720.0
const WORLD_MAX_X: float = 720.0
const WORLD_MIN_Z: float = -464.0
const WORLD_MAX_Z: float = 464.0
const HEIGHT_MIN_Y: float = -22.0
const HEIGHT_MAX_Y: float = 118.0
const SEA_LEVEL_Y: float = 0.0
const TERRAIN_COLLISION_BUBBLE_RADIUS: float = 285.0

const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/entities/npcs/npc_story.tscn")

const LANDMARKS: Dictionary = {
	"lookout_a_nw_islet": Vector2(-580.0, -339.0),
	"lookout_b_ne_islet": Vector2(198.0, -364.0),
	"lookout_c_east_cape": Vector2(572.0, -27.0),
	"lookout_d_south_islet": Vector2(176.0, 356.0),
	"village_a_sw": Vector2(-486.0, 48.0),
	"village_b_nw_bay": Vector2(-133.0, -260.0),
	"village_c_north_pen": Vector2(-14.0, -374.0),
	"village_d_central_hub": Vector2(220.0, -66.0),
	"village_e_se_beach": Vector2(259.0, 138.0),
	"mine_a": Vector2(-112.0, -145.0),
	"mine_b_north_pen": Vector2(29.0, -378.0),
	"mine_c": Vector2(198.0, -138.0),
	"mine_d": Vector2(266.0, 74.0),
	"fort_ne_coast": Vector2(266.0, -217.0),
	"ruined_temple_south": Vector2(-14.0, 195.0),
	"sea_cave_cliff_cove": Vector2(38.0, -174.0),
}

# Static lossless terrain cache (16-bit PNG heightfield + feature masks)
static var _data_loaded: bool = false
static var _hm_w: int = 0
static var _hm_h: int = 0
static var _hm_heights: PackedFloat32Array = PackedFloat32Array()
static var _hm_mtn: PackedFloat32Array = PackedFloat32Array()
static var _ft_road: PackedFloat32Array = PackedFloat32Array()
static var _ft_river: PackedFloat32Array = PackedFloat32Array()
static var _ft_beach: PackedFloat32Array = PackedFloat32Array()
static var _ft_land: PackedFloat32Array = PackedFloat32Array()

@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var _sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D")

var _storm_rng := RandomNumberGenerator.new()
var _next_flash_timer: float = 3.2
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.58
var _base_sun_energy: float = 0.92
var _base_sun_color: Color = Color(0.84, 0.88, 0.78, 1.0)
var _area_overlay: AreaTitleOverlay = null
var _ocean_death_cooldown: int = 0

# Runtime Player-Centered Collision Bubble & Moving Grass Bubble state
var _terrain_chunk_colliders: Array[Dictionary] = [] # {col: CollisionShape3D, center: Vector2}
var _last_terrain_bubble_pos: Vector2 = Vector2(999999.0, 999999.0)
var _grass_bubble: DynamicGrassBubble = null
var _forest_lod: ChunkedForestLOD = null


# ---------------------------------------------------------------------------
# FAST BILINEAR HEIGHTMAP & FEATURE MASK SAMPLING (16-bit precision)
# ---------------------------------------------------------------------------

static func _ensure_terrain_data_loaded() -> void:
	if _data_loaded:
		return
	var hm_img := _load_png_lossless(HEIGHTMAP_PATH)
	var ft_img := _load_png_lossless(FEATURES_PATH)
	if hm_img == null or ft_img == null:
		push_error("Wakeshore: Failed to load terrain PNGs (%s, %s)" % [HEIGHTMAP_PATH, FEATURES_PATH])
		return
	_hm_w = hm_img.get_width()
	_hm_h = hm_img.get_height()
	var n := _hm_w * _hm_h
	_hm_heights.resize(n)
	_hm_mtn.resize(n)
	_ft_road.resize(n)
	_ft_river.resize(n)
	_ft_beach.resize(n)
	_ft_land.resize(n)

	var hm_raw := hm_img.get_data()
	var ft_raw := ft_img.get_data()
	var inv_u16 := (HEIGHT_MAX_Y - HEIGHT_MIN_Y) / 65535.0
	var inv_u8 := 1.0 / 255.0
	for i in range(n):
		var o := i * 4
		var u16 := (int(hm_raw[o]) << 8) | int(hm_raw[o + 1])
		_hm_heights[i] = HEIGHT_MIN_Y + float(u16) * inv_u16
		_hm_mtn[i] = float(hm_raw[o + 2]) * inv_u8
		_ft_road[i] = float(ft_raw[o]) * inv_u8
		_ft_river[i] = float(ft_raw[o + 1]) * inv_u8
		_ft_beach[i] = float(ft_raw[o + 2]) * inv_u8
		_ft_land[i] = float(ft_raw[o + 3]) * inv_u8
	_data_loaded = true


static func _load_png_lossless(res_path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(res_path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func _sample_bilinear(arr: PackedFloat32Array, x: float, z: float, default_val: float = 0.0) -> float:
	_ensure_terrain_data_loaded()
	if not _data_loaded or arr.is_empty():
		return default_val
	var u := clampf((x - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X), 0.0, 1.0)
	var v := clampf((z - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z), 0.0, 1.0)
	var fx := u * float(_hm_w - 1)
	var fz := v * float(_hm_h - 1)
	var x0 := int(floor(fx))
	var z0 := int(floor(fz))
	var x1 := mini(_hm_w - 1, x0 + 1)
	var z1 := mini(_hm_h - 1, z0 + 1)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var r0 := z0 * _hm_w
	var r1 := z1 * _hm_w
	return lerpf(lerpf(arr[r0 + x0], arr[r0 + x1], tx), lerpf(arr[r1 + x0], arr[r1 + x1], tx), tz)


static func get_terrain_height(x: float, z: float) -> float:
	return _sample_bilinear(_hm_heights, x, z, -16.0)


static func get_road_weight(x: float, z: float) -> float:
	return _sample_bilinear(_ft_road, x, z, 0.0)


static func get_river_weight(x: float, z: float) -> float:
	return _sample_bilinear(_ft_river, x, z, 0.0)


static func get_beach_weight(x: float, z: float) -> float:
	return _sample_bilinear(_ft_beach, x, z, 0.0)


static func get_land_weight(x: float, z: float) -> float:
	return _sample_bilinear(_ft_land, x, z, 0.0)


static func get_terrain_slope_y(x: float, z: float) -> float:
	var eps := 3.0
	var hx := get_terrain_height(x + eps, z) - get_terrain_height(x - eps, z)
	var hz := get_terrain_height(x, z + eps) - get_terrain_height(x, z - eps)
	return Vector3(-hx, 2.0 * eps, -hz).normalized().y


static func map_px_to_world(mx: float, my: float) -> Vector2:
	return Vector2(
		WORLD_MIN_X + (mx / 800.0) * (WORLD_MAX_X - WORLD_MIN_X),
		WORLD_MIN_Z + (my / 518.0) * (WORLD_MAX_Z - WORLD_MIN_Z)
	)


# ---------------------------------------------------------------------------
# LIFECYCLE & RUNTIME PERFORMANCE BUBBLES
# ---------------------------------------------------------------------------

func _ready() -> void:
	_rebuild_world()
	_storm_rng.randomize()
	if _sun_light:
		_base_sun_energy = _sun_light.light_energy
		_base_sun_color = _sun_light.light_color
	if not Engine.is_editor_hint():
		_area_overlay = AreaTitleOverlay.new()
		_area_overlay.name = "AreaTitleOverlay"
		add_child(_area_overlay)
		call_deferred("_setup_player_spawn")


func _setup_player_spawn() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	var hub: Vector2 = LANDMARKS["village_d_central_hub"]
	var spawn_y := get_terrain_height(hub.x, hub.y) + 0.35
	player.global_position = Vector3(hub.x, spawn_y, hub.y)
	var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw:
		cam_yaw.rotation.y = deg_to_rad(65.0)
	var vis := player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = atan2(-sin(deg_to_rad(65.0)), -cos(deg_to_rad(65.0)))

	# Refresh player-centered terrain collision bubble immediately around spawn!
	_update_terrain_collision_bubble(hub)

	if "inventory" in player and player.inventory != null and player.inventory.has_method("apply_wakeshore_cold_open_loadout"):
		player.inventory.apply_wakeshore_cold_open_loadout()
	if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("set_zone_name"):
		player.player_hud.set_zone_name("WAKESHORE")
	if player.has_signal("player_respawned") and not player.player_respawned.is_connected(_on_player_respawned):
		player.player_respawned.connect(_on_player_respawned)
	if _area_overlay:
		_area_overlay.show_area_arrival("WAKESHORE", true, "", "")


func _on_player_respawned() -> void:
	if _area_overlay != null:
		_area_overlay.show_area_arrival("WAKESHORE", true, "", "")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)
	_enforce_instant_death_ocean()
	var player := get_node_or_null("Player") as Node3D
	if player != null:
		var p2 := Vector2(player.global_position.x, player.global_position.z)
		if p2.distance_squared_to(_last_terrain_bubble_pos) >= 18.0 * 18.0:
			_update_terrain_collision_bubble(p2)


func _update_terrain_collision_bubble(center: Vector2) -> void:
	# Coding Quests 12:30 trick: keep solid terrain physics collision active strictly inside the moving
	# bubble around the player (and active gameplay entities when landscape_only=false), leaving distant
	# chunks visual-only to slash physics broadphase overhead!
	_last_terrain_bubble_pos = center
	var r2 := TERRAIN_COLLISION_BUBBLE_RADIUS * TERRAIN_COLLISION_BUBBLE_RADIUS
	for entry in _terrain_chunk_colliders:
		var col: CollisionShape3D = entry["col"]
		if col == null or not is_instance_valid(col):
			continue
		var cpos: Vector2 = entry["center"]
		var keep_active := (not landscape_only) or (cpos.distance_squared_to(center) <= r2)
		col.disabled = not keep_active


func get_active_terrain_collider_count() -> int:
	var n := 0
	for entry in _terrain_chunk_colliders:
		var col: CollisionShape3D = entry["col"]
		if col != null and is_instance_valid(col) and not col.disabled:
			n += 1
	return n


func _enforce_instant_death_ocean() -> void:
	if _ocean_death_cooldown > 0:
		_ocean_death_cooldown -= 1
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if player == null:
		return
	if player.global_position.y < SEA_LEVEL_Y - 0.65:
		_ocean_death_cooldown = 90
		if player.has_method("trigger_instant_death"):
			player.trigger_instant_death()


func _update_distant_storm_lightning(delta: float) -> void:
	var sky_mat: ShaderMaterial = null
	if _world_env and _world_env.environment and _world_env.environment.sky:
		sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial
	if sky_mat == null:
		return
	if _flash_elapsed < 0.0:
		_next_flash_timer -= delta
		if _next_flash_timer <= 0.0:
			_flash_elapsed = 0.0
			_flash_duration = _storm_rng.randf_range(0.38, 0.68)
			_next_flash_timer = _storm_rng.randf_range(4.5, 10.5)
			var az := _storm_rng.randf_range(-2.6, 1.8)
			var el := _storm_rng.randf_range(0.22, 0.48)
			sky_mat.set_shader_parameter("lightning_dir", Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized())
		return
	_flash_elapsed += delta
	var t := _flash_elapsed / _flash_duration
	var strength := 0.0
	if t >= 1.0:
		_flash_elapsed = -1.0
	else:
		strength = clampf(exp(-pow((t - 0.14) / 0.09, 2.0)) + exp(-pow((t - 0.46) / 0.14, 2.0)) * 0.78, 0.0, 1.25)
	sky_mat.set_shader_parameter("lightning_strength", strength)
	if _sun_light:
		_sun_light.light_energy = _base_sun_energy + strength * 0.42
		_sun_light.light_color = _base_sun_color.lerp(Color(0.36, 1.0, 0.60, 1.0), clampf(strength * 0.50, 0.0, 0.58))


# ---------------------------------------------------------------------------
# MASTER WORLD BUILDER
# ---------------------------------------------------------------------------

func _rebuild_world() -> void:
	_ensure_terrain_data_loaded()
	_terrain_chunk_colliders.clear()
	_last_terrain_bubble_pos = Vector2(999999.0, 999999.0)
	_grass_bubble = null
	_forest_lod = null

	var existing := get_node_or_null(GENERATED_CONTAINER_NAME)
	if existing:
		remove_child(existing)
		existing.queue_free()

	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		we.environment.fog_enabled = show_fog_and_mist

	var container := Node3D.new()
	container.name = GENERATED_CONTAINER_NAME
	add_child(container)

	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed

	_build_chunked_terrain(container)
	_build_ocean_and_shallow_rivers(container)
	if show_bridges:
		_build_reusable_island_bridges(container)
	_build_natural_sightlines_and_forest(container, rng)
	if not landscape_only:
		_build_gameplay_entities_layer(container)


# ---------------------------------------------------------------------------
# 1. CHUNKED INDEXED PSX TERRAIN + 3-TIER SLOPE SPLATTING
# ---------------------------------------------------------------------------

func _build_chunked_terrain(parent: Node3D) -> void:
	var terrain_root := Node3D.new()
	terrain_root.name = "TerrainChunks"
	parent.add_child(terrain_root)

	var total_cols_x := int(roundf((WORLD_MAX_X - WORLD_MIN_X) / cell_size))
	var total_cols_z := int(roundf((WORLD_MAX_Z - WORLD_MIN_Z) / cell_size))
	var vx_total := total_cols_x + 1
	var vz_total := total_cols_z + 1
	var grid_n := vx_total * vz_total

	var heights := PackedFloat32Array()
	heights.resize(grid_n)
	for gz in range(vz_total):
		var wz := WORLD_MIN_Z + float(gz) * cell_size
		var row_off := gz * vx_total
		for gx in range(vx_total):
			heights[row_off + gx] = get_terrain_height(WORLD_MIN_X + float(gx) * cell_size, wz)

	var v_normals := PackedVector3Array()
	var v_colors := PackedColorArray()
	v_normals.resize(grid_n)
	v_colors.resize(grid_n)
	var two_cell := cell_size * 2.0
	for gz in range(vz_total):
		var wz := WORLD_MIN_Z + float(gz) * cell_size
		var gz_m := maxi(0, gz - 1)
		var gz_p := mini(vz_total - 1, gz + 1)
		var row_off := gz * vx_total
		for gx in range(vx_total):
			var wx := WORLD_MIN_X + float(gx) * cell_size
			var gx_m := maxi(0, gx - 1)
			var gx_p := mini(vx_total - 1, gx + 1)
			var h_c := heights[row_off + gx]
			var h_l := heights[row_off + gx_m]
			var h_r := heights[row_off + gx_p]
			var h_u := heights[gz_m * vx_total + gx]
			var h_d := heights[gz_p * vx_total + gx]
			var n := Vector3(h_l - h_r, two_cell, h_u - h_d).normalized()
			var avg_nb := (h_l + h_r + h_u + h_d) * 0.25
			v_normals[row_off + gx] = n
			v_colors[row_off + gx] = _sample_terrain_layers(Vector3(wx, h_c, wz), n, avg_nb - h_c)

	# 4-layer PSX splat material using curated 64x64 Dark Souls / Limgrave RGB555 textures at crisp 0.44 scale!
	#   Layer 0 (Base / Triplanar Sheer Cliff Walls): ds_cliff_strata (horizontal stratified charcoal-grey rock!)
	#   Layer 1 (Flat & Rolling Plateaus):            ds_limgrave_grass (moody olive-sage grass)
	#   Layer 2 (Trails, Banks & Shores):             ds_earth_path (gritty dark weathered medieval dirt)
	#   Layer 3 (Worn Flagstone & Riverbeds):         ds_mossy_flagstone (moss-cracked stone slabs)
	var terrain_mat := PsxTexturePalette.make_terrain_splat_material(
		"ds_limgrave_grass",
		"ds_earth_path",
		"ds_cliff_strata",
		Color(1.48, 1.56, 1.38),
		Color(1.42, 1.36, 1.24),
		Color(1.52, 1.54, 1.50),
		"ds_mossy_flagstone",
		Color(1.55, 1.55, 1.46),
		0.44
	)

	var step_x := int(ceilf(float(total_cols_x) / float(chunk_cols_x)))
	var step_z := int(ceilf(float(total_cols_z) / float(chunk_cols_z)))

	for cz in range(chunk_cols_z):
		var z_start := cz * step_z
		var z_end := mini(total_cols_z, z_start + step_z)
		if z_start >= z_end:
			continue
		for cx in range(chunk_cols_x):
			var x_start := cx * step_x
			var x_end := mini(total_cols_x, x_start + step_x)
			if x_start >= x_end:
				continue
			_build_terrain_chunk(
				terrain_root, cx, cz,
				x_start, x_end, z_start, z_end,
				vx_total, heights, v_normals, v_colors, terrain_mat
			)


func _build_terrain_chunk(
	parent: Node3D,
	cx: int, cz: int,
	x_start: int, x_end: int,
	z_start: int, z_end: int,
	vx_total: int,
	heights: PackedFloat32Array,
	v_normals: PackedVector3Array,
	v_colors: PackedColorArray,
	terrain_mat: Material
) -> void:
	var cols_x := x_end - x_start
	var cols_z := z_end - z_start
	var v_w := cols_x + 1
	var v_h := cols_z + 1
	var v_count := v_w * v_h

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(v_count)
	norms.resize(v_count)
	cols.resize(v_count)

	var vi := 0
	for lz in range(v_h):
		var gz := z_start + lz
		var wz := WORLD_MIN_Z + float(gz) * cell_size
		var g_row := gz * vx_total
		for lx in range(v_w):
			var gx := x_start + lx
			var wx := WORLD_MIN_X + float(gx) * cell_size
			var gi := g_row + gx
			verts[vi] = Vector3(wx, heights[gi], wz)
			norms[vi] = v_normals[gi]
			cols[vi] = v_colors[gi]
			vi += 1

	var indices := PackedInt32Array()
	indices.resize(cols_x * cols_z * 6)
	var ii := 0
	for lz in range(cols_z):
		var r0 := lz * v_w
		var r1 := (lz + 1) * v_w
		for lx in range(cols_x):
			var i00 := r0 + lx
			var i10 := r0 + lx + 1
			var i01 := r1 + lx
			var i11 := r1 + lx + 1
			indices[ii] = i00; indices[ii + 1] = i10; indices[ii + 2] = i11
			indices[ii + 3] = i00; indices[ii + 4] = i11; indices[ii + 5] = i01
			ii += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, terrain_mat)

	var body := StaticBody3D.new()
	body.name = "TerrainChunk_%d_%d" % [cx, cz]
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = mesh.create_trimesh_shape()
	body.add_child(col_shape)

	var chunk_center := Vector2(
		WORLD_MIN_X + (float(x_start + x_end) * 0.5) * cell_size,
		WORLD_MIN_Z + (float(z_start + z_end) * 0.5) * cell_size
	)
	_terrain_chunk_colliders.append({"col": col_shape, "center": chunk_center})


func _sample_terrain_layers(pos: Vector3, normal: Vector3, concavity: float) -> Color:
	var road_w := get_road_weight(pos.x, pos.z) if show_dirt_trails else 0.0
	var river_w := get_river_weight(pos.x, pos.z)
	var beach_w := get_beach_weight(pos.x, pos.z)

	# ELDEN RING LIMGRAVE PLATEAU SPLATTING:
	#   - Flat/rolling plateau tops (normal.y > 0.83) stay lush mossy olive grass even on high cliff mesas!
	#   - Sheer cliff walls (normal.y < 0.80) expose crisp triplanar stratified dark rock (`ds_cliff_strata`)!
	#   - Subtle dark earth transition (`ds_earth_path`) only along roadbed margins, cliff lips, shores & banks!
	#   - Mossy weathered flagstones (`ds_mossy_flagstone`) embedded in ancient road centers & shallow riverbeds!
	var above_shore := smoothstep(0.5, 2.2, pos.y)
	var below_crag := 1.0 - smoothstep(56.0, 68.0, pos.y)
	var grass_w := clampf(smoothstep(0.79, 0.90, normal.y) * above_shore * below_crag, 0.0, 1.0)

	# Subtle eroded earth lip at cliff rims + dark dirt along trails & shores (NEVER neon yellow sand!)
	var cliff_lip_earth := smoothstep(0.74, 0.82, normal.y) * (1.0 - smoothstep(0.84, 0.91, normal.y)) * above_shore * below_crag * 0.55
	var shore_earth := maxf(
		beach_w * (1.0 - smoothstep(2.0, 6.5, pos.y)) * 0.85,
		(1.0 - smoothstep(0.0, 1.9, absf(pos.y - 0.7))) * smoothstep(0.80, 0.94, normal.y) * 0.68
	)
	var dirt_w := clampf(maxf(maxf(road_w * 0.90, shore_earth), cliff_lip_earth), 0.0, 1.0)

	# Broken mossy flagstones peeking through main road centers & wet stony riverbeds (ref Image 2!)
	var road_stones := smoothstep(0.45, 0.88, road_w) * (0.45 + 0.35 * sin(pos.x * 0.09) * cos(pos.z * 0.09))
	var pave_w := clampf(maxf(river_w * 0.85, road_stones), 0.0, 1.0)

	# Rich crevice / cliff-foot / wet-shoreline AO (NO fake chalky snow peaks!)
	var ao := clampf(1.0 - concavity * 0.16, 0.52, 1.04)
	ao *= lerpf(1.0, 0.64, 1.0 - smoothstep(-0.8, 1.9, pos.y))
	ao *= lerpf(1.0, 0.76, river_w * 0.68)
	return Color(dirt_w, grass_w, ao, pave_w)


# ---------------------------------------------------------------------------
# 2. OCEAN, INLAND FJORD, SHALLOW WADEABLE MOUNTAIN RIVERS & OPTIONAL MIST
# ---------------------------------------------------------------------------

func _build_ocean_and_shallow_rivers(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "OceanAndShallowRivers"
	parent.add_child(root)

	var sea_mat := StandardMaterial3D.new()
	sea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sea_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea_mat.albedo_color = Color(0.08, 0.17, 0.21, 0.92)
	sea_mat.roughness = 1.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(3800.0, 3800.0)
	plane.subdivide_width = 36
	plane.subdivide_depth = 36
	var water_mi := MeshInstance3D.new()
	water_mi.name = "SeaSurface"
	water_mi.mesh = plane
	water_mi.material_override = sea_mat
	water_mi.position = Vector3(0.0, SEA_LEVEL_Y, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)

	var raw_rivers_px := [
		[[278, 232], [252, 238], [222, 240], [200, 246], [190, 266], [170, 276], [160, 298], [144, 304], [126, 292]],
		[[318, 174], [314, 192], [304, 210], [294, 224]],
		[[378, 214], [394, 228], [404, 248], [418, 258]],
		[[422, 250], [444, 238], [464, 252], [470, 272]],
		[[420, 326], [412, 348], [404, 372], [398, 396], [384, 418]],
		[[468, 324], [452, 340], [432, 352], [408, 364]],
		[[604, 332], [588, 348], [572, 354], [558, 348]],
	]
	var river_polylines_world: Array = []
	for poly_px in raw_rivers_px:
		var wpoly: Array[Vector2] = []
		for pt in poly_px:
			wpoly.append(map_px_to_world(float(pt[0]), float(pt[1])))
		river_polylines_world.append(wpoly)

	ModularNatureKit.build_shallow_rivers_node(
		root, river_polylines_world, Callable(self, "_get_height_cb"), 5.4, 0.45, SEA_LEVEL_Y, "ShallowMountainRivers"
	)

	var spire_mesh := ModularNatureKit.build_sea_spire_mesh()
	var spire_xforms: Array[Transform3D] = []
	for sp in [
		{"p": Vector3(-690.0, -10.0, -140.0), "s": Vector3(16.0, 58.0, 16.0), "r": Vector3(0.08, 0.4, -0.10)},
		{"p": Vector3(-650.0, -10.0, 330.0), "s": Vector3(14.0, 48.0, 14.0), "r": Vector3(-0.06, 1.2, 0.12)},
		{"p": Vector3(-180.0, -10.0, -430.0), "s": Vector3(18.0, 66.0, 18.0), "r": Vector3(0.05, 0.8, 0.08)},
		{"p": Vector3(440.0, -10.0, -420.0), "s": Vector3(17.0, 62.0, 17.0), "r": Vector3(-0.07, 2.1, -0.10)},
		{"p": Vector3(685.0, -10.0, -240.0), "s": Vector3(16.0, 54.0, 16.0), "r": Vector3(0.06, -0.5, 0.12)},
		{"p": Vector3(670.0, -10.0, 260.0), "s": Vector3(18.0, 60.0, 18.0), "r": Vector3(-0.05, 1.5, -0.11)},
		{"p": Vector3(-40.0, -10.0, 440.0), "s": Vector3(15.0, 50.0, 15.0), "r": Vector3(0.07, 0.2, 0.09)},
	]:
		spire_xforms.append(Transform3D(Basis.from_euler(sp["r"]).scaled_local(sp["s"]), sp["p"]))
	ModularNatureKit.create_multimesh_layer(root, spire_mesh, spire_xforms, [], "OuterStormSeaSpires")

	if show_fog_and_mist:
		for mp in [
			Vector3(-172.0, 4.0, -46.0),
			Vector3(38.0, 4.5, -205.0),
			Vector3(220.0, 41.0, -66.0),
			Vector3(-486.0, 15.0, 48.0),
			Vector3(196.0, 12.0, -430.0),
			Vector3(176.0, 10.0, 295.0),
		]:
			var mist := PsxMistCard.new()
			mist.mist_color = Color(0.24, 0.31, 0.28, 1.0)
			mist.mist_alpha = 0.24
			mist.card_size = Vector2(72.0, 14.0)
			mist.layer_count = 3
			mist.drift_speed = 0.011
			mist.position = mp
			root.add_child(mist)


func _get_height_cb(x: float, z: float) -> float:
	return get_terrain_height(x, z)


func _get_slope_cb(x: float, z: float) -> float:
	return get_terrain_slope_y(x, z)


func _get_land_cb(x: float, z: float) -> float:
	return get_land_weight(x, z)


func _get_road_cb(x: float, z: float) -> float:
	return get_road_weight(x, z)


func _get_river_cb(x: float, z: float) -> float:
	return get_river_weight(x, z)


func _is_valid_grass_spot(x: float, z: float) -> bool:
	return get_land_weight(x, z) >= 0.85 and get_road_weight(x, z) <= 0.22 and get_river_weight(x, z) <= 0.22


# ---------------------------------------------------------------------------
# 3. REUSABLE MODULAR BRIDGES (Offshore Islets A, B, D + Mainland Stone Bridge at B)
# ---------------------------------------------------------------------------

func _build_reusable_island_bridges(parent: Node3D) -> void:
	var bridges := Node3D.new()
	bridges.name = "ReusableIslandBridges"
	parent.add_child(bridges)

	# 1. NW Offshore Islet (Lookout A) <-> Main Island NW Headland (~80m Rope Bridge)
	var nw_a := Vector3(-574.0, get_terrain_height(-574.0, -335.0) + 0.35, -335.0)
	var nw_b := Vector3(-502.0, get_terrain_height(-502.0, -300.0) + 0.35, -300.0)
	ModularRopeBridge.create_between(bridges, nw_a, nw_b, 2.8, 3.2, 101, "Bridge_NW_LookoutA", 0.03)

	# 2. Northern Peninsula <-> NE Offshore Islet (Lookout B) (~52m Rope Bridge)
	var ne_a := Vector3(112.0, get_terrain_height(112.0, -352.0) + 0.35, -352.0)
	var ne_b := Vector3(164.0, get_terrain_height(164.0, -359.0) + 0.35, -359.0)
	ModularRopeBridge.create_between(bridges, ne_a, ne_b, 2.8, 1.4, 202, "Bridge_NE_LookoutB", 0.02)

	# 3. Main Island South Cliff <-> South Offshore Islet (Lookout D) (~117m Sweeping Rope Bridge)
	var s_a := Vector3(178.0, get_terrain_height(178.0, 236.0) + 0.35, 236.0)
	var s_b := Vector3(176.0, get_terrain_height(176.0, 353.0) + 0.35, 353.0)
	ModularRopeBridge.create_between(bridges, s_a, s_b, 2.8, 2.6, 303, "Bridge_South_LookoutD", 0.04)

	# 4. Monumental British-Style Stone Great Bridge launching North from B toward the Mainland!
	var mb_start := Vector3(196.0, get_terrain_height(196.0, -376.0) + 0.45, -376.0)
	var mb_end := Vector3(196.0, mb_start.y, -498.0)
	ModularStoneBridge.create_between(bridges, mb_start, mb_end, 6.6, 7, "MainlandGreatBridge_B")


# ---------------------------------------------------------------------------
# 4. RULE-BASED MULTI-SPECIES FOREST + LODS + MOVING GRASS BUBBLE + NATURAL SIGHTLINES
# ---------------------------------------------------------------------------

func _build_natural_sightlines_and_forest(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var nature := Node3D.new()
	nature.name = "ReusableNatureLayers"
	parent.add_child(nature)

	var player := get_node_or_null("Player") as Node3D

	# A. Rule-Based Multi-Species Chunked Forest with 3-Tier LODs (Pine, Oak, Birch -> Simple 3D -> 2D Billboard!)
	var forest := ChunkedForestLOD.new()
	forest.name = "ChunkedForestLOD"
	forest.grid_cell_size = forest_grid_spacing
	forest.chunk_cols_x = chunk_cols_x
	forest.chunk_cols_z = chunk_cols_z
	nature.add_child(forest)
	forest.build_forest(
		WORLD_MIN_X + 34.0, WORLD_MAX_X - 34.0,
		WORLD_MIN_Z + 30.0, WORLD_MAX_Z - 30.0,
		world_seed,
		Callable(self, "_get_height_cb"),
		Callable(self, "_get_slope_cb"),
		Callable(self, "_get_land_cb"),
		Callable(self, "_get_road_cb"),
		Callable(self, "_get_river_cb"),
		player
	)
	_forest_lod = forest

	# B. Natural Horizon Sightline Pulls ("Somewhere to Go" — Giant Lone Trees & Crowns of Rocks!)
	var sightlines := Node3D.new()
	sightlines.name = "NaturalHorizonSightlines"
	nature.add_child(sightlines)
	for gt in [
		{"name": "GiantHeroTree_WestOverlook", "p": Vector2(-348.0, -68.0), "sc": 2.7, "seed": 71},
		{"name": "GiantHeroTree_CentralRidge", "p": Vector2(122.0, -162.0), "sc": 2.8, "seed": 72},
		{"name": "GiantHeroTree_SouthKnoll",   "p": Vector2(64.0, 212.0),   "sc": 2.6, "seed": 73},
	]:
		var gp: Vector2 = gt["p"]
		ModularNatureKit.build_giant_hero_tree(
			sightlines, Vector3(gp.x, get_terrain_height(gp.x, gp.y), gp.y), float(gt["sc"]), int(gt["seed"]), str(gt["name"])
		)
	for rc in [
		{"name": "RockCrown_NWSummit",  "p": Vector2(-436.0, -242.0), "r": 10.5, "seed": 91},
		{"name": "RockCrown_EastRidge", "p": Vector2(412.0, -112.0),  "r": 11.0, "seed": 92},
	]:
		var rp: Vector2 = rc["p"]
		ModularNatureKit.build_rock_crown_landmark(
			sightlines, Vector3(rp.x, get_terrain_height(rp.x, rp.y), rp.y), float(rc["r"]), int(rc["seed"]), str(rc["name"])
		)

	# C. Understory Scatter: Bushes, Shaded Forest Ferns & Coastal Boulders (with distance culling!)
	var bush_xforms: Array[Transform3D] = []
	var bush_colors: Array[Color] = []
	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 8:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 30.0, WORLD_MAX_X - 30.0)
		var z := rng.randf_range(WORLD_MIN_Z + 28.0, WORLD_MAX_Z - 28.0)
		if get_land_weight(x, z) < 0.80 or get_road_weight(x, z) > 0.18 or get_river_weight(x, z) > 0.22:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.2 or y > 46.0 or get_terrain_slope_y(x, z) < 0.72:
			continue
		var sc := rng.randf_range(0.95, 2.0)
		bush_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(sc, sc * 0.9, sc)), Vector3(x, y + 0.08, z)))
		bush_colors.append(Color(0.24, 0.32, 0.21) if rng.randf() < 0.60 else Color(0.36, 0.40, 0.22))
		placed += 1
	ModularNatureKit.create_multimesh_layer(nature, ModularNatureKit.build_bush_mesh(), bush_xforms, bush_colors, "OvergrownBushes", 0.0, 420.0)

	var fern_xforms: Array[Transform3D] = []
	var fern_colors: Array[Color] = []
	placed = 0
	attempts = 0
	while placed < fern_count and attempts < fern_count * 7:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 32.0, WORLD_MAX_X - 32.0)
		var z := rng.randf_range(WORLD_MIN_Z + 28.0, WORLD_MAX_Z - 28.0)
		if get_land_weight(x, z) < 0.84 or get_road_weight(x, z) > 0.16:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.2 or y > 52.0 or get_terrain_slope_y(x, z) < 0.80:
			continue
		var sc := rng.randf_range(0.85, 1.65)
		fern_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(sc, sc, sc)), Vector3(x, y - 0.04, z)))
		fern_colors.append(Color(0.26, 0.38, 0.20) if rng.randf() < 0.65 else Color(0.38, 0.42, 0.22))
		placed += 1
	ModularNatureKit.create_multimesh_layer(nature, ModularNatureKit.build_fern_cluster_mesh(), fern_xforms, fern_colors, "ForestFerns", 0.0, 220.0)

	var rock_xforms: Array[Transform3D] = []
	var rock_colors: Array[Color] = []
	var rock_body := StaticBody3D.new()
	rock_body.name = "RocksAndOutcropsColliders"
	nature.add_child(rock_body)
	placed = 0
	attempts = 0
	while placed < rock_count and attempts < rock_count * 8:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 28.0, WORLD_MAX_X - 28.0)
		var z := rng.randf_range(WORLD_MIN_Z + 24.0, WORLD_MAX_Z - 24.0)
		if get_land_weight(x, z) < 0.60 or get_road_weight(x, z) > 0.18:
			continue
		var y := get_terrain_height(x, z)
		if y < 0.6 or get_terrain_slope_y(x, z) < 0.62:
			continue
		var sx := rng.randf_range(1.8, 5.6)
		var sy := rng.randf_range(1.0, 3.1)
		var sz := rng.randf_range(1.8, 5.2)
		var rot := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)))
		var pos := Vector3(x, y - sy * 0.22, z)
		rock_xforms.append(Transform3D(rot.scaled_local(Vector3(sx, sy, sz)), pos))
		rock_colors.append(Color(0.92, 0.94, 0.88) if rng.randf() < 0.45 else Color(0.76, 0.80, 0.74))
		var rcol := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(sx * 1.3, sy, sz * 1.3)
		rcol.shape = rbox
		rcol.transform = Transform3D(rot, pos)
		rock_body.add_child(rcol)
		placed += 1
	ModularNatureKit.create_multimesh_layer(nature, ModularNatureKit.build_boulder_mesh(), rock_xforms, rock_colors, "RocksAndOutcrops", 0.0, 720.0)

	# D. Player-Centered Dynamic 68m Lush Grass Rug + 104m Thin Transition Ring!
	var grass_bubble := DynamicGrassBubble.new()
	grass_bubble.name = "DynamicGrassBubble"
	nature.add_child(grass_bubble)
	var init_center: Vector2 = LANDMARKS["village_d_central_hub"]
	if player != null and not Engine.is_editor_hint():
		init_center = Vector2(player.global_position.x, player.global_position.z)
	grass_bubble.configure(
		Callable(self, "_get_height_cb"),
		Callable(self, "_get_slope_cb"),
		Callable(self, "_is_valid_grass_spot"),
		player,
		init_center
	)
	_grass_bubble = grass_bubble


# ---------------------------------------------------------------------------
# 5. GAMEPLAY ENTITIES LAYER (Disabled while `landscape_only = true`; preserves AI/Loot testing)
# ---------------------------------------------------------------------------

func _build_gameplay_entities_layer(parent: Node3D) -> void:
	if Engine.is_editor_hint():
		return
	var ent := Node3D.new()
	ent.name = "WakeshoreEntities"
	parent.add_child(ent)

	var hub: Vector2 = LANDMARKS["village_d_central_hub"]
	var keeper := NPC_STORY_SCENE.instantiate()
	keeper.name = "TheIslandKeeper"
	keeper.position = Vector3(220.0, get_terrain_height(220.0, -64.0) + 0.1, -64.0)
	keeper.set("npc_name", "Old Man")
	keeper.set("is_dedicated_npc", true)
	keeper.set("npc_role", "story")
	keeper.set("loot_pool_id", "npc_island_keeper")
	keeper.set("tunic_color", Color(0.28, 0.34, 0.28))
	keeper.set("initial_facing_yaw", deg_to_rad(15.0))
	ent.add_child(keeper)

	var hound_spots := [
		{"name": "StormwakeHound_1", "p": Vector2(hub.x + 18.0, hub.y), "yaw": 2.2},
		{"name": "VillageAHound", "p": LANDMARKS["village_a_sw"] + Vector2(12.0, -8.0), "yaw": 0.4},
		{"name": "VillageBHound", "p": LANDMARKS["village_b_nw_bay"] + Vector2(8.0, 6.0), "yaw": 1.6},
		{"name": "VillageEHound", "p": LANDMARKS["village_e_se_beach"] + Vector2(-10.0, -4.0), "yaw": -0.8},
	]
	for hs in hound_spots:
		var p2: Vector2 = hs["p"]
		var h := WITHER_HOUND_SCENE.instantiate()
		h.name = hs["name"]
		h.position = Vector3(p2.x, get_terrain_height(p2.x, p2.y) + 0.12, p2.y)
		h.set("initial_facing_yaw", float(hs["yaw"]))
		h.set("max_hp", 65.0)
		h.set("attack_damage", 10.0)
		ent.add_child(h)

	var wraith_spots := [
		{"name": "TempleWraith_1", "p": LANDMARKS["ruined_temple_south"] + Vector2(8.0, 4.0), "yaw": 0.8},
		{"name": "FortWraith_1", "p": LANDMARKS["fort_ne_coast"] + Vector2(-8.0, 6.0), "yaw": -1.2},
		{"name": "NorthPenWraith_1", "p": LANDMARKS["village_c_north_pen"] + Vector2(10.0, 4.0), "yaw": 2.4},
	]
	for ws in wraith_spots:
		var p2: Vector2 = ws["p"]
		var w := WRAITH_ENEMY_SCENE.instantiate()
		w.name = ws["name"]
		w.position = Vector3(p2.x, get_terrain_height(p2.x, p2.y) + 0.12, p2.y)
		w.set("initial_facing_yaw", float(ws["yaw"]))
		w.set("max_hp", 85.0)
		w.set("attack_damage", 14.0)
		ent.add_child(w)
