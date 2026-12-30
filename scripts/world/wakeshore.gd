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

@export var landscape_only: bool = false:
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
@export var show_world_pois: bool = true:
	set(v):
		if show_world_pois == v:
			return
		show_world_pois = v
		if is_inside_tree():
			_rebuild_world()
@export var show_fog_and_mist: bool = true:
	set(v):
		if show_fog_and_mist == v:
			return
		show_fog_and_mist = v
		if is_inside_tree():
			_rebuild_world()

@export var cell_size: float = 8.0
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
const NATURE_COLS_X: int = 20
const NATURE_COLS_Z: int = 14
const CATACOMBS_OFFSET: Vector3 = Vector3(0.0, -160.0, 0.0)
const CELLAR_OFFSET: Vector3 = Vector3(60.0, -160.0, 0.0)
const AWAKENING_OFFSET: Vector3 = Vector3(-320.0, -160.0, 0.0)

const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const HOLLOWED_GHOUL_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_hollowed_ghoul.tscn")
const HOLLOWED_GHOUL_FRENZIED_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_hollowed_ghoul_frenzied.tscn")
const GuideDogNpcRef := preload("res://scripts/entities/guide_dog_npc.gd")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/entities/npcs/npc_story.tscn")
const LADDER_SCENE: PackedScene = preload("res://scenes/modular/architecture/shortcut_drop_ladder.tscn")
const UNIV_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/universal_item_pickup.tscn")
const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PORTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/area_transition_portal.tscn")
const AreaTransitionPortalRef := preload("res://scripts/world/area_transition_portal.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")
const WorldStateObjectRef := preload("res://scripts/world/world_state_object.gd")
const WakeshoreHouseInteriorsRef := preload("res://scripts/world/wakeshore_house_interiors.gd")
const WakeshoreAwakeningBuilderRef := preload("res://scripts/world/wakeshore_awakening_builder.gd")
const ModularNaturalRockBridgeRef := preload("res://scripts/modular/modular_natural_rock_bridge.gd")
const PsxGrandChapelBuilderRef := preload("res://scripts/modular/graveyard_builders/psx_grand_chapel_builder.gd")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

const LANDMARKS: Dictionary = {
	"awakening_cave_overlook": Vector2(-104.0, -14.0),
	"lookout_a_nw_islet": Vector2(-580.0, -339.0),
	"great_bridgehead_north": Vector2(34.0, -400.0),
	"lookout_c_east_cape": Vector2(572.0, -27.0),
	"lookout_d_south_islet": Vector2(176.0, 298.0),
	"village_a_sw": Vector2(-346.0, -12.0),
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

const LANDMARK_DISTRICTS: Dictionary = {
	"awakening_cave_overlook": {"name": "LAKESIDE", "radius": 46.0},
	"lookout_d_south_islet": {"name": "SOUTHERN WATCH ISLET", "radius": 46.0},
	"village_d_central_hub": {"name": "CENTRAL WAKESHORE VILLAGE", "radius": 56.0},
	"village_e_se_beach": {"name": "GRAVEKEEPER HAMLET", "radius": 48.0},
	"village_a_sw": {"name": "SOUTHWEST HAMLET", "radius": 48.0},
	"village_b_nw_bay": {"name": "NORTHWEST BAY HAMLET", "radius": 48.0},
	"village_c_north_pen": {"name": "NORTH PENINSULA", "radius": 48.0},
	"mine_c": {"name": "HILLTOP ABBEY", "radius": 50.0},
	"mine_a": {"name": "NORTHWEST QUARRY", "radius": 42.0},
	"mine_b_north_pen": {"name": "NORTHERN QUARRY", "radius": 42.0},
	"mine_d": {"name": "SOUTHEAST QUARRY", "radius": 42.0},
	"fort_ne_coast": {"name": "STORMWATCH FORT", "radius": 52.0},
	"lookout_a_nw_islet": {"name": "WEST LOOKOUT ISLET", "radius": 46.0},
	"great_bridgehead_north": {"name": "NORTH GREAT BRIDGEHEAD", "radius": 52.0},
	"lookout_c_east_cape": {"name": "EAST CAPE WATCH", "radius": 46.0},
	"ruined_temple_south": {"name": "GRAND RUINED CHAPEL", "radius": 54.0},
	"sea_cave_cliff_cove": {"name": "SEA CAVE COVE", "radius": 44.0},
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
static var _ft_gpu_tex: ImageTexture = null

@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var _sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D")

var _storm_rng := RandomNumberGenerator.new()
var _next_flash_timer: float = 3.2
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.58
var _base_sun_energy: float = 0.92
var _base_sun_color: Color = Color(0.84, 0.88, 0.78, 1.0)
var _lightning_bolt_plane: MeshInstance3D = null
var _lightning_bolt_mat: StandardMaterial3D = null
var _area_overlay: AreaTitleOverlay = null
var _ocean_death_cooldown: int = 0
var _district_eval_accum: int = 0
var _current_district_id: String = ""
var _current_district_name: String = "WAKESHORE"

# Cached coarse faceted grid matching the exact rendered PS1 terrain triangles (zero floating props!)
var _grid_vx: int = 0
var _grid_vz: int = 0
var _grid_heights: PackedFloat32Array = PackedFloat32Array()

# Runtime Player-Centered Collision Bubble, Moving Grass Bubble & Spatial Stream Optimizer
var _terrain_chunk_colliders: Array[Dictionary] = [] # {col: CollisionShape3D, center: Vector2}
var _terrain_chunk_meshes: Array[Dictionary] = []    # {mesh: MeshInstance3D, center: Vector2, half_x: float, half_z: float}
var _last_terrain_bubble_pos: Vector2 = Vector2(999999.0, 999999.0)
var _grass_bubble: DynamicGrassBubble = null
var _forest_lod: ChunkedForestLOD = null
var _stream_opt: WorldStreamOptimizer = null
var _nature_chunks_root: Node3D = null
var _nature_chunk_grid: Dictionary = {} # Vector2i -> {node, center, half_x, half_z, groups}
var _collider_cell_buckets: Dictionary = {} # Vector2i -> Array[CollisionShape3D]
var _nature_layer_totals: Dictionary = {} # layer_name -> int
var _dynamic_clear_zones: Array[Dictionary] = []
var _world_beats: Array[Dictionary] = []
var _poi_plan_cache: Dictionary = {}

# Wired God's Tears gameplay entity references (active when landscape_only = false)
var _keeper_npc: Node3D = null
var _guide_dog_npc: Node3D = null
var _keeper_revealed: bool = false
var _dormant_church_wraith: Node3D = null
var _church_ambush_parent: Node3D = null
var _church_ambush_triggered: bool = false
var _conjure_book_given: bool = false
var _conjure_dog_book_given: bool = false
var _conjure_light_learned: bool = false
var _conjure_light_practiced: bool = false
var _catacombs_atmo: DungeonAtmosphereZone = null
var _cellar_atmo: DungeonAtmosphereZone = null
var _awakening_atmo: DungeonAtmosphereZone = null
var _awakening_spawn_world: Vector3 = Vector3.ZERO
var _awakening_return_world: Vector3 = Vector3.ZERO
var _graveyard_open_gate: Node3D = null
var _catacombs_fog_gate: DungeonBossFogGate = null
var _catacombs_shortcut_gate: StaticBody3D = null
var _catacombs_boss: Node3D = null
var _keeper_vanish_spawned: bool = false
var _bridge_storm_active: bool = false
var _chapter_complete_triggered: bool = false
var _entity_chunk_anchors: Array[Vector2] = []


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


static func _get_features_gpu_texture() -> ImageTexture:
	if _ft_gpu_tex != null:
		return _ft_gpu_tex
	var img := _load_png_lossless(FEATURES_PATH)
	if img == null:
		return null
	_ft_gpu_tex = ImageTexture.create_from_image(img)
	return _ft_gpu_tex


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


static func get_terrain_normal(x: float, z: float) -> Vector3:
	var eps := 3.0
	var hx := get_terrain_height(x + eps, z) - get_terrain_height(x - eps, z)
	var hz := get_terrain_height(x, z + eps) - get_terrain_height(x, z - eps)
	return Vector3(-hx, 2.0 * eps, -hz).normalized()


static func get_terrain_slope_y(x: float, z: float) -> float:
	return get_terrain_normal(x, z).y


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
		_setup_player_spawn()


func _setup_player_spawn() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return

	# Canon Zone A Non-Euclidean Underground Awakening inside the central hill belly (-104, -14):
	# Player wakes in the stone Altar Sanctum facing North (-Z) toward Shrine #1A, Starter Stick,
	# and the core mechanics mini-tutorial before stepping through the daylight exit portal overlooking the lake!
	var spawn_pos: Vector3
	var cam_yaw_rad := 0.0
	var spawn_in_awakening := (not landscape_only and _awakening_spawn_world != Vector3.ZERO)
	if spawn_in_awakening:
		spawn_pos = _awakening_spawn_world
		cam_yaw_rad = 0.0 # Facing North (-Z) straight down the Awakening Sanctum tutorial hall!
	else:
		var overlook: Vector2 = LANDMARKS["awakening_cave_overlook"]
		spawn_pos = Vector3(overlook.x, get_faceted_terrain_height(overlook.x, overlook.y) + 0.15, overlook.y)
		cam_yaw_rad = 0.25 # Looking North-Northwest across the inland lake vista

	player.global_position = spawn_pos
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw:
		var cam_h: float = float(player.get("camera_height")) if "camera_height" in player else 1.34
		cam_yaw.global_position = spawn_pos + Vector3(0.0, cam_h, 0.0)
		cam_yaw.rotation.y = cam_yaw_rad
	var vis := player.get_node_or_null("Visual") as Node3D
	var vis_yaw := atan2(-sin(cam_yaw_rad), -cos(cam_yaw_rad))
	if vis:
		vis.rotation.y = vis_yaw
	# Sync initial Soul Shrine respawn fallback to the Awakening Sanctuary (until player rests at a Soul Shrine)
	player.set("_respawn_pos", spawn_pos)
	player.set("_respawn_yaw", vis_yaw)

	# Refresh player-centered terrain collision bubble & spatial stream optimizer immediately around spawn!
	var ow_ov: Vector2 = LANDMARKS["awakening_cave_overlook"]
	_update_terrain_collision_bubble(ow_ov if spawn_in_awakening else Vector2(spawn_pos.x, spawn_pos.z))
	if spawn_in_awakening and _awakening_atmo != null and is_instance_valid(_awakening_atmo):
		_awakening_atmo.set_player_inside_immediate(true)
	if _stream_opt != null and is_instance_valid(_stream_opt):
		_stream_opt.set_active_zone("awakening" if spawn_in_awakening else "overworld")
		_stream_opt.finalize_and_apply()

	if "inventory" in player and player.inventory != null and player.inventory.has_method("apply_wakeshore_cold_open_loadout"):
		player.inventory.apply_wakeshore_cold_open_loadout()
	if not landscape_only and "quests" in player and player.quests != null and player.quests.has_method("load_wakeshore_chapter1_quests"):
		player.quests.load_wakeshore_chapter1_quests()
		_sync_wakeshore_quests_from_world_bank(player)
	if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("set_zone_name"):
		player.player_hud.set_zone_name("SPAWN CAVE" if spawn_in_awakening else "LAKESIDE")
	_current_district_id = "awakening_cave_overlook"
	_current_district_name = "SPAWN CAVE" if spawn_in_awakening else "LAKESIDE"
	WorldStateBankRef.set_world_event("wakeshore_discovered_awakening_cave_overlook", 1)
	if player.has_signal("player_respawned") and not player.player_respawned.is_connected(_on_player_respawned):
		player.player_respawned.connect(_on_player_respawned)
	if player.has_signal("dialogue_action_requested") and not player.dialogue_action_requested.is_connected(_on_dialogue_action_requested):
		player.dialogue_action_requested.connect(_on_dialogue_action_requested)
	if player.has_signal("spell_learned") and not player.spell_learned.is_connected(_on_player_spell_learned):
		player.spell_learned.connect(_on_player_spell_learned)
	if player.has_signal("spell_cast") and not player.spell_cast.is_connected(_on_player_spell_cast):
		player.spell_cast.connect(_on_player_spell_cast)
	if _area_overlay:
		var narrator_whisper := ""
		if not landscape_only:
			narrator_whisper = "Awaken within the stones, nameless one. Nothing remains of your past—only the door you must open."
		_area_overlay.show_area_arrival("WAKESHORE", true, "SPAWN CAVE" if spawn_in_awakening else "LAKESIDE", narrator_whisper)
		if not landscape_only:
			var has_pad := Input.get_connected_joypads().size() > 0
			var entries: Array = (
				[["LS", "Move"], ["B", "Roll / Sprint"], ["L3", "Crouch"], ["Y", "Interact"]]
				if has_pad else
				[["WASD", "Move"], ["SHIFT", "Roll / Sprint"], ["C", "Crouch"], ["E", "Interact"]]
			)
			_area_overlay.show_onboarding_controls(entries, has_pad, 210)


func _on_player_respawned() -> void:
	var player := get_node_or_null("Player") as Node3D
	var in_catacombs := false
	var in_cellar := false
	var in_awakening := false
	if player != null and _catacombs_atmo != null and is_instance_valid(_catacombs_atmo):
		in_catacombs = _catacombs_atmo.contains_point(player.global_position)
		_catacombs_atmo.set_player_inside_immediate(in_catacombs)
	if player != null and _cellar_atmo != null and is_instance_valid(_cellar_atmo):
		in_cellar = _cellar_atmo.contains_point(player.global_position)
		_cellar_atmo.set_player_inside_immediate(in_cellar)
	if player != null and _awakening_atmo != null and is_instance_valid(_awakening_atmo):
		in_awakening = _awakening_atmo.contains_point(player.global_position)
		_awakening_atmo.set_player_inside_immediate(in_awakening)
	if _catacombs_fog_gate != null and is_instance_valid(_catacombs_fog_gate):
		_catacombs_fog_gate.on_player_respawned()
	if player != null and not in_catacombs and not in_cellar and not in_awakening:
		_update_terrain_collision_bubble(Vector2(player.global_position.x, player.global_position.z))
	if _stream_opt != null and is_instance_valid(_stream_opt):
		var z_id := "catacombs" if in_catacombs else ("cellar" if in_cellar else ("awakening" if in_awakening else "overworld"))
		_stream_opt.set_active_zone(z_id)
	if _area_overlay != null:
		var area_lbl := "WAKESHORE CATACOMBS" if in_catacombs else ("HALVARD'S CELLAR" if in_cellar else ("SPAWN CAVE" if in_awakening else "WAKESHORE"))
		_area_overlay.show_area_arrival(area_lbl, true, "", "")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)
	_enforce_instant_death_ocean()
	var player := get_node_or_null("Player") as Node3D
	if player != null:
		if player.global_position.y >= -60.0:
			var p2 := Vector2(player.global_position.x, player.global_position.z)
			if p2.distance_squared_to(_last_terrain_bubble_pos) >= 18.0 * 18.0:
				_update_terrain_collision_bubble(p2)
		_district_eval_accum += 1
		if _district_eval_accum >= 6:
			_district_eval_accum = 0
			_update_mental_map_district(player)
		_check_chapter_complete_storm_handover(player)


func _update_mental_map_district(player: Node3D) -> void:
	if player == null or not is_instance_valid(player):
		return
	var next_id := ""
	var next_name := "WAKESHORE WILDS"
	if player.global_position.y < -60.0:
		if player.global_position.x > 30.0:
			next_id = "keeper_cellar"
			next_name = "HALVARD'S CELLAR"
		elif player.global_position.x < -220.0:
			next_id = "awakening"
			next_name = "SPAWN CAVE"
		else:
			next_id = "catacombs"
			next_name = "WAKESHORE CATACOMBS"
	else:
		var p2 := Vector2(player.global_position.x, player.global_position.z)
		var best_d2 := INF
		for key_v in LANDMARK_DISTRICTS.keys():
			var lid := str(key_v)
			if not LANDMARKS.has(lid):
				continue
			var lpos: Vector2 = LANDMARKS[lid] as Vector2
			var info: Dictionary = LANDMARK_DISTRICTS[lid]
			var rad := float(info.get("radius", 46.0))
			var d2 := p2.distance_squared_to(lpos)
			if d2 <= rad * rad and d2 < best_d2:
				best_d2 = d2
				next_id = lid
				next_name = str(info.get("name", "WAKESHORE"))

	if next_name != _current_district_name:
		_current_district_name = next_name
		if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("set_zone_name"):
			player.player_hud.set_zone_name(next_name)

	if next_id != _current_district_id:
		_current_district_id = next_id
		if not next_id.is_empty() and LANDMARK_DISTRICTS.has(next_id):
			var ev_key := "wakeshore_discovered_" + next_id
			if not WorldStateBankRef.has_world_event(ev_key):
				WorldStateBankRef.set_world_event(ev_key, 1)
				var cnt := get_discovered_landmark_count()
				if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("show_banner"):
					player.player_hud.show_banner("DISCOVERED  ·  %s" % next_name, Color(0.86, 0.80, 0.58), 66)
				HitboxDebug.log("WORLD", "Discovered %s (%d/%d landmarks)" % [next_name, cnt, LANDMARK_DISTRICTS.size()])


func get_current_district_name() -> String:
	return _current_district_name


func get_discovered_landmark_count() -> int:
	var n := 0
	for key_v in LANDMARK_DISTRICTS.keys():
		if WorldStateBankRef.has_world_event("wakeshore_discovered_" + str(key_v)):
			n += 1
	return n


func _update_terrain_collision_bubble(center: Vector2) -> void:
	# Coding Quests 12:30 trick: keep solid terrain physics collision active inside the moving bubble
	# around the player (plus chunks actively occupied by spawned overworld NPCs/enemies so none ever
	# fall through disabled floors), leaving empty distant ocean/outer chunks visual-only!
	_last_terrain_bubble_pos = center
	var r2 := TERRAIN_COLLISION_BUBBLE_RADIUS * TERRAIN_COLLISION_BUBBLE_RADIUS
	for entry in _terrain_chunk_colliders:
		var col: CollisionShape3D = entry["col"]
		if col == null or not is_instance_valid(col):
			continue
		var cpos: Vector2 = entry["center"]
		var keep_active := (cpos.distance_squared_to(center) <= r2)
		if not keep_active and not landscape_only and not _entity_chunk_anchors.is_empty():
			var half_x: float = float(entry.get("half_x", 135.0)) + 24.0
			var half_z: float = float(entry.get("half_z", 130.0)) + 24.0
			for ep: Vector2 in _entity_chunk_anchors:
				if absf(ep.x - cpos.x) <= half_x and absf(ep.y - cpos.y) <= half_z:
					keep_active = true
					break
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
	# Subterranean out-of-bounds safety net (never leave player falling in empty sky below underground rooms!)
	if player.global_position.y < -172.0:
		var safe_pos: Vector3 = player.get("_respawn_pos") if "_respawn_pos" in player else _awakening_spawn_world
		if safe_pos == Vector3.ZERO or safe_pos.y < -172.0:
			safe_pos = _awakening_spawn_world if _awakening_spawn_world != Vector3.ZERO else Vector3(-104.0, 14.5, -14.0)
		player.global_position = safe_pos
		player.velocity = Vector3.ZERO
		var cy := player.get_node_or_null("CameraYaw") as Node3D
		if cy != null:
			cy.global_position = safe_pos + Vector3(0.0, 1.34, 0.0)
		return
	# Never trigger ocean drowning while the player is exploring subterranean rooms (Y ~ -160..-130)!
	if player.global_position.y < -60.0:
		return
	if _catacombs_atmo != null and is_instance_valid(_catacombs_atmo) and _catacombs_atmo.is_player_inside:
		return
	if player.global_position.y < SEA_LEVEL_Y - 0.65:
		_ocean_death_cooldown = 90
		if player.has_method("trigger_instant_death"):
			player.trigger_instant_death()


func _check_chapter_complete_storm_handover(player: Node3D) -> void:
	if _chapter_complete_triggered or landscape_only:
		return
	if not WorldStateBankRef.has_world_event("wakeshore_bridge_unsealed"):
		return
	# Crossing halfway along MainlandGreatBridge_North (X ~ 34, Z: -404 -> -564, y ~ 36m) triggers Chapter I Complete!
	if player.global_position.y >= 10.0 and player.global_position.z <= -474.0 and absf(player.global_position.x - 34.0) <= 24.0:
		_chapter_complete_triggered = true
		WorldStateBankRef.set_world_event("wakeshore_chapter1_complete", 1)
		_notify_wakeshore_quest_event("wakeshore_chapter1_complete")
		if _area_overlay != null:
			_area_overlay.start_chapter_complete(
				"CHAPTER I COMPLETE",
				"The Wither Storm swallows the Great Bridge — ahead lies Hearthshore."
			)


func _notify_wakeshore_quest_event(event_id: String) -> void:
	var player := get_node_or_null("Player")
	if player != null and "quests" in player and player.quests != null and player.quests.has_method("on_world_event"):
		player.quests.on_world_event(event_id)


func _sync_wakeshore_quests_from_world_bank(player: Node) -> void:
	if player == null or not ("quests" in player) or player.quests == null:
		return
	for ev: String in [
		"wakeshore_spawn_cave_cleared",
		"wakeshore_dog_arrived_village",
		"wakeshore_village_shrine_kindled",
		"wakeshore_keeper_met",
		"wakeshore_conjure_practiced",
		"wakeshore_shard_golem_defeated",
		"wakeshore_bridge_unsealed",
		"wakeshore_chapter1_complete",
		"wakeshore_ancient_sword_claimed",
	]:
		if WorldStateBankRef.has_world_event(ev):
			player.quests.on_world_event(ev)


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
			_next_flash_timer = _storm_rng.randf_range(1.2, 2.8) if _bridge_storm_active else _storm_rng.randf_range(4.5, 10.5)
			var az := _storm_rng.randf_range(-2.6, 1.8)
			var el := _storm_rng.randf_range(0.22, 0.48)
			var ldir := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()
			sky_mat.set_shader_parameter("lightning_dir", ldir)
			# Snap camera-facing PSX horizon lightning bolt plane inside active camera.far!
			if _lightning_bolt_plane != null and is_instance_valid(_lightning_bolt_plane):
				var base_p := Vector3.ZERO
				var pnode := get_node_or_null("Player") as Node3D
				if pnode != null:
					base_p = pnode.global_position
				var dist_r := _stream_opt.get_active_lightning_distance() if (_stream_opt != null and is_instance_valid(_stream_opt)) else _storm_rng.randf_range(680.0, 840.0)
				var bolt_sc := clampf(dist_r / 700.0, 0.30, 1.15)
				_lightning_bolt_plane.position = Vector3(base_p.x + sin(az) * dist_r, base_p.y + 115.0 * bolt_sc, base_p.z - cos(az) * dist_r)
				var flip_x := -1.0 if _storm_rng.randf() < 0.5 else 1.0
				_lightning_bolt_plane.scale = Vector3(flip_x * bolt_sc * _storm_rng.randf_range(0.85, 1.35), bolt_sc * _storm_rng.randf_range(0.90, 1.25), 1.0)
		return
	_flash_elapsed += delta
	var t := _flash_elapsed / _flash_duration
	var strength := 0.0
	if t >= 1.0:
		_flash_elapsed = -1.0
	else:
		strength = clampf(exp(-pow((t - 0.14) / 0.09, 2.0)) + exp(-pow((t - 0.46) / 0.14, 2.0)) * 0.78, 0.0, 1.25)
	sky_mat.set_shader_parameter("lightning_strength", strength)
	if _lightning_bolt_plane != null and is_instance_valid(_lightning_bolt_plane) and _lightning_bolt_mat != null:
		var bolt_vis := strength > 0.16
		_lightning_bolt_plane.visible = bolt_vis
		if bolt_vis:
			_lightning_bolt_mat.albedo_color = Color(0.55, 1.0, 0.72, clampf(strength * 0.92, 0.0, 1.0))
	if _sun_light:
		var shelter_mult := 1.0
		var pnode_s := get_node_or_null("Player")
		if pnode_s != null and pnode_s.has_method("is_sheltered_indoors") and bool(pnode_s.call("is_sheltered_indoors")):
			shelter_mult = 0.22
		_sun_light.light_energy = _base_sun_energy + strength * 0.42 * shelter_mult
		_sun_light.light_color = _base_sun_color.lerp(Color(0.36, 1.0, 0.60, 1.0), clampf(strength * 0.50 * shelter_mult, 0.0, 0.58))


# ---------------------------------------------------------------------------
# MASTER WORLD BUILDER
# ---------------------------------------------------------------------------

func _rebuild_world() -> void:
	_ensure_terrain_data_loaded()
	_terrain_chunk_colliders.clear()
	_terrain_chunk_meshes.clear()
	_last_terrain_bubble_pos = Vector2(999999.0, 999999.0)
	_grass_bubble = null
	_forest_lod = null
	_stream_opt = null
	_nature_chunks_root = null
	_nature_chunk_grid.clear()
	_collider_cell_buckets.clear()
	_nature_layer_totals.clear()
	_dynamic_clear_zones.clear()
	_world_beats.clear()
	_poi_plan_cache.clear()
	_lightning_bolt_plane = null
	_lightning_bolt_mat = null
	_keeper_npc = null
	_guide_dog_npc = null
	_keeper_revealed = false
	_dormant_church_wraith = null
	_church_ambush_parent = null
	_church_ambush_triggered = false
	_conjure_book_given = WorldStateBankRef.has_world_event("wakeshore_conjure_book_given")
	_conjure_dog_book_given = WorldStateBankRef.has_world_event("wakeshore_conjure_dog_book_given")
	_conjure_light_learned = false
	_conjure_light_practiced = WorldStateBankRef.has_world_event("wakeshore_conjure_practiced")
	_catacombs_atmo = null
	_cellar_atmo = null
	_awakening_atmo = null
	_awakening_spawn_world = Vector3.ZERO
	_awakening_return_world = Vector3.ZERO
	_graveyard_open_gate = null
	_catacombs_fog_gate = null
	_catacombs_shortcut_gate = null
	_catacombs_boss = null
	_keeper_vanish_spawned = false
	_bridge_storm_active = WorldStateBankRef.has_world_event("wakeshore_bridge_unsealed")
	_chapter_complete_triggered = false
	_entity_chunk_anchors.clear()

	var existing := get_node_or_null(GENERATED_CONTAINER_NAME)
	if existing:
		remove_child(existing)
		existing.queue_free()

	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		var pipe := get_node_or_null("/root/PsxRenderPipeline")
		if pipe != null and pipe.has_method("get_graphics_preset"):
			var gp: Dictionary = pipe.call("get_graphics_preset")
			we.environment.fog_enabled = bool(gp.get("fog_enabled", show_fog_and_mist))
			we.environment.fog_depth_begin = float(gp.get("fog_begin", 55.0))
			we.environment.fog_depth_end = float(gp.get("fog_end", 185.0))
			we.environment.fog_depth_curve = float(gp.get("fog_curve", 0.90))
		else:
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
	var poi_plan: Dictionary = {}
	if show_world_pois:
		poi_plan = WakeshorePoiBuilder.compute_world_plan(self, world_seed)
		_poi_plan_cache = poi_plan
		_dynamic_clear_zones = poi_plan.get("clear_zones", [])
		_world_beats = poi_plan.get("beats", [])
	_build_natural_sightlines_and_forest(container, rng)
	if show_world_pois:
		WakeshorePoiBuilder.build_world_pois(container, self, poi_plan)
	if not landscape_only:
		_build_gameplay_entities_layer(container)
	if not Engine.is_editor_hint():
		_build_stream_optimizer(container)


func get_world_beats() -> Array[Dictionary]:
	return _world_beats


func get_nature_layer_instance_count(layer_name: String) -> int:
	return int(_nature_layer_totals.get(layer_name, 0))


func get_stream_optimizer() -> WorldStreamOptimizer:
	return _stream_opt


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

	_grid_vx = vx_total
	_grid_vz = vz_total
	_grid_heights = heights

	var v_colors := PackedColorArray()
	v_colors.resize(grid_n)
	var v_norms := PackedVector3Array()
	v_norms.resize(grid_n)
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
			v_norms[row_off + gx] = n
			v_colors[row_off + gx] = _sample_terrain_layers(Vector3(wx, h_c, wz), n, avg_nb - h_c)

	# 4-layer PSX splat material locked to Wakeshore Limgrave palette + pure dirt main pathway:
	#   grass (#A3A64B/#667357) | dirt (#8B5F41 obvious packed-dirt trail) | slate bedrock (#313F3F) | riverbed cobbles
	var terrain_mat := PsxTexturePalette.make_terrain_splat_material(
		"grass",
		"dirt",
		"bedrock",
		Color(0.82, 0.90, 0.50),
		Color(1.06, 0.88, 0.62),
		Color(0.66, 0.74, 0.73),
		"ds_mossy_flagstone",
		Color(1.38, 1.32, 1.10),
		0.28
	)
	var ft_tex := _get_features_gpu_texture()
	if ft_tex != null:
		terrain_mat.set_shader_parameter("tex_features", ft_tex)
		terrain_mat.set_shader_parameter("use_feature_road", 1.0 if show_dirt_trails else 0.0)
		terrain_mat.set_shader_parameter(
			"feature_world_bounds",
			Vector4(WORLD_MIN_X, WORLD_MIN_Z, WORLD_MAX_X - WORLD_MIN_X, WORLD_MAX_Z - WORLD_MIN_Z)
		)
		terrain_mat.set_shader_parameter("road_dirt_tint", Vector3(1.72, 1.56, 1.28))
		# Enable weathered greyish/dead grass & ash-soil biome across Southern Graveyard Zone (below Mine D!)
		terrain_mat.set_shader_parameter("graveyard_biome_enabled", 1.0)
		terrain_mat.set_shader_parameter("graveyard_z_start", 104.0)
		terrain_mat.set_shader_parameter("graveyard_x_min", -260.0)
		terrain_mat.set_shader_parameter("graveyard_x_max", 520.0)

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
				vx_total, heights, v_norms, v_colors, terrain_mat
			)


func get_faceted_terrain_height(x: float, z: float) -> float:
	# Exact barycentric elevation on the rendered coarse faceted PS1 triangle grid so zero props float!
	if _grid_heights.is_empty() or _grid_vx < 2 or _grid_vz < 2:
		return get_terrain_height(x, z)
	var fx := clampf((x - WORLD_MIN_X) / cell_size, 0.0, float(_grid_vx - 1) - 0.0001)
	var fz := clampf((z - WORLD_MIN_Z) / cell_size, 0.0, float(_grid_vz - 1) - 0.0001)
	var gx := int(floor(fx))
	var gz := int(floor(fz))
	var u := fx - float(gx)
	var v := fz - float(gz)
	var r0 := gz * _grid_vx
	var r1 := (gz + 1) * _grid_vx
	var h00 := _grid_heights[r0 + gx]
	var h10 := _grid_heights[r0 + gx + 1]
	var h01 := _grid_heights[r1 + gx]
	var h11 := _grid_heights[r1 + gx + 1]
	# Match exact contour-aligned quad diagonal split used in _build_terrain_chunk (zero pyramid sawtooth!)
	if absf(h00 - h11) <= absf(h10 - h01):
		# Split along (0,0)-(1,1): tri A = (00,10,11) where u >= v; tri B = (00,11,01) where u < v
		if u >= v:
			return h00 + (h10 - h00) * u + (h11 - h10) * v
		return h00 + (h11 - h01) * u + (h01 - h00) * v
	else:
		# Split along (1,0)-(0,1): tri A = (00,10,01) where u + v <= 1; tri B = (10,11,01) where u + v > 1
		if u + v <= 1.0:
			return h00 + (h10 - h00) * u + (h01 - h00) * v
		return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


func get_faceted_terrain_normal(x: float, z: float) -> Vector3:
	# Exact geometric normal of the rendered coarse 8m PS1 terrain triangle!
	if _grid_heights.is_empty() or _grid_vx < 2 or _grid_vz < 2:
		return get_terrain_normal(x, z)
	var fx := clampf((x - WORLD_MIN_X) / cell_size, 0.0, float(_grid_vx - 1) - 0.0001)
	var fz := clampf((z - WORLD_MIN_Z) / cell_size, 0.0, float(_grid_vz - 1) - 0.0001)
	var gx := int(floor(fx))
	var gz := int(floor(fz))
	var u := fx - float(gx)
	var v := fz - float(gz)
	var r0 := gz * _grid_vx
	var r1 := (gz + 1) * _grid_vx
	var h00 := _grid_heights[r0 + gx]
	var h10 := _grid_heights[r0 + gx + 1]
	var h01 := _grid_heights[r1 + gx]
	var h11 := _grid_heights[r1 + gx + 1]
	var p00 := Vector3(0.0, h00, 0.0)
	var p10 := Vector3(cell_size, h10, 0.0)
	var p01 := Vector3(0.0, h01, cell_size)
	var p11 := Vector3(cell_size, h11, cell_size)
	if absf(h00 - h11) <= absf(h10 - h01):
		if u >= v:
			return (p11 - p00).cross(p10 - p00).normalized()
		return (p01 - p00).cross(p11 - p00).normalized()
	else:
		if u + v <= 1.0:
			return (p01 - p00).cross(p10 - p00).normalized()
		return (p01 - p10).cross(p11 - p10).normalized()


func get_faceted_terrain_slope_y(x: float, z: float) -> float:
	return minf(get_faceted_terrain_normal(x, z).y, get_terrain_slope_y(x, z))


func _is_in_clear_zone(x: float, z: float, extra_pad: float = 0.0) -> bool:
	var p := Vector2(x, z)
	# 1. All 16 POI plazas (clean walkable village, fort, temple, mine & lookout hubs!)
	for k in LANDMARKS.keys():
		var lp: Vector2 = LANDMARKS[k]
		var r := 18.0
		if k == "village_d_central_hub":
			r = 24.0
		elif k.begins_with("village_") or k == "fort_ne_coast" or k == "ruined_temple_south":
			r = 18.0
		elif k.begins_with("lookout_") or k.begins_with("mine_"):
			r = 15.0
		else:
			r = 14.0
		var rr := r + extra_pad
		if p.distance_squared_to(lp) < rr * rr:
			return true
	# 2. All Bridge landings, Natural Rock Canyon Bridge, Western Ridge Road, Graveyard Gate & Shortcut approaches
	for bp: Vector2 in [
		Vector2(-574.0, -335.0), Vector2(-502.0, -300.0), Vector2(-492.0, -296.0),
		Vector2(178.0, 226.0),   Vector2(178.0, 214.0),   Vector2(176.0, 286.0),  Vector2(176.0, 298.0),
		Vector2(34.0, -404.0),   Vector2(34.0, -390.0),
		Vector2(-48.0, -50.0),   Vector2(-27.0, -61.0),   Vector2(-6.0, -72.0),
		Vector2(-58.0, -62.0),   Vector2(-62.5, -75.0),   Vector2(-64.5, -87.0),
		Vector2(262.0, 106.0),
		Vector2(160.0, -40.0),   Vector2(160.0, -30.0),
	]:
		var rr := 14.5 + extra_pad
		if p.distance_squared_to(bp) < rr * rr:
			return true
	# 3. Giant Hero Tree clearings (so normal forest trunks never clip into Hero Trees!)
	for ht: Vector2 in [Vector2(-348.0, -68.0), Vector2(122.0, -162.0), Vector2(64.0, 212.0)]:
		var rr := 12.0 + extra_pad
		if p.distance_squared_to(ht) < rr * rr:
			return true
	# 4. Pre-computed POI & 30-Second Rule vignette footprints (zero trees/boulders inside buildings or campfires!)
	for dz: Dictionary in _dynamic_clear_zones:
		var dp: Vector2 = dz["pos"] as Vector2
		var dr: float = float(dz["radius"]) + extra_pad
		if dr > 0.0 and p.distance_squared_to(dp) < dr * dr:
			return true
	return false


func _is_in_clear_zone_cb(x: float, z: float) -> bool:
	return _is_in_clear_zone(x, z, 0.0)


func _build_terrain_chunk(
	parent: Node3D,
	cx: int, cz: int,
	x_start: int, x_end: int,
	z_start: int, z_end: int,
	vx_total: int,
	heights: PackedFloat32Array,
	v_norms: PackedVector3Array,
	v_colors: PackedColorArray,
	terrain_mat: Material
) -> void:
	# Authentic PS1 Low-Poly Terrain Chunk:
	#   - Coarse 8m quads (~1,740 tris/chunk = 4x fewer polygons than 4m modern heightfield!)
	#   - Contour-aligned quad diagonals (minimum height delta) eliminate sharp sawtooth/pyramid cliff fins!
	#   - Classic PS1 Gouraud normal blend (45% geometric facet + 55% smooth vertex normal) preserves chunky
	#     low-poly silhouettes WITHOUT harsh black/white Toblerone triangle stripes on curved rock cliffs!
	var cols_x := x_end - x_start
	var cols_z := z_end - z_start
	var tri_verts := cols_x * cols_z * 6

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(tri_verts)
	norms.resize(tri_verts)
	cols.resize(tri_verts)

	var o := 0
	for lz in range(cols_z):
		var gz := z_start + lz
		var wz0 := WORLD_MIN_Z + float(gz) * cell_size
		var wz1 := wz0 + cell_size
		var r0 := gz * vx_total
		var r1 := (gz + 1) * vx_total
		for lx in range(cols_x):
			var gx := x_start + lx
			var wx0 := WORLD_MIN_X + float(gx) * cell_size
			var wx1 := wx0 + cell_size

			var gi00 := r0 + gx
			var gi10 := r0 + gx + 1
			var gi01 := r1 + gx
			var gi11 := r1 + gx + 1

			var h00 := heights[gi00]
			var h10 := heights[gi10]
			var h01 := heights[gi01]
			var h11 := heights[gi11]

			var p00 := Vector3(wx0, h00, wz0)
			var p10 := Vector3(wx1, h10, wz0)
			var p01 := Vector3(wx0, h01, wz1)
			var p11 := Vector3(wx1, h11, wz1)

			var c00 := v_colors[gi00]
			var c10 := v_colors[gi10]
			var c01 := v_colors[gi01]
			var c11 := v_colors[gi11]

			var sn00 := v_norms[gi00]
			var sn10 := v_norms[gi10]
			var sn01 := v_norms[gi01]
			var sn11 := v_norms[gi11]

			if absf(h00 - h11) <= absf(h10 - h01):
				# Contour-aligned split (0,0)-(1,1)
				var n1 := (p11 - p00).cross(p10 - p00).normalized()
				var gb1 := 0.62 if n1.y < 0.85 else 0.15
				verts[o] = p00; norms[o] = n1.lerp(sn00, gb1).normalized(); cols[o] = c00; o += 1
				verts[o] = p10; norms[o] = n1.lerp(sn10, gb1).normalized(); cols[o] = c10; o += 1
				verts[o] = p11; norms[o] = n1.lerp(sn11, gb1).normalized(); cols[o] = c11; o += 1
				var n2 := (p01 - p00).cross(p11 - p00).normalized()
				var gb2 := 0.62 if n2.y < 0.85 else 0.15
				verts[o] = p00; norms[o] = n2.lerp(sn00, gb2).normalized(); cols[o] = c00; o += 1
				verts[o] = p11; norms[o] = n2.lerp(sn11, gb2).normalized(); cols[o] = c11; o += 1
				verts[o] = p01; norms[o] = n2.lerp(sn01, gb2).normalized(); cols[o] = c01; o += 1
			else:
				# Contour-aligned split (1,0)-(0,1)
				var n1 := (p01 - p00).cross(p10 - p00).normalized()
				var gb1 := 0.62 if n1.y < 0.85 else 0.15
				verts[o] = p00; norms[o] = n1.lerp(sn00, gb1).normalized(); cols[o] = c00; o += 1
				verts[o] = p10; norms[o] = n1.lerp(sn10, gb1).normalized(); cols[o] = c10; o += 1
				verts[o] = p01; norms[o] = n1.lerp(sn01, gb1).normalized(); cols[o] = c01; o += 1
				var n2 := (p01 - p10).cross(p11 - p10).normalized()
				var gb2 := 0.62 if n2.y < 0.85 else 0.15
				verts[o] = p10; norms[o] = n2.lerp(sn10, gb2).normalized(); cols[o] = c10; o += 1
				verts[o] = p11; norms[o] = n2.lerp(sn11, gb2).normalized(); cols[o] = c11; o += 1
				verts[o] = p01; norms[o] = n2.lerp(sn01, gb2).normalized(); cols[o] = c01; o += 1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols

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
	var half_x := float(cols_x) * cell_size * 0.5
	var half_z := float(cols_z) * cell_size * 0.5
	_terrain_chunk_colliders.append({
		"col": col_shape,
		"center": chunk_center,
		"half_x": half_x,
		"half_z": half_z,
	})
	_terrain_chunk_meshes.append({
		"mesh": mi,
		"center": chunk_center,
		"half_x": half_x,
		"half_z": half_z,
	})


func _sample_terrain_layers(pos: Vector3, normal: Vector3, concavity: float) -> Color:
	var road_w := get_road_weight(pos.x, pos.z) if show_dirt_trails else 0.0
	var river_w := get_river_weight(pos.x, pos.z)
	var beach_w := get_beach_weight(pos.x, pos.z)

	# Untamed island organic vertex variation (prevents overly neat horizontal cliff bands & uniform roads!)
	var wild_a := sin(pos.x * 0.041 + cos(pos.z * 0.037) * 1.9) * cos(pos.z * 0.049 - sin(pos.x * 0.029) * 1.7)
	var wild_b := sin(pos.x * 0.113 - pos.z * 0.089) * cos(pos.z * 0.107 + pos.x * 0.071)
	var rim_jitter := wild_a * 0.045 + wild_b * 0.025

	# CRISP ELDEN RING LIMGRAVE PLATEAU SPLATTING + OBVIOUS PURE-DIRT MAIN PATHWAY:
	#   - Flat/rolling plateau tops -> mossy wild grass with ragged overhang along cliff lips
	#   - Sheer cliff walls         -> crisp fractured slate rock (`bedrock`, zero muddy smear!)
	#   - Main pathway              -> pure packed dirt (zero flagstones, continuous across ramps via fragment road mask)
	#   - Riverbeds                 -> wet cobble stones strictly inside stream channels
	var above_shore := smoothstep(0.5, 2.2, pos.y + wild_a * 0.45)
	var below_crag := 1.0 - smoothstep(54.0, 67.0, pos.y + wild_a * 3.0)
	var flat_plateau := smoothstep(0.79 + rim_jitter, 0.90 + rim_jitter, normal.y)
	var road_slope := smoothstep(0.55, 0.74, normal.y)
	var grass_w := clampf(flat_plateau * above_shore * below_crag * (1.0 - smoothstep(0.32, 0.68, road_w)), 0.0, 1.0)

	var shore_earth := maxf(
		beach_w * (1.0 - smoothstep(2.0, 6.8, pos.y)) * 0.85,
		(1.0 - smoothstep(0.0, 2.0, absf(pos.y - 0.8))) * smoothstep(0.80, 0.94, normal.y) * 0.65
	)
	# Damp earth/mud lining concave U-shaped riverbanks so channels visibly frame and hold water!
	var riverbank_mud := smoothstep(0.08, 0.55, river_w) * (1.0 - smoothstep(0.68, 0.95, river_w)) * 0.92
	var road_dirt := clampf(road_w * road_slope, 0.0, 1.0)
	var dirt_w := clampf(maxf(maxf(road_dirt, shore_earth), riverbank_mud), 0.0, 1.0)

	# Wet cobble stones strictly inside shallow riverbeds (zero flagstones on the main dirt pathway!)
	var pave_w := clampf(smoothstep(0.28, 0.85, river_w) * 0.90, 0.0, 1.0)

	var ao := clampf(1.0 - concavity * 0.18, 0.54, 1.04)
	ao *= lerpf(1.0, 0.62, 1.0 - smoothstep(-0.8, 2.1, pos.y))
	ao *= lerpf(1.0, 0.66, smoothstep(0.10, 0.78, river_w))

	# Legend 64 Vertex-Paint Fog / Shadow Darkening inside Sea Cave Cliff Cove & deep Fjord canyon walls:
	# Fakes oppressive cave-throat shadow without dynamic lights or extra fog volumes!
	var d_cove := Vector2(pos.x - 38.0, pos.z + 182.0).length()
	if d_cove < 62.0:
		var cove_in := (1.0 - smoothstep(14.0, 62.0, d_cove)) * (1.0 - smoothstep(10.0, 28.0, pos.y))
		var steep_boost := lerpf(0.75, 1.0, 1.0 - smoothstep(0.45, 0.90, normal.y))
		ao *= lerpf(1.0, 0.32, clampf(cove_in * steep_boost, 0.0, 1.0))
	if pos.x >= -245.0 and pos.x <= -85.0 and pos.z >= -86.0 and pos.z <= -14.0 and pos.y < 14.0:
		var fjord_wall := (1.0 - smoothstep(0.50, 0.86, normal.y)) * (1.0 - smoothstep(2.0, 14.0, pos.y))
		ao *= lerpf(1.0, 0.52, clampf(fjord_wall, 0.0, 1.0))

	return Color(dirt_w, grass_w, clampf(ao, 0.24, 1.06), pave_w)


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
	sea_mat.albedo_color = Color(0.11, 0.19, 0.20, 0.93)
	sea_mat.roughness = 1.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(3800.0, 3800.0)
	plane.subdivide_width = 10
	plane.subdivide_depth = 10
	var water_mi := MeshInstance3D.new()
	water_mi.name = "SeaSurface"
	water_mi.mesh = plane
	water_mi.material_override = sea_mat
	water_mi.position = Vector3(0.0, SEA_LEVEL_Y, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)

	# Strictly monotonic downhill mountain streams (headwaters high Y -> lake/ocean mouth low Y, zero uphill climb!)
	var river_polylines_world: Array = [
		[Vector2(-148.0, -152.0), Vector2(-156.0, -120.0), Vector2(-172.0, -88.0), Vector2(-192.0, -62.0)],
		[Vector2(126.0, 22.0), Vector2(110.0, -12.0), Vector2(78.0, -34.0), Vector2(36.0, -12.0), Vector2(6.0, -22.0), Vector2(-16.0, -54.0), Vector2(-44.0, -78.0)],
		[Vector2(36.0, 120.0), Vector2(24.0, 158.0), Vector2(16.0, 198.0), Vector2(4.0, 240.0), Vector2(-18.0, 278.0)],
		[Vector2(122.0, 116.0), Vector2(90.0, 145.0), Vector2(56.0, 168.0), Vector2(18.0, 186.0)],
		[Vector2(367.0, 131.0), Vector2(338.0, 159.0), Vector2(310.0, 170.0), Vector2(284.0, 159.0)],
	]

	ModularNatureKit.build_shallow_rivers_node(
		root, river_polylines_world, Callable(self, "_get_height_cb"), 9.5, 0.95, SEA_LEVEL_Y, "ShallowMountainRivers", Callable(self, "_get_land_cb")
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

	# Camera-facing PSX jagged lightning bolt plane jumping around outer storm horizon (zero dynamic lights!)
	var bolt_mat := StandardMaterial3D.new()
	bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bolt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bolt_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bolt_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	bolt_mat.billboard_keep_scale = true
	bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolt_mat.albedo_texture = ModularNatureKit.build_psx_lightning_bolt_texture()
	bolt_mat.albedo_color = Color(0.55, 1.0, 0.72, 0.92)
	var bolt_q := QuadMesh.new()
	bolt_q.size = Vector2(118.0, 295.0)
	var bolt_mi := MeshInstance3D.new()
	bolt_mi.name = "StormLightningBolt"
	bolt_mi.mesh = bolt_q
	bolt_mi.material_override = bolt_mat
	bolt_mi.position = Vector3(-480.0, 152.0, -520.0)
	bolt_mi.visible = false
	bolt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bolt_mi)
	_lightning_bolt_plane = bolt_mi
	_lightning_bolt_mat = bolt_mat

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
			mist.mist_color = Color(0.68, 0.72, 0.60, 1.0)
			mist.mist_alpha = 0.26
			mist.card_size = Vector2(72.0, 14.0)
			mist.layer_count = 3
			mist.drift_speed = 0.011
			mist.position = mp
			root.add_child(mist)


func _get_height_cb(x: float, z: float) -> float:
	return get_faceted_terrain_height(x, z)


func _get_slope_cb(x: float, z: float) -> float:
	return get_faceted_terrain_slope_y(x, z)


func _get_land_cb(x: float, z: float) -> float:
	return get_land_weight(x, z)


func _get_road_cb(x: float, z: float) -> float:
	return get_road_weight(x, z)


func _get_river_cb(x: float, z: float) -> float:
	return get_river_weight(x, z)


static func _shader_vnoise(px: float, pz: float) -> float:
	var ix: float = floorf(px)
	var iz: float = floorf(pz)
	var fx: float = px - ix
	var fz: float = pz - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	var a: float = _shader_hash21(ix, iz)
	var b: float = _shader_hash21(ix + 1.0, iz)
	var c: float = _shader_hash21(ix, iz + 1.0)
	var d: float = _shader_hash21(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


static func _shader_hash21(ax: float, az: float) -> float:
	var p1: float = fposmod(ax * 127.1, 1.0)
	var p2: float = fposmod(az * 311.7, 1.0)
	var d: float = p1 * (p1 + 34.23) + p2 * (p2 + 34.23)
	return fposmod((p1 + d) * (p2 + d), 1.0)


static func get_organic_road_weight(x: float, z: float) -> float:
	# Matches exact asymmetric 2-scale domain warp used by psx_terrain_splat.gdshader!
	var wx := (_shader_vnoise(x * 0.038 + 3.7, z * 0.038 + 11.2) - 0.5) * 4.8 + (_shader_vnoise(x * 0.145 + 8.1, z * 0.145 + 2.3) - 0.5) * 2.8
	var wz := (_shader_vnoise(x * 0.041 + 19.4, z * 0.041 + 5.1) - 0.5) * 4.8 + (_shader_vnoise(x * 0.158 + 14.9, z * 0.158 + 9.7) - 0.5) * 2.8
	return get_road_weight(x + wx, z + wz)


func _is_valid_grass_spot(x: float, z: float) -> bool:
	if get_land_weight(x, z) < 0.85 or get_river_weight(x, z) > 0.22:
		return false
	# Keep tall meadow grass strictly out of interior stone floors (Awakening Chamber, Ruined Chapel, Hilltop Abbey)
	# and house interior footprints so grass never pokes through walkable interior floors!
	if absf(x - 174.5) <= 4.1 and absf(z - 365.5) <= 4.4:
		return false
	if absf(x + 16.5) <= 6.8 and absf(z - 195.0) <= 5.2:
		return false
	if absf(x - 198.0) <= 8.6 and absf(z + 145.5) <= 7.2:
		return false
	var p := Vector2(x, z)
	for dz: Dictionary in _dynamic_clear_zones:
		var r: float = float(dz["radius"])
		if r >= 7.5:
			var hr := r * 0.52
			if p.distance_squared_to(dz["pos"] as Vector2) < hr * hr:
				return false
	if not show_dirt_trails:
		return true
	# Organic asymmetric feathered grass encroachment along warped dirt footpaths (ZERO ruler edges!)
	var rw := get_organic_road_weight(x, z)
	if rw <= 0.18:
		return true
	if rw >= 0.54:
		return false
	var tuft_n := _shader_vnoise(x * 0.28 + 12.4, z * 0.28 + 31.8)
	var thresh := lerpf(0.16, 0.86, (rw - 0.18) / 0.36)
	return tuft_n > thresh


# ---------------------------------------------------------------------------
# 3. REUSABLE MODULAR BRIDGES (Offshore Islets A, B, D + Mainland Stone Bridge at B)
# ---------------------------------------------------------------------------

func _build_reusable_island_bridges(parent: Node3D) -> void:
	var bridges := Node3D.new()
	bridges.name = "ReusableIslandBridges"
	parent.add_child(bridges)

	# 1. NW Offshore Islet (Lookout A) <-> Main Island NW Headland (~80m Rope Bridge — kept as extra exploration!)
	var nw_a := Vector3(-574.0, get_faceted_terrain_height(-574.0, -335.0) + 0.35, -335.0)
	var nw_b := Vector3(-502.0, get_faceted_terrain_height(-502.0, -300.0) + 0.35, -300.0)
	ModularRopeBridge.create_between(bridges, nw_a, nw_b, 2.8, 3.2, 101, "Bridge_NW_LookoutA", 0.03)

	# 2. Shortened South Rope Bridge (~60m) to Repurposed Optional Treasure Islet (Lookout D at 176, 298)!
	var s_a := Vector3(178.0, get_faceted_terrain_height(178.0, 226.0) + 0.35, 226.0)
	var s_b := Vector3(176.0, get_faceted_terrain_height(176.0, 286.0) + 0.35, 286.0)
	ModularRopeBridge.create_between(bridges, s_a, s_b, 2.8, 1.8, 303, "Bridge_South_LookoutD", 0.03)

	# 3. Monumental Elevated Mainland Great Bridge launching North from the raised 36m North Peninsula above Mine B!
	#    (Lookout B & Rope Bridge NE removed; bridge towers 36m above the storm waves with twin gatehouse towers & deep piers!)
	var mb_start := Vector3(34.0, get_faceted_terrain_height(34.0, -404.0) + 0.45, -404.0)
	var mb_end := Vector3(34.0, mb_start.y, -564.0)
	ModularStoneBridge.create_between(bridges, mb_start, mb_end, 8.4, 6, "MainlandGreatBridge_North", true, 54.0)

	# 4. Natural Karst Rock Land-Bridge / Hollowed Canyon Causeway spanning the Central River Gorge outside Spawn!
	#    Replaces the 2 artificial colliding viaducts with one organic landscape-blended rock plateau whose
	#    underside is hollowed into a tall canyon arch so the mountain river streams underneath into the lake,
	#    guarded along both drop-off rims by weathered wooden safety fences!
	var cr_main_a := Vector3(-48.0, get_faceted_terrain_height(-48.0, -50.0) + 0.04, -50.0)
	var cr_main_b := Vector3(-6.0, get_faceted_terrain_height(-6.0, -72.0) + 0.04, -72.0)
	ModularNaturalRockBridgeRef.create_between(
		bridges, cr_main_a, cr_main_b, 12.2, 10.5, true, 407, "NaturalRockBridge_LakesideCanyon"
	)


# ---------------------------------------------------------------------------
# 4. RULE-BASED MULTI-SPECIES FOREST + LODS + MOVING GRASS BUBBLE + NATURAL SIGHTLINES
# ---------------------------------------------------------------------------

func _build_natural_sightlines_and_forest(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var nature := Node3D.new()
	nature.name = "ReusableNatureLayers"
	parent.add_child(nature)

	var player := get_node_or_null("Player") as Node3D

	# A. Rule-Based Multi-Species Chunked Forest with 2-Tier 3D -> DOOM 2D Y-Billboard LODs!
	var forest := ChunkedForestLOD.new()
	forest.name = "ChunkedForestLOD"
	forest.grid_cell_size = forest_grid_spacing
	forest.chunk_cols_x = 20
	forest.chunk_cols_z = 14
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
		player,
		Callable(self, "_is_in_clear_zone_cb")
	)
	_forest_lod = forest

	# Spatial 12x8 chunk container for all understory, DOOM 2D bushes/ferns, flora, decay, rocks & cliffs!
	_nature_chunks_root = Node3D.new()
	_nature_chunks_root.name = "NatureChunks"
	nature.add_child(_nature_chunks_root)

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
			sightlines, Vector3(gp.x, get_faceted_terrain_height(gp.x, gp.y), gp.y), float(gt["sc"]), int(gt["seed"]), str(gt["name"])
		)
	for rc in [
		{"name": "RockCrown_NWSummit",  "p": Vector2(-436.0, -242.0), "r": 10.5, "seed": 91},
		{"name": "RockCrown_EastRidge", "p": Vector2(412.0, -112.0),  "r": 11.0, "seed": 92},
	]:
		var rp: Vector2 = rc["p"]
		ModularNatureKit.build_rock_crown_landmark(
			sightlines, Vector3(rp.x, get_faceted_terrain_height(rp.x, rp.y), rp.y), float(rc["r"]), int(rc["seed"]), str(rc["name"])
		)

	# Monumental Coastal Sea Arches framing Sea Cave Bay, Western Fjord, Southeast Bay & South Shore!
	for arch in [
		{"name": "CoastalSeaArch_SeaCaveGate",  "p": Vector3(42.0, 0.0, -234.0),  "yaw": 0.14,      "span": 52.0, "h": 34.0, "seed": 401},
		{"name": "CoastalSeaArch_WesternFjord", "p": Vector3(-196.0, 0.0, -48.0), "yaw": PI * 0.46, "span": 44.0, "h": 29.0, "seed": 402},
		{"name": "CoastalSeaArch_SoutheastBay", "p": Vector3(274.0, 0.0, 224.0),  "yaw": -0.18,     "span": 54.0, "h": 32.0, "seed": 403},
		{"name": "CoastalSeaArch_SouthCove",    "p": Vector3(96.0, 0.0, 268.0),   "yaw": 0.32,      "span": 38.0, "h": 27.0, "seed": 404},
	]:
		ModularNatureKit.build_coastal_sea_arch(
			sightlines, arch["p"], float(arch["yaw"]), float(arch["span"]), float(arch["h"]), int(arch["seed"]), str(arch["name"])
		)

	# B2. Heavy Cliff-Face Rock Buttresses & Cliff-Base Talus/Scree Clusters (eliminates bare/straight cliffs!)
	_build_cliff_rock_formations(nature, rng)

	# C. Understory Scatter: Multi-Archetype Bushes, Ferns, Rosettes, Plain & Mossy Rocks (PsxNatureLibrary!)
	_build_understory_and_rocks(nature, rng)

	# C2. Woodland Decay (Stumps, Hollow Logs, Branches), Clumped Wildflowers, Grass Accents & Mushrooms
	_build_woodland_decay_and_flora(nature, rng)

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


func _align_basis_to_normal(normal: Vector3, yaw: float) -> Basis:
	var up := normal.normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := up.cross(fwd)
	if right.length_squared() < 1e-5:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	fwd = right.cross(up).normalized()
	return Basis(right, up, fwd)


func _sample_grounded_rock_spot(x: float, z: float, foot_radius: float, max_drop: float, min_land: float = 0.78) -> Dictionary:
	# Multi-point perimeter check: guarantees EVERY boulder/talus/pebble sits solidly ON or SLIGHTLY BURIED
	# in terrain (NEVER overhanging a cliff rim or floating above slopes!).
	var yc := get_faceted_terrain_height(x, z)
	var lc := get_land_weight(x, z)
	if lc < min_land:
		return {"ok": false}
	var y_min := yc
	var y_max := yc
	var r_diag := foot_radius * 0.7071
	var offsets := [
		Vector2(foot_radius, 0.0), Vector2(-foot_radius, 0.0),
		Vector2(0.0, foot_radius), Vector2(0.0, -foot_radius),
		Vector2(r_diag, r_diag), Vector2(-r_diag, r_diag),
		Vector2(r_diag, -r_diag), Vector2(-r_diag, -r_diag),
	]
	for off in offsets:
		var px := x + (off as Vector2).x
		var pz := z + (off as Vector2).y
		if get_land_weight(px, pz) < min_land - 0.10:
			return {"ok": false}
		var py := get_faceted_terrain_height(px, pz)
		if py < y_min:
			y_min = py
		if py > y_max:
			y_max = py
	if (y_max - y_min) > max_drop:
		return {"ok": false}
	return {"ok": true, "y_min": y_min, "y_max": y_max, "y_center": yc}


func _nature_cell_key(x: float, z: float) -> Vector2i:
	var u := clampf((x - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X), 0.0, 0.9999)
	var v := clampf((z - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z), 0.0, 0.9999)
	return Vector2i(int(u * float(NATURE_COLS_X)), int(v * float(NATURE_COLS_Z)))


func _get_or_create_nature_chunk(cell: Vector2i) -> Dictionary:
	if _nature_chunk_grid.has(cell):
		return _nature_chunk_grid[cell] as Dictionary
	var cw := (WORLD_MAX_X - WORLD_MIN_X) / float(NATURE_COLS_X)
	var cd := (WORLD_MAX_Z - WORLD_MIN_Z) / float(NATURE_COLS_Z)
	var c_node := Node3D.new()
	c_node.name = "NatureChunk_%d_%d" % [cell.x, cell.y]
	if _nature_chunks_root != null:
		_nature_chunks_root.add_child(c_node)
	var sub_nodes: Dictionary = {}
	for gkey: String in ["bush_3d", "bush_2d", "fern_3d", "fern_2d", "small_flora", "timber", "rocks"]:
		var gn := Node3D.new()
		gn.name = "Grp_" + gkey
		if gkey == "bush_2d" or gkey == "fern_2d":
			gn.visible = false
		c_node.add_child(gn)
		sub_nodes[gkey] = gn
	var rec := {
		"node": c_node,
		"sub_nodes": sub_nodes,
		"center": Vector2(WORLD_MIN_X + (float(cell.x) + 0.5) * cw, WORLD_MIN_Z + (float(cell.y) + 0.5) * cd),
		"half_x": cw * 0.5 + 4.0,
		"half_z": cd * 0.5 + 4.0,
		"min_x": INF,
		"max_x": -INF,
		"min_z": INF,
		"max_z": -INF,
		"groups": {
			"bush_3d": [] as Array[MultiMeshInstance3D],
			"bush_2d": [] as Array[MultiMeshInstance3D],
			"fern_3d": [] as Array[MultiMeshInstance3D],
			"fern_2d": [] as Array[MultiMeshInstance3D],
			"small_flora": [] as Array[MultiMeshInstance3D],
			"timber": [] as Array[MultiMeshInstance3D],
			"rocks": [] as Array[MultiMeshInstance3D],
		},
	}
	_nature_chunk_grid[cell] = rec
	return rec


func _commit_chunked_multimesh(
	mesh: Mesh,
	xforms: Array[Transform3D],
	colors: Array[Color],
	layer_name: String,
	lod_group: String,
	_vis_begin: float,
	_vis_end: float
) -> void:
	_nature_layer_totals[layer_name] = int(_nature_layer_totals.get(layer_name, 0)) + xforms.size()
	if xforms.is_empty():
		return
	var use_cols := (colors.size() == xforms.size())
	var cell_xf: Dictionary = {}
	var cell_col: Dictionary = {}
	for i in range(xforms.size()):
		var xf := xforms[i]
		var ck := _nature_cell_key(xf.origin.x, xf.origin.z)
		if not cell_xf.has(ck):
			cell_xf[ck] = [] as Array[Transform3D]
			if use_cols:
				cell_col[ck] = [] as Array[Color]
		(cell_xf[ck] as Array[Transform3D]).append(xf)
		if use_cols:
			(cell_col[ck] as Array[Color]).append(colors[i])

	for ck: Vector2i in cell_xf.keys():
		var rec := _get_or_create_nature_chunk(ck)
		var sub_nodes: Dictionary = rec["sub_nodes"]
		var target_parent: Node3D = sub_nodes.get(lod_group, rec["node"]) as Node3D
		var sub_xf: Array[Transform3D] = cell_xf[ck]
		var sub_col: Array[Color] = cell_col[ck] if use_cols else ([] as Array[Color])
		# Expand tight chunk XZ bounds to enclose every placed instance (+3m pad)
		var bx0: float = float(rec["min_x"])
		var bx1: float = float(rec["max_x"])
		var bz0: float = float(rec["min_z"])
		var bz1: float = float(rec["max_z"])
		for sxf: Transform3D in sub_xf:
			bx0 = minf(bx0, sxf.origin.x)
			bx1 = maxf(bx1, sxf.origin.x)
			bz0 = minf(bz0, sxf.origin.z)
			bz1 = maxf(bz1, sxf.origin.z)
		rec["min_x"] = bx0
		rec["max_x"] = bx1
		rec["min_z"] = bz0
		rec["max_z"] = bz1
		rec["center"] = Vector2((bx0 + bx1) * 0.5, (bz0 + bz1) * 0.5)
		rec["half_x"] = (bx1 - bx0) * 0.5 + 3.0
		rec["half_z"] = (bz1 - bz0) * 0.5 + 3.0
		# ZERO per-MultiMesh visibility_range (WorldStreamOptimizer swaps 3D<->2D atomically per chunk via exact box distance!)
		var mmi := ModularNatureKit.create_multimesh_layer(target_parent, mesh, sub_xf, sub_col, layer_name, 0.0, 0.0)
		if mmi != null:
			var groups: Dictionary = rec["groups"]
			if groups.has(lod_group):
				(groups[lod_group] as Array[MultiMeshInstance3D]).append(mmi)


func _register_static_collider_shape(cs: CollisionShape3D, world_xz: Vector2) -> void:
	if cs == null:
		return
	var ck := _nature_cell_key(world_xz.x, world_xz.y)
	if not _collider_cell_buckets.has(ck):
		_collider_cell_buckets[ck] = [] as Array[CollisionShape3D]
	(_collider_cell_buckets[ck] as Array[CollisionShape3D]).append(cs)


func _add_rock_convex_collider(body: StaticBody3D, shape: Shape3D, xf: Transform3D) -> void:
	if body == null or shape == null:
		return
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	body.add_child(cs)
	_register_static_collider_shape(cs, Vector2(xf.origin.x, xf.origin.z))


func _build_understory_and_rocks(nature: Node3D, rng: RandomNumberGenerator) -> void:
	# 1. Bushes, Wild Berry Bushes, White-Flower Bushes, Dead Shrubs & Brambles
	var bush_clump_xf: Array[Transform3D] = []; var bush_clump_col: Array[Color] = []
	var bush_round_xf: Array[Transform3D] = []; var bush_round_col: Array[Color] = []
	var berry_red_xf: Array[Transform3D] = []
	var berry_blue_xf: Array[Transform3D] = []
	var flower_bush_xf: Array[Transform3D] = []
	var dead_shrub_xf: Array[Transform3D] = []
	var bramble_xf: Array[Transform3D] = []
	var doom_bush_xf: Array[Transform3D] = []
	var doom_bush_col: Array[Color] = []

	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 12:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 30.0, WORLD_MAX_X - 30.0)
		var z := rng.randf_range(WORLD_MIN_Z + 28.0, WORLD_MAX_Z - 28.0)
		if get_road_weight(x, z) > 0.16 or get_river_weight(x, z) > 0.20 or _is_in_clear_zone(x, z, -2.0):
			continue
		var sc := rng.randf_range(0.90, 1.72)
		var spot := _sample_grounded_rock_spot(x, z, sc * 0.72, 0.36, 0.80)
		if not bool(spot["ok"]):
			continue
		var y_min: float = float(spot["y_min"])
		if y_min < 2.2 or y_min > 46.0:
			continue
		var ny := get_faceted_terrain_slope_y(x, z)
		if ny < 0.84:
			continue
		var sy_b := sc * rng.randf_range(0.86, 1.08)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(sc, sy_b, sc)), Vector3(x, y_min - 0.10, z))
		var bcol := Color(0.62, 0.80, 0.54) if rng.randf() < 0.52 else (Color(0.98, 1.04, 0.52) if rng.randf() < 0.72 else Color(1.36, 1.08, 0.44))
		var bb_tint := Color(bcol.r * 0.58, bcol.g * 0.62, bcol.b * 0.54)
		var roll := rng.randf()
		if y_min > 34.0 or ny < 0.88:
			if roll < 0.48:
				dead_shrub_xf.append(xf)
				bb_tint = Color(0.46, 0.38, 0.30)
			else:
				bramble_xf.append(xf)
				bb_tint = Color(0.38, 0.46, 0.30)
		elif roll < 0.36:
			bush_clump_xf.append(xf); bush_clump_col.append(bcol)
		elif roll < 0.58:
			bush_round_xf.append(xf); bush_round_col.append(bcol)
		elif roll < 0.70:
			bramble_xf.append(xf)
			bb_tint = Color(0.38, 0.46, 0.30)
		elif roll < 0.79:
			flower_bush_xf.append(xf)
			bb_tint = Color(0.56, 0.64, 0.44)
		elif roll < 0.88:
			berry_red_xf.append(xf)
			bb_tint = Color(0.46, 0.54, 0.34)
		elif roll < 0.95:
			berry_blue_xf.append(xf)
			bb_tint = Color(0.38, 0.50, 0.40)
		else:
			dead_shrub_xf.append(xf)
			bb_tint = Color(0.46, 0.38, 0.30)
		doom_bush_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sy_b, sc)), Vector3(x, y_min - 0.06, z)))
		doom_bush_col.append(bb_tint)
		placed += 1

	_commit_chunked_multimesh(PsxNatureLibrary.build_multimesh_mesh("bush_clump_triple", "foliage"), bush_clump_xf, bush_clump_col, "OvergrownBushes", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_multimesh_mesh("bush_round_large", "foliage"), bush_round_xf, bush_round_col, "RoundBushes", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_mesh("bush_berry_red_med"), berry_red_xf, [], "WildBerryBushes_Red", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_mesh("bush_berry_blue_med"), berry_blue_xf, [], "WildBerryBushes_Blue", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_mesh("bush_flower_med"), flower_bush_xf, [], "FloweringBushes", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_mesh("shrub_dead_large"), dead_shrub_xf, [], "DeadShrubs", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_mesh("bramble_leafy_01"), bramble_xf, [], "WoodlandBrambles", "bush_3d", 0.0, 32.0)
	_commit_chunked_multimesh(ModularNatureKit.build_doom_billboard_mesh("bush", 1.05, 1.38, -0.08), doom_bush_xf, doom_bush_col, "LOD2_DoomBushes", "bush_2d", 29.0, 122.0)

	# 2. Notched Forest Ferns & Shaded Ground Rosettes -> DOOM 2D Y-Billboard beyond near radius!
	var fern_xforms: Array[Transform3D] = []; var fern_colors: Array[Color] = []
	var rosette_xforms: Array[Transform3D] = []; var rosette_colors: Array[Color] = []
	var doom_fern_xf: Array[Transform3D] = []; var doom_fern_col: Array[Color] = []
	placed = 0
	attempts = 0
	while placed < fern_count and attempts < fern_count * 10:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 32.0, WORLD_MAX_X - 32.0)
		var z := rng.randf_range(WORLD_MIN_Z + 28.0, WORLD_MAX_Z - 28.0)
		if get_road_weight(x, z) > 0.14 or _is_in_clear_zone(x, z, -5.0):
			continue
		var sc := rng.randf_range(0.76, 1.38)
		var fspot := _sample_grounded_rock_spot(x, z, sc * 0.65, 0.28, 0.84)
		if not bool(fspot["ok"]):
			continue
		var y_min: float = float(fspot["y_min"])
		if y_min < 2.2 or y_min > 52.0 or get_faceted_terrain_slope_y(x, z) < 0.86:
			continue
		var rot := _align_basis_to_normal(get_faceted_terrain_normal(x, z), rng.randf_range(0.0, TAU))
		var xf := Transform3D(rot.scaled_local(Vector3(sc, sc, sc)), Vector3(x, y_min - 0.04, z))
		var fcol := Color(0.74, 0.90, 0.54) if rng.randf() < 0.58 else Color(1.04, 1.08, 0.56)
		if rng.randf() < 0.68:
			fern_xforms.append(xf); fern_colors.append(fcol)
		else:
			rosette_xforms.append(xf); rosette_colors.append(fcol)
		doom_fern_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), Vector3(x, y_min - 0.03, z)))
		doom_fern_col.append(Color(fcol.r * 0.52, fcol.g * 0.58, fcol.b * 0.48))
		placed += 1
	_commit_chunked_multimesh(PsxNatureLibrary.build_multimesh_mesh("fern_large", "foliage"), fern_xforms, fern_colors, "ForestFerns", "fern_3d", 0.0, 22.0)
	_commit_chunked_multimesh(PsxNatureLibrary.build_multimesh_mesh("rosette_large", "foliage"), rosette_xforms, rosette_colors, "WoodlandRosettes", "fern_3d", 0.0, 22.0)
	_commit_chunked_multimesh(ModularNatureKit.build_doom_billboard_mesh("fern", 0.95, 0.90, -0.04), doom_fern_xf, doom_fern_col, "LOD2_DoomFerns", "fern_2d", 20.0, 74.0)

	# 3. Geological Bedrock Megaliths (5m-11m!) + Clustered Field & Mossy Boulders (NOT uniform small toppings!)
	#    STRICT RULE: World-space triplanar bedrock/moss (zero UV seams/stretch) + broad flat-beveled shapes
	#    (zero pointy spikes) + exact 1:1 ConvexPolygonShape3D solid colliders + deeply buried below y_min!
	var m_megalith_plain := ModularNatureKit.build_megalith_boulder_mesh(false, 313, true)
	var m_megalith_moss  := ModularNatureKit.build_megalith_boulder_mesh(true, 419, false)
	var m_rock_a := PsxNatureLibrary.build_multimesh_mesh("rock_large_01", "rock")
	var m_rock_b := PsxNatureLibrary.build_multimesh_mesh("rock_large_03", "rock")
	var m_moss_a := PsxNatureLibrary.build_mesh("rock_moss_large_01")
	var m_moss_b := PsxNatureLibrary.build_mesh("rock_moss_large_03")
	var m_moss_cl := PsxNatureLibrary.build_mesh("rock_moss_cluster_large")

	var sh_mega_plain := m_megalith_plain.create_convex_shape(true, true)
	var sh_mega_moss  := m_megalith_moss.create_convex_shape(true, true)
	var sh_rock_a := m_rock_a.create_convex_shape(true, true)
	var sh_rock_b := m_rock_b.create_convex_shape(true, true)
	var sh_moss_a := m_moss_a.create_convex_shape(true, true)
	var sh_moss_b := m_moss_b.create_convex_shape(true, true)
	var sh_moss_cl := m_moss_cl.create_convex_shape(true, true)

	var mega_plain_xf: Array[Transform3D] = []; var mega_plain_col: Array[Color] = []
	var mega_moss_xf: Array[Transform3D] = []
	var rock_plain_a_xf: Array[Transform3D] = []; var rock_plain_a_col: Array[Color] = []
	var rock_plain_b_xf: Array[Transform3D] = []; var rock_plain_b_col: Array[Color] = []
	var rock_moss_a_xf: Array[Transform3D] = []
	var rock_moss_b_xf: Array[Transform3D] = []
	var rock_moss_cl_xf: Array[Transform3D] = []
	var rock_body := StaticBody3D.new()
	rock_body.name = "RocksAndOutcropsColliders"
	nature.add_child(rock_body)

	# 3A. Monumental Limgrave Bedrock Megaliths (5m-11m wide, 3m-6.5m tall) + nestled companion boulders!
	var mega_target := 115
	var mega_placed := 0
	var mega_attempts := 0
	while mega_placed < mega_target and mega_attempts < mega_target * 20:
		mega_attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 44.0, WORLD_MAX_X - 44.0)
		var z := rng.randf_range(WORLD_MIN_Z + 38.0, WORLD_MAX_Z - 38.0)
		if get_road_weight(x, z) > 0.08 or get_river_weight(x, z) > 0.14 or _is_in_clear_zone(x, z, 4.0):
			continue
		var msc := rng.randf_range(3.2, 5.4) # spans ~9m..15m footprint, ~3m..5.5m exposed height!
		# Keep roads cleanly unobstructed around the full megalith diameter
		var road_hit := false
		for roff: Vector2 in [Vector2(msc * 1.5, 0), Vector2(-msc * 1.5, 0), Vector2(0, msc * 1.5), Vector2(0, -msc * 1.5)]:
			if get_road_weight(x + roff.x, z + roff.y) > 0.14:
				road_hit = true
				break
		if road_hit:
			continue
		var mspot := _sample_grounded_rock_spot(x, z, msc * 1.35, msc * 0.62, 0.80)
		if not bool(mspot["ok"]):
			continue
		var my_min: float = float(mspot["y_min"])
		if my_min < 2.2:
			continue
		# Bury deeply into terrain so massive boulder reads as bedrock emerging from underground!
		var msink := msc * rng.randf_range(0.24, 0.36)
		var mxf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(msc, msc, msc)), Vector3(x, my_min - msink, z))
		var is_moss_mega := (my_min >= 4.0 and my_min <= 42.0 and rng.randf() < 0.56)
		if is_moss_mega:
			mega_moss_xf.append(mxf)
			_add_rock_convex_collider(rock_body, sh_mega_moss, mxf)
		else:
			mega_plain_xf.append(mxf)
			var mc_s := rng.randf_range(0.66, 0.80)
			mega_plain_col.append(Color(mc_s * 0.94, mc_s * 1.01, mc_s))
			_add_rock_convex_collider(rock_body, sh_mega_plain, mxf)

		# Cluster 2-3 companion medium/large boulders nestled right against the megalith's flanks!
		var comp_n := rng.randi_range(2, 3)
		for _c in range(comp_n):
			var c_ang := rng.randf_range(0.0, TAU)
			var c_dist := msc * rng.randf_range(1.05, 1.85)
			var cx := x + cos(c_ang) * c_dist
			var cz := z + sin(c_ang) * c_dist
			if get_road_weight(cx, cz) > 0.14 or get_river_weight(cx, cz) > 0.16 or _is_in_clear_zone(cx, cz, 0.0):
				continue
			var csc := rng.randf_range(1.65, 3.10)
			var cspot := _sample_grounded_rock_spot(cx, cz, csc * 1.25, csc * 0.58, 0.78)
			if not bool(cspot["ok"]):
				continue
			var cy_min: float = float(cspot["y_min"])
			if cy_min < 1.4:
				continue
			var cxf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(csc, csc, csc)), Vector3(cx, cy_min - csc * 0.22, cz))
			if is_moss_mega and rng.randf() < 0.72:
				if rng.randf() < 0.55:
					rock_moss_a_xf.append(cxf); _add_rock_convex_collider(rock_body, sh_moss_a, cxf)
				else:
					rock_moss_cl_xf.append(cxf); _add_rock_convex_collider(rock_body, sh_moss_cl, cxf)
			else:
				var rcol_c := Color(0.74, 0.80, 0.78) if rng.randf() < 0.5 else Color(0.62, 0.70, 0.69)
				if rng.randf() < 0.55:
					rock_plain_a_xf.append(cxf); rock_plain_a_col.append(rcol_c); _add_rock_convex_collider(rock_body, sh_rock_a, cxf)
				else:
					rock_plain_b_xf.append(cxf); rock_plain_b_col.append(rcol_c); _add_rock_convex_collider(rock_body, sh_rock_b, cxf)
		mega_placed += 1

	# 3B. Secondary Clustered Geological Outcrops (grouped 2-3 stones per outcrop, NOT uniform lone toppings!)
	var outcrop_clusters := maxi(90, int(rock_count / 4))
	placed = 0
	attempts = 0
	while placed < outcrop_clusters and attempts < outcrop_clusters * 14:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 30.0, WORLD_MAX_X - 30.0)
		var z := rng.randf_range(WORLD_MIN_Z + 26.0, WORLD_MAX_Z - 26.0)
		if get_road_weight(x, z) > 0.14 or get_river_weight(x, z) > 0.16 or _is_in_clear_zone(x, z, 0.0):
			continue
		var anchor_sc := rng.randf_range(2.15, 3.65)
		var spot := _sample_grounded_rock_spot(x, z, anchor_sc * 1.25, anchor_sc * 0.58, 0.78)
		if not bool(spot["ok"]):
			continue
		var y_min: float = float(spot["y_min"])
		if y_min < 1.2:
			continue
		var is_mossy_zone := (y_min >= 3.5 and y_min <= 38.0 and (get_river_weight(x, z) > 0.04 or rng.randf() < 0.54))
		var sub_n := rng.randi_range(2, 3)
		for k in range(sub_n):
			var rx := x if k == 0 else x + rng.randf_range(-anchor_sc * 1.35, anchor_sc * 1.35)
			var rz := z if k == 0 else z + rng.randf_range(-anchor_sc * 1.35, anchor_sc * 1.35)
			if k > 0 and (get_road_weight(rx, rz) > 0.16 or get_river_weight(rx, rz) > 0.16 or _is_in_clear_zone(rx, rz, 0.0)):
				continue
			var sc := anchor_sc if k == 0 else anchor_sc * rng.randf_range(0.45, 0.72)
			var spt := spot if k == 0 else _sample_grounded_rock_spot(rx, rz, sc * 1.20, sc * 0.56, 0.78)
			if not bool(spt["ok"]):
				continue
			var sy_min: float = float(spt["y_min"])
			if sy_min < 1.2:
				continue
			var sink := sc * rng.randf_range(0.18, 0.28)
			var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sc, sc)), Vector3(rx, sy_min - sink, rz))
			var rcol := Color(0.76, 0.82, 0.80) if rng.randf() < 0.48 else Color(0.62, 0.70, 0.69)

			if is_mossy_zone:
				var mroll := rng.randf()
				if mroll < 0.42:
					rock_moss_a_xf.append(xf); _add_rock_convex_collider(rock_body, sh_moss_a, xf)
				elif mroll < 0.72:
					rock_moss_b_xf.append(xf); _add_rock_convex_collider(rock_body, sh_moss_b, xf)
				else:
					rock_moss_cl_xf.append(xf); _add_rock_convex_collider(rock_body, sh_moss_cl, xf)
			else:
				if rng.randf() < 0.56:
					rock_plain_a_xf.append(xf); rock_plain_a_col.append(rcol); _add_rock_convex_collider(rock_body, sh_rock_a, xf)
				else:
					rock_plain_b_xf.append(xf); rock_plain_b_col.append(rcol); _add_rock_convex_collider(rock_body, sh_rock_b, xf)
		placed += 1

	_commit_chunked_multimesh(m_megalith_plain, mega_plain_xf, mega_plain_col, "MassiveMegalithBoulders", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_megalith_moss, mega_moss_xf, [], "MassiveMossyOutcrops", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_rock_a, rock_plain_a_xf, rock_plain_a_col, "RocksAndOutcrops", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_rock_b, rock_plain_b_xf, rock_plain_b_col, "RocksAndOutcrops_Peaked", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_moss_a, rock_moss_a_xf, [], "MossyBoulders_Round", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_moss_b, rock_moss_b_xf, [], "MossyBoulders_Peaked", "rocks", 0.0, 192.0)
	_commit_chunked_multimesh(m_moss_cl, rock_moss_cl_xf, [], "MossyRockClusters", "rocks", 0.0, 192.0)


func _build_woodland_decay_and_flora(nature: Node3D, rng: RandomNumberGenerator) -> void:
	# Batched storytelling props from PsxNatureLibrary:
	#   A. Fallen Timber (Solid Flared Stumps, Broken Snags, Plain & Branched Fallen Logs, Fallen Branches)
	#   B. Clumped Meadow Wildflowers (Leafy Clumps + Tall Foxglove Spires + Twin Sprouts)
	#   C. 3D Low-Poly Grass & Reed Accent Clumps along streams & boulders
	#   D. Shaded Woodland Mushrooms (Brown, Ochre, Conical, White & Spotted Amanita clusters)
	#   E. Trail-Edge & Riverside Pebble Clusters
	var patch_noise := FastNoiseLite.new()
	patch_noise.seed = world_seed + 577
	patch_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	patch_noise.frequency = 0.014

	var stump_cut_xf: Array[Transform3D] = []
	var stump_root_xf: Array[Transform3D] = []
	var stump_snag_xf: Array[Transform3D] = []
	var log_branch_xf: Array[Transform3D] = []
	var log_plain_xf: Array[Transform3D] = []
	var branch_leafy_xf: Array[Transform3D] = []
	var branch_bare_xf: Array[Transform3D] = []
	var mush_brown_xf: Array[Transform3D] = []
	var mush_ochre_xf: Array[Transform3D] = []
	var mush_cone_xf: Array[Transform3D] = []
	var mush_white_xf: Array[Transform3D] = []
	var mush_amanita_xf: Array[Transform3D] = []

	var timber_body := StaticBody3D.new()
	timber_body.name = "FallenTimberColliders"
	nature.add_child(timber_body)

	# A. Stumps, Fallen Logs & Clustered Mushrooms growing beside them!
	#    STRICT multi-point grounding on 8m faceted mesh + POI/bridge clearance -> ZERO hovering logs/stumps!
	var timber_target := 720
	var placed := 0
	var attempts := 0
	while placed < timber_target and attempts < timber_target * 14:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 42.0, WORLD_MAX_X - 42.0)
		var z := rng.randf_range(WORLD_MIN_Z + 38.0, WORLD_MAX_Z - 38.0)
		if get_road_weight(x, z) > 0.14 or get_river_weight(x, z) > 0.16 or _is_in_clear_zone(x, z, 0.0):
			continue
		var n := get_faceted_terrain_normal(x, z)
		if n.y < 0.92:
			continue
		var yaw := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.95, 1.48)
		var roll := rng.randf()
		var foot_r := (1.05 if roll < 0.52 else 1.85) * sc
		var tspot := _sample_grounded_rock_spot(x, z, foot_r, 0.30, 0.86)
		if not bool(tspot["ok"]):
			continue
		var y_min: float = float(tspot["y_min"])
		if y_min < 3.0 or y_min > 44.0:
			continue
		if roll < 0.52:
			# Solid flared-root stump or broken snag
			var xf := Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(sc, sc, sc)), Vector3(x, y_min - 0.12, z))
			if roll < 0.24:
				stump_cut_xf.append(xf)
			elif roll < 0.38:
				stump_root_xf.append(xf)
			else:
				stump_snag_xf.append(xf)
			var col := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.62 * sc; cyl.height = 1.15 * sc
			col.shape = cyl
			col.position = Vector3(x, y_min + 0.48 * sc, z)
			timber_body.add_child(col)
			_register_static_collider_shape(col, Vector2(x, z))
		else:
			# Slope-aligned solid fallen log (branched or plain)
			var rot := _align_basis_to_normal(n, yaw)
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sc, sc)), Vector3(x, y_min - 0.08, z))
			if roll < 0.78:
				log_branch_xf.append(xf)
			else:
				log_plain_xf.append(xf)
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(3.4 * sc, 0.76 * sc, 0.76 * sc)
			col.shape = box
			col.transform = Transform3D(rot, Vector3(x, y_min + 0.30 * sc, z))
			timber_body.add_child(col)
			_register_static_collider_shape(col, Vector2(x, z))

		# Spawn organic mushroom colony right beside fallen timber (multi-point grounded!)
		if rng.randf() < 0.58:
			var m_ang := rng.randf_range(0.0, TAU)
			var mx := x + cos(m_ang) * rng.randf_range(1.1, 2.4)
			var mz := z + sin(m_ang) * rng.randf_range(1.1, 2.4)
			if get_road_weight(mx, mz) <= 0.14:
				var msc := rng.randf_range(1.05, 1.65)
				var mspot := _sample_grounded_rock_spot(mx, mz, msc * 0.55, 0.22, 0.84)
				if bool(mspot["ok"]):
					var my: float = float(mspot["y_min"])
					var mxf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(msc, msc, msc)), Vector3(mx, my - 0.03, mz))
					var mr := rng.randf()
					if mr < 0.30:
						mush_brown_xf.append(mxf)
					elif mr < 0.54:
						mush_ochre_xf.append(mxf)
					elif mr < 0.74:
						mush_cone_xf.append(mxf)
					elif mr < 0.88:
						mush_white_xf.append(mxf)
					else:
						mush_amanita_xf.append(mxf)
		placed += 1

	# Fallen twigs & leafy branches scattered under trees (strictly grounded!)
	placed = 0; attempts = 0
	while placed < 900 and attempts < 9000:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 36.0, WORLD_MAX_X - 36.0)
		var z := rng.randf_range(WORLD_MIN_Z + 32.0, WORLD_MAX_Z - 32.0)
		if get_road_weight(x, z) > 0.14 or get_river_weight(x, z) > 0.18 or _is_in_clear_zone(x, z, -2.0):
			continue
		var n := get_faceted_terrain_normal(x, z)
		if n.y < 0.90:
			continue
		var sc := rng.randf_range(0.85, 1.45)
		var bspot := _sample_grounded_rock_spot(x, z, sc * 0.72, 0.24, 0.84)
		if not bool(bspot["ok"]):
			continue
		var y_min: float = float(bspot["y_min"])
		if y_min < 2.6 or y_min > 46.0:
			continue
		var xf := Transform3D(_align_basis_to_normal(n, rng.randf_range(0.0, TAU)).scaled_local(Vector3(sc, sc, sc)), Vector3(x, y_min - 0.03, z))
		if rng.randf() < 0.54:
			branch_leafy_xf.append(xf)
		else:
			branch_bare_xf.append(xf)
		placed += 1

	# B. Clumped Meadow Wildflowers (organic noise drifts, multi-point grounded, clean footpaths!)
	var fc_white_xf: Array[Transform3D] = []
	var fc_yellow_xf: Array[Transform3D] = []
	var fc_blue_xf: Array[Transform3D] = []
	var fc_violet_xf: Array[Transform3D] = []
	var fs_yellow_xf: Array[Transform3D] = []
	var fs_violet_xf: Array[Transform3D] = []
	var fs_blue_xf: Array[Transform3D] = []
	var fs_white_xf: Array[Transform3D] = []

	placed = 0; attempts = 0
	while placed < 520 and attempts < 5600:
		attempts += 1
		var cx := rng.randf_range(WORLD_MIN_X + 42.0, WORLD_MAX_X - 42.0)
		var cz := rng.randf_range(WORLD_MIN_Z + 36.0, WORLD_MAX_Z - 36.0)
		if get_land_weight(cx, cz) < 0.88 or get_road_weight(cx, cz) > 0.16 or get_river_weight(cx, cz) > 0.20:
			continue
		var cy := get_faceted_terrain_height(cx, cz)
		if cy < 3.0 or cy > 39.0 or get_faceted_terrain_slope_y(cx, cz) < 0.90:
			continue
		if patch_noise.get_noise_2d(cx, cz) < -0.05:
			continue
		var palette := rng.randi() % 4 # Each meadow drift has a dominant botanical hue!
		var cluster_n := rng.randi_range(4, 7)
		for _k in range(cluster_n):
			var fx := cx + rng.randf_range(-4.2, 4.2)
			var fz := cz + rng.randf_range(-4.2, 4.2)
			if get_road_weight(fx, fz) > 0.14 or get_river_weight(fx, fz) > 0.18:
				continue
			var sc := rng.randf_range(1.05, 1.65)
			var flspot := _sample_grounded_rock_spot(fx, fz, sc * 0.55, 0.24, 0.86)
			if not bool(flspot["ok"]):
				continue
			var fy: float = float(flspot["y_min"])
			if fy < 2.6 or get_faceted_terrain_slope_y(fx, fz) < 0.88:
				continue
			var xf := Transform3D(_align_basis_to_normal(get_faceted_terrain_normal(fx, fz), rng.randf_range(0.0, TAU)).scaled_local(Vector3(sc, sc, sc)), Vector3(fx, fy - 0.03, fz))
			var is_spire := rng.randf() < 0.40
			match palette:
				0:
					if is_spire:
						fs_white_xf.append(xf)
					else:
						fc_white_xf.append(xf)
				1:
					if is_spire:
						fs_yellow_xf.append(xf)
					else:
						fc_yellow_xf.append(xf)
				2:
					if is_spire:
						fs_blue_xf.append(xf)
					else:
						fc_blue_xf.append(xf)
				_:
					if is_spire:
						fs_violet_xf.append(xf)
					else:
						fc_violet_xf.append(xf)
		placed += 1

	# C. 3D Accent Grass Tufts (streamsides, meadow hollows & rocky margins) + Extra Forest Mushrooms + Pebbles
	var tuft_tall_xf: Array[Transform3D] = []
	var tuft_wide_xf: Array[Transform3D] = []
	var grass_strip_xf: Array[Transform3D] = []
	var pebble_plain_xf: Array[Transform3D] = []
	var pebble_moss_xf: Array[Transform3D] = []

	placed = 0; attempts = 0
	while placed < 1800 and attempts < 14000:
		attempts += 1
		var x := rng.randf_range(WORLD_MIN_X + 34.0, WORLD_MAX_X - 34.0)
		var z := rng.randf_range(WORLD_MIN_Z + 30.0, WORLD_MAX_Z - 30.0)
		var lw := get_land_weight(x, z)
		if lw < 0.72:
			continue
		var rw := get_road_weight(x, z)
		var riv := get_river_weight(x, z)
		var n := get_faceted_terrain_normal(x, z)
		if n.y < 0.88:
			continue
		var rot := _align_basis_to_normal(n, rng.randf_range(0.0, TAU))
		# Trail margins & riverbeds get low-poly pebble clusters (strictly grounded/slightly buried!)
		if (rw > 0.14 and rw < 0.42) or (riv > 0.10 and riv < 0.36):
			var psc := rng.randf_range(0.85, 1.55)
			var pspot := _sample_grounded_rock_spot(x, z, psc * 0.45, 0.25, 0.74)
			if not bool(pspot["ok"]):
				continue
			var py_min: float = float(pspot["y_min"])
			if py_min < 1.2 or py_min > 48.0:
				continue
			var pxf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3(psc, psc, psc)), Vector3(x, py_min - psc * 0.04, z))
			if riv > 0.08 or py_min > 6.0:
				pebble_moss_xf.append(pxf)
			else:
				pebble_plain_xf.append(pxf)
			placed += 1
			continue
		if rw > 0.14:
			continue
		var sc := rng.randf_range(1.05, 1.75)
		var gspot := _sample_grounded_rock_spot(x, z, sc * 0.58, 0.24, 0.82)
		if not bool(gspot["ok"]):
			continue
		var gy_min: float = float(gspot["y_min"])
		if gy_min < 1.6 or gy_min > 48.0:
			continue
		var xf := Transform3D(rot.scaled_local(Vector3(sc, sc, sc)), Vector3(x, gy_min - 0.03, z))
		var r := rng.randf()
		if r < 0.42:
			tuft_tall_xf.append(xf)
		elif r < 0.72:
			tuft_wide_xf.append(xf)
		elif r < 0.90:
			grass_strip_xf.append(xf)
		else:
			# Extra scattered deep-woods mushrooms
			var mr := rng.randf()
			if mr < 0.35:
				mush_brown_xf.append(xf)
			elif mr < 0.62:
				mush_ochre_xf.append(xf)
			elif mr < 0.82:
				mush_cone_xf.append(xf)
			else:
				mush_amanita_xf.append(xf)
		placed += 1

	# Commit spatially chunked MultiMeshes (12x8 grid) so distant flora & decay cull 100% per chunk!
	var layers := [
		["stump_large_01",                stump_cut_xf,    "ForestStumps_Cut",          "timber",      125.0],
		["stump_large_02",                stump_root_xf,   "ForestStumps_Rooted",       "timber",      125.0],
		["stump_large_tall",              stump_snag_xf,   "ForestStumps_Snags",        "timber",      125.0],
		["log_large_branched",            log_branch_xf,   "FallenLogs_Branched",       "timber",      125.0],
		["log_large_plain",               log_plain_xf,    "FallenLogs_Plain",          "timber",      125.0],
		["branch_large_leafy",            branch_leafy_xf, "FallenBranches_Leafy",      "small_flora",  46.0],
		["branch_large_bare",             branch_bare_xf,  "FallenBranches_Bare",       "small_flora",  46.0],
		["flower_clump_white",            fc_white_xf,     "MeadowFlowerClumps_White",  "small_flora",  46.0],
		["flower_clump_yellow",           fc_yellow_xf,    "MeadowFlowerClumps_Yellow", "small_flora",  46.0],
		["flower_clump_blue",             fc_blue_xf,      "MeadowFlowerClumps_Blue",   "small_flora",  46.0],
		["flower_clump_violet",           fc_violet_xf,    "MeadowFlowerClumps_Violet", "small_flora",  46.0],
		["flower_spire_yellow",           fs_yellow_xf,    "MeadowFoxglove_Yellow",     "small_flora",  46.0],
		["flower_spire_violet",           fs_violet_xf,    "MeadowFoxglove_Violet",     "small_flora",  46.0],
		["flower_spire_blue",             fs_blue_xf,      "MeadowFoxglove_Blue",       "small_flora",  46.0],
		["flower_spire_white",            fs_white_xf,     "MeadowFoxglove_White",      "small_flora",  46.0],
		["grass_tuft_tall_01",            tuft_tall_xf,    "AccentGrassTufts_Tall",     "small_flora",  46.0],
		["grass_tuft_wide_01",            tuft_wide_xf,    "AccentGrassTufts_Wide",     "small_flora",  46.0],
		["grass_patch_tall_01",           grass_strip_xf,  "AccentGrassStrips",         "small_flora",  46.0],
		["mushroom_round_cluster_brown",  mush_brown_xf,   "WoodlandMushrooms_Brown",   "small_flora",  46.0],
		["mushroom_flat_cluster_yellow",  mush_ochre_xf,   "WoodlandMushrooms_Ochre",   "small_flora",  46.0],
		["mushroom_cone_cluster_brown",   mush_cone_xf,    "WoodlandMushrooms_Cone",    "small_flora",  46.0],
		["mushroom_small_cluster_white",  mush_white_xf,   "WoodlandMushrooms_White",   "small_flora",  46.0],
		["mushroom_amanita_cluster",      mush_amanita_xf, "WoodlandMushrooms_Amanita", "small_flora",  46.0],
		["rock_cluster_small",            pebble_plain_xf, "GroundPebbles_Plain",       "small_flora",  46.0],
		["rock_moss_cluster_small",       pebble_moss_xf,  "GroundPebbles_Mossy",       "small_flora",  46.0],
	]
	for l in layers:
		var xfs: Array[Transform3D] = l[1]
		if xfs.is_empty():
			continue
		_commit_chunked_multimesh(PsxNatureLibrary.build_mesh(str(l[0])), xfs, [], str(l[2]), str(l[3]), 0.0, float(l[4]))


func _build_cliff_rock_formations(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Dresses every steep cliff wall with jagged protruding slate buttresses (`CliffFaceButtresses`)
	# and clusters fallen angular scree/talus rocks along cliff feet & rocky coastlines (`CliffBaseTalus`).
	var m_buttress := ModularNatureKit.build_cliff_buttress_mesh()
	var sh_buttress := m_buttress.create_convex_shape(true, true)
	var buttress_body := StaticBody3D.new()
	buttress_body.name = "CliffButtressColliders"
	parent.add_child(buttress_body)

	var buttress_xforms: Array[Transform3D] = []
	var buttress_colors: Array[Color] = []

	# 1. Steep Cliff-Face Protruding Slate Buttresses (embedded solidly inside cliffs + solid Convex colliders!)
	var step_b := 16.0
	var gx := -660.0
	while gx <= 660.0:
		var gz := -420.0
		while gz <= 420.0:
			var x := gx + rng.randf_range(-5.5, 5.5)
			var z := gz + rng.randf_range(-5.5, 5.5)
			gz += step_b
			if get_land_weight(x, z) < 0.72 or get_road_weight(x, z) > 0.10 or get_river_weight(x, z) > 0.16 or _is_in_clear_zone(x, z, 2.0):
				continue
			var y := get_faceted_terrain_height(x, z)
			if y < 3.2 or y > 62.0:
				continue
			var n := get_terrain_normal(x, z)
			if n.y < 0.20 or n.y > 0.80:
				continue

			var horiz := Vector2(n.x, n.z)
			if horiz.length_squared() < 0.001:
				continue
			horiz = horiz.normalized()
			var sc := rng.randf_range(2.6, 4.4)
			# Verify solid uphill cliff rock directly behind the buttress & embed deeply (chunky ledge, not spiky wall!)
			var bx := x - horiz.x * (sc * 0.76)
			var bz := z - horiz.y * (sc * 0.76)
			if get_land_weight(bx, bz) < 0.80 or get_road_weight(bx, bz) > 0.10:
				continue
			var road_near := false
			for roff: Vector2 in [Vector2(8.0, 0.0), Vector2(-8.0, 0.0), Vector2(0.0, 8.0), Vector2(0.0, -8.0)]:
				if get_road_weight(bx + roff.x, bz + roff.y) > 0.14:
					road_near = true
					break
			if road_near:
				continue
			var y_back := get_faceted_terrain_height(bx, bz)
			var y_front := get_faceted_terrain_height(x + horiz.x * (sc * 0.45), z + horiz.y * (sc * 0.45))
			if y_back < y + 1.2 or y_front < -0.5:
				continue
			var y_anchor := minf(y, y_front) + sc * 0.22
			var face_yaw := atan2(horiz.x, horiz.y) + rng.randf_range(-0.45, 0.45)
			var rot := Basis(Vector3.UP, face_yaw)
			var pos := Vector3(bx, y_anchor, bz)
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sc, sc)), pos)
			buttress_xforms.append(xf)
			_add_rock_convex_collider(buttress_body, sh_buttress, xf)
			var shade := rng.randf_range(0.58, 0.78)
			var moss_hint := rng.randf_range(0.01, 0.05)
			buttress_colors.append(Color(shade * 0.90, shade + moss_hint, shade * 0.99))

			# Secondary flanking crag rib embedded alongside the same cliff wall
			if rng.randf() < 0.44:
				var tang := Vector2(-horiz.y, horiz.x) * rng.randf_range(-5.8, 5.8)
				var fx := x + tang.x
				var fz := z + tang.y
				if get_land_weight(fx, fz) >= 0.74 and get_road_weight(fx, fz) <= 0.10 and not _is_in_clear_zone(fx, fz, 2.0):
					var fy := get_faceted_terrain_height(fx, fz)
					var fsc := sc * rng.randf_range(0.65, 0.88)
					var fbx := fx - horiz.x * (fsc * 0.74)
					var fbz := fz - horiz.y * (fsc * 0.74)
					var fy_front := get_faceted_terrain_height(fx + horiz.x * (fsc * 0.42), fz + horiz.y * (fsc * 0.42))
					if get_road_weight(fbx, fbz) <= 0.10 and fy > 3.0 and fy_front > -0.5 and get_terrain_slope_y(fx, fz) <= 0.84:
						var frot := Basis(Vector3.UP, face_yaw + rng.randf_range(-0.6, 0.6))
						var fxf := Transform3D(frot.scaled_local(Vector3(fsc, fsc, fsc)), Vector3(fbx, minf(fy, fy_front) + fsc * 0.20, fbz))
						buttress_xforms.append(fxf)
						_add_rock_convex_collider(buttress_body, sh_buttress, fxf)
						var fsh := clampf(shade * rng.randf_range(0.88, 1.08), 0.54, 0.80)
						buttress_colors.append(Color(fsh * 0.90, fsh + moss_hint, fsh * 0.99))
		gx += step_b

	_commit_chunked_multimesh(
		m_buttress,
		buttress_xforms,
		buttress_colors,
		"CliffFaceButtresses",
		"rocks",
		0.0,
		192.0
	)

	# 2. Cliff-Base Talus & Rocky Shoreline Fallen Scree Clusters
	#    STRICT RULE: Uniform scale + buried below footprint y_min + exact ConvexPolygonShape3D solid colliders!
	var m_talus := PsxNatureLibrary.build_multimesh_mesh("rock_large_03", "rock")
	var sh_talus := m_talus.create_convex_shape(true, true)
	var talus_body := StaticBody3D.new()
	talus_body.name = "CliffTalusColliders"
	parent.add_child(talus_body)

	var talus_xforms: Array[Transform3D] = []
	var talus_colors: Array[Color] = []
	var step_t := 13.0
	gx = -660.0
	while gx <= 660.0:
		var gz := -420.0
		while gz <= 420.0:
			var x := gx + rng.randf_range(-4.8, 4.8)
			var z := gz + rng.randf_range(-4.8, 4.8)
			gz += step_t
			if get_road_weight(x, z) > 0.12 or get_river_weight(x, z) > 0.16:
				continue
			var y := get_faceted_terrain_height(x, z)
			if y < 1.0 or y > 58.0:
				continue
			var ny := get_terrain_slope_y(x, z)
			var lw := get_land_weight(x, z)

			var is_coastal_rock := (y <= 5.4 and lw >= 0.76 and lw <= 0.96 and ny >= 0.84)
			var is_cliff_foot := false
			if ny >= 0.86 and not is_coastal_rock:
				for off: Vector2 in [Vector2(14.0, 0.0), Vector2(-14.0, 0.0), Vector2(0.0, 14.0), Vector2(0.0, -14.0)]:
					var nx: float = x + off.x
					var nz: float = z + off.y
					if get_terrain_height(nx, nz) > y + 2.8 and get_terrain_slope_y(nx, nz) < 0.78:
						is_cliff_foot = true
						break
			if not is_cliff_foot and not is_coastal_rock:
				continue
			if rng.randf() > 0.86:
				continue

			if _is_in_clear_zone(x, z, 0.0):
				continue

			var cluster_n := rng.randi_range(2, 4)
			for k in range(cluster_n):
				var ox := 0.0 if k == 0 else rng.randf_range(-3.6, 3.6)
				var oz := 0.0 if k == 0 else rng.randf_range(-3.6, 3.6)
				var rx := x + ox
				var rz := z + oz
				if k > 0 and get_road_weight(rx, rz) > 0.14:
					continue
				var tsc := rng.randf_range(1.65, 2.75) if k == 0 else rng.randf_range(0.95, 1.75)
				var tspot := _sample_grounded_rock_spot(rx, rz, tsc * 1.25, tsc * 0.56, 0.76)
				if not bool(tspot["ok"]):
					continue
				var ty_min: float = float(tspot["y_min"])
				if ty_min < 0.4:
					continue
				var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				var txf := Transform3D(rot.scaled_local(Vector3(tsc, tsc, tsc)), Vector3(rx, ty_min - tsc * 0.18, rz))
				talus_xforms.append(txf)
				_add_rock_convex_collider(talus_body, sh_talus, txf)
				var sh := rng.randf_range(0.58, 0.80)
				talus_colors.append(Color(sh * 0.90, sh * 0.99, sh * 0.98))
		gx += step_t

	_commit_chunked_multimesh(
		m_talus,
		talus_xforms,
		talus_colors,
		"CliffBaseTalus",
		"rocks",
		0.0,
		192.0
	)


# ---------------------------------------------------------------------------
# 5. GAMEPLAY ENTITIES, NON-EUCLIDEAN CATACOMBS & CHAPTER 1 VERTICAL SLICE
#    Active by default (`landscape_only = false`); toggle `landscape_only = true`
#    in Inspector to strip NPCs, enemies, pickups, and dungeon for pure terrain review.
# ---------------------------------------------------------------------------

func _find_poi_node(prefix: String) -> Node3D:
	var gen := get_node_or_null(GENERATED_CONTAINER_NAME)
	if gen == null:
		return null
	var poi_root := gen.get_node_or_null("WakeshorePOIsAndProps")
	if poi_root == null:
		return null
	return poi_root.find_child(prefix + "*", true, false) as Node3D


func _build_gameplay_entities_layer(parent: Node3D) -> void:
	if Engine.is_editor_hint():
		return
	var ent_root := Node3D.new()
	ent_root.name = "WakeshoreEntities"
	parent.add_child(ent_root)
	var ent := Node3D.new()
	ent.name = "OverworldEntities"
	ent_root.add_child(ent)
	_church_ambush_parent = ent

	var hub: Vector2 = LANDMARKS["village_d_central_hub"]
	var islet_d: Vector2 = LANDMARKS["lookout_d_south_islet"]
	var rt: Vector2 = LANDMARKS["ruined_temple_south"]
	var abbey_c: Vector2 = LANDMARKS["mine_c"]

	# 1. OLD MAN HALVARD — Curse-aware semi-undead watcher of Central Wakeshore Village!
	#    Starts out of sight until Eterna imbues the village's FIRST Soul Shrine ("SHRINE IMBUED"),
	#    which cuts immediately into shocked face-to-face dialogue with Old Man Halvard!
	var keeper_xz := hub + Vector2(8.8, -2.5) # (228.8, -68.5) on his enlarged west-facing cottage front yard
	var keeper := NPC_STORY_SCENE.instantiate()
	keeper.name = "TheIslandKeeper"
	keeper.position = Vector3(keeper_xz.x, get_faceted_terrain_height(keeper_xz.x, keeper_xz.y) + 0.08, keeper_xz.y)
	keeper.set("npc_name", "Old Man Halvard")
	keeper.set("is_dedicated_npc", true)
	keeper.set("npc_role", "story")
	keeper.set("loot_pool_id", "npc_island_keeper")
	keeper.set("tunic_color", Color(0.28, 0.34, 0.28))
	keeper.set("initial_facing_yaw", deg_to_rad(-95.0)) # Facing West toward Village Square & First Soul Shrine
	keeper.set("enable_voice_grunts", true)
	keeper.set("voice_pitch_hz", 114.0)
	keeper.set("dialogue_tree", _build_keeper_dialogue_tree())
	ent.add_child(keeper)
	_keeper_npc = keeper
	_entity_chunk_anchors.append(keeper_xz)

	var already_revealed := (
		WorldStateBankRef.has_world_event("wakeshore_village_shrine_kindled")
		or WorldStateBankRef.has_world_event("wakeshore_keeper_met")
		or WorldStateBankRef.has_world_event("wakeshore_shard_golem_defeated")
	)
	_set_keeper_revealed(already_revealed)

	# Wire Central Wakeshore Village's First Soul Shrine kindling -> reveals Halvard & cuts straight to dialogue!
	var sh2_node := _find_poi_node("SoulShrine_2_VillageCrossroads")
	if sh2_node != null and sh2_node.has_signal("shrine_kindled"):
		if not sh2_node.shrine_kindled.is_connected(_on_village_d_shrine_kindled):
			sh2_node.shrine_kindled.connect(_on_village_d_shrine_kindled)

	# 1B. AREA 2 LAKESIDE — TWO NATURAL SINGLE-CATEGORY FOREST ENCOUNTERS + GRIM (Halvard's Conjured Kangal!)
	#     Strictly obeys Natural Mob Grouping Rule: NEVER mix unrelated species in one encounter!
	#     Encounter 1: Pure Undead Pack (Hollowed Ghouls ONLY) lingering in the wooded trail clearing
	var horde1_mobs: Array[Node] = []
	for h1: Dictionary in [
		{"name": "RoadEncounter1_Ghoul1", "scene": HOLLOWED_GHOUL_FRENZIED_SCENE, "p": Vector2(24.0, -78.0), "yaw": -1.4, "hp": 52.0, "dmg": 9.0},
		{"name": "RoadEncounter1_Ghoul2", "scene": HOLLOWED_GHOUL_FRENZIED_SCENE, "p": Vector2(29.5, -74.5), "yaw": -1.7, "hp": 52.0, "dmg": 9.0},
	]:
		var m1: Node3D = (h1["scene"] as PackedScene).instantiate()
		var p1: Vector2 = h1["p"]
		m1.name = str(h1["name"])
		m1.position = Vector3(p1.x, get_faceted_terrain_height(p1.x, p1.y) + 0.12, p1.y)
		m1.set("initial_facing_yaw", float(h1["yaw"]))
		m1.set("max_hp", float(h1["hp"]))
		m1.set("attack_damage", float(h1["dmg"]))
		m1.set("can_stumble_fodder", true)
		m1.set("stumble_chance", 0.24)
		m1.set("use_territory_aggro", true)
		m1.set("territory_half_extents", Vector3(24.0, 12.0, 24.0))
		ent.add_child(m1)
		horde1_mobs.append(m1)
		_entity_chunk_anchors.append(p1)

	#     Encounter 2: Pure Beast Pack (Wither Hounds ONLY) prowling the forested ridge east toward Village D
	var horde2_mobs: Array[Node] = []
	for h2: Dictionary in [
		{"name": "RoadEncounter2_Hound1", "scene": WITHER_HOUND_SCENE, "p": Vector2(142.0, -78.0), "yaw": -1.5, "hp": 50.0, "dmg": 9.0},
		{"name": "RoadEncounter2_Hound2", "scene": WITHER_HOUND_SCENE, "p": Vector2(147.5, -82.5), "yaw": -1.8, "hp": 50.0, "dmg": 9.0},
	]:
		var m2: Node3D = (h2["scene"] as PackedScene).instantiate()
		var p2: Vector2 = h2["p"]
		m2.name = str(h2["name"])
		m2.position = Vector3(p2.x, get_faceted_terrain_height(p2.x, p2.y) + 0.12, p2.y)
		m2.set("initial_facing_yaw", float(h2["yaw"]))
		m2.set("max_hp", float(h2["hp"]))
		m2.set("attack_damage", float(h2["dmg"]))
		m2.set("can_stumble_fodder", true)
		m2.set("stumble_chance", 0.22)
		m2.set("use_territory_aggro", true)
		m2.set("territory_half_extents", Vector3(24.0, 12.0, 24.0))
		ent.add_child(m2)
		horde2_mobs.append(m2)
		_entity_chunk_anchors.append(p2)

	# Old Man Halvard's Conjured Anatolian Kangal — GRIM — waiting outside Spawn Cave mouth at Lakeside!
	var dog := GuideDogNpcRef.new()
	dog.name = "WakeshoreGuideKangal"
	dog.world_ref = self
	var dog_spawn_xz := Vector2(-100.5, -19.5)
	dog.position = Vector3(dog_spawn_xz.x, get_faceted_terrain_height(dog_spawn_xz.x, dog_spawn_xz.y) + 0.08, dog_spawn_xz.y)
	var dog_wps: Array[Vector2] = [
		Vector2(-100.5, -19.5), # 0: Waiting outside Spawn Cave mouth beside Lakeside Stone Statue
		Vector2(-74.0, -28.0),  # 1: Lakeside wooded trail heading east
		Vector2(-50.0, -50.0),  # 2: West bank of NaturalRockBridge_LakesideCanyon
		Vector2(-6.0, -72.0),   # 3: East bank entering the Lakeside woods
		Vector2(8.0, -72.0),    # 4: Natural Encounter 1 stop (pure Hollowed Ghouls in the woods)
		Vector2(72.0, -84.0),   # 5: Wooded mid-ridge trail east
		Vector2(124.0, -79.0),  # 6: Natural Encounter 2 stop (pure Wither Hounds in the forest)
		Vector2(184.0, -68.0),  # 7: West approach into Central Wakeshore Village
		Vector2(214.5, -62.5),  # 8: Directly beside the FIRST Soul Shrine in Central Wakeshore Village!
	]
	dog.waypoints = dog_wps
	var dog_stops: Array[Dictionary] = [
		{"wp_idx": 4, "mobs": horde1_mobs, "announced": false},
		{"wp_idx": 6, "mobs": horde2_mobs, "announced": false},
	]
	dog.horde_stops = dog_stops
	dog.escort_started.connect(func() -> void:
		var pl := get_node_or_null("Player")
		if pl != null and pl.has_signal("banner_requested"):
			pl.banner_requested.emit("GRIM TROTS INTO THE LAKESIDE WOODS  ·  FOLLOW HIM!", Color(0.92, 0.86, 0.56), 120)
	)
	dog.arrived_at_village.connect(func() -> void:
		_notify_wakeshore_quest_event("wakeshore_dog_arrived_village")
		var pl := get_node_or_null("Player")
		if pl != null and pl.has_signal("banner_requested"):
			pl.banner_requested.emit("GRIM HALTS BY THE EXTINGUISHED SOUL SHRINE  ·  IMBUE IT!", Color(0.54, 0.98, 0.72), 130)
	)
	ent.add_child(dog)
	_guide_dog_npc = dog
	_entity_chunk_anchors.append(dog_spawn_xz)
	_entity_chunk_anchors.append(Vector2(214.5, -62.5))

	# 2. OVERWORLD ENEMIES — Hollowed Ghouls (Passive vs Aggressive Shard-Eyed), Wither Hounds & Wraiths!
	#    Southern Graveyard is heavily populated with Hollowed Ghouls (passive unless provoked + frenzied shard-eyed variants).
	var ghoul_specs := [
		# Southern Graveyard — Passive Hollowed Ghouls (do NOT attack unless player initiates strike!)
		{"name": "GraveyardGhoul_VillageE_1", "frenzied": false, "p": Vector2(253.0, 139.0), "yaw": 0.4},
		{"name": "GraveyardGhoul_VillageE_2", "frenzied": false, "p": Vector2(266.0, 134.0), "yaw": -1.1},
		{"name": "GraveyardGhoul_Road_1",     "frenzied": false, "p": Vector2(186.0, 176.0), "yaw": 0.8},
		{"name": "GraveyardGhoul_Road_2",     "frenzied": false, "p": Vector2(108.0, 188.0), "yaw": -0.6},
		{"name": "GraveyardGhoul_Road_3",     "frenzied": false, "p": Vector2(42.0, 192.0),  "yaw": 1.3},
		{"name": "GraveyardGhoul_Chapel_1",   "frenzied": false, "p": Vector2(-32.0, 184.0), "yaw": 0.2},
		{"name": "GraveyardGhoul_Chapel_2",   "frenzied": false, "p": Vector2(-28.0, 212.0), "yaw": -1.9},
		{"name": "GraveyardGhoul_SouthShore", "frenzied": false, "p": Vector2(76.0, 194.0),  "yaw": 2.4},
		# Southern Graveyard — Aggressive Shard-Eyed Frenzied Hollowed Ghouls (strong lingering shard corruption!)
		{"name": "GraveyardFrenziedGhoul_1",  "frenzied": true,  "p": Vector2(222.0, 162.0), "yaw": -0.8},
		{"name": "GraveyardFrenziedGhoul_2",  "frenzied": true,  "p": Vector2(146.0, 182.0), "yaw": 1.5},
		{"name": "GraveyardFrenziedGhoul_3",  "frenzied": true,  "p": Vector2(4.0, 178.0),   "yaw": -2.2},
		# Abandoned Outer Villages — Passive Hollowed Villagers shambling aimlessly
		{"name": "VillageAGhoul_Passive",     "frenzied": false, "p": LANDMARKS["village_a_sw"] + Vector2(-4.0, -5.0), "yaw": 0.7},
		{"name": "VillageCGhoul_Passive",     "frenzied": false, "p": LANDMARKS["village_c_north_pen"] + Vector2(-5.0, 3.0), "yaw": -0.9},
	]
	for gs: Dictionary in ghoul_specs:
		var gp2: Vector2 = gs["p"]
		var is_fr := bool(gs["frenzied"])
		var g_scene := HOLLOWED_GHOUL_FRENZIED_SCENE if is_fr else HOLLOWED_GHOUL_SCENE
		var g := g_scene.instantiate()
		g.name = str(gs["name"])
		g.position = Vector3(gp2.x, get_faceted_terrain_height(gp2.x, gp2.y) + 0.12, gp2.y)
		g.set("initial_facing_yaw", float(gs["yaw"]))
		g.set("use_territory_aggro", true)
		g.set("territory_half_extents", Vector3(26.0, 12.0, 26.0))
		ent.add_child(g)
		_entity_chunk_anchors.append(gp2)
	var hound_specs := [
		{"name": "AwakeningIsletHound", "p": Vector2(182.0, 214.0), "yaw": 0.1, "hp": 50.0, "dmg": 8.0, "stumble": 0.26, "ext": Vector3(24.0, 12.0, 24.0)},
		{"name": "StormwakeHound_1",    "p": hub + Vector2(24.0, 8.0), "yaw": 2.2, "hp": 65.0, "dmg": 10.0, "stumble": 0.22, "ext": Vector3(24.0, 12.0, 24.0)},
		{"name": "VillageEHound",       "p": LANDMARKS["village_e_se_beach"] + Vector2(-10.0, -4.0), "yaw": -0.8, "hp": 60.0, "dmg": 10.0, "stumble": 0.24, "ext": Vector3(28.0, 12.0, 28.0)},
		{"name": "VillageAHound",       "p": LANDMARKS["village_a_sw"] + Vector2(12.0, -8.0), "yaw": 0.4, "hp": 65.0, "dmg": 10.0, "stumble": 0.22, "ext": Vector3(28.0, 12.0, 28.0)},
		{"name": "VillageBHound",       "p": LANDMARKS["village_b_nw_bay"] + Vector2(8.0, 6.0), "yaw": 1.6, "hp": 65.0, "dmg": 10.0, "stumble": 0.22, "ext": Vector3(28.0, 12.0, 28.0)},
		{"name": "LookoutAHound",       "p": LANDMARKS["lookout_a_nw_islet"] + Vector2(-1.5, -2.5), "yaw": 0.9, "hp": 66.0, "dmg": 11.0, "stumble": 0.22, "ext": Vector3(18.0, 10.0, 18.0)},
		{"name": "MineBHound",          "p": LANDMARKS["mine_b_north_pen"] + Vector2(-4.0, 6.0), "yaw": -1.4, "hp": 68.0, "dmg": 11.0, "stumble": 0.20, "ext": Vector3(24.0, 12.0, 24.0)},
		{"name": "MineDHound",          "p": LANDMARKS["mine_d"] + Vector2(-6.0, 8.0), "yaw": 1.1, "hp": 68.0, "dmg": 11.0, "stumble": 0.20, "ext": Vector3(24.0, 12.0, 24.0)},
	]
	for hs: Dictionary in hound_specs:
		var p2: Vector2 = hs["p"]
		var h := WITHER_HOUND_SCENE.instantiate()
		h.name = hs["name"]
		h.position = Vector3(p2.x, get_faceted_terrain_height(p2.x, p2.y) + 0.12, p2.y)
		h.set("initial_facing_yaw", float(hs["yaw"]))
		h.set("max_hp", float(hs["hp"]))
		h.set("attack_damage", float(hs["dmg"]))
		h.set("can_stumble_fodder", true)
		h.set("stumble_chance", float(hs["stumble"]))
		h.set("use_territory_aggro", true)
		h.set("territory_half_extents", hs["ext"])
		ent.add_child(h)
		_entity_chunk_anchors.append(p2)

	# Fort, North Peninsula, Lookout C, Abbey Approach & Quarry Territory Wraiths
	var wraith_specs := [
		{"name": "FortWraith_1",        "p": LANDMARKS["fort_ne_coast"] + Vector2(-4.0, 4.0), "yaw": -1.2, "hp": 85.0, "dmg": 14.0},
		{"name": "NorthPenWraith_1",    "p": LANDMARKS["village_c_north_pen"] + Vector2(10.0, 4.0), "yaw": 2.4, "hp": 85.0, "dmg": 14.0},
		{"name": "LookoutCWraith",      "p": LANDMARKS["lookout_c_east_cape"] + Vector2(-5.5, 2.5), "yaw": -1.7, "hp": 88.0, "dmg": 14.0},
		{"name": "AbbeyApproachWraith", "p": abbey_c + Vector2(0.0, 18.0), "yaw": 0.0, "hp": 90.0, "dmg": 15.0},
		{"name": "MineAWraith",         "p": LANDMARKS["mine_a"] + Vector2(4.0, 8.0), "yaw": -0.5, "hp": 85.0, "dmg": 14.0},
		{"name": "VillageBWraithWarden","p": LANDMARKS["village_b_nw_bay"] + Vector2(-4.0, 16.0), "yaw": 0.2, "hp": 86.0, "dmg": 14.0},
	]
	for ws: Dictionary in wraith_specs:
		var p2: Vector2 = ws["p"]
		var w := WRAITH_ENEMY_SCENE.instantiate()
		w.name = ws["name"]
		w.position = Vector3(p2.x, get_faceted_terrain_height(p2.x, p2.y) + 0.12, p2.y)
		w.set("initial_facing_yaw", float(ws["yaw"]))
		w.set("max_hp", float(ws["hp"]))
		w.set("attack_damage", float(ws["dmg"]))
		w.set("use_territory_aggro", true)
		w.set("territory_half_extents", Vector3(30.0, 14.0, 30.0))
		ent.add_child(w)
		_entity_chunk_anchors.append(p2)

	# 2B. NON-EUCLIDEAN UNDERGROUND AWAKENING SANCTUARY & MINI-TUTORIAL (Mountain Belly under -104, -14!)
	#     Contains Soul Shrine #1A, grounded Starter Stick, Crouch/Jump/Combat trial & daylight Exit Portal -> Lakeside Overlook!
	_build_awakening_underground_sanctuary(ent, ent_root)

	# 3. GROUNDED UNIVERSAL ITEM PICKUPS & AREA 3 VILLAGE LOOTABLES
	# A. Abandoned Central Village Square Chest & Scattered Lootables (Halvard gifts Rusted Broadsword + gear in dialogue!)
	_spawn_treasure_chest(ent, "VillageD_SquareSupplyChest", hub + Vector2(-8.2, -9.2), 0.52, "Abandoned Village Stash", "traveler_ration", 16, 20)
	_spawn_clutter_world_pickup(ent, "VillageD_AbandonedPouch", "tarnished_coin_pouch", "Forgotten Villager's Pouch", "wakeshore_villaged_pouch", hub + Vector2(6.5, 1.2), 10, 18)
	_spawn_clutter_world_pickup(ent, "VillageD_ScatteredLeather", "wither_leather", "Weathered Saddle Leather", "wakeshore_villaged_leather", hub + Vector2(-5.5, 10.5), 12, 0)

	# B. Graveyard Gate Key — guarded in Village B (NW Bay) so players explore west first to unlock the southern Graveyard!
	var gkey_pk := _spawn_universal_pickup(ent, "WakeshoreGraveyardKey", "graveyard_key", "wakeshore_graveyard_key", LANDMARKS["village_b_nw_bay"] + Vector2(-1.2, 2.5), true)
	if gkey_pk != null:
		gkey_pk.set("display_name_override", "Graveyard Gate Key")

	# C. Ancient Steel Sword — resting flat atop the High Altar inside the EMPTY Grand Ruined Gothic Chapel!
	#    Lifting it spawns 2 Ambush Wraiths inside the vaulted nave!
	var chapel := _find_poi_node("grand_ruined_chapel")
	var ancient_pos := Vector3(rt.x, get_faceted_terrain_height(rt.x, rt.y), rt.y)
	if chapel != null:
		ancient_pos = chapel.to_global(PsxGrandChapelBuilderRef.ALTAR_SWORD_LOCAL_POS)
	var ancient_pk := _spawn_universal_pickup_3d(ent, "WakeshoreAncientSteelSword", "ancient_steel_sword", "wakeshore_ancient_steel_sword", ancient_pos, true)
	if ancient_pk != null:
		ancient_pk.set("interact_range", 3.1)
		if ancient_pk.has_signal("picked_up"):
			ancient_pk.picked_up.connect(_on_ancient_sword_picked_up)

	# D. Old Shepherd's Hidden Underground Cellar Basement (Secret Easter Egg -> Wither Lantern!)
	_build_keeper_underground_cellar(ent, ent_root)

	# E. Handcrafted Interior Loot, Openable Chests & Lore Books inside ALL 20 Enterable Houses!
	#    Mounted directly under each PsxHouseProp's door-gated `Interior` root (0 draw calls while doors stay shut!)
	WakeshoreHouseInteriorsRef.populate_all_houses(self, Callable(self, "_on_lore_note_read"))

	# 4. READABLE OVERWORLD LORE NOTES (3 overworld + 1 in Catacombs Room 1 + 10 interior house books!)
	_spawn_lore_note(
		ent,
		"LoreNote_VillageE_Evacuation",
		"wakeshore_note_village_e",
		"Salt-Stained Evacuation Notice",
		"Three boats left the southeast shore before the green squall closed the channel. Half the elders refused to board—swearing the shards showed a higher refuge beneath the Hilltop Abbey. We left our blades by the road and ran north.",
		LANDMARKS["village_e_se_beach"] + Vector2(-1.5, 3.2)
	)
	_spawn_lore_note(
		ent,
		"LoreNote_VillageD_ShepherdWarning",
		"wakeshore_note_village_d",
		"Theron's Shepherd Broadside",
		"Do not swallow the green sky-glass! Neither the mainland lords nor their gilded seals saved the outer isles. Trust iron, trust clean bread, and keep your lanterns lit if you climb toward Mine C.",
		hub + Vector2(2.2, -8.8)
	)
	_spawn_lore_note(
		ent,
		"LoreNote_Fort_WatchLog",
		"wakeshore_note_fort_log",
		"Coastal Garrison Watch Log",
		"Night 11: Outer beacon West-Two vanished under emerald lightning. The high Great Bridge north of Mine B is chained shut by whatever wakes below the Abbey. Only the old shepherd in Village D still keeps a lamp burning.",
		LANDMARKS["fort_ne_coast"] + Vector2(-4.8, -0.5)
	)

	# 5. EXPLORATION TREASURE CHESTS & SCATTERED RPG CLUTTER ACROSS ALL POIs (Including Optional Lookout D Islet Chest!)
	_spawn_treasure_chest(ent, "LookoutDTreasureChest", islet_d + Vector2(0.0, 1.5), PI, "Knight Longsword", "knight_longsword", 85, 60)
	_spawn_treasure_chest(ent, "FortGarrisonChest",    LANDMARKS["fort_ne_coast"] + Vector2(7.5, -5.0), -0.4, "Iron Relic", "iron_relic", 55, 35)
	_spawn_treasure_chest(ent, "LookoutASupplyChest",  LANDMARKS["lookout_a_nw_islet"] + Vector2(-4.8, -6.2), 0.7, "Wyrm Talisman", "wyrm_talisman", 65, 45)
	_spawn_treasure_chest(ent, "LookoutCSupplyChest",  LANDMARKS["lookout_c_east_cape"] + Vector2(-2.2, -4.0), -1.1, "Lucid Shard", "lucid_shard", 60, 45)
	_spawn_treasure_chest(ent, "VillageAChest",        LANDMARKS["village_a_sw"] + Vector2(-3.2, 4.2), 0.5, "Crimson Vial", "crimson_vial", 35, 30)
	_spawn_treasure_chest(ent, "VillageBChest",        LANDMARKS["village_b_nw_bay"] + Vector2(-4.5, 5.2), 1.2, "Arcane Draught", "arcane_draught", 40, 35)
	_spawn_treasure_chest(ent, "MineAQuarryChest",     LANDMARKS["mine_a"] + Vector2(-4.2, 5.0), 0.3, "Arcane Draught", "arcane_draught", 50, 30)
	_spawn_treasure_chest(ent, "MineBQuarryChest",     LANDMARKS["mine_b_north_pen"] + Vector2(4.5, 4.0), -0.8, "Lucid Shard", "lucid_shard", 55, 35)
	_spawn_treasure_chest(ent, "MineDQuarryChest",     LANDMARKS["mine_d"] + Vector2(4.2, -4.2), -1.5, "Crimson Vial", "crimson_vial", 45, 25)

	# Sea Cave Smuggler Landing Chest & Smuggler Wraith anchored to dry cove landing POI!
	var sea_cave_poi := get_node_or_null(GENERATED_CONTAINER_NAME + "/WakeshorePOIsAndProps/POI_SeaCave_SmugglerLanding") as Node3D
	if sea_cave_poi != null and sea_cave_poi.get_child_count() > 0:
		var anchor_child := sea_cave_poi.get_child(0) as Node3D
		if anchor_child != null:
			var sc_xz := Vector2(anchor_child.global_position.x, anchor_child.global_position.z)
			_spawn_treasure_chest(ent, "SeaCaveSmugglerChest", sc_xz + Vector2(2.2, 2.2), 0.6, "Lucid Shard", "lucid_shard", 70, 60)
			var scw := WRAITH_ENEMY_SCENE.instantiate()
			scw.name = "SeaCaveWraith"
			scw.position = Vector3(sc_xz.x - 2.4, get_faceted_terrain_height(sc_xz.x - 2.4, sc_xz.y - 1.5) + 0.12, sc_xz.y - 1.5)
			scw.set("initial_facing_yaw", 0.5)
			scw.set("max_hp", 88.0)
			scw.set("attack_damage", 14.0)
			scw.set("use_territory_aggro", true)
			scw.set("territory_half_extents", Vector3(22.0, 12.0, 22.0))
			ent.add_child(scw)
			_entity_chunk_anchors.append(sc_xz)
			_spawn_clutter_world_pickup(ent, "Clutter_SeaCave_Coins", "tarnished_coin_pouch", "Old Coin Pouch", "wakeshore_clutter_seacave_coins", sc_xz + Vector2(-1.4, 2.0), 0, 25)

	# Scattered Grounded RPG Clutter (coins, skulls, bones, leather, iron scrap, vials) across Villages, Mines & Lookouts!
	for cl: Dictionary in [
		{"name": "Clutter_VillageE_Coins",  "id": "tarnished_coin_pouch", "lbl": "Tarnished Coin Pouch", "p": LANDMARKS["village_e_se_beach"] + Vector2(5.2, -0.8), "shards": 0, "coins": 18},
		{"name": "Clutter_VillageE_Leather","id": "wither_leather",       "lbl": "Withered Leather",     "p": LANDMARKS["village_e_se_beach"] + Vector2(-5.2, -3.5), "shards": 10, "coins": 0},
		{"name": "Clutter_VillageA_Skull",  "id": "weathered_skull",      "lbl": "Weathered Skull",      "p": LANDMARKS["village_a_sw"] + Vector2(2.0, -3.0), "shards": 12, "coins": 0},
		{"name": "Clutter_VillageA_Bone",   "id": "bone_shard",           "lbl": "Bone Shard",           "p": LANDMARKS["village_a_sw"] + Vector2(-2.2, 6.8), "shards": 10, "coins": 0},
		{"name": "Clutter_VillageB_Scrap",  "id": "rusted_iron_scrap",    "lbl": "Rusted Iron Scrap",    "p": LANDMARKS["village_b_nw_bay"] + Vector2(5.8, -1.8), "shards": 14, "coins": 0},
		{"name": "Clutter_VillageC_Shard",  "id": "lucid_shard",          "lbl": "Lucid Shard",          "p": LANDMARKS["village_c_north_pen"] + Vector2(-4.5, 4.8), "shards": 25, "coins": 12},
		{"name": "Clutter_VillageC_Skull",  "id": "weathered_skull",      "lbl": "Weathered Skull",      "p": LANDMARKS["village_c_north_pen"] + Vector2(3.4, -3.2), "shards": 12, "coins": 0},
		{"name": "Clutter_Fort_Scrap",      "id": "rusted_iron_scrap",    "lbl": "Garrison Iron Scrap",  "p": LANDMARKS["fort_ne_coast"] + Vector2(-7.5, -2.0), "shards": 15, "coins": 10},
		{"name": "Clutter_LookoutA_Bone",   "id": "bone_shard",           "lbl": "Weathered Bone Shard", "p": LANDMARKS["lookout_a_nw_islet"] + Vector2(-2.4, 2.2), "shards": 12, "coins": 0},
		{"name": "Clutter_LookoutC_Coins",  "id": "tarnished_coin_pouch", "lbl": "Scout's Coin Pouch",   "p": LANDMARKS["lookout_c_east_cape"] + Vector2(-4.5, -1.5), "shards": 0, "coins": 22},
		{"name": "Clutter_MineA_Scrap",     "id": "rusted_iron_scrap",    "lbl": "Quarry Iron Scrap",    "p": LANDMARKS["mine_a"] + Vector2(-1.5, 5.2), "shards": 15, "coins": 0},
		{"name": "Clutter_MineB_Skull",     "id": "weathered_skull",      "lbl": "Miner's Skull",        "p": LANDMARKS["mine_b_north_pen"] + Vector2(-2.5, 3.2), "shards": 14, "coins": 0},
		{"name": "Clutter_MineD_Scrap",     "id": "rusted_iron_scrap",    "lbl": "Quarry Iron Scrap",    "p": LANDMARKS["mine_d"] + Vector2(-2.2, 5.2), "shards": 14, "coins": 0},
	]:
		_spawn_clutter_world_pickup(ent, cl["name"], cl["id"], cl["lbl"], "wakeshore_" + String(cl["name"]).to_lower(), cl["p"], int(cl["shards"]), int(cl["coins"]))

	# 6. SUBTERRANEAN CATACOMBS & SHARD GOLEM DUNGEON (Non-Euclidean Underground Mount at Y = -160m!)
	_build_subterranean_catacombs(ent, ent_root)

	# 7. PERSISTENT REACTIVE WORLD STATE OBJECTS (WorldStateBank backed!)
	# A. Monumental North Great Bridge Emerald Seal above Mine B (34, -402, y=36m; requires Shard Golem Heart!)
	var bridge_seal: Node3D = WorldStateObjectRef.new()
	bridge_seal.name = "MainlandBridgeSealObject"
	bridge_seal.position = Vector3(34.0, get_faceted_terrain_height(34.0, -402.0), -402.0)
	bridge_seal.state_key = "wakeshore_mainland_bridge_seal"
	bridge_seal.object_label = "Great Bridge Emerald Seal"
	bridge_seal.prompt_verb = "Unseal"
	bridge_seal.required_item_id = "golem_heart"
	bridge_seal.required_item_label = "Shard Golem Heart"
	bridge_seal.sets_world_event = "wakeshore_bridge_unsealed"
	bridge_seal.move_offset = Vector3(0.0, 6.8, 0.0)
	bridge_seal.disable_collision_on_activate = true
	var chains := EmeraldChainBarrier.new()
	chains.name = "MainlandEmeraldChains"
	chains.span_width = 8.2
	chains.span_height = 6.2
	chains.build_visuals()
	bridge_seal.add_child(chains)
	var hide_paths: Array[NodePath] = [NodePath("MainlandEmeraldChains")]
	bridge_seal.hide_nodes_on_activate = hide_paths
	if bridge_seal.has_signal("activated"):
		bridge_seal.activated.connect(_on_bridge_seal_unsealed)
	ent.add_child(bridge_seal)

	# A2. Locked Iron Graveyard Entrance Gate south of Mine D (262, 106, y=22m; requires Graveyard Gate Key from Village B!)
	var gy_gate_pos := Vector3(262.0, get_faceted_terrain_height(262.0, 106.0) - 0.06, 106.0)
	var gy_open := PsxGraveyardProp.new()
	gy_open.name = "GraveyardGateOpenVisual"
	gy_open.asset_id = "cemetery_gate_open"
	gy_open.enable_collision = true
	gy_open.position = gy_gate_pos
	gy_open.visible = WorldStateBankRef.has_world_event("wakeshore_graveyard_unlocked")
	ent.add_child(gy_open)
	_graveyard_open_gate = gy_open

	var gy_lock: Node3D = WorldStateObjectRef.new()
	gy_lock.name = "GraveyardGateLockObject"
	gy_lock.position = gy_gate_pos
	gy_lock.state_key = "wakeshore_graveyard_gate"
	gy_lock.object_label = "Rusted Graveyard Iron Gate"
	gy_lock.prompt_verb = "Unlock"
	gy_lock.required_item_id = "graveyard_key"
	gy_lock.required_item_label = "Graveyard Gate Key"
	gy_lock.sets_world_event = "wakeshore_graveyard_unlocked"
	gy_lock.interact_range = 3.4
	gy_lock.disable_collision_on_activate = true
	var gy_closed_prop := PsxGraveyardProp.new()
	gy_closed_prop.name = "ClosedGraveyardGateMesh"
	gy_closed_prop.asset_id = "cemetery_gate_closed"
	gy_closed_prop.enable_collision = true
	gy_lock.add_child(gy_closed_prop)
	var gy_hide: Array[NodePath] = [NodePath("ClosedGraveyardGateMesh")]
	gy_lock.hide_nodes_on_activate = gy_hide
	if gy_lock.has_signal("activated"):
		gy_lock.activated.connect(func(actor: Node3D) -> void:
			if _graveyard_open_gate != null and is_instance_valid(_graveyard_open_gate):
				_graveyard_open_gate.visible = true
			if actor != null and actor.has_signal("banner_requested"):
				actor.banner_requested.emit("GRAVEYARD IRON GATE UNLOCKED  ·  THE SOUTHERN BURIAL GROUNDS LIE OPEN", Color(0.76, 0.88, 0.78), 140)
		)
	ent.add_child(gy_lock)

	# Restore vanished Halvard state ONLY if his liberation event explicitly completed
	if WorldStateBankRef.has_world_event("wakeshore_keeper_vanished"):
		_apply_keeper_vanish_state(ent)

	# B. One-Way Highland Plateau Barricade Shortcut near Village D
	var oneway_gate: Node3D = WorldStateObjectRef.new()
	oneway_gate.name = "PlateauOneWayShortcutGate"
	oneway_gate.position = Vector3(224.0, get_faceted_terrain_height(224.0, -26.0), -26.0)
	oneway_gate.state_key = "wakeshore_plateau_oneway_gate"
	oneway_gate.object_label = "Weathered Timber Barricade"
	oneway_gate.prompt_verb = "Unbar"
	oneway_gate.one_way_side_local_z = 1.0
	oneway_gate.sets_world_event = "wakeshore_plateau_shortcut_open"
	oneway_gate.move_offset = Vector3(0.0, -2.8, 0.0)
	oneway_gate.disable_collision_on_activate = true
	var bar_mesh := MeshInstance3D.new()
	var bar_bm := BoxMesh.new()
	bar_bm.size = Vector3(4.2, 2.4, 0.45)
	bar_mesh.mesh = bar_bm
	bar_mesh.material_override = PsxTexturePalette.make_psx_material(Color(1.06, 0.96, 0.82), "psx_dirty_wood", 0.55)
	bar_mesh.position.y = 1.2
	bar_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oneway_gate.add_child(bar_mesh)
	ent.add_child(oneway_gate)

	# 8. RESIZABLE @TOOL KICK-DOWN SHORTCUT LADDERS ON VERTICAL PLATEAU CLIFF LIPS (Metroidvania Loop Closure!)
	# 8a. Top plateau at (160, 23.12, -40) drops cleanly along +Z onto lower terrace!
	var ladder: Node3D = LADDER_SCENE.instantiate()
	ladder.name = "PlateauCliffShortcutLadder"
	ladder.position = Vector3(160.0, get_faceted_terrain_height(160.0, -40.0), -40.0)
	ladder.set("state_key", "wakeshore_plateau_cliff_ladder")
	ladder.set("ladder_label", "Plateau Cliff Shortcut Ladder")
	ladder.set("segment_count", 7)
	ladder.set("segment_height", 1.05)
	ent.add_child(ladder)

	# 8b. Hilltop Abbey Flank Ridge (242, 45.8, -112) drops 8.5m cleanly along +Z back to Village D Hub (y=37.4)!
	var abbey_ladder: Node3D = LADDER_SCENE.instantiate()
	abbey_ladder.name = "AbbeyRidgeShortcutLadder"
	abbey_ladder.position = Vector3(242.0, get_faceted_terrain_height(242.0, -112.0), -112.0)
	abbey_ladder.set("state_key", "wakeshore_abbey_ridge_ladder")
	abbey_ladder.set("ladder_label", "Abbey Ridge Shortcut Ladder")
	abbey_ladder.set("segment_count", 8)
	abbey_ladder.set("segment_height", 1.06)
	ent.add_child(abbey_ladder)


func _build_catacomb_materials() -> Dictionary:
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color(1.0, 0.56, 0.18)

	var shard_emerald := StandardMaterial3D.new()
	shard_emerald.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_emerald.albedo_color = Color(0.32, 0.98, 0.62)

	var shard_gold := StandardMaterial3D.new()
	shard_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_gold.albedo_color = Color(0.96, 0.84, 0.38)

	return {
		"barrel": PsxTexturePalette.make_psx_prop_material(Color(0.84, 0.78, 0.70), "barrel_medieval"),
		"cliff_rock": PsxTexturePalette.make_psx_material(Color(0.56, 0.62, 0.60), "psx_cliff_rock", 0.34),
		"crate": PsxTexturePalette.make_psx_prop_material(Color(0.88, 0.80, 0.68), "crate_medieval"),
		"dungeon_floor": PsxTexturePalette.make_psx_material(Color(0.62, 0.66, 0.62), "psx_mossy_cobble", 0.42),
		"dungeon_wall": PsxTexturePalette.make_psx_material(Color(0.58, 0.63, 0.61), "psx_slate_bricks", 0.40),
		"ember": ember,
		"flagstone": PsxTexturePalette.make_psx_material(Color(0.68, 0.72, 0.64), "psx_mossy_flagstone", 0.42),
		"gate_portcullis": PsxTexturePalette.make_psx_prop_material(Color(0.64, 0.68, 0.66), "gate_portcullis"),
		"iron": PsxTexturePalette.make_psx_material(Color(0.52, 0.56, 0.58), "psx_riveted_iron", 0.55),
		"iron_door": PsxTexturePalette.make_psx_prop_material(Color(0.66, 0.70, 0.68), "psx_iron_door"),
		"plaster_weathered": PsxTexturePalette.make_psx_material(Color(0.76, 0.74, 0.64), "psx_damp_plaster", 0.45),
		"shard_emerald": shard_emerald,
		"shard_gold": shard_gold,
		"stair_stone": PsxTexturePalette.make_psx_stair_material(Color(0.72, 0.75, 0.70), "psx_stair_stone"),
		"stair_dungeon": PsxTexturePalette.make_psx_stair_material(Color(0.64, 0.68, 0.66), "psx_stair_stone_02"),
		"stone_dark": PsxTexturePalette.make_psx_material(Color(0.46, 0.50, 0.50), "psx_cracked_ashlar", 0.38),
		"stone_light": PsxTexturePalette.make_psx_material(Color(0.74, 0.76, 0.72), "psx_mossy_ashlar", 0.40),
		"wood_dark": PsxTexturePalette.make_psx_material(Color(0.62, 0.54, 0.44), "psx_dark_planks", 0.50),
		"wood_dungeon": PsxTexturePalette.make_psx_material(Color(0.70, 0.62, 0.50), "psx_dirty_wood", 0.48),
		"wood_planks": PsxTexturePalette.make_psx_material(Color(0.78, 0.70, 0.56), "psx_old_planks", 0.52),
	}


func _build_subterranean_catacombs(ent: Node3D, subzone_parent: Node3D) -> void:
	# Mount the 5-room Wakeshore Catacombs & Shard Golem Dome cleanly underground at CATACOMBS_OFFSET
	# so it has zero terrain/ocean intersection and pairs seamlessly with Hilltop Abbey via fade portals.
	var host := Node3D.new()
	host.name = "WakeshoreCatacombsHost"
	host.position = CATACOMBS_OFFSET
	subzone_parent.add_child(host)

	var barrow_rng := RandomNumberGenerator.new()
	barrow_rng.seed = world_seed + 409
	var barrow_refs := WakeshoreBarrowBuilder.build_catacombs(
		host,
		_build_catacomb_materials(),
		barrow_rng,
		Callable(self, "_on_shard_golem_defeated")
	)
	_catacombs_atmo = barrow_refs.get("atmosphere", null) as DungeonAtmosphereZone
	_catacombs_fog_gate = barrow_refs.get("fog_gate", null) as DungeonBossFogGate
	_catacombs_shortcut_gate = barrow_refs.get("shortcut_gate", null) as StaticBody3D
	_catacombs_boss = barrow_refs.get("boss", null) as Node3D
	if _catacombs_atmo != null:
		# Extend dungeon volume to cover the North post-boss shortcut tunnel as well!
		_catacombs_atmo.add_volume_box(Vector3(-90.0, 8.0, 20.0), Vector3(-70.0, 24.0, 36.0))

	# Seal exterior skybox seams around Room 5 Boss Dome doorway openings & subterranean ceiling collar
	var dome_node := host.find_child("Room5_ShardGolemBossDome", true, false) as Node3D
	if dome_node != null:
		var dark_rock := PsxTexturePalette.make_psx_material(Color(0.32, 0.36, 0.36), "psx_slate_bricks", 0.36)
		for seam_spec: Array in [
			[Vector3(-6.2, 6.8, -16.8), Vector3(6.8, 13.8, 2.2)], # North shortcut left flank seal
			[Vector3( 6.2, 6.8, -16.8), Vector3(6.8, 13.8, 2.2)], # North shortcut right flank seal
			[Vector3( 0.0, 10.6, -16.8), Vector3(7.2, 6.4, 2.2)], # North shortcut upper lintel
			[Vector3(-16.8, 6.8, -6.2), Vector3(2.2, 13.8, 6.8)], # West boss doorway north flank seal
			[Vector3(-16.8, 6.8,  6.2), Vector3(2.2, 13.8, 6.8)], # West boss doorway south flank seal
			[Vector3(-16.8, 10.6, 0.0), Vector3(2.2, 6.4, 7.2)],  # West boss doorway upper lintel
			[Vector3( 0.0, 3.6, -29.8), Vector3(7.6, 7.4, 1.2)],  # Far North shortcut tunnel back wall (behind portal)
		]:
			var sm := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = seam_spec[1]
			sm.mesh = sb
			sm.material_override = dark_rock
			sm.position = seam_spec[0]
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dome_node.add_child(sm)

	# Resolve Hilltop Abbey Gatehouse doorway & exterior return terrace dynamically from placed POI
	var abbey := _find_poi_node("hilltop_abbey_gatehouse")
	var abbey_c: Vector2 = LANDMARKS["mine_c"]
	var entry_portal_pos := Vector3(abbey_c.x, get_faceted_terrain_height(abbey_c.x, abbey_c.y - 2.0) + 1.4, abbey_c.y - 1.8)
	var abbey_return_pos := Vector3(abbey_c.x, get_faceted_terrain_height(abbey_c.x, abbey_c.y + 3.0) + 0.35, abbey_c.y + 3.0)
	if abbey != null:
		entry_portal_pos = abbey.to_global(Vector3(0.0, 1.40, 5.75))
		var ret_g := abbey.to_global(Vector3(0.0, 0.0, 10.4))
		abbey_return_pos = Vector3(ret_g.x, get_faceted_terrain_height(ret_g.x, ret_g.z) + 0.35, ret_g.z)

	# 1. Exterior Hilltop Abbey -> Catacombs Entry Portal
	var entry_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	entry_portal.name = "AbbeyCatacombsEntryPortal"
	entry_portal.position = entry_portal_pos
	entry_portal.portal_label = "Wakeshore Catacombs"
	entry_portal.prompt_verb = "Descend into"
	entry_portal.destination_pos = CATACOMBS_OFFSET + Vector3(-105.5, 26.85, 96.0)
	entry_portal.destination_yaw_rad = PI * 0.5 # Facing West (-X) down Entry Stairs into Room 1
	entry_portal.destination_area_name = "WAKESHORE CATACOMBS"
	entry_portal.destination_subtitle = "BENEATH THE HILLTOP ABBEY"
	entry_portal.interact_range = 3.4
	entry_portal.marker_color = Color(0.32, 0.96, 0.64, 0.74)
	entry_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("catacombs")
		if _catacombs_atmo != null and is_instance_valid(_catacombs_atmo):
			_catacombs_atmo.set_player_inside_immediate(true)
	)
	ent.add_child(entry_portal)

	# 2. Interior Entry Stairs Top -> Return to Hilltop Abbey Portal
	var return_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	return_portal.name = "CatacombsReturnPortal"
	return_portal.position = Vector3(-103.2, 27.0, 96.0)
	return_portal.portal_label = "Hilltop Abbey"
	return_portal.prompt_verb = "Ascend to"
	return_portal.destination_pos = abbey_return_pos
	return_portal.destination_yaw_rad = PI # Facing South (+Z) over Wakeshore vista
	return_portal.destination_area_name = "WAKESHORE"
	return_portal.destination_subtitle = "HILLTOP ABBEY"
	return_portal.interact_range = 3.2
	return_portal.marker_color = Color(0.94, 0.84, 0.44, 0.72)
	return_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _catacombs_atmo != null and is_instance_valid(_catacombs_atmo):
			_catacombs_atmo.set_player_inside_immediate(false)
		_update_terrain_collision_bubble(Vector2(abbey_return_pos.x, abbey_return_pos.z))
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("overworld")
	)
	host.add_child(return_portal)

	# 3. Post-Boss Rear One-Way Shortcut Tunnel Exit -> Highland Trail north of Village D!
	var shortcut_dest_xz := Vector2(212.0, -96.0)
	var shortcut_dest := Vector3(shortcut_dest_xz.x, get_faceted_terrain_height(shortcut_dest_xz.x, shortcut_dest_xz.y) + 0.35, shortcut_dest_xz.y)
	var shortcut_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	shortcut_portal.name = "CatacombsShortcutExitPortal"
	shortcut_portal.position = Vector3(-80.0, 12.0, 24.0)
	shortcut_portal.portal_label = "Highland Shortcut Trail"
	shortcut_portal.prompt_verb = "Emerge onto"
	shortcut_portal.required_world_event = "wakeshore_shard_golem_defeated"
	shortcut_portal.locked_hint = "SEALED  ·  DEFEAT THE SHARD GOLEM FIRST"
	shortcut_portal.destination_pos = shortcut_dest
	shortcut_portal.destination_yaw_rad = PI # Facing South toward Village D & Old Shepherd
	shortcut_portal.destination_area_name = "WAKESHORE"
	shortcut_portal.destination_subtitle = "HIGHLAND SHORTCUT TRAIL"
	shortcut_portal.interact_range = 3.4
	shortcut_portal.marker_color = Color(0.46, 0.98, 0.76, 0.78)
	shortcut_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _catacombs_atmo != null and is_instance_valid(_catacombs_atmo):
			_catacombs_atmo.set_player_inside_immediate(false)
		_update_terrain_collision_bubble(shortcut_dest_xz)
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("overworld")
	)
	host.add_child(shortcut_portal)

	# Restore already-opened post-boss shortcut if Shard Golem was previously defeated
	if WorldStateBankRef.has_world_event("wakeshore_shard_golem_defeated"):
		_open_catacombs_boss_shortcut()

	# Wire Catacombs Room 1's LoreNote_CatacombDigLedger into Wakeshore quest progression!
	var cat_note := host.find_child("LoreNote_CatacombDigLedger", true, false) as LoreNotePickup
	if cat_note != null and cat_note.has_signal("note_read"):
		cat_note.note_read.connect(_on_lore_note_read)


func _build_keeper_underground_cellar(ent: Node3D, subzone_parent: Node3D) -> void:
	# Canon Secret Easter Egg (docs/Regions/Wakeshore.md):
	# Hidden wooden trapdoor hatch inside The Island Keeper's lone "lived_in" cottage in Village D
	# leading down into a compact subterranean stone cellar holding the secret Wither Lantern grimoire!
	var hub: Vector2 = LANDMARKS["village_d_central_hub"]
	var keeper_house: PsxHouseProp = null
	var vd_poi := get_node_or_null(GENERATED_CONTAINER_NAME + "/WakeshorePOIsAndProps/POI_VillageD_CentralHub")
	if vd_poi != null:
		for ch in vd_poi.get_children():
			if ch is PsxHouseProp and (ch as PsxHouseProp).occupancy_state == "lived_in":
				keeper_house = ch as PsxHouseProp
				break

	var hatch_world := Vector3(hub.x - 19.0, get_faceted_terrain_height(hub.x - 19.0, hub.y - 2.0) + 0.36, hub.y - 2.0)
	var return_world := Vector3(hub.x - 17.5, get_faceted_terrain_height(hub.x - 17.5, hub.y - 2.0) + 0.44, hub.y - 2.0)
	if keeper_house != null:
		# Clear rear floorboard corner behind table inside house_stone_hearth_cottage
		hatch_world = keeper_house.to_global(Vector3(-0.35, 0.36, -2.18))
		return_world = keeper_house.to_global(Vector3(-0.35, 0.44, -1.35))

	# 1. Hidden Cellar Trapdoor Hatch & Entry Portal inside Old Shepherd's Cottage
	var entry_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	entry_portal.name = "KeeperCellarEntryPortal"
	entry_portal.position = hatch_world
	entry_portal.portal_label = "Hidden Underground Cellar"
	entry_portal.prompt_verb = "Descend into"
	entry_portal.destination_pos = CELLAR_OFFSET + Vector3(0.0, 2.25, 3.6)
	entry_portal.destination_yaw_rad = 0.0 # Facing North (-Z) down wooden cellar stairs into stone vault
	entry_portal.destination_area_name = "OLD SHEPHERD'S CELLAR"
	entry_portal.destination_subtitle = "HIDDEN BASEMENT"
	entry_portal.interact_range = 2.3
	entry_portal.show_shimmer_marker = false
	entry_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("cellar")
		if _cellar_atmo != null and is_instance_valid(_cellar_atmo):
			_cellar_atmo.set_player_inside_immediate(true)
	)
	ent.add_child(entry_portal)

	# Low-poly wooden floor trapdoor with iron pull-ring resting flush on cottage floorboards
	var wood_mat := PsxTexturePalette.make_psx_material(Color(0.56, 0.46, 0.36), "psx_dark_planks", 0.65)
	var iron_mat := PsxTexturePalette.make_psx_material(Color(0.42, 0.46, 0.48), "psx_riveted_iron", 0.70)
	var lid := MeshInstance3D.new()
	var lid_bm := BoxMesh.new()
	lid_bm.size = Vector3(1.18, 0.06, 1.18)
	lid.mesh = lid_bm
	lid.material_override = wood_mat
	lid.position = Vector3(0.0, 0.03, 0.0)
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry_portal.add_child(lid)
	var ring := MeshInstance3D.new()
	var ring_bm := BoxMesh.new()
	ring_bm.size = Vector3(0.24, 0.05, 0.24)
	ring.mesh = ring_bm
	ring.material_override = iron_mat
	ring.position = Vector3(0.0, 0.08, 0.34)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry_portal.add_child(ring)

	# 2. Subterranean Cellar Room Host at CELLAR_OFFSET = (60, -160, 0)
	var host := Node3D.new()
	host.name = "WakeshoreKeeperCellarHost"
	host.position = CELLAR_OFFSET
	subzone_parent.add_child(host)

	var atmo := DungeonAtmosphereZone.new()
	atmo.name = "KeeperCellarAtmosphere"
	atmo.indoor_zone_name = "OLD SHEPHERD'S CELLAR"
	atmo.outdoor_zone_name = "WAKESHORE"
	atmo.indoor_ambient_color = Color(0.10, 0.14, 0.12, 1.0)
	atmo.indoor_ambient_energy = 0.10
	atmo.indoor_fog_color = Color(0.07, 0.11, 0.09, 1.0)
	atmo.indoor_fog_begin = 2.0
	atmo.indoor_fog_end = 26.0
	atmo.indoor_fog_curve = 0.72
	atmo.indoor_sun_energy = 0.02
	atmo.add_volume_box(Vector3(-6.0, -1.0, -6.5), Vector3(6.0, 6.0, 6.5))
	host.add_child(atmo)
	_cellar_atmo = atmo

	var floor_mat := PsxTexturePalette.make_psx_material(Color(0.56, 0.60, 0.56), "psx_mossy_cobble", 0.48)
	var wall_mat := PsxTexturePalette.make_psx_material(Color(0.50, 0.54, 0.52), "psx_slate_bricks", 0.44)
	var stair_mat := PsxTexturePalette.make_psx_stair_material(Color(0.68, 0.62, 0.52), "psx_stair_stone")
	var crate_mat := PsxTexturePalette.make_psx_prop_material(Color(0.84, 0.76, 0.64), "crate_medieval")
	var barrel_mat := PsxTexturePalette.make_psx_prop_material(Color(0.80, 0.74, 0.66), "barrel_medieval")

	# Enclosed walkable stone cellar (8m x 10m x 4.2m)
	_cellar_static_box(host, Vector3(0.0, -0.35, 0.0), Vector3(8.8, 0.70, 10.8), floor_mat)
	_cellar_static_box(host, Vector3(0.0, 4.35, 0.0), Vector3(8.8, 0.70, 10.8), wall_mat)
	_cellar_static_box(host, Vector3(0.0, 2.0, -5.2), Vector3(8.8, 4.6, 0.70), wall_mat)
	_cellar_static_box(host, Vector3(0.0, 2.0,  5.2), Vector3(8.8, 4.6, 0.70), wall_mat)
	_cellar_static_box(host, Vector3(-4.2, 2.0, 0.0), Vector3(0.70, 4.6, 10.8), wall_mat)
	_cellar_static_box(host, Vector3( 4.2, 2.0, 0.0), Vector3(0.70, 4.6, 10.8), wall_mat)
	# Overhead timber cellar joists
	for jz: float in [-3.4, -1.2, 1.0, 3.2]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(7.8, 0.32, 0.32)
		beam.mesh = bm
		beam.material_override = wood_mat
		beam.position = Vector3(0.0, 3.85, jz)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(beam)

	# Upper South Entry Landing (Y = 2.2m) + Smooth Sloped Stairs down to Floor (Y = 0.0m, Sloped-Stair Rule!)
	_cellar_static_box(host, Vector3(0.0, 1.1, 4.05), Vector3(3.2, 2.2, 1.7), wood_mat)
	ModularStairs.build_sloped_stair_between(
		host,
		Vector3(0.0, 0.0, 0.9),
		Vector3(0.0, 2.2, 3.2),
		2.6,
		9,
		stair_mat,
		wall_mat,
		0.45,
		6.0,
		1.0,
		"CellarSlopeStairs"
	)

	# Cellar storage clutter (barrels, crates) & North Stone Shrine Table holding Wither Lantern!
	_cellar_static_box(host, Vector3(-2.9, 0.45, -2.6), Vector3(0.9, 0.9, 0.9), crate_mat)
	_cellar_static_box(host, Vector3(-2.8, 0.45, -1.4), Vector3(0.8, 0.9, 0.8), barrel_mat)
	_cellar_static_box(host, Vector3( 2.9, 0.45, -2.4), Vector3(0.9, 0.9, 0.9), crate_mat)
	_cellar_static_box(host, Vector3( 0.0, 0.42, -3.5), Vector3(2.2, 0.84, 1.1), wall_mat) # Stone altar table

	# Eerie emerald basement lantern light over the hidden Wither Lantern grimoire
	var c_light := OmniLight3D.new()
	c_light.position = Vector3(0.0, 1.85, -3.3)
	c_light.light_color = Color(0.36, 0.96, 0.64)
	c_light.light_energy = 1.65
	c_light.omni_range = 9.5
	c_light.shadow_enabled = false
	host.add_child(c_light)
	atmo.register_flicker_light(c_light, 0.7)

	# Secret Wither Lantern Grimoire resting atop the stone cellar table!
	_spawn_universal_pickup_3d(
		host,
		"WakeshoreWitherLanternGrimoire",
		"spellbook_wither_lantern",
		"wakeshore_wither_lantern",
		Vector3(-0.35, 0.86, -3.5),
		true,
		"wither_lantern",
		45
	)

	# Secret handwritten confession note beside the grimoire
	var cellar_note := LoreNotePickup.new()
	cellar_note.name = "LoreNote_KeeperCellarJournal"
	cellar_note.note_id = "wakeshore_keeper_cellar_note"
	cellar_note.note_title = "Hidden Cellar Confession"
	cellar_note.note_body = "I locked this emerald lantern beneath the boards the night Wakeshore emptied. The shards gave my neighbors visions of the Wither Storm and hollowed them out from within—yet if a living soul steps off the southern islet, let its decay flame burn back the dark."
	cellar_note.position = Vector3(0.55, 0.86, -3.5)
	cellar_note.build_visuals()
	cellar_note.note_read.connect(_on_lore_note_read)
	host.add_child(cellar_note)

	# Return Portal on top of cellar stairs ascending back into the Old Shepherd's Cottage!
	var exit_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	exit_portal.name = "KeeperCellarExitPortal"
	exit_portal.position = Vector3(0.0, 2.2, 4.35)
	exit_portal.portal_label = "Old Shepherd's Cottage"
	exit_portal.prompt_verb = "Ascend to"
	exit_portal.destination_pos = return_world
	exit_portal.destination_yaw_rad = PI * 0.5
	exit_portal.destination_area_name = "WAKESHORE"
	exit_portal.destination_subtitle = "OLD SHEPHERD'S COTTAGE"
	exit_portal.interact_range = 2.8
	exit_portal.marker_color = Color(0.95, 0.84, 0.44, 0.70)
	exit_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _cellar_atmo != null and is_instance_valid(_cellar_atmo):
			_cellar_atmo.set_player_inside_immediate(false)
		_update_terrain_collision_bubble(Vector2(return_world.x, return_world.z))
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("overworld")
	)
	host.add_child(exit_portal)


func _cellar_static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)


func _spawn_clutter_world_pickup(
	parent: Node3D,
	node_name: String,
	item_id: String,
	label: String,
	state_key: String,
	pos_xz: Vector2,
	shards: int = 0,
	coins: int = 0
) -> Node3D:
	var pk: Node3D = UNIV_PICKUP_SCENE.instantiate()
	pk.name = node_name
	pk.position = Vector3(pos_xz.x, get_faceted_terrain_height(pos_xz.x, pos_xz.y), pos_xz.y)
	pk.set("item_preset", "custom")
	pk.set("custom_item_id", item_id)
	pk.set("display_name_override", label)
	pk.set("state_key", state_key)
	pk.set("grounded_rest", true)
	if shards > 0:
		pk.set("grant_withershards", shards)
	if coins > 0:
		pk.set("grant_coins", coins)
	parent.add_child(pk)
	return pk


func _open_catacombs_boss_shortcut() -> void:
	if _catacombs_shortcut_gate != null and is_instance_valid(_catacombs_shortcut_gate):
		if _catacombs_shortcut_gate.position.y < 6.0:
			_catacombs_shortcut_gate.position.y += 5.4
		for ch in _catacombs_shortcut_gate.find_children("*", "CollisionShape3D", true, false):
			var col := ch as CollisionShape3D
			if col != null:
				col.set_deferred("disabled", true)


func _on_shard_golem_defeated(_boss: Node3D) -> void:
	WorldStateBankRef.set_world_event("wakeshore_shard_golem_defeated", 1)
	_notify_wakeshore_quest_event("wakeshore_shard_golem_defeated")
	_open_catacombs_boss_shortcut()
	var player := get_node_or_null("Player")
	if player != null and "inventory" in player and player.inventory != null:
		if player.inventory.get_item_count("golem_heart") <= 0:
			player.inventory.add_world_item("golem_heart", 1)
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"SHARD GOLEM HEART CLAIMED  ·  NORTHERN SHORTCUT UNSEALED",
				Color(0.42, 0.98, 0.68),
				150
			)
	_refresh_keeper_dialogue()


func _on_bridge_seal_unsealed(actor: Node3D) -> void:
	# PIVOT NOTE: Old Man Halvard is cursed (semi-undead) to Wakeshore until freed via his optional Graveyard/west quest.
	# Unsealing the Great Bridge opens passage to the main island WITHOUT auto-vanishing Halvard so players can return later!
	_notify_wakeshore_quest_event("wakeshore_bridge_unsealed")
	_bridge_storm_active = true

	# Roaring Wither Storm fog & wind surge sweeps across MainlandGreatBridge_North!
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_enabled = true
		_world_env.environment.fog_light_color = Color(0.20, 0.34, 0.28, 1.0)
		_world_env.environment.fog_depth_begin = 12.0
		_world_env.environment.fog_depth_end = 110.0

	if actor != null and actor.has_signal("banner_requested"):
		actor.banner_requested.emit(
			"THE GREAT BRIDGE SEAL SHATTERS  ·  CROSS INTO THE WITHER STORM (OR RETURN TO FREE HALVARD)",
			Color(0.44, 0.98, 0.70),
			150
		)


func _apply_keeper_vanish_state(ent: Node3D) -> void:
	if _keeper_npc != null and is_instance_valid(_keeper_npc):
		_keeper_npc.set_meta("permanently_vanished", true)
		_keeper_npc.visible = false
		_keeper_npc.process_mode = Node.PROCESS_MODE_DISABLED
		_keeper_npc.set_physics_process(false)
		_keeper_npc.set_process(false)
		if _keeper_npc.is_in_group("interactable"):
			_keeper_npc.remove_from_group("interactable")
		if _keeper_npc.is_in_group("npcs"):
			_keeper_npc.remove_from_group("npcs")
		for ch in _keeper_npc.find_children("*", "CollisionShape3D", true, false):
			var col := ch as CollisionShape3D
			if col != null:
				col.set_deferred("disabled", true)

	if _guide_dog_npc != null and is_instance_valid(_guide_dog_npc):
		_guide_dog_npc.set_meta("permanently_vanished", true)
		_guide_dog_npc.visible = false
		_guide_dog_npc.process_mode = Node.PROCESS_MODE_DISABLED
		_guide_dog_npc.set_physics_process(false)
		if _guide_dog_npc.is_in_group("interactable"):
			_guide_dog_npc.remove_from_group("interactable")
		if _guide_dog_npc.is_in_group("npcs"):
			_guide_dog_npc.remove_from_group("npcs")
		for dch in _guide_dog_npc.find_children("*", "CollisionShape3D", true, false):
			var dcol := dch as CollisionShape3D
			if dcol != null:
				dcol.set_deferred("disabled", true)

	if _keeper_vanish_spawned or ent == null or not is_instance_valid(ent):
		return
	_keeper_vanish_spawned = true

	# Spawn Old Shepherd's complete lootable gear (Crook + Full Shepherd Armor Set + Farewell Testament + Conjure Dog Tome if missed)
	# right behind the elevated North Great Bridgehead threshold above Mine B where he watched over Eterna's crossing!
	var crook_pk := _spawn_universal_pickup(
		ent,
		"OldShepherdCrookPickup",
		"shepherd_crook",
		"wakeshore_shepherd_crook",
		Vector2(32.5, -395.5),
		true
	)
	if crook_pk != null:
		crook_pk.set("display_name_override", "Old Shepherd's Crook")

	if not _conjure_dog_book_given:
		var dog_tome_pk := _spawn_universal_pickup(
			ent,
			"OldShepherdDogTomePickup",
			"spellbook_conjure_dog",
			"wakeshore_conjure_dog_tome_drop",
			Vector2(34.0, -394.2),
			true
		)
		if dog_tome_pk != null:
			dog_tome_pk.set("display_name_override", "Book of Conjure Dog")

	var attire_pk := _spawn_universal_pickup(
		ent,
		"OldShepherdAttirePickup",
		"custom",
		"wakeshore_shepherd_attire",
		Vector2(35.5, -395.5),
		true
	)
	if attire_pk != null:
		attire_pk.set("custom_item_id", "shepherd_cloak")
		attire_pk.set("display_name_override", "Old Shepherd's Armor Set")
		if attire_pk.has_signal("picked_up"):
			attire_pk.picked_up.connect(func(_id: String, _nm: String, actor: Node3D) -> void:
				if actor != null and "inventory" in actor and actor.inventory != null:
					actor.inventory.add_gear("shepherd_hood", false)
					actor.inventory.add_gear("shepherd_wraps", false)
					actor.inventory.add_gear("shepherd_boots", false)
					actor.inventory.add_world_item("keeper_remnant", 1)
				if actor != null and actor.has_signal("banner_requested"):
					actor.banner_requested.emit(
						"CLAIMED OLD SHEPHERD'S FULL ATTIRE & KEEPER'S REMNANT",
						Color(0.86, 0.94, 0.68),
						130
					)
			)

	_spawn_lore_note(
		ent,
		"LoreNote_KeeperTestament",
		"wakeshore_keeper_testament",
		"Old Shepherd's Testament",
		"Do not grieve a memory, child. My bones went cold under the ash years before you woke—only the island's promise kept me standing. Cross the Great Bridge while the seal stays broken, and seek the Bell-Keeper waiting on Hearthshore.",
		Vector2(34.0, -396.8)
	)


func _spawn_lore_note(
	parent: Node3D,
	node_name: String,
	note_id: String,
	title_text: String,
	body_text: String,
	pos_xz: Vector2
) -> LoreNotePickup:
	var note := LoreNotePickup.new()
	note.name = node_name
	note.note_id = note_id
	note.note_title = title_text
	note.note_body = body_text
	note.position = Vector3(pos_xz.x, get_faceted_terrain_height(pos_xz.x, pos_xz.y) + 0.04, pos_xz.y)
	note.build_visuals()
	note.note_read.connect(_on_lore_note_read)
	parent.add_child(note)
	return note


func _on_lore_note_read(note_id: String, _actor: Node3D) -> void:
	var player := get_node_or_null("Player")
	if player != null and "quests" in player and player.quests != null and player.quests.has_method("on_lore_note_read"):
		player.quests.on_lore_note_read(note_id)


func _spawn_treasure_chest(
	parent: Node3D,
	node_name: String,
	pos_xz: Vector2,
	yaw: float,
	loot_label: String,
	loot_id: String,
	bonus_shards: int,
	bonus_coins: int
) -> Node3D:
	var ch: Node3D = TREASURE_CHEST_SCENE.instantiate()
	ch.name = node_name
	ch.position = Vector3(pos_xz.x, get_faceted_terrain_height(pos_xz.x, pos_xz.y), pos_xz.y)
	ch.rotation.y = yaw
	ch.set("loot_name", loot_label)
	ch.set("loot_item_id", loot_id)
	ch.set("bonus_withershards", bonus_shards)
	ch.set("bonus_coins", bonus_coins)
	parent.add_child(ch)
	return ch


func _spawn_universal_pickup(
	parent: Node3D,
	node_name: String,
	preset: String,
	state_key: String,
	pos_xz: Vector2,
	grounded: bool = true,
	spell_id: String = "",
	shards: int = 0
) -> Node3D:
	var pos_3d := Vector3(pos_xz.x, get_faceted_terrain_height(pos_xz.x, pos_xz.y), pos_xz.y)
	return _spawn_universal_pickup_3d(parent, node_name, preset, state_key, pos_3d, grounded, spell_id, shards)


func _spawn_universal_pickup_3d(
	parent: Node3D,
	node_name: String,
	preset: String,
	state_key: String,
	pos_3d: Vector3,
	grounded: bool = true,
	spell_id: String = "",
	shards: int = 0
) -> Node3D:
	var pk: Node3D = UNIV_PICKUP_SCENE.instantiate()
	pk.name = node_name
	pk.position = pos_3d
	pk.set("item_preset", preset)
	pk.set("state_key", state_key)
	pk.set("grounded_rest", grounded)
	if not spell_id.is_empty():
		pk.set("grant_spell_id", spell_id)
	if shards > 0:
		pk.set("grant_withershards", shards)
	parent.add_child(pk)
	return pk


func _build_awakening_underground_sanctuary(ow_ent: Node3D, ent_root: Node3D) -> void:
	var host := Node3D.new()
	host.name = "WakeshoreAwakeningHost"
	host.position = AWAKENING_OFFSET
	ent_root.add_child(host)

	var ov: Vector2 = LANDMARKS["awakening_cave_overlook"]
	var exit_world := Vector3(ov.x, get_faceted_terrain_height(ov.x, ov.y) + 0.14, ov.y - 2.0)
	var exit_yaw := 0.25 # Faces North-Northwest directly overlooking the inland lake/fjord!

	var on_exit_cb := func(actor: Node3D) -> void:
		if _awakening_atmo != null and is_instance_valid(_awakening_atmo):
			_awakening_atmo.set_player_inside_immediate(false)
		_update_terrain_collision_bubble(Vector2(exit_world.x, exit_world.z))
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("overworld")
		_notify_wakeshore_quest_event("wakeshore_spawn_cave_cleared")
		# Area 2 Beat: Stepping out of Spawn Cave immediately jumps to symbol dialogue ("?" -> "!!!") with Grim!
		if _guide_dog_npc != null and is_instance_valid(_guide_dog_npc) and not WorldStateBankRef.has_world_event("wakeshore_dog_met"):
			if _guide_dog_npc.has_method("trigger_surface_cut_dialogue"):
				_guide_dog_npc.call("trigger_surface_cut_dialogue", actor)

	var refs := WakeshoreAwakeningBuilderRef.build_awakening_sanctuary(
		host,
		_build_catacomb_materials(),
		exit_world,
		exit_yaw,
		on_exit_cb,
		Callable(self, "_on_lore_note_read")
	)
	_awakening_atmo = refs.get("atmo", null) as DungeonAtmosphereZone
	_awakening_spawn_world = AWAKENING_OFFSET + (refs.get("spawn_local", Vector3(0.0, 0.18, 22.0)) as Vector3)
	_awakening_return_world = AWAKENING_OFFSET + (refs.get("return_local", Vector3(0.0, 4.00, -67.8)) as Vector3)

	# Exterior Cave Mouth Re-Entry Portal nestled inside the hillside portal at (-104, -3.5)
	var ret_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	ret_portal.name = "AwakeningCaveReturnPortal"
	ret_portal.position = Vector3(ov.x, get_faceted_terrain_height(ov.x, ov.y + 9.2) + 0.10, ov.y + 9.2)
	ret_portal.portal_label = "Spawn Cave"
	ret_portal.prompt_verb = "Enter"
	ret_portal.destination_pos = _awakening_return_world
	ret_portal.destination_yaw_rad = PI # Facing south back into the cavern
	ret_portal.destination_area_name = "SPAWN CAVE"
	ret_portal.destination_subtitle = "BENEATH WAKESHORE"
	ret_portal.interact_range = 3.2
	ret_portal.marker_color = Color(0.42, 0.94, 0.68, 0.72)
	ret_portal.teleported.connect(func(_actor: Node3D) -> void:
		if _awakening_atmo != null and is_instance_valid(_awakening_atmo):
			_awakening_atmo.set_player_inside_immediate(true)
		if _stream_opt != null and is_instance_valid(_stream_opt):
			_stream_opt.set_active_zone("awakening")
	)
	ow_ent.add_child(ret_portal)


func _on_ancient_sword_picked_up(_item_id: String, _item_name: String, actor: Node3D) -> void:
	WorldStateBankRef.set_world_event("wakeshore_ancient_sword_claimed", 1)
	_notify_wakeshore_quest_event("wakeshore_ancient_sword_claimed")
	if _church_ambush_triggered:
		return
	_church_ambush_triggered = true
	# Grand Ruined Gothic Chapel starts empty; picking up Ancient Steel Sword spawns 2 Ambush Wraiths inside the nave!
	if _church_ambush_parent != null and is_instance_valid(_church_ambush_parent):
		var chapel := _find_poi_node("grand_ruined_chapel")
		var rt: Vector2 = LANDMARKS["ruined_temple_south"]
		var spawn_specs := [
			{"name": "ChapelAmbushWraith_1", "local": Vector3(-2.6, 0.62, -2.5), "fallback": Vector2(rt.x + 2.5, rt.y - 2.5)},
			{"name": "ChapelAmbushWraith_2", "local": Vector3( 2.6, 0.62,  3.2), "fallback": Vector2(rt.x + 7.5, rt.y + 2.5)},
		]
		for sp: Dictionary in spawn_specs:
			var amb := WRAITH_ENEMY_SCENE.instantiate()
			amb.name = str(sp["name"])
			if chapel != null:
				amb.position = chapel.to_global(sp["local"] as Vector3)
			else:
				var fb: Vector2 = sp["fallback"] as Vector2
				amb.position = Vector3(fb.x, get_faceted_terrain_height(fb.x, fb.y) + 0.12, fb.y)
			amb.set("max_hp", 88.0)
			amb.set("attack_damage", 15.0)
			amb.set("use_territory_aggro", true)
			amb.set("territory_half_extents", Vector3(28.0, 14.0, 28.0))
			_church_ambush_parent.add_child(amb)
			if amb.has_method("wake_from_dormant"):
				amb.call("wake_from_dormant", true)
			if _stream_opt != null and is_instance_valid(_stream_opt):
				_stream_opt.register_entity(amb, "enemy")
	if actor and actor.has_signal("banner_requested"):
		actor.banner_requested.emit("THE SANCTUARY GROWS ICE COLD  ·  WRAITHS MATERIALIZE FROM THE SHADOWS!", Color(0.56, 0.98, 0.80), 130)


func _set_keeper_revealed(revealed: bool) -> void:
	_keeper_revealed = revealed
	if _keeper_npc == null or not is_instance_valid(_keeper_npc):
		return
	if _keeper_npc.get_meta("permanently_vanished", false):
		return
	_keeper_npc.set_meta("hidden_until_shrine", not revealed)
	_keeper_npc.visible = revealed
	if _keeper_npc.has_method("set_sleep_frozen"):
		_keeper_npc.call("set_sleep_frozen", not revealed)
	else:
		_keeper_npc.process_mode = Node.PROCESS_MODE_INHERIT if revealed else Node.PROCESS_MODE_DISABLED
	if revealed:
		if not _keeper_npc.is_in_group("interactable"):
			_keeper_npc.add_to_group("interactable")
		if not _keeper_npc.is_in_group("npcs"):
			_keeper_npc.add_to_group("npcs")
	else:
		if _keeper_npc.is_in_group("interactable"):
			_keeper_npc.remove_from_group("interactable")
	for ch in _keeper_npc.find_children("*", "CollisionShape3D", true, false):
		var col := ch as CollisionShape3D
		if col != null:
			col.set_deferred("disabled", not revealed)


func _on_village_d_shrine_kindled(_shrine: Node3D, actor: Node3D) -> void:
	WorldStateBankRef.set_world_event("wakeshore_village_shrine_kindled", 1)
	_notify_wakeshore_quest_event("wakeshore_village_shrine_kindled")
	if not _keeper_revealed and not WorldStateBankRef.has_world_event("wakeshore_keeper_vanished"):
		_set_keeper_revealed(true)
		# Old Man Halvard rushes out toward the newly imbued Soul Shrine in utter disbelief!
		var hub: Vector2 = LANDMARKS["village_d_central_hub"]
		var step_xz := hub + Vector2(3.6, 1.4)
		if _keeper_npc != null and is_instance_valid(_keeper_npc):
			_keeper_npc.position = Vector3(step_xz.x, get_faceted_terrain_height(step_xz.x, step_xz.y) + 0.08, step_xz.y)
		_refresh_keeper_dialogue()
		# Cut directly into dialogue with Old Man Halvard the moment Eterna's "SHRINE IMBUED" animation finishes!
		if actor != null and actor.has_signal("shrine_imbue_finished"):
			var on_done := func(_s: Node3D) -> void:
				if _keeper_npc == null or not is_instance_valid(_keeper_npc) or actor == null or not is_instance_valid(actor):
					return
				if (_keeper_npc.has_method("is_dead") and bool(_keeper_npc.call("is_dead"))) or (_keeper_npc.has_method("is_hostile") and bool(_keeper_npc.call("is_hostile"))):
					return
				if WorldStateBankRef.has_world_event("wakeshore_keeper_met"):
					return
				if actor.has_method("start_dedicated_dialogue"):
					actor.start_dedicated_dialogue(_keeper_npc, "Old Man Halvard", _keeper_npc.get("dialogue_tree"))
			actor.shrine_imbue_finished.connect(on_done, CONNECT_ONE_SHOT)


func _on_dialogue_action_requested(action_id: String, _npc: Node3D) -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	if action_id == "dog_begin_escort":
		if _guide_dog_npc != null and is_instance_valid(_guide_dog_npc) and _guide_dog_npc.has_method("begin_escort"):
			_guide_dog_npc.call("begin_escort")
		return
	if (action_id == "give_halvard_survival_kit" or action_id == "give_conjure_book") and not _conjure_book_given:
		_conjure_book_given = true
		WorldStateBankRef.set_world_event("wakeshore_conjure_book_given", 1)
		WorldStateBankRef.set_world_event("wakeshore_halvard_kit_given", 1)
		if "inventory" in player and player.inventory != null:
			# Area 3 Gift: Sword + Starter Clothing (Homespun Shirt, Woven Trousers & Leather Boots) + Potions + Book of Conjure Light!
			var pinv: InventorySystem = player.inventory
			pinv.add_gear("rusted_broadsword", true)
			if str(pinv.equipped.get("main_hand", "")) == "starter_stick":
				pinv.equip_gear("rusted_broadsword")
			pinv.add_gear("homespun_shirt", true)
			pinv.add_gear("homespun_trousers", true)
			if str(pinv.equipped.get("legs", "")) == "spawn_cloth":
				pinv.equip_gear("homespun_trousers")
			pinv.add_gear("drifter_boots", true)
			pinv.add_world_item("crimson_vial", 3)
			pinv.add_world_item("arcane_draught", 2)
			pinv.add_world_item("tome_conjure_light", 1)
			pinv.active_consumable_id = "tome_conjure_light"
			pinv.quick_slots_changed.emit()
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"RECEIVED HALVARD'S KIT: RUSTED BROADSWORD · SHIRT, TROUSERS & BOOTS · POTIONS · CONJURE LIGHT",
				Color(0.86, 0.98, 0.72),
				160
			)
		_refresh_keeper_dialogue()
	elif action_id == "give_conjure_dog_book" and not _conjure_dog_book_given:
		_conjure_dog_book_given = true
		WorldStateBankRef.set_world_event("wakeshore_conjure_dog_book_given", 1)
		if "inventory" in player and player.inventory != null:
			player.inventory.add_world_item("tome_conjure_dog", 1)
			player.inventory.active_consumable_id = "tome_conjure_dog"
			player.inventory.quick_slots_changed.emit()
		if player.has_signal("banner_requested"):
			player.banner_requested.emit("RECEIVED BOOK OF CONJURE DOG  ·  READ IT TO SUMMON GRIM", Color(0.74, 0.98, 0.76), 145)
		_refresh_keeper_dialogue()


func _on_player_spell_learned(spell_id: String) -> void:
	if spell_id != "conjure_light":
		return
	_conjure_light_learned = true
	_refresh_keeper_dialogue()


func _on_player_spell_cast(spell_id: String) -> void:
	if spell_id != "conjure_light" or _conjure_light_practiced:
		return
	if _conjure_book_given:
		_conjure_light_practiced = true
		WorldStateBankRef.set_world_event("wakeshore_conjure_practiced", 1)
		_notify_wakeshore_quest_event("wakeshore_conjure_practiced")
		_refresh_keeper_dialogue()


func _refresh_keeper_dialogue() -> void:
	if _keeper_npc != null and is_instance_valid(_keeper_npc):
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_tree())


func _build_keeper_dialogue_tree() -> Dictionary:
	if WorldStateBankRef.has_world_event("wakeshore_shard_golem_defeated"):
		var fare_next := "farewell_done" if _conjure_dog_book_given else "testament"
		return {
			"start": {
				"text": "You actually felled the Shard Golem... its heart still burns cold in your hand. You can carry it up to the North Great Bridge to shatter the seal to the main island—or, if you're willing to hear an old man's confession first, there is something I hid from you.",
				"npc_anim": "greet",
				"voice_grunt": "surprised",
				"choices": [
					{"label": "What did you hide from me, Halvard?", "next": fare_next},
					{"label": "I'll head for the Great Bridge now. I can come back later.", "next": ""},
				],
			},
			"testament": {
				"text": "I can't cross that bridge with you, child. I'm cursed to Wakeshore—half-dead, half-bound—because a piece of my soul is still trapped down in the Graveyard to the south. Even Grim was never flesh and blood; he's purely my conjure magic. If you ever unlock the Graveyard through the western reaches and free my soul, I'll pass that magic on—or take this grimoire now so Grim's loyalty never leaves you.",
				"npc_anim": "hand_off",
				"hold_item": "spellbook_conjure_dog",
				"hand_item": "spellbook_conjure_dog",
				"action": "give_conjure_dog_book",
				"set_event": "wakeshore_conjure_dog_book_given",
				"voice_grunt": "offer",
				"clear_hand": true,
				"choices": [
					{"label": "I'll free you from this island, Halvard—and take Grim's grimoire.", "next": ""},
				],
			},
			"farewell_done": {
				"text": "The North Great Bridge awaits whenever you're ready to push across to the main island. If you leave before breaking my curse in the Graveyard, I'll still be waiting here whenever you return.",
				"npc_anim": "nod",
				"voice_grunt": "yes",
				"choices": [
					{"label": "I won't forget, Halvard.", "next": ""},
				],
			},
		}
	if _conjure_light_practiced:
		return {
			"start": {
				"text": "Hah—steady and bright! Keep that blade close, follow the trail up to the Hilltop Abbey atop Mine C, and claim the Shard Golem's Heart. If anyone can break the seal out of Wakeshore, it's you.",
				"npc_anim": "nod",
				"voice_grunt": "yes",
				"choices": [
					{"label": "I'll find the Golem's Heart and get us off this island.", "next": ""},
				],
			},
		}
	if _conjure_light_learned:
		return {
			"start": {
				"text": "Good—you learned the prayer. Cast Conjure Light here before you head out so I know the flame holds.",
				"npc_anim": "talk",
				"voice_grunt": "hmph",
				"choices": [
					{"label": "Watch this.", "next": ""},
				],
			},
		}
	if _conjure_book_given:
		return {
			"start": {
				"text": "Open your pack, read the Book of Conjure Light I gave you, and cast it once right here before you head into the dark.",
				"npc_anim": "talk",
				"voice_grunt": "hmph",
				"choices": [
					{"label": "I'll read it now.", "next": ""},
				],
			},
		}
	return {
		"start": {
			"text": "Hold it—who the hell are you?! How did you even get onto this island?!",
			"npc_anim": "greet",
			"voice_grunt": "surprised",
			"set_event": "wakeshore_keeper_met",
			"choices": [
				{"label": "I don't know who I am... or where this place is.", "next": "forty_five_years"},
				{"label": "Your dog led me here. I woke up in a cave with nothing.", "next": "forty_five_years"},
			],
		},
		"forty_five_years": {
			"text": "Not a single soul has set foot on Wakeshore in forty-five years. Ever since Theron—the god who watched over this realm—vanished, I've been the only one left watching over this dying rock.",
			"npc_anim": "talk",
			"voice_grunt": "stern",
			"choices": [
				{"label": "Wait—who are you?", "next": "who_are_you"},
				{"label": "What is this place? What happened here?", "next": "what_happened"},
				{"label": "None of this makes sense... the only thing I remember is I have to open a door.", "next": "the_door"},
			],
		},
		"who_are_you": {
			"text": "Name's Halvard. Used to tend these fields and watch over the village before everything rotted. Now it's just me, my hound Grim, and the dead soil—waiting on a shore no boat ever reaches.",
			"npc_anim": "talk",
			"voice_grunt": "hmph",
			"choices": [
				{"label": "What happened to everyone else on this island?", "next": "what_happened"},
				{"label": "I barely understand where I am... all I remember is having to open a door.", "next": "the_door"},
			],
		},
		"what_happened": {
			"text": "Forty-five years ago, green Withershards corrupted the people of this island—hollowing their minds until nothing remained but monsters. Since then, the Wither Storm has grown wider and closer every day, and passage to the main island was sealed off so whatever's rotting here stays buried.",
			"npc_anim": "talk",
			"voice_grunt": "stern",
			"choices": [
				{"label": "Who are you, really? You stayed alone all this time?", "next": "who_are_you"},
				{"label": "This whole world feels impossible... yet one thing sticks in my head: I have to open a door.", "next": "the_door"},
			],
		},
		"the_door": {
			"text": "A door? There's nothing like that on this ruined coast. If answers exist anywhere, they'd be across the sea on the main island—though reaching it's been impossible for decades... at least until a moment ago.",
			"npc_anim": "talk",
			"voice_grunt": "hmph",
			"choices": [
				{"label": "Wait—what changed?", "next": "pure_soul"},
				{"label": "Because I lit that shrine?", "next": "pure_soul"},
			],
		},
		"pure_soul": {
			"text": "You imbued a dead Soul Shrine with your bare hands. Nobody can wake one of those except a pure soul—untouched by Withershard corruption or ego. Just who in the world are you...? Look—if anyone can break the seal out of this wasteland, it might be you. Help me get off this island, and I'll help you reach the mainland.",
			"npc_anim": "greet",
			"voice_grunt": "surprised",
			"choices": [
				{"label": "I still don't know who I am, but I can't leave you stranded here. What do we need?", "next": "bridge_seal"},
				{"label": "Forty-five years alone is too long. Tell me how we break the seal.", "next": "bridge_seal"},
			],
		},
		"bridge_seal": {
			"text": "The seal to the main island won't yield without the heart of the Shard Golem buried beneath the Hilltop Abbey—and other components we'll need to gather. You won't survive out there in a frayed linen wrap with a stick. Take this woven shirt, trousers, and boots, my spare iron, flasks, and this old prayer book—Conjure Light will keep the dark off your back.",
			"npc_anim": "offer",
			"hold_item": "spellbook_conjure_light",
			"voice_grunt": "offer",
			"choices": [
				{"label": "Take the shirt, trousers, boots, sword, potions, and Book of Conjure Light.", "next": "hand_over_book"},
				{"label": "Give me a moment first.", "next": "", "clear_hand": true},
			],
		},
		"hand_over_book": {
			"text": "Strap that blade on, read the book, and cast Conjure Light right here so I see the flame hold. Nothing's left on Wakeshore except monsters and storm—stay sharp, stranger.",
			"npc_anim": "hand_off",
			"hand_item": "spellbook_conjure_light",
			"action": "give_halvard_survival_kit",
			"set_event": "wakeshore_conjure_book_given",
			"voice_grunt": "yes",
			"clear_hand": true,
			"choices": [
				{"label": "I'll learn the spell—and find a way to get us both off this island.", "next": ""},
			],
		},
	}


# ---------------------------------------------------------------------------
# 6. SPATIAL RADIUS CULLING, DOOM 2D FOLIAGE LOD & ENTITY SLEEP/FREEZE WIRING
# ---------------------------------------------------------------------------

func _build_stream_optimizer(container: Node3D) -> void:
	var opt := WorldStreamOptimizer.new()
	opt.name = "WorldStreamOptimizer"
	container.add_child(opt)
	_stream_opt = opt

	var player := get_node_or_null("Player") as Node3D
	opt.setup(self, player, _world_env)

	# 1. Register Overworld vs Subterranean Sub-Zone roots (0 overworld draw calls / ticks indoors!)
	for ow_name: String in ["TerrainChunks", "OceanAndShallowRivers", "ReusableIslandBridges", "ReusableNatureLayers", "WakeshorePOIsAndProps"]:
		var ow := container.get_node_or_null(ow_name) as Node3D
		if ow != null:
			opt.register_overworld_root(ow)
	var ent_root := container.get_node_or_null("WakeshoreEntities") as Node3D
	if ent_root != null:
		var ow_ent := ent_root.get_node_or_null("OverworldEntities") as Node3D
		if ow_ent != null:
			opt.register_overworld_root(ow_ent)
		var cat_host := ent_root.get_node_or_null("WakeshoreCatacombsHost") as Node3D
		if cat_host != null:
			opt.register_subzone("catacombs", cat_host)
		var cel_host := ent_root.get_node_or_null("WakeshoreKeeperCellarHost") as Node3D
		if cel_host != null:
			opt.register_subzone("cellar", cel_host)
		var awk_host := ent_root.get_node_or_null("WakeshoreAwakeningHost") as Node3D
		if awk_host != null:
			opt.register_subzone("awakening", awk_host)

	# 2. Register Forest LOD, Grass Bubble & Terrain Chunks
	opt.set_forest_and_grass(_forest_lod, _grass_bubble, _lightning_bolt_plane)
	for tc: Dictionary in _terrain_chunk_meshes:
		opt.register_terrain_chunk(tc["mesh"] as MeshInstance3D, tc["center"] as Vector2, float(tc["half_x"]), float(tc["half_z"]))

	# 3. Register 12x8 Chunked Nature Scatter (including DOOM 2D Bushes & Ferns!)
	for ck: Vector2i in _nature_chunk_grid.keys():
		var rec: Dictionary = _nature_chunk_grid[ck]
		opt.register_nature_chunk(rec["node"] as Node3D, rec["center"] as Vector2, float(rec["half_x"]), float(rec["half_z"]), rec["groups"] as Dictionary, rec["sub_nodes"] as Dictionary)

	# 4. Register 12x8 Static Rock/Talus/Buttress/Timber Collider Bubble Cells
	var cw := (WORLD_MAX_X - WORLD_MIN_X) / float(NATURE_COLS_X)
	var cd := (WORLD_MAX_Z - WORLD_MIN_Z) / float(NATURE_COLS_Z)
	var col_cells: Array[Dictionary] = []
	for ck: Vector2i in _collider_cell_buckets.keys():
		col_cells.append({
			"center": Vector2(WORLD_MIN_X + (float(ck.x) + 0.5) * cw, WORLD_MIN_Z + (float(ck.y) + 0.5) * cd),
			"half_x": cw * 0.5 + 8.0,
			"half_z": cd * 0.5 + 8.0,
			"shapes": _collider_cell_buckets[ck],
			"enabled": true,
		})
	opt.register_collider_cells(col_cells)

	# 5. Register Bridges & Natural Horizon Sightlines using TRUE world-space XZ bounds
	#    (ModularRopeBridge & ModularStoneBridge anchor at start_pos and span +Z in local space,
	#    so child local positions are (0,0,0) — always measure world MeshInstance3D AABBs!)
	var bridges := container.get_node_or_null("ReusableIslandBridges") as Node3D
	if bridges != null:
		for br in bridges.get_children():
			if br is Node3D:
				var bn := br as Node3D
				var bb := _compute_group_bounds_xz(bn, 48.0)
				opt.register_poi_group(bn, bb["center"] as Vector2, maxf(float(bb["radius"]) + 24.0, 72.0), "building")
	var sightlines := container.get_node_or_null("ReusableNatureLayers/NaturalHorizonSightlines") as Node3D
	if sightlines != null:
		for sl in sightlines.get_children():
			if sl is Node3D:
				var sn := sl as Node3D
				var sb := _compute_group_bounds_xz(sn, 24.0)
				opt.register_poi_group(sn, sb["center"] as Vector2, maxf(float(sb["radius"]) + 16.0, 36.0), "building")

	# 6. Register All 16 POIs + Roadside & Wilderness Micro-Vignettes
	var poi_root := container.get_node_or_null("WakeshorePOIsAndProps") as Node3D
	if poi_root != null:
		for ch in poi_root.get_children():
			if not (ch is Node3D):
				continue
			var n3 := ch as Node3D
			if n3.name == "RoadsideVignettes" or n3.name == "WildernessDiscoveries" or n3.name == "IslandSafetyFences" or n3.name == "CrossroadsSignposts":
				for vch in n3.get_children():
					if vch is Node3D:
						var vn := vch as Node3D
						var vb := _compute_group_bounds_xz(vn, 12.0)
						opt.register_poi_group(vn, vb["center"] as Vector2, maxf(float(vb["radius"]) + 8.0, 16.0), "prop")
			else:
				var pb := _compute_group_bounds_xz(n3, 28.0)
				opt.register_poi_group(n3, pb["center"] as Vector2, maxf(float(pb["radius"]) + 14.0, 36.0), "building")

	# 7. Register Overworld Entities (Enemies + NPCs) & Interactables for Sleep / Freeze!
	if ent_root != null:
		var ow_ent := ent_root.get_node_or_null("OverworldEntities") as Node3D
		if ow_ent != null:
			for ch in ow_ent.get_children():
				if not (ch is Node3D):
					continue
				var c3 := ch as Node3D
				if c3.is_in_group("enemies") or c3 is EnemyBase:
					opt.register_entity(c3, "enemy")
				elif c3.is_in_group("npcs") or c3 is NPCBase:
					opt.register_entity(c3, "npc")
				elif c3 is UniversalItemPickup or c3 is LoreNotePickup or c3 is WorldStateObject or c3.is_in_group("interactable"):
					opt.register_overworld_interactable(c3)

	opt.finalize_and_apply()


static func _compute_group_bounds_xz(group_node: Node3D, fallback_radius: float = 24.0) -> Dictionary:
	# Compute true world-space XZ bounding center + half-diagonal across every MeshInstance3D
	# under group_node so prefabs anchored at one end (e.g. ModularRopeBridge / ModularStoneBridge)
	# never collapse to local (0, 0).
	var min_x := INF
	var min_z := INF
	var max_x := -INF
	var max_z := -INF
	var found_mesh := false

	var stack: Array[Node] = [group_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var xf := mi.global_transform
				for ci in range(8):
					var pt := xf * aabb.get_endpoint(ci)
					min_x = minf(min_x, pt.x)
					min_z = minf(min_z, pt.z)
					max_x = maxf(max_x, pt.x)
					max_z = maxf(max_z, pt.z)
				found_mesh = true
		for ch in cur.get_children():
			stack.append(ch)

	if found_mesh:
		var c := Vector2((min_x + max_x) * 0.5, (min_z + max_z) * 0.5)
		var r := Vector2(max_x - min_x, max_z - min_z).length() * 0.5
		return {"center": c, "radius": maxf(r, 4.0)}

	# Fallback for empty/non-mesh groups: average global_position of direct Node3D children
	var sum := Vector2.ZERO
	var cnt := 0
	for ch in group_node.get_children():
		if ch is Node3D:
			var gp := (ch as Node3D).global_position
			sum += Vector2(gp.x, gp.z)
			cnt += 1
	if cnt > 0:
		return {"center": sum / float(cnt), "radius": fallback_radius}
	var rp := group_node.global_position
	return {"center": Vector2(rp.x, rp.z), "radius": fallback_radius}
