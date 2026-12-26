@tool
extends Node3D

# ETERNAFALL — Chapter 1: YVES ISLES (Skyrim-Scale 640m x 580m Open-World Archipelago, Points 1 -> 8)
# Geographic & Visual Fusion:
#   - Scottish Hebrides / Highland sweeping mossy coastlines, natural beaches, granite outcrops & sheltered coves
#   - Towering coastal sea stacks, sentinel sea-arches & misty ocean horizon silhouettes
#   - Massive tilted storm-lashed western cliff mountain crowned by a colossal ruined Gothic Citadel
#   - Limgrave / Stormveil golden-ochre & storm-jade sky, golden autumn oaks & swaying 1-triangle moorland grass
#   - Organic diegetic world (zero arcade obstacle-gym corridors or floating tutorial billboards)
#   - Natural open-world boundaries (unscalable Highland mountains, storm-collapsed inland toll gate, deep surf tide)

@export var terrain_min_x: float = -280.0
@export var terrain_max_x: float = 360.0
@export var terrain_min_z: float = -300.0
@export var terrain_max_z: float = 280.0
@export var cell_size: float = 4.0
@export var tree_count: int = 340
@export var bush_count: int = 420
@export var rock_count: int = 240
@export var grass_count: int = 72000
@export var world_seed: int = 1337

const GENERATED_CONTAINER_NAME := "_GeneratedYvesIsles"
const SEA_LEVEL_Y: float = 0.0
const SEABED_Y: float = -14.0
const DUNGEON_FLOOR_Y: float = 18.0
const BRIDGE_KEY_ID: String = "yves_bridge_key"

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const HOUSE_SCENE: PackedScene = preload("res://scenes/props/dark_fantasy_house.tscn")
const BENCH_SCENE: PackedScene = preload("res://scenes/props/bench.tscn")
const LAMP_POST_SCENE: PackedScene = preload("res://scenes/props/lamp_post.tscn")

const CROUCH_TUNNEL_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_crouch_tunnel.tscn")
const SLIDING_GATE_SCENE: PackedScene = preload("res://scenes/modular/doors/door_sliding_gate.tscn")
const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_PEDESTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const BROADSWORD_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/weapon_broadsword_pickup.tscn")

const SKELETON_ENEMY_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_sparring_guard.tscn")
const SHARD_GOLEM_SCENE: PackedScene = preload("res://scenes/modular/entities/boss_shard_golem.tscn")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_story.tscn")
const NPC_AMBIENT_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_ambient.tscn")

const LOCKED_GATE_SCRIPT: Script = preload("res://scripts/world/interactable_locked_gate.gd")

@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var _sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D")

var _storm_rng := RandomNumberGenerator.new()
var _next_flash_timer: float = 5.5
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.56
var _base_sun_energy: float = 0.92
var _base_sun_color: Color = Color(0.96, 0.90, 0.72, 1.0)

var _floating_shards: Array[Node3D] = []
var _shard_base_ys: Array[float] = []
var _shard_phase: float = 0.0

var _boss_shortcut_gate: StaticBody3D = null
var _boss_shortcut_closed_y: float = 2.6
var _boss_shortcut_open: bool = false
var _bridge_key_beacon: Node3D = null
var _boss_defeated_handled: bool = false
var _chapter_complete_triggered: bool = false

var _last_dry_pos: Vector3 = Vector3(85.0, 12.6, 194.0)
var _tide_cooldown_ticks: int = 0


func _ready() -> void:
	_rebuild_world()
	_storm_rng.randomize()
	if _sun_light:
		_base_sun_energy = _sun_light.light_energy
		_base_sun_color = _sun_light.light_color
	if not Engine.is_editor_hint():
		call_deferred("_orient_opening_vista")


func _orient_opening_vista() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	_last_dry_pos = player.global_position
	var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw:
		# Aim NW (+36 deg) across Starter Islet moorland, sheltered bay, sea stacks & Main Yves Citadel Peak!
		cam_yaw.rotation.y = deg_to_rad(36.0)
	var vis := player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = atan2(-sin(deg_to_rad(36.0)), -cos(deg_to_rad(36.0)))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)
	_update_floating_shards(delta)
	_enforce_natural_sea_tide_boundary()
	if _boss_shortcut_open and _boss_shortcut_gate != null and is_instance_valid(_boss_shortcut_gate):
		var target_y := _boss_shortcut_closed_y + 5.2
		_boss_shortcut_gate.position.y = move_toward(_boss_shortcut_gate.position.y, target_y, 3.0 * delta)


func _enforce_natural_sea_tide_boundary() -> void:
	if _tide_cooldown_ticks > 0:
		_tide_cooldown_ticks -= 1
	var player := get_node_or_null("Player") as CharacterBody3D
	if player == null:
		return
	if player.is_on_floor() and player.global_position.y > SEA_LEVEL_Y + 0.65:
		_last_dry_pos = player.global_position
	elif player.global_position.y < SEA_LEVEL_Y - 1.35:
		# Natural ocean boundary: players can walk freely on beaches/shallow coves, but deep surf washes them ashore
		player.global_position = _last_dry_pos + Vector3(0.0, 0.35, 0.0)
		player.velocity = Vector3.ZERO
		if _tide_cooldown_ticks == 0 and player.has_signal("banner_requested"):
			_tide_cooldown_ticks = 90
			player.banner_requested.emit("THE STORM TIDE FORCES YOU BACK TO SHORE", Color(0.64, 0.86, 0.88), 75)


func _update_floating_shards(delta: float) -> void:
	if _floating_shards.is_empty():
		return
	_shard_phase += delta
	for i in range(_floating_shards.size()):
		var shard := _floating_shards[i]
		if shard == null or not is_instance_valid(shard):
			continue
		var base_y: float = _shard_base_ys[i]
		shard.position.y = base_y + sin(_shard_phase * 1.75 + float(i) * 1.15) * 0.24
		shard.rotation.y += delta * (0.42 if i % 2 == 0 else -0.36)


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
			_flash_duration = _storm_rng.randf_range(0.42, 0.72)
			_next_flash_timer = _storm_rng.randf_range(7.0, 15.0)
			var az := _storm_rng.randf_range(-2.3, 1.4)
			var el := _storm_rng.randf_range(0.24, 0.56)
			var ldir := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()
			sky_mat.set_shader_parameter("lightning_dir", ldir)
		return

	_flash_elapsed += delta
	var t := _flash_elapsed / _flash_duration
	var strength := 0.0
	if t >= 1.0:
		_flash_elapsed = -1.0
	else:
		var pulse_a := exp(-pow((t - 0.14) / 0.11, 2.0))
		var pulse_b := exp(-pow((t - 0.44) / 0.16, 2.0)) * 0.72
		strength = clampf(pulse_a + pulse_b, 0.0, 1.15)

	sky_mat.set_shader_parameter("lightning_strength", strength)
	if _sun_light:
		_sun_light.light_energy = _base_sun_energy + strength * 0.26
		_sun_light.light_color = _base_sun_color.lerp(Color(0.95, 1.0, 0.80, 1.0), clampf(strength * 0.45, 0.0, 0.5))


# ---------------------------------------------------------------------------
# SKYRIM-SCALE COASTAL TOPOGRAPHY (Scottish Hebrides Shores + Tilted Cliff Mountain)
# ---------------------------------------------------------------------------

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _seg_t(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return 0.0
	return clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)


static func _smooth_max(a: float, b: float, k: float = 0.18) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(a, b, h) + k * h * (1.0 - h)


static func _starter_islet_mask(x: float, z: float) -> float:
	# ~155m x 135m Scottish Highland islet with organic fingers, sheltered NE cove & NW bridgehead spit
	var p := Vector2(x, z)
	var rel := Vector2((x - 56.0) / 72.0, (z - 166.0) / 62.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.11 * sin(ang * 2.0 + 0.5) + 0.07 * cos(ang * 3.0 - 0.9) + 0.045 * sin(ang * 5.0 + 0.4)
	var m_core := 1.0 - smoothstep(0.58 + warp, 1.08 + warp, rel.length())

	# Natural rocky bridgehead spit tapering cleanly to (10, 102) without jutting under Bridge 1
	var m_spit := 1.0 - smoothstep(10.0, 21.0, Vector2(x - 16.0, z - 108.0).length())
	var m := maxf(m_core, m_spit)

	# Sheltered sandy cove cut on NE shore around (98, 128) & clean Bridge 1 sea channel cut
	var cove := 1.0 - smoothstep(14.0, 28.0, Vector2(x - 98.0, z - 128.0).length())
	var ch1_cut := 1.0 - smoothstep(4.0, 9.0, _seg_dist(p, Vector2(3.0, 95.0), Vector2(-17.0, 75.0)))
	return clampf(m * (1.0 - cove * 0.85) * (1.0 - ch1_cut), 0.0, 1.0)


static func _main_isle_mask(x: float, z: float) -> float:
	# ~310m x 270m Main Yves Isle: organic coastal bays + eastern chapel headland + massive western mountain + solid NE ridge
	var p := Vector2(x, z)
	var rel := Vector2((x + 92.0) / 138.0, (z + 52.0) / 120.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.09 * sin(ang * 2.0 - 0.8) + 0.07 * cos(ang * 3.0 + 0.6) + 0.04 * sin(ang * 5.0 - 0.3)
	var m_core := 1.0 - smoothstep(0.62 + warp, 1.08 + warp, rel.length())

	# SE Bridgehead Landing Peninsula ending cleanly at (-24, 68) + solid valley bridge into Hamlet
	var m_se := 1.0 - smoothstep(12.0, 24.0, Vector2(x + 28.0, z - 64.0).length())
	var m_se_road := 1.0 - smoothstep(18.0, 32.0, _seg_dist(p, Vector2(-24.0, 68.0), Vector2(-54.0, 34.0)))
	# Eastern Chapel Headland around (-14, 24)
	var m_chapel := 1.0 - smoothstep(20.0, 38.0, Vector2(x + 14.0, z - 24.0).length())
	# Massive NW Boss Mountain Crag around (-148, -118)
	var m_boss := 1.0 - smoothstep(38.0, 62.0, Vector2(x + 148.0, z + 118.0).length())
	# Continuous NE Highland Ridges connecting Point 4 & Point 6 Shortcut solidly to Point 7 (ZERO sea chasms!)
	var m_ridge_p4_p7 := 1.0 - smoothstep(22.0, 40.0, _seg_dist(p, Vector2(-32.0, -48.0), Vector2(30.0, -124.0)))
	var m_ridge_p6_p7 := 1.0 - smoothstep(18.0, 36.0, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(30.0, -124.0)))
	# NE Sacred Bridge Promontory ending cleanly behind Gatehouse (34, -124)
	var m_ne := 1.0 - smoothstep(12.0, 20.0, Vector2(x - 28.0, z + 124.0).length())

	var m := maxf(maxf(m_core, maxf(m_se, m_se_road)), maxf(maxf(m_chapel, m_boss), maxf(m_ne, maxf(m_ridge_p4_p7, m_ridge_p6_p7))))
	# Carve natural sheltered curving sea bays on east & south flanks + clean Bridge 1 & Bridge 2 ocean channels!
	var east_bay := 1.0 - smoothstep(16.0, 32.0, Vector2(x - 24.0, z + 26.0).length())
	var south_cove := 1.0 - smoothstep(16.0, 32.0, Vector2(x + 76.0, z - 74.0).length())
	var ch1_cut := 1.0 - smoothstep(4.0, 9.0, _seg_dist(p, Vector2(3.0, 95.0), Vector2(-17.0, 75.0)))
	var ch2_cut := smoothstep(37.0, 42.0, x) * (1.0 - smoothstep(18.0, 34.0, absf(z + 124.0)))
	return clampf(m * (1.0 - east_bay * 0.88) * (1.0 - south_cove * 0.82) * (1.0 - ch1_cut) * (1.0 - ch2_cut), 0.0, 1.0)


static func _mainland_coast_mask(x: float, z: float) -> float:
	# Continuous Eastern Continental Coastline (Hearthshore) spanning ALL Z in [-300, +280]!
	var coast_x := 142.0 + sin(z * 0.017) * 24.0 + cos(z * 0.041 + 0.9) * 11.0
	var bridge_pull := 1.0 - smoothstep(18.0, 48.0, absf(z + 124.0))
	coast_x = lerpf(coast_x, 122.0, bridge_pull * 0.88)
	var bay_d := Vector2((x - 144.0) / 34.0, (z + 168.0) / 30.0).length()
	var bay_cut := 1.0 - smoothstep(0.65, 1.15, bay_d)

	var m := smoothstep(coast_x - 16.0, coast_x + 12.0, x)
	# Keep Bridge 2 Strait cleanly deep ocean west of X = 122 so Great Bridge never clips terrain
	var ch2_cut := (1.0 - smoothstep(118.0, 123.0, x)) * (1.0 - smoothstep(18.0, 34.0, absf(z + 124.0)))
	return clampf(m * (1.0 - bay_cut * 0.95) * (1.0 - ch2_cut), 0.0, 1.0)


static func get_dungeon_excavation_mask(x: float, z: float) -> float:
	# Cleanly excavates terrain beneath Y = 18.0m dungeon floor slabs inside the western mountain!
	var p := Vector2(x, z)
	var d_h1 := _seg_dist(p, Vector2(-94.0, -48.0), Vector2(-114.0, -48.0))
	var d_h2 := _seg_dist(p, Vector2(-114.0, -48.0), Vector2(-114.0, -84.0))
	var d_h3 := _seg_dist(p, Vector2(-114.0, -84.0), Vector2(-148.0, -84.0))
	var d_entry := _seg_dist(p, Vector2(-148.0, -84.0), Vector2(-148.0, -98.0))
	var hall_d := minf(minf(d_h1, d_h2), minf(d_h3, d_entry))
	var m_halls := 1.0 - smoothstep(7.0, 12.0, hall_d)
	var m_rotunda := 1.0 - smoothstep(23.5, 30.0, p.distance_to(Vector2(-148.0, -118.0)))
	return maxf(m_halls, m_rotunda)


static func get_road_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 999.0
	# Point 1 Altar -> Point 2 Winding Moorland Trail -> Bridgehead A
	d = minf(d, _seg_dist(p, Vector2(80.0, 184.0), Vector2(56.0, 152.0)))
	d = minf(d, _seg_dist(p, Vector2(56.0, 152.0), Vector2(34.0, 126.0)))
	d = minf(d, _seg_dist(p, Vector2(34.0, 126.0), Vector2(10.0, 102.0)))
	# Point 3 Landing -> Hamlet Valley -> Chapel -> Colonnade -> Brazier Stairs
	d = minf(d, _seg_dist(p, Vector2(-24.0, 68.0), Vector2(-50.0, 38.0)))
	d = minf(d, _seg_dist(p, Vector2(-50.0, 38.0), Vector2(-44.0, 12.0)))
	d = minf(d, _seg_dist(p, Vector2(-50.0, 38.0), Vector2(-60.0, 34.0)))
	d = minf(d, _seg_dist(p, Vector2(-46.0, 26.0), Vector2(-20.0, 24.0)))
	d = minf(d, _seg_dist(p, Vector2(-44.0, 12.0), Vector2(-34.0, -16.0)))
	d = minf(d, _seg_dist(p, Vector2(-34.0, -16.0), Vector2(-32.0, -48.0)))
	# Point 4 Crossroads -> Point 5 Cliffside Dungeon Gatehouse
	d = minf(d, _seg_dist(p, Vector2(-32.0, -48.0), Vector2(-84.0, -48.0)))
	# Point 4 Crossroads -> Point 7 Coastal Cliff Ridge Road
	d = minf(d, _seg_dist(p, Vector2(-32.0, -48.0), Vector2(-4.0, -84.0)))
	d = minf(d, _seg_dist(p, Vector2(-4.0, -84.0), Vector2(18.0, -110.0)))
	d = minf(d, _seg_dist(p, Vector2(18.0, -110.0), Vector2(36.0, -124.0)))
	# Point 6 Boss Shortcut -> Point 7
	d = minf(d, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(-74.0, -122.0)))
	d = minf(d, _seg_dist(p, Vector2(-74.0, -122.0), Vector2(-14.0, -124.0)))
	d = minf(d, _seg_dist(p, Vector2(-14.0, -124.0), Vector2(34.0, -124.0)))
	# Point 8 Hearthshore Coastal Village Road, Harbor Road & Inland Toll Road
	d = minf(d, _seg_dist(p, Vector2(124.0, -124.0), Vector2(204.0, -124.0)))
	d = minf(d, _seg_dist(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0)))
	return d


static func is_in_cleared_playzone(x: float, z: float, extra_pad: float = 0.0) -> bool:
	var p := Vector2(x, z)
	if get_terrain_height(x, z) < 1.8:
		return true
	# Point 1 Awakening Altar hilltop sanctuary
	if p.distance_to(Vector2(80.0, 185.0)) < (15.0 + extra_pad):
		return true
	# Point 2 Ruined Watch-Post & Crouch Undercroft
	if _seg_dist(p, Vector2(54.0, 150.0), Vector2(10.0, 102.0)) < (6.5 + extra_pad):
		return true
	# Point 3 Landing, Cottage Plot, Ruined Cottages, Chapel, Colonnade & Stairs
	if p.distance_to(Vector2(-24.0, 68.0)) < (9.5 + extra_pad):
		return true
	if x >= (-73.0 - extra_pad) and x <= (-56.0 + extra_pad) and z >= (27.0 - extra_pad) and z <= (41.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-62.0, 48.0)) < (7.0 + extra_pad) or p.distance_to(Vector2(-54.0, 16.0)) < (7.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-16.0, 24.0)) < (11.0 + extra_pad):
		return true
	if _seg_dist(p, Vector2(-44.0, 12.0), Vector2(-32.0, -48.0)) < (7.0 + extra_pad):
		return true
	# Point 4 Hilltop Crossroads & Gatehouse Approach
	if p.distance_to(Vector2(-32.0, -48.0)) < (16.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-82.0, -48.0)) < (10.0 + extra_pad):
		return true
	# Point 5 Dungeon & Point 6 Boss Rotunda (keep trees/grass cleanly out of interiors & mountain citadel cap!)
	if get_dungeon_excavation_mask(x, z) > 0.03:
		return true
	# Point 7 Sacred Bridge Headland
	if p.distance_to(Vector2(34.0, -124.0)) < (12.0 + extra_pad):
		return true
	# Point 8 Hearthshore Village, Houses, Harbor Pier & Toll Gate
	if p.distance_to(Vector2(166.0, -124.0)) < (18.0 + extra_pad):
		return true
	if x >= (172.0 - extra_pad) and x <= (189.0 + extra_pad) and z >= (-118.0 - extra_pad) and z <= (-102.0 + extra_pad):
		return true
	if p.distance_to(Vector2(184.0, -138.0)) < (9.5 + extra_pad) or p.distance_to(Vector2(154.0, -108.0)) < (9.5 + extra_pad):
		return true
	if p.distance_to(Vector2(158.0, -148.0)) < (10.0 + extra_pad):
		return true
	if p.distance_to(Vector2(204.0, -124.0)) < (10.0 + extra_pad):
		return true
	return false


static func get_terrain_height(x: float, z: float) -> float:
	var m_a := _starter_islet_mask(x, z)
	var m_b := _main_isle_mask(x, z)
	var m_c := _mainland_coast_mask(x, z)
	var land_mask := maxf(maxf(m_a, m_b), m_c)

	if land_mask <= 0.001:
		return SEABED_Y

	var p := Vector2(x, z)
	# Rolling Highland hills & granite outcrop undulations (organic Scottish Hebrides relief!)
	var macro_hills := sin(x * 0.022 + 0.4) * cos(z * 0.020 - 0.3) * 3.8 + cos((x * 0.7 - z * 0.6) * 0.015) * 2.6
	var med_knolls := sin(x * 0.058 + 1.1) * sin(z * 0.054 - 0.7) * 1.45
	var micro_rock := sin(x * 0.14) * cos(z * 0.13) * 0.45
	var rolling := macro_hills + med_knolls + micro_rock

	var land_h := 4.0

	if m_a >= m_b and m_a >= m_c:
		# A. STARTER ISLET (Points 1 & 2): gentle coastal beaches rising to rolling mossy hills (Y = 1..16m)
		var south_hill := (1.0 - smoothstep(18.0, 58.0, p.distance_to(Vector2(80.0, 186.0)))) * 7.5
		var sw_bluff := smoothstep(45.0, 15.0, x) * smoothstep(150.0, 195.0, z) * 9.5
		land_h = maxf(0.4, 3.2 + rolling * 0.55 + south_hill + sw_bluff)

		# Smooth playable sculpting along Point 1 Altar (Y=12.0m) -> Point 2 Moorland Trail -> Bridgehead A (Y=6.0m)
		var f_p1 := 1.0 - smoothstep(13.0, 26.0, p.distance_to(Vector2(80.0, 186.0)))
		land_h = lerpf(land_h, 12.0, f_p1)

		var f_t1 := 1.0 - smoothstep(6.0, 16.0, _seg_dist(p, Vector2(80.0, 184.0), Vector2(56.0, 152.0)))
		land_h = lerpf(land_h, lerpf(12.0, 8.5, _seg_t(p, Vector2(80.0, 184.0), Vector2(56.0, 152.0))), f_t1)

		var f_t2 := 1.0 - smoothstep(6.0, 16.0, _seg_dist(p, Vector2(56.0, 152.0), Vector2(34.0, 126.0)))
		land_h = lerpf(land_h, lerpf(8.5, 7.0, _seg_t(p, Vector2(56.0, 152.0), Vector2(34.0, 126.0))), f_t2)

		var f_t3 := 1.0 - smoothstep(6.0, 15.0, _seg_dist(p, Vector2(34.0, 126.0), Vector2(20.0, 112.0)))
		land_h = lerpf(land_h, lerpf(7.0, 6.0, _seg_t(p, Vector2(34.0, 126.0), Vector2(20.0, 112.0))), f_t3)

		# Flat Y=6.0m terrace from Crouch Undercroft (20, 112) straight onto Bridgehead A (10, 102)
		var f_br_a := 1.0 - smoothstep(6.5, 14.0, _seg_dist(p, Vector2(20.0, 112.0), Vector2(10.0, 102.0)))
		land_h = lerpf(land_h, 6.0, f_br_a)

		# Natural Scottish gradual shoreline slope (NOT a boxy pancake cliff!)
		var shore_curve := smoothstep(0.02, 0.56, m_a)
		return lerpf(SEABED_Y, land_h, shore_curve)

	elif m_c >= m_b:
		# C. CONTINUOUS MAINLAND HEARTHSHORE COASTLINE (Point 8 + Unscalable Highland Mountain Boundary!)
		var inland_rise := smoothstep(188.0, 295.0, x) * 52.0
		var north_wall := smoothstep(-165.0, -240.0, z) * smoothstep(145.0, 210.0, x) * 44.0
		var south_wall := smoothstep(-85.0, -10.0, z) * smoothstep(145.0, 215.0, x) * 38.0
		var crag_noise := (absf(sin(x * 0.055) * cos(z * 0.050)) * 9.5) * smoothstep(195.0, 255.0, x)
		land_h = maxf(0.4, 5.2 + rolling * 0.65 + inland_rise + north_wall + south_wall + crag_noise)

		# Smooth coastal village & harbor bay slope
		var f_br_c := 1.0 - smoothstep(9.0, 20.0, p.distance_to(Vector2(124.0, -124.0)))
		land_h = lerpf(land_h, 9.0, f_br_c)

		var f_arr := 1.0 - smoothstep(8.0, 18.0, _seg_dist(p, Vector2(124.0, -124.0), Vector2(166.0, -124.0)))
		land_h = lerpf(land_h, lerpf(9.0, 6.5, _seg_t(p, Vector2(124.0, -124.0), Vector2(166.0, -124.0))), f_arr)

		var f_vil := 1.0 - smoothstep(22.0, 38.0, p.distance_to(Vector2(168.0, -124.0)))
		land_h = lerpf(land_h, 6.5, f_vil)

		# Smooth harbor road sloping down from village (6.5m) to wooden pier (2.2m)
		var f_harbor := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0)))
		land_h = lerpf(land_h, lerpf(6.5, 2.2, _seg_t(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0))), f_harbor)

		# Inland toll road flat approach to collapsed mountain pass at (204, -124)
		var f_toll := 1.0 - smoothstep(7.0, 16.0, _seg_dist(p, Vector2(166.0, -124.0), Vector2(206.0, -124.0)))
		land_h = lerpf(land_h, lerpf(6.5, 9.5, _seg_t(p, Vector2(166.0, -124.0), Vector2(206.0, -124.0))), f_toll)

		var shore_curve := smoothstep(0.02, 0.52, m_c)
		return lerpf(SEABED_Y, land_h, shore_curve)

	else:
		# B. MAIN YVES ISLE (Points 3..7): Sweeping Low Eastern Bays -> High Central Ridge -> Colossal Tilted Western Peak!
		# Base rolling coastal moorland sloping gently up from east/south to west/north (Image 4 silhouette!)
		var west_tilt := smoothstep(10.0, -195.0, x) * 34.0
		var mountain_massif := smoothstep(-70.0, -155.0, x) * (1.0 - smoothstep(55.0, 115.0, absf(z + 68.0))) * 18.0
		var crag_peaks := (absf(sin(x * 0.048) * cos(z * 0.044)) * 8.5) * smoothstep(-75.0, -145.0, x)
		var ridge_shoulder := smoothstep(10.0, -35.0, z) * smoothstep(-95.0, -18.0, x) * 10.5
		land_h = maxf(0.6, 5.8 + rolling * 0.72 + west_tilt + mountain_massif + crag_peaks + ridge_shoulder)

		# Point 3 SE Coastal Landing, Hamlet Meadow & Chapel Knoll
		var f_se := 1.0 - smoothstep(9.0, 20.0, p.distance_to(Vector2(-24.0, 68.0)))
		land_h = lerpf(land_h, 6.0, f_se)

		var f_p3_road := 1.0 - smoothstep(8.0, 20.0, _seg_dist(p, Vector2(-24.0, 68.0), Vector2(-50.0, 38.0)))
		land_h = lerpf(land_h, lerpf(6.0, 8.0, _seg_t(p, Vector2(-24.0, 68.0), Vector2(-50.0, 38.0))), f_p3_road)

		var f_hamlet := 1.0 - smoothstep(20.0, 38.0, p.distance_to(Vector2(-56.0, 32.0)))
		land_h = lerpf(land_h, 8.0, f_hamlet)

		var f_chapel := 1.0 - smoothstep(11.0, 24.0, p.distance_to(Vector2(-16.0, 24.0)))
		land_h = lerpf(land_h, 10.5, f_chapel)

		var f_chapel_rd := 1.0 - smoothstep(6.0, 15.0, _seg_dist(p, Vector2(-46.0, 26.0), Vector2(-16.0, 24.0)))
		land_h = lerpf(land_h, lerpf(8.0, 10.5, _seg_t(p, Vector2(-46.0, 26.0), Vector2(-16.0, 24.0))), f_chapel_rd)

		# Colonnade climbing gently from hamlet (8.0m) -> stair foot (-34, -16) at 15.0m
		var f_col := 1.0 - smoothstep(7.0, 18.0, _seg_dist(p, Vector2(-50.0, 32.0), Vector2(-34.0, -16.0)))
		land_h = lerpf(land_h, lerpf(8.0, 15.0, _seg_t(p, Vector2(-50.0, 32.0), Vector2(-34.0, -16.0))), f_col)

		# Point 4 Hilltop Crossroads & West Approach to Cliffside Gatehouse (Y=22.0m)
		var f_p4 := 1.0 - smoothstep(14.0, 26.0, p.distance_to(Vector2(-32.0, -48.0)))
		land_h = lerpf(land_h, 22.0, f_p4)

		# Grand Brazier Stairway ramp applied AFTER f_p4, depressed 0.45m cleanly beneath all 24 stone steps (ZERO clip!)
		var f_stairs := 1.0 - smoothstep(4.5, 11.0, _seg_dist(p, Vector2(-34.0, -16.0), Vector2(-32.0, -34.0)))
		land_h = lerpf(land_h, lerpf(14.55, 21.55, _seg_t(p, Vector2(-34.0, -16.0), Vector2(-32.0, -34.0))), f_stairs)

		var f_gh_rd := 1.0 - smoothstep(7.0, 16.0, _seg_dist(p, Vector2(-32.0, -48.0), Vector2(-83.0, -48.0)))
		land_h = lerpf(land_h, 22.0, f_gh_rd)

		# Point 4 -> Point 7 Coastal Cliff Ridge Road: (-32, -48) 22.0m -> (34, -124) 15.0m
		var f_r1 := 1.0 - smoothstep(7.0, 18.0, _seg_dist(p, Vector2(-32.0, -48.0), Vector2(-4.0, -84.0)))
		land_h = lerpf(land_h, lerpf(22.0, 18.5, _seg_t(p, Vector2(-32.0, -48.0), Vector2(-4.0, -84.0))), f_r1)
		var f_r2 := 1.0 - smoothstep(7.0, 18.0, _seg_dist(p, Vector2(-4.0, -84.0), Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, lerpf(18.5, 15.0, _seg_t(p, Vector2(-4.0, -84.0), Vector2(34.0, -124.0))), f_r2)

		# Point 6 Boss Shortcut Cliff Trail: (-124, -118) 18.0m -> (34, -124) 15.0m
		var f_sc := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, lerpf(18.0, 15.0, _seg_t(p, Vector2(-124.0, -118.0), Vector2(34.0, -124.0))), f_sc)

		# Point 7 Sacred Bridge Headland (Y=15.0m)
		var f_p7 := 1.0 - smoothstep(10.0, 22.0, p.distance_to(Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, 15.0, f_p7)

		# Excavate Point 5 Subterranean Crypt & Point 6 Boss Rotunda cleanly below Y=18.0m floor slabs!
		var d_mask := get_dungeon_excavation_mask(x, z)
		land_h = lerpf(land_h, DUNGEON_FLOOR_Y - 0.75, d_mask)

		# Smooth Gatehouse entry ramp drop: (-82, -48) 21.8m -> (-96, -48) 17.25m
		var f_ramp := 1.0 - smoothstep(5.5, 11.0, _seg_dist(p, Vector2(-82.0, -48.0), Vector2(-96.0, -48.0)))
		land_h = lerpf(land_h, lerpf(21.7, DUNGEON_FLOOR_Y - 0.75, _seg_t(p, Vector2(-82.0, -48.0), Vector2(-96.0, -48.0))), f_ramp)

		# Steep sheer drop on western mountain cliffs, gentler Scottish beach slopes on sheltered east/south shores!
		var steep_west := smoothstep(-60.0, -145.0, x)
		var shore_end := lerpf(0.56, 0.24, steep_west)
		var shore_curve := smoothstep(0.02, shore_end, m_b)
		return lerpf(SEABED_Y, land_h, shore_curve)


static func get_terrain_slope_y(x: float, z: float) -> float:
	var eps := 2.0
	var hx := get_terrain_height(x + eps, z) - get_terrain_height(x - eps, z)
	var hz := get_terrain_height(x, z + eps) - get_terrain_height(x, z - eps)
	var n := Vector3(-hx, 2.0 * eps, -hz).normalized()
	return n.y


# ---------------------------------------------------------------------------
# MASTER WORLD BUILDER
# ---------------------------------------------------------------------------

func _rebuild_world() -> void:
	_floating_shards.clear()
	_shard_base_ys.clear()
	_boss_shortcut_gate = null
	_bridge_key_beacon = null
	_boss_shortcut_open = false
	_boss_defeated_handled = false
	_chapter_complete_triggered = false

	var existing := get_node_or_null(GENERATED_CONTAINER_NAME)
	if existing:
		remove_child(existing)
		existing.queue_free()

	var container := Node3D.new()
	container.name = GENERATED_CONTAINER_NAME
	add_child(container)

	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed

	var mats := _create_palette_materials()

	_build_terrain_fast(container)
	_build_sea_water_and_stacks(container, rng, mats)
	_build_point1_awakening_altar(container, rng, mats)
	_build_point2_ruined_watchpost(container, rng, mats)
	_build_bridge_2_to_3(container, mats)
	_build_point3_ruined_hamlet(container, rng, mats)
	_build_point4_hilltop_and_npc(container, mats)
	_build_point5_dungeon(container, mats)
	_build_point6_boss_rotunda(container, rng, mats)
	_build_point7_sacred_bridge(container, mats)
	_build_point8_hearthshore_coast(container, rng, mats)
	_build_horizon_landmarks(container, mats)
	_build_trees(container, rng)
	_build_bushes(container, rng)
	_build_rocks_and_outcrops(container, rng, mats)
	_build_grass_and_wildflowers(container, rng)


func _create_palette_materials() -> Dictionary:
	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(1.0, 0.66, 0.24)

	var shard_cyan_mat := StandardMaterial3D.new()
	shard_cyan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_cyan_mat.albedo_color = Color(0.42, 0.96, 0.80)

	var shard_gold_mat := StandardMaterial3D.new()
	shard_gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_gold_mat.albedo_color = Color(0.96, 0.88, 0.44)

	var ward_seal_mat := StandardMaterial3D.new()
	ward_seal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ward_seal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ward_seal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ward_seal_mat.albedo_color = Color(0.98, 0.82, 0.32, 0.58)

	return {
		"stone_light": PsxTexturePalette.make_psx_material(Color(1.76, 1.70, 1.54), "psx_cracked_ashlar", 0.34),
		"stone_dark": PsxTexturePalette.make_psx_material(Color(1.26, 1.32, 1.35), "psx_slate_bricks", 0.34),
		"stone_moss": PsxTexturePalette.make_psx_material(Color(1.46, 1.52, 1.38), "psx_mossy_teal_bricks", 0.36),
		"stone_parapet": PsxTexturePalette.make_psx_material(Color(1.56, 1.52, 1.34), "psx_mossy_ashlar", 0.36),
		"cliff_rock": PsxTexturePalette.make_psx_material(Color(0.84, 0.88, 0.90), "bedrock", 0.28),
		"granite_pale": PsxTexturePalette.make_psx_material(Color(1.06, 1.08, 1.04), "bedrock", 0.34),
		"cobble": PsxTexturePalette.make_psx_material(Color(1.62, 1.56, 1.40), "psx_mossy_cobble", 0.52),
		"flagstone": PsxTexturePalette.make_psx_material(Color(1.22, 1.24, 1.12), "psx_mossy_flagstone", 0.48),
		"stair_stone": PsxTexturePalette.make_psx_material(Color(0.76, 0.78, 0.74), "psx_stair_stone", 0.48),
		"dungeon_wall": PsxTexturePalette.make_psx_material(Color(1.16, 1.20, 1.24), "psx_slate_bricks", 0.36),
		"dungeon_floor": PsxTexturePalette.make_psx_material(Color(1.35, 1.34, 1.28), "psx_mossy_cobble", 0.46),
		"gothic_frieze": PsxTexturePalette.make_psx_material(Color(2.20, 2.12, 1.92), "psx_gothic_frieze", 0.42),
		"crypt_skull": PsxTexturePalette.make_psx_prop_material(Color(1.85, 1.78, 1.62), "psx_crypt_skull"),
		"crypt_chevron": PsxTexturePalette.make_psx_material(Color(1.90, 1.84, 1.72), "psx_crypt_chevron", 0.48),
		"diamond_grate": PsxTexturePalette.make_psx_prop_material(Color(1.55, 1.56, 1.58), "psx_diamond_grate"),
		"rust_grate": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.38, 1.32), "psx_rust_grate"),
		"iron_door": PsxTexturePalette.make_psx_prop_material(Color(1.50, 1.50, 1.52), "psx_iron_door"),
		"prison_bars": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.48, 1.52), "psx_prison_bars"),
		"blood_wall": PsxTexturePalette.make_psx_prop_material(Color(1.55, 1.38, 1.32), "psx_blood_wall"),
		"wood_dark": PsxTexturePalette.make_psx_material(Color(1.10, 1.02, 0.90), "psx_dirty_wood", 0.58),
		"wood_planks": PsxTexturePalette.make_psx_material(Color(1.14, 1.06, 0.94), "psx_medieval_planks", 0.54),
		"wood_bark": PsxTexturePalette.make_psx_uv_material(Color(1.04, 0.96, 0.86), "wood", Vector2(2.0, 2.6)),
		"wood_dungeon": PsxTexturePalette.make_psx_material(Color(1.25, 1.15, 1.05), "psx_dark_planks", 0.56),
		"plaster": PsxTexturePalette.make_psx_material(Color(1.18, 1.12, 1.00), "psx_cracked_plaster", 0.45),
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.74, 0.78, 0.82), "roof", 0.52),
		"iron": PsxTexturePalette.make_psx_material(Color(1.42, 1.46, 1.52), "psx_riveted_iron", 0.82),
		"crate": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "crate_medieval"),
		"barrel": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "barrel_medieval"),
		"gate_portcullis": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "gate_portcullis"),
		"ember": ember_mat,
		"shard_cyan": shard_cyan_mat,
		"shard_gold": shard_gold_mat,
		"ward_seal": ward_seal_mat,
	}


# ---------------------------------------------------------------------------
# FAST PACKED-ARRAY 640m x 580m FACETED PSX TERRAIN
# ---------------------------------------------------------------------------

func _build_terrain_fast(parent: Node3D) -> void:
	var cols_x := int((terrain_max_x - terrain_min_x) / cell_size)
	var cols_z := int((terrain_max_z - terrain_min_z) / cell_size)
	var vx_count := cols_x + 1
	var vz_count := cols_z + 1
	var grid_n := vx_count * vz_count

	# 1. Precompute height grid once
	var heights := PackedFloat32Array()
	heights.resize(grid_n)
	for gz in range(vz_count):
		var wz := terrain_min_z + float(gz) * cell_size
		var row_off := gz * vx_count
		for gx in range(vx_count):
			var wx := terrain_min_x + float(gx) * cell_size
			heights[row_off + gx] = get_terrain_height(wx, wz)

	# 2. Precompute smooth per-vertex normals AND per-vertex 4-layer splat weights + baked crevice AO!
	#    (Eliminates harsh per-triangle sawtooth seams — GPU smoothly interpolates Stone -> Grass -> Dirt -> Cobble!)
	var v_normals := PackedVector3Array()
	var v_colors := PackedColorArray()
	v_normals.resize(grid_n)
	v_colors.resize(grid_n)
	var two_cell := cell_size * 2.0
	for gz in range(vz_count):
		var wz := terrain_min_z + float(gz) * cell_size
		var gz_m := maxi(0, gz - 1)
		var gz_p := mini(vz_count - 1, gz + 1)
		var row_off := gz * vx_count
		for gx in range(vx_count):
			var wx := terrain_min_x + float(gx) * cell_size
			var gx_m := maxi(0, gx - 1)
			var gx_p := mini(vx_count - 1, gx + 1)
			var h_c := heights[row_off + gx]
			var h_l := heights[row_off + gx_m]
			var h_r := heights[row_off + gx_p]
			var h_u := heights[gz_m * vx_count + gx]
			var h_d := heights[gz_p * vx_count + gx]
			var n := Vector3(h_l - h_r, two_cell, h_u - h_d).normalized()
			var avg_nb := (h_l + h_r + h_u + h_d) * 0.25
			var concavity := avg_nb - h_c # > 0 in valleys/cliff-foots/crevices, < 0 on exposed ridges
			v_normals[row_off + gx] = n
			v_colors[row_off + gx] = _sample_terrain_layers(Vector3(wx, h_c, wz), n, concavity)

	# 3. Assemble indexed triangles using true per-vertex normals & 4-layer colors
	var tri_count := cols_x * cols_z * 2
	var vert_count := tri_count * 3
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(vert_count)
	normals.resize(vert_count)
	colors.resize(vert_count)

	var vi := 0
	for gz in range(cols_z):
		var z0 := terrain_min_z + float(gz) * cell_size
		var z1 := z0 + cell_size
		var r0 := gz * vx_count
		var r1 := (gz + 1) * vx_count
		for gx in range(cols_x):
			var x0 := terrain_min_x + float(gx) * cell_size
			var x1 := x0 + cell_size
			var i00 := r0 + gx
			var i10 := r0 + gx + 1
			var i01 := r1 + gx
			var i11 := r1 + gx + 1

			var p00 := Vector3(x0, heights[i00], z0)
			var p10 := Vector3(x1, heights[i10], z0)
			var p01 := Vector3(x0, heights[i01], z1)
			var p11 := Vector3(x1, heights[i11], z1)

			# Triangle 1: p00, p10, p11
			verts[vi] = p00
			verts[vi + 1] = p10
			verts[vi + 2] = p11
			normals[vi] = v_normals[i00]
			normals[vi + 1] = v_normals[i10]
			normals[vi + 2] = v_normals[i11]
			colors[vi] = v_colors[i00]
			colors[vi + 1] = v_colors[i10]
			colors[vi + 2] = v_colors[i11]
			vi += 3

			# Triangle 2: p00, p11, p01
			verts[vi] = p00
			verts[vi + 1] = p11
			verts[vi + 2] = p01
			normals[vi] = v_normals[i00]
			normals[vi + 1] = v_normals[i11]
			normals[vi + 2] = v_normals[i01]
			colors[vi] = v_colors[i00]
			colors[vi + 1] = v_colors[i11]
			colors[vi + 2] = v_colors[i01]
			vi += 3

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# True 4-Layer Geological Stack: Base Slate Rock -> Mossy Grass -> Damp Earth/Clay -> Weathered Cobble Pavement
	mesh.surface_set_material(0, PsxTexturePalette.make_terrain_splat_material(
		"grass",
		"dirt",
		"bedrock",
		Color(0.86, 0.90, 0.60),
		Color(0.98, 0.88, 0.72),
		Color(0.84, 0.88, 0.90),
		"psx_mossy_cobble",
		Color(1.66, 1.60, 1.44),
		0.26 # 128x128 PS1 ground textures -> ~3.8m tile (~33 texels/m, matches 360p screen density)
	))

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	parent.add_child(body)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "TerrainMesh"
	mesh_inst.mesh = mesh
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh_inst)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = mesh.create_trimesh_shape()
	body.add_child(col_shape)


func _sample_terrain_layers(pos: Vector3, normal: Vector3, concavity: float) -> Color:
	# Encodes per-vertex 4-layer stack for psx_terrain_splat.gdshader:
	#   Layer 0 (Base): Slate Bedrock / Cliff Stone (always underneath)
	#   G (Layer 1): Mossy Highland Grass over Stone
	#   R (Layer 2): Damp Dirt / Clay / Sandy Beach Verge over Grass & Stone
	#   A (Layer 3): Weathered Cobblestone Road / Plaza Pavement over Dirt & Grass
	#   B (AO)     : Baked per-vertex crevice / cliff-foot / wet-shoreline depth shading!
	var road_d := get_road_distance(pos.x, pos.z)
	var p := Vector2(pos.x, pos.z)

	# 1. Layer 1 — Mossy Grass over Base Stone (tapers cleanly off steep rock, granite outcrops, high peaks & surf)
	var flat_enough := smoothstep(0.76, 0.93, normal.y)
	var above_shore := smoothstep(0.6, 2.8, pos.y)
	var below_peak := 1.0 - smoothstep(25.0, 38.0, pos.y)
	var granite_n := sin(pos.x * 0.082) * cos(pos.z * 0.074) + 0.45 * sin((pos.x + pos.z) * 0.042)
	var outcrop_clear := 1.0 - smoothstep(0.72, 1.12, granite_n) * 0.92
	var grass_w := clampf(flat_enough * above_shore * below_peak * outcrop_clear, 0.0, 1.0)

	# 2. Layer 2 — Damp Dirt / Clay / Coastal Sand over Grass & Stone
	var road_dirt := 1.0 - smoothstep(2.0, 6.6, road_d)
	var beach_sand := (1.0 - smoothstep(0.0, 2.5, absf(pos.y - 0.65))) * smoothstep(0.80, 0.94, normal.y)
	var hamlet_earth := (1.0 - smoothstep(10.0, 22.0, p.distance_to(Vector2(-54.0, 34.0)))) * 0.62
	var village_earth := (1.0 - smoothstep(14.0, 26.0, p.distance_to(Vector2(166.0, -124.0)))) * 0.72
	var dirt_w := clampf(maxf(maxf(road_dirt, beach_sand * 0.92), maxf(hamlet_earth, village_earth)), 0.0, 1.0)

	# 3. Layer 3 — Weathered Cobblestone Pavement nestled inside the center of roads, plazas & altar terraces
	var road_pave := (1.0 - smoothstep(1.3, 3.6, road_d)) * 0.88
	var plaza_p4 := (1.0 - smoothstep(6.0, 14.0, p.distance_to(Vector2(-32.0, -48.0)))) * 0.85
	var plaza_p8 := (1.0 - smoothstep(8.0, 17.0, p.distance_to(Vector2(166.0, -124.0)))) * 0.85
	var altar_p1 := (1.0 - smoothstep(5.5, 11.5, p.distance_to(Vector2(80.0, 184.0)))) * 0.82
	var pave_w := clampf(maxf(maxf(road_pave, plaza_p4), maxf(plaza_p8, altar_p1)), 0.0, 1.0)

	# 4. Baked Per-Vertex AO / Crevice Shadow & Wet Coastal Shoreline Darkening (Tomb Raider Image 1 + Image 2!)
	var ao := clampf(1.0 - concavity * 0.14, 0.60, 1.06)
	var wet_shore := 1.0 - smoothstep(-0.8, 1.9, pos.y)
	ao *= lerpf(1.0, 0.70, wet_shore)
	# Subtle grounded darkening along damp road/grass shoulder transitions
	ao *= lerpf(1.0, 0.90, clampf(road_dirt * (1.0 - road_pave), 0.0, 1.0))

	return Color(dirt_w, grass_w, ao, pave_w)


# ---------------------------------------------------------------------------
# VAST OCEAN, SEA STACKS, SENTINEL ARCHES & COASTAL MIST (Images 1, 2 & 3!)
# ---------------------------------------------------------------------------

func _build_sea_water_and_stacks(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "CoastalSeaAndStacks"
	parent.add_child(root)

	# Vast misty dark-jade Atlantic/North-Sea ocean surface stretching to the distant horizon
	var sea_mat := StandardMaterial3D.new()
	sea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sea_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea_mat.albedo_color = Color(0.14, 0.26, 0.27, 0.86)
	sea_mat.roughness = 1.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(1400.0, 1400.0)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	var water_mi := MeshInstance3D.new()
	water_mi.name = "SeaSurface"
	water_mi.mesh = plane
	water_mi.material_override = sea_mat
	water_mi.position = Vector3(30.0, SEA_LEVEL_Y, -10.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)

	# Dramatic Berk / Dark-Fantasy Jagged Sea Stacks rising out of the straits & horizon (Images 2 & 3!)
	var stacks := [
		# Flanking Strait 2->3 so crossing the first bridge feels epic!
		{"p": Vector3(-30.0, 0.0, 108.0), "r": 7.5, "h": 34.0, "tilt": Vector3(0.08, 0.4, -0.14)},
		{"p": Vector3(24.0, 0.0, 62.0), "r": 5.5, "h": 24.0, "tilt": Vector3(-0.06, 1.2, 0.12)},
		{"p": Vector3(54.0, 0.0, 82.0), "r": 9.0, "h": 38.0, "tilt": Vector3(0.05, 0.2, 0.10)},
		# Monumental Twin Sea Sentinels flanking Great Bridge Strait 7->8 (Image 2 homage!)
		{"p": Vector3(72.0, 0.0, -90.0), "r": 9.5, "h": 46.0, "tilt": Vector3(-0.06, 0.8, 0.10)},
		{"p": Vector3(88.0, 0.0, -158.0), "r": 10.5, "h": 52.0, "tilt": Vector3(0.08, -0.5, -0.12)},
		# Western & Southern wave-lashed sea needles framing Main Yves Peak (Images 3 & 4!)
		{"p": Vector3(-242.0, 0.0, -78.0), "r": 12.0, "h": 58.0, "tilt": Vector3(0.10, 0.3, 0.16)},
		{"p": Vector3(-226.0, 0.0, -162.0), "r": 10.0, "h": 44.0, "tilt": Vector3(-0.08, 1.1, 0.12)},
		{"p": Vector3(-164.0, 0.0, 84.0), "r": 11.0, "h": 42.0, "tilt": Vector3(0.06, -0.4, -0.10)},
		{"p": Vector3(-68.0, 0.0, 178.0), "r": 13.0, "h": 48.0, "tilt": Vector3(-0.07, 0.6, 0.14)},
		{"p": Vector3(114.0, 0.0, 232.0), "r": 11.0, "h": 36.0, "tilt": Vector3(0.04, 1.5, -0.12)},
		# Distant northern rocky skerries & spires
		{"p": Vector3(-84.0, 0.0, -214.0), "r": 14.0, "h": 48.0, "tilt": Vector3(0.06, 0.9, -0.11)},
		{"p": Vector3(12.0, 0.0, -206.0), "r": 9.0, "h": 34.0, "tilt": Vector3(-0.05, -0.7, 0.09)},
		{"p": Vector3(106.0, 0.0, -222.0), "r": 11.5, "h": 40.0, "tilt": Vector3(0.08, 0.2, 0.08)},
	]
	for st in stacks:
		_build_jagged_sea_stack(root, st["p"], float(st["r"]), float(st["h"]), st["tilt"], mats["cliff_rock"], rng)

	# Natural Giant Sea-Arch Stack in the outer bay (Image 2 left silhouette!) at (56, 0, -24)
	var arch_stack := Node3D.new()
	arch_stack.name = "BaySeaArchStack"
	arch_stack.position = Vector3(58.0, SEA_LEVEL_Y, -24.0)
	arch_stack.rotation.y = deg_to_rad(24.0)
	root.add_child(arch_stack)
	_add_static_box(arch_stack, Vector3(-8.5, 16.0, 0.0), Vector3(7.5, 42.0, 9.0), mats["cliff_rock"], Vector3(0.04, 0.0, -0.10))
	_add_static_box(arch_stack, Vector3(8.5, 11.0, 0.0), Vector3(6.5, 32.0, 8.0), mats["cliff_rock"], Vector3(-0.03, 0.0, 0.12))
	_add_static_box(arch_stack, Vector3(-1.5, 29.0, 0.0), Vector3(22.0, 7.5, 8.5), mats["cliff_rock"], Vector3(0.0, 0.0, -0.18))
	# Spire fin crowning the sea arch
	_add_static_cylinder(arch_stack, Vector3(-7.5, 44.0, 0.0), 0.6, 5.2, 22.0, 6, mats["cliff_rock"])

	# Low drifting coastal sea-mist ribbons across the straits & harbor bay
	for mp in [
		Vector3(-7.0, 2.2, 85.0),
		Vector3(68.0, 2.6, -124.0),
		Vector3(96.0, 2.6, -124.0),
		Vector3(24.0, 2.4, -22.0),
		Vector3(144.0, 2.0, -166.0),
		Vector3(-190.0, 3.0, -90.0),
	]:
		var mist := PsxMistCard.new()
		mist.mist_color = Color(0.62, 0.66, 0.54, 1.0)
		mist.mist_alpha = 0.20
		mist.card_size = Vector2(36.0, 7.5)
		mist.layer_count = 2
		mist.drift_speed = 0.008
		mist.position = mp
		root.add_child(mist)


func _build_jagged_sea_stack(parent: Node3D, pos: Vector3, rad: float, height: float, tilt: Vector3, mat: Material, rng: RandomNumberGenerator) -> void:
	var stack := Node3D.new()
	stack.position = pos + Vector3(0.0, -8.0, 0.0)
	stack.rotation = tilt
	parent.add_child(stack)
	# Tapered jagged primary rock spire + flanking shoulder crags
	_add_static_cylinder(stack, Vector3(0.0, height * 0.5, 0.0), rad * 0.16, rad, height + 10.0, 6, mat)
	_add_static_cylinder(stack, Vector3(rad * 0.62, height * 0.28, rad * 0.25), rad * 0.20, rad * 0.65, height * 0.62 + 8.0, 5, mat)
	_add_static_cylinder(stack, Vector3(-rad * 0.55, height * 0.22, -rad * 0.35), rad * 0.24, rad * 0.58, height * 0.48 + 8.0, 5, mat)
	if rng.randf() < 0.5:
		_add_mesh_box(stack, Vector3(0.0, height * 0.72, 0.0), Vector3(rad * 0.7, height * 0.28, rad * 0.6), mat, Vector3(0.18, rng.randf_range(0.0, TAU), -0.14))


func _build_road_flagstones(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "RoadFlagstones"
	parent.add_child(root)

	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.45, 0.16, 1.15)

	var segments := [
		[Vector2(76.0, 178.0), Vector2(56.0, 152.0)],
		[Vector2(56.0, 152.0), Vector2(34.0, 126.0)],
		[Vector2(34.0, 126.0), Vector2(12.0, 104.0)],
		[Vector2(-24.0, 66.0), Vector2(-50.0, 38.0)],
		[Vector2(-50.0, 38.0), Vector2(-44.0, 12.0)],
		[Vector2(-46.0, 26.0), Vector2(-20.0, 24.0)],
		[Vector2(-44.0, 12.0), Vector2(-34.0, -14.0)],
		[Vector2(-32.0, -36.0), Vector2(-32.0, -48.0)],
		[Vector2(-36.0, -48.0), Vector2(-80.0, -48.0)],
		[Vector2(-28.0, -52.0), Vector2(-4.0, -84.0)],
		[Vector2(-4.0, -84.0), Vector2(32.0, -122.0)],
		[Vector2(-120.0, -118.0), Vector2(-50.0, -122.0)],
		[Vector2(-50.0, -122.0), Vector2(30.0, -124.0)],
		[Vector2(126.0, -124.0), Vector2(200.0, -124.0)],
		[Vector2(162.0, -124.0), Vector2(158.0, -146.0)],
	]
	var idx := 0
	for seg in segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var dist := a.distance_to(b)
		var steps := maxi(3, int(dist / 3.4))
		for s in range(steps + 1):
			var t := float(s) / float(steps)
			var pos2 := a.lerp(b, t) + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			var ry := get_terrain_height(pos2.x, pos2.y)
			if ry < 1.0:
				continue
			var slab := MeshInstance3D.new()
			slab.mesh = slab_mesh
			slab.material_override = mats["cobble"] if (idx % 2 == 0) else mats["flagstone"]
			slab.position = Vector3(pos2.x, ry - 0.03, pos2.y)
			slab.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.0, TAU), rng.randf_range(-0.06, 0.06))
			slab.scale = Vector3(rng.randf_range(0.75, 1.35), 1.0, rng.randf_range(0.75, 1.35))
			root.add_child(slab)
			idx += 1


# ---------------------------------------------------------------------------
# POINT 1 — MYSTICAL WITHER STORM AWAKENING ALTAR (Starter Islet South Hill)
# ---------------------------------------------------------------------------

func _build_point1_awakening_altar(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point1_AwakeningAltar"
	var center := Vector3(80.0, get_terrain_height(80.0, 184.0), 184.0)
	zone.position = center
	parent.add_child(zone)

	# Ancient sunken stepped stone summoning dais embedded naturally in the hilltop granite
	_add_static_cylinder(zone, Vector3(0.0, 0.14, 0.0), 5.6, 6.2, 0.44, 12, mats["stone_dark"])
	_add_static_cylinder(zone, Vector3(0.0, 0.36, 0.0), 4.0, 4.3, 0.20, 12, mats["flagstone"])
	_add_static_box(zone, Vector3(0.0, 0.78, -2.0), Vector3(2.4, 0.80, 1.25), mats["stone_light"])
	_add_mesh_box(zone, Vector3(0.0, 0.82, -1.34), Vector3(1.8, 0.66, 0.08), mats["gothic_frieze"])

	# Shattered glowing Withershard crystal formations erupting from cracked flagstones
	var shard_clusters := [
		{"pos": Vector3(-3.0, 0.42, -2.4), "h": 2.0, "r": 0.28, "tilt": Vector3(0.24, 0.5, 0.28), "gold": false},
		{"pos": Vector3(-3.6, 0.32, -1.5), "h": 1.25, "r": 0.18, "tilt": Vector3(-0.18, 1.1, 0.35), "gold": true},
		{"pos": Vector3(3.1, 0.45, -2.2), "h": 2.2, "r": 0.30, "tilt": Vector3(0.22, -0.4, -0.32), "gold": false},
		{"pos": Vector3(3.7, 0.30, -1.0), "h": 1.1, "r": 0.17, "tilt": Vector3(0.32, 0.8, -0.22), "gold": false},
		{"pos": Vector3(-4.2, 0.36, 1.9), "h": 1.6, "r": 0.22, "tilt": Vector3(-0.26, 0.2, 0.30), "gold": true},
		{"pos": Vector3(4.1, 0.38, 2.0), "h": 1.75, "r": 0.24, "tilt": Vector3(-0.20, -0.9, -0.26), "gold": false},
		{"pos": Vector3(0.0, 1.32, -2.0), "h": 1.35, "r": 0.22, "tilt": Vector3(0.10, 0.3, -0.14), "gold": false},
	]
	for sc in shard_clusters:
		_add_crystal_shard(zone, sc["pos"], float(sc["r"]), float(sc["h"]), sc["tilt"], mats["shard_gold"] if bool(sc["gold"]) else mats["shard_cyan"])

	# Hovering fractured Withershards gently drifting in the Wither Storm draft
	var float_spots := [
		Vector3(-1.6, 2.7, -2.0),
		Vector3(1.7, 3.2, -1.9),
		Vector3(0.1, 4.0, -2.8),
		Vector3(-2.8, 2.4, 0.8),
		Vector3(2.6, 2.6, 1.0),
	]
	for i in range(float_spots.size()):
		var fpos: Vector3 = float_spots[i]
		var holder := Node3D.new()
		holder.position = fpos
		zone.add_child(holder)
		var sh_mat: Material = mats["shard_gold"] if (i == 2) else mats["shard_cyan"]
		_add_crystal_shard(holder, Vector3.ZERO, 0.16, 0.82 + float(i % 3) * 0.18, Vector3(0.28, float(i), -0.22), sh_mat)
		_floating_shards.append(holder)
		_shard_base_ys.append(fpos.y)

	# 6 weathered broken standing-stone monoliths ringing the hilltop (leaving NW First-Step Vista wide open!)
	var obelisk_angles := [0.15, 0.85, 1.65, 2.55, 3.30, 5.15]
	for oi in range(obelisk_angles.size()):
		var ang: float = obelisk_angles[oi]
		var ox := cos(ang) * 9.2
		var oz := sin(ang) * 9.2
		var oh := rng.randf_range(3.8, 7.2)
		_add_static_box(zone, Vector3(ox, oh * 0.5 - 0.3, oz), Vector3(1.3, oh, 1.3), mats["stone_dark"], Vector3(rng.randf_range(-0.08, 0.08), -ang, rng.randf_range(-0.10, 0.10)))
		if oi % 2 == 0:
			_add_crystal_shard(zone, Vector3(ox, oh - 0.3, oz), 0.16, 0.78, Vector3(0.15, ang, 0.12), mats["shard_cyan"])

	# Surreal overhead Wither Storm god-ray & swirling mystical ground mist
	var altar_beam := PsxLightShaft.new()
	altar_beam.name = "AwakeningStormShaft"
	altar_beam.shaft_shape = "cone"
	altar_beam.light_color = Color(0.62, 0.96, 0.76, 1.0)
	altar_beam.beam_alpha = 0.20
	altar_beam.length = 22.0
	altar_beam.top_size = Vector2(2.2, 2.2)
	altar_beam.bottom_size = Vector2(9.6, 9.6)
	altar_beam.radial_segments = 6
	altar_beam.mote_count = 16
	altar_beam.position = Vector3(-0.8, 21.0, -2.0)
	altar_beam.rotation = Vector3(-0.14, 0.0, -0.10)
	zone.add_child(altar_beam)

	var altar_mist := PsxMistCard.new()
	altar_mist.name = "AltarStormMist"
	altar_mist.mist_color = Color(0.56, 0.84, 0.70, 1.0)
	altar_mist.mist_alpha = 0.22
	altar_mist.card_size = Vector2(18.0, 3.2)
	altar_mist.layer_count = 3
	altar_mist.drift_speed = 0.020
	altar_mist.position = Vector3(0.0, 0.2, -1.0)
	zone.add_child(altar_mist)

	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(0.0, 2.8, -1.8)
	altar_light.light_color = Color(0.48, 0.94, 0.76)
	altar_light.light_energy = 2.8
	altar_light.omni_range = 15.0
	zone.add_child(altar_light)

	# First Soul Shrine beside the sanctuary edge
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point1_SoulShrine"
	shrine.position = Vector3(7.2, 0.0, -3.5)
	shrine.rotation.y = deg_to_rad(-115.0)
	zone.add_child(shrine)

	# Rusted Broadsword wedged into an ancient roadside cairn
	_add_static_box(zone, Vector3(-5.8, 0.28, -4.4), Vector3(1.2, 0.56, 1.2), mats["stone_parapet"])
	if not Engine.is_editor_hint():
		var sword := BROADSWORD_PICKUP_SCENE.instantiate()
		sword.name = "StarterBroadsword"
		sword.position = Vector3(-5.8, 0.56, -4.4)
		zone.add_child(sword)


# ---------------------------------------------------------------------------
# POINT 2 — ORGANIC RUINED COASTAL WATCH-POST (Natural Diegetic Onboarding, ZERO Gym!)
# ---------------------------------------------------------------------------

func _build_point2_ruined_watchpost(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	# Centuries-old collapsed coastal farmstead & bridge-watch ruins along the 115m natural moorland trail.
	# Zero boxed tutorial corridors and zero floating arcade text walls — every obstacle belongs to the world!
	var zone := Node3D.new()
	zone.name = "Point2_OnboardingRuins"
	parent.add_child(zone)

	var trail_dir := (Vector3(10.0, 0.0, 102.0) - Vector3(56.0, 0.0, 152.0)).normalized()
	var trail_yaw := atan2(trail_dir.x, trail_dir.z)

	# 1. Ruined Stone Waygate & Warm Brazier marking the moorland footpath descent at (64, 162)
	var gate_y := get_terrain_height(64.0, 162.0)
	var waygate := Node3D.new()
	waygate.position = Vector3(64.0, gate_y, 162.0)
	waygate.rotation.y = trail_yaw
	zone.add_child(waygate)
	_add_static_box(waygate, Vector3(-3.0, 2.2, 0.0), Vector3(1.1, 4.6, 1.1), mats["stone_dark"])
	_add_static_box(waygate, Vector3(3.0, 1.8, 0.0), Vector3(1.1, 3.8, 1.1), mats["stone_moss"])
	_add_static_box(waygate, Vector3(-1.4, 4.4, 0.0), Vector3(4.2, 0.85, 1.2), mats["stone_light"], Vector3(0.0, 0.0, -0.10))
	_add_brazier(waygate, Vector3(-3.2, 0.0, -1.6), mats, 1.8)

	# 2. Collapsed Dry-Stone Sheepfold Wall straddling the moorland trail at (50, 145) -> Natural 0.82m Jump
	var w1_y := get_terrain_height(50.0, 145.0)
	var sheepfold := Node3D.new()
	sheepfold.name = "RuinedSheepfoldWall"
	sheepfold.position = Vector3(50.0, w1_y, 145.0)
	sheepfold.rotation.y = trail_yaw
	zone.add_child(sheepfold)
	_add_static_box(sheepfold, Vector3(0.0, 0.38, 0.0), Vector3(7.6, 0.82, 0.68), mats["stone_parapet"])
	# Flanking crumbling stone farmstead walls framing the ruined pasture naturally
	_add_static_box(sheepfold, Vector3(-4.2, 1.1, -3.5), Vector3(0.75, 2.2, 7.6), mats["stone_moss"])
	_add_static_box(sheepfold, Vector3(4.2, 0.95, 2.8), Vector3(0.75, 1.9, 6.2), mats["stone_moss"])
	_add_crates_and_barrels(sheepfold, Vector3(-2.6, 0.0, -2.2), mats, rng)

	# 3. Ruined Coastal Watch-Courtyard Wall at (36, 129) -> Natural 1.34m 3/4-Height Vault!
	var w2_y := get_terrain_height(36.0, 129.0)
	var watch_yard := Node3D.new()
	watch_yard.name = "RuinedWatchCourtyard"
	watch_yard.position = Vector3(36.0, w2_y, 129.0)
	watch_yard.rotation.y = trail_yaw
	zone.add_child(watch_yard)
	_add_static_box(watch_yard, Vector3(0.0, 0.67, 0.0), Vector3(8.2, 1.34, 0.52), mats["stone_light"])
	_add_mesh_box(watch_yard, Vector3(0.0, 1.35, 0.0), Vector3(8.22, 0.08, 0.56), mats["stair_stone"])
	# Crumbling watchtower stump on the west flank of the courtyard
	_add_static_cylinder(watch_yard, Vector3(-6.2, 3.0, -1.5), 2.2, 2.6, 6.6, 8, mats["stone_dark"])
	_add_static_box(watch_yard, Vector3(5.6, 1.5, -1.0), Vector3(3.4, 3.2, 3.2), mats["cliff_rock"], Vector3(0.12, 0.4, -0.08))

	# 4. Storm-Collapsed Archway Boulders at (26, 118) -> Dramatic Narrow Pass (Roll / Sprint through!)
	var w3_y := get_terrain_height(26.0, 118.0)
	var rubble_arch := Node3D.new()
	rubble_arch.name = "CollapsedArchPass"
	rubble_arch.position = Vector3(26.0, w3_y, 118.0)
	rubble_arch.rotation.y = trail_yaw
	zone.add_child(rubble_arch)
	_add_static_box(rubble_arch, Vector3(-2.4, 1.35, 0.0), Vector3(2.2, 2.8, 1.6), mats["stone_dark"], Vector3(0.0, 0.0, -0.22))
	_add_static_box(rubble_arch, Vector3(2.4, 1.35, 0.0), Vector3(2.2, 2.8, 1.6), mats["stone_dark"], Vector3(0.0, 0.0, 0.22))
	_add_static_box(rubble_arch, Vector3(0.0, 2.75, 0.0), Vector3(6.8, 0.85, 1.8), mats["stone_moss"], Vector3(0.0, 0.0, 0.07))

	# 5. Ancient Collapsed Bridge-Watch Undercroft / Culvert (1.50m Crouch Clearance on flat Y=6.0m pad!) at (18, 110)
	var undercroft := Node3D.new()
	undercroft.name = "BridgeWatchUndercroft"
	undercroft.position = Vector3(18.0, 6.0, 110.0)
	undercroft.rotation.y = trail_yaw
	zone.add_child(undercroft)
	_add_static_box(undercroft, Vector3(0.0, -0.14, 0.0), Vector3(4.6, 0.28, 7.0), mats["flagstone"])
	var tunnel := CROUCH_TUNNEL_SCENE.instantiate()
	tunnel.name = "OnboardingCrouchTunnel"
	tunnel.set("clearance_height", 1.50)
	tunnel.set("opening_width", 3.2)
	tunnel.set("tunnel_length", 5.2)
	tunnel.set("total_height", 3.25)
	tunnel.set("wall_color", Color(0.54, 0.56, 0.50))
	tunnel.set("lintel_color", Color(0.72, 0.66, 0.54))
	undercroft.add_child(tunnel)
	# Dress the top & flanks of the undercroft with mossy cliff boulders & crumbled parapet so it looks 100% ancient!
	_add_static_box(undercroft, Vector3(-4.2, 2.0, 0.0), Vector3(4.5, 4.4, 6.2), mats["cliff_rock"], Vector3(0.08, 0.25, -0.10))
	_add_static_box(undercroft, Vector3(4.2, 1.9, 0.0), Vector3(4.5, 4.2, 6.2), mats["cliff_rock"], Vector3(-0.06, -0.20, 0.08))
	_add_mesh_box(undercroft, Vector3(0.0, 3.6, 0.0), Vector3(5.6, 1.2, 5.4), mats["stone_moss"], Vector3(0.04, 0.05, -0.05))
	_add_brazier(undercroft, Vector3(-2.4, 0.0, -3.4), mats, 1.8)
	_add_brazier(undercroft, Vector3(2.4, 0.0, 3.6), mats, 1.8)


# ---------------------------------------------------------------------------
# BRIDGE 2 -> 3 — ANCIENT 48m COASTAL VIADUCT BRIDGE ACROSS MISTY SEA STRAIT
# ---------------------------------------------------------------------------

func _build_bridge_2_to_3(parent: Node3D, mats: Dictionary) -> void:
	_build_arched_stone_bridge(
		parent,
		"Bridge_StarterToYves",
		Vector3(10.0, 6.0, 102.0),
		Vector3(-24.0, 6.0, 68.0),
		5.0,
		4,
		mats
	)


# ---------------------------------------------------------------------------
# POINT 3 — RUINED COASTAL HAMLET, GOTHIC CHAPEL, COLONNADE & BRAZIER STAIRS
# ---------------------------------------------------------------------------

func _build_point3_ruined_hamlet(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point3_RuinedHamlet"
	parent.add_child(zone)

	# 1. Small weathered landing cove dock & crates beside SE bridge landing
	var cove_lamp := LAMP_POST_SCENE.instantiate()
	cove_lamp.position = Vector3(-29.0, get_terrain_height(-29.0, 62.0), 62.0)
	zone.add_child(cove_lamp)
	_add_crates_and_barrels(zone, Vector3(-21.0, get_terrain_height(-21.0, 62.0), 62.0), mats, rng)

	# 2. Weathered Valley Hamlet (spread naturally across 65m of meadow — NOT jammed together!)
	var cottage := HOUSE_SCENE.instantiate()
	cottage.name = "YvesHamletHouse"
	cottage.position = Vector3(-65.0, 8.0, 34.0)
	cottage.rotation.y = PI * 0.5 # Front porch opens east toward meadow road
	zone.add_child(cottage)

	_build_ruined_cottage_shell(zone, "RuinedCottage_South", Vector3(-62.0, get_terrain_height(-62.0, 48.0), 48.0), deg_to_rad(-22.0), mats, rng)
	_build_ruined_cottage_shell(zone, "RuinedCottage_North", Vector3(-54.0, 8.4, 16.0), deg_to_rad(18.0), mats, rng)

	# Low weathered dry-stone pasture walls framing the valley hamlet organically
	for wp in [
		{"p": Vector2(-56.0, 46.0), "len": 11.0, "rot": 0.35},
		{"p": Vector2(-40.0, 48.0), "len": 9.5, "rot": -0.45},
		{"p": Vector2(-62.0, 22.0), "len": 12.0, "rot": 0.15},
		{"p": Vector2(-36.0, 34.0), "len": 8.5, "rot": 1.15},
	]:
		var pos2: Vector2 = wp["p"]
		var wy := get_terrain_height(pos2.x, pos2.y)
		_add_static_box(zone, Vector3(pos2.x, wy + 0.45, pos2.y), Vector3(float(wp["len"]), 1.05, 0.72), mats["stone_parapet"], Vector3(0.0, float(wp["rot"]), 0.0))

	var lamp_h := LAMP_POST_SCENE.instantiate()
	lamp_h.position = Vector3(-53.5, 8.0, 35.0)
	zone.add_child(lamp_h)

	# 3. Iconic Broken Gothic Chapel & Stepped Belltower on the Eastern Coastal Knoll (-16, 10.5, 24)
	_build_gothic_chapel(zone, Vector3(-16.0, 10.5, 24.0), deg_to_rad(-98.0), mats)

	# 4. Ancient Ruined Pillar Colonnade ascending the hillside (-44, 12) -> (-35, -13)
	var col_root := Node3D.new()
	col_root.name = "RuinedPillarColonnade"
	zone.add_child(col_root)
	var col_a := Vector2(-44.0, 12.0)
	var col_b := Vector2(-35.0, -12.0)
	var col_dir2 := (col_b - col_a).normalized()
	var col_perp := Vector2(-col_dir2.y, col_dir2.x)
	var col_yaw := atan2(col_dir2.x, col_dir2.y)
	for pi in range(7):
		var t := float(pi) / 6.0
		var cp := col_a.lerp(col_b, t)
		var lpos := cp + col_perp * 3.8
		var rpos := cp - col_perp * 3.8
		var ly := get_terrain_height(lpos.x, lpos.y)
		var ry := get_terrain_height(rpos.x, rpos.y)
		var lh := 5.6 - float(pi % 2) * 0.9
		var rh := 5.0 + float((pi + 1) % 2) * 1.1
		_add_static_box(col_root, Vector3(lpos.x, ly + lh * 0.5 - 0.3, lpos.y), Vector3(1.1, lh, 1.1), mats["stone_light"], Vector3(0.0, col_yaw, 0.0))
		_add_static_box(col_root, Vector3(rpos.x, ry + rh * 0.5 - 0.3, rpos.y), Vector3(1.1, rh, 1.1), mats["stone_light"], Vector3(0.0, col_yaw, 0.0))
		if pi == 1 or pi == 4:
			var mid_y := minf(ly + lh, ry + rh)
			_add_static_box(col_root, Vector3(cp.x, mid_y + 0.3, cp.y), Vector3(9.2, 0.95, 1.2), mats["stone_parapet"], Vector3(0.0, col_yaw, 0.0))

	# 5. Grand Weathered Stone Stairway + Flanking Braziers ascending (-34, 15.0, -16) -> (-32, 22.0, -34)
	var stair_start := Vector3(-34.0, 15.0, -16.0)
	var stair_end := Vector3(-32.0, 22.0, -34.0)
	var s_delta := stair_end - stair_start
	var s_horiz := Vector2(s_delta.x, s_delta.z).length()
	var s_yaw := atan2(s_delta.x, s_delta.z)
	var stairs := Node3D.new()
	stairs.name = "HilltopBrazierStairs"
	stairs.position = stair_start
	stairs.rotation.y = s_yaw
	zone.add_child(stairs)

	var step_count := 24
	for si in range(step_count):
		var frac := (float(si) + 0.5) / float(step_count)
		var sy := frac * s_delta.y
		var sz := frac * s_horiz
		_add_static_box(stairs, Vector3(0.0, sy - 0.16, sz), Vector3(5.2, 0.36, (s_horiz / float(step_count)) + 0.14), mats["stair_stone"])
	var pitch_ang := atan2(s_delta.y, s_horiz)
	_add_static_box(stairs, Vector3(-2.9, s_delta.y * 0.5 + 0.6, s_horiz * 0.5), Vector3(0.75, 2.8, s_delta.length() + 1.4), mats["stone_parapet"], Vector3(-pitch_ang, 0.0, 0.0))
	_add_static_box(stairs, Vector3(2.9, s_delta.y * 0.5 + 0.6, s_horiz * 0.5), Vector3(0.75, 2.8, s_delta.length() + 1.4), mats["stone_parapet"], Vector3(-pitch_ang, 0.0, 0.0))
	_add_brazier(stairs, Vector3(-2.9, 0.0, -0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(2.9, 0.0, -0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(-2.9, s_delta.y, s_horiz + 0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(2.9, s_delta.y, s_horiz + 0.8), mats, 2.2)
	_add_crates_and_barrels(stairs, Vector3(-4.4, 0.0, -1.6), mats, rng)

	# 6. Runtime Enemies & Chapel Chest
	if not Engine.is_editor_hint():
		var chest := TREASURE_CHEST_SCENE.instantiate()
		chest.name = "ChapelTreasureChest"
		chest.position = Vector3(-13.8, 10.5, 24.0)
		chest.rotation.y = deg_to_rad(-95.0)
		chest.set("loot_name", "Yves Chapel Relic")
		chest.set("loot_item_id", "iron_relic")
		chest.set("bonus_coins", 85)
		chest.set("bonus_withershards", 45)
		zone.add_child(chest)

		_spawn_skeleton(zone, "HamletSkeleton_1", Vector3(-46.0, 8.1, 36.0), deg_to_rad(135.0), 70.0, 11.0)
		_spawn_skeleton(zone, "HamletSkeleton_2", Vector3(-24.0, get_terrain_height(-24.0, 25.0) + 0.1, 25.0), deg_to_rad(-110.0), 75.0, 12.0)
		_spawn_skeleton(zone, "HamletSkeleton_3", Vector3(-42.0, get_terrain_height(-42.0, 8.0) + 0.1, 8.0), deg_to_rad(175.0), 80.0, 13.0)
		_spawn_skeleton(zone, "ColonnadeSkeleton_4", Vector3(-36.5, get_terrain_height(-36.5, -8.0) + 0.1, -8.0), deg_to_rad(165.0), 85.0, 13.0)


func _build_ruined_cottage_shell(parent: Node3D, node_name: String, pos: Vector3, yaw: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var shell := Node3D.new()
	shell.name = node_name
	shell.position = pos
	shell.rotation.y = yaw
	parent.add_child(shell)
	_add_static_box(shell, Vector3(-3.0, 1.65, 0.0), Vector3(0.60, 3.4, 6.0), mats["stone_moss"])
	_add_static_box(shell, Vector3(0.0, 2.0, -2.9), Vector3(6.4, 4.1, 0.60), mats["stone_dark"])
	# Broken stone chimney stub
	_add_static_box(shell, Vector3(-1.8, 3.4, -3.1), Vector3(1.5, 5.2, 1.4), mats["stone_light"])
	_add_static_box(shell, Vector3(3.0, 1.15, -0.9), Vector3(0.60, 2.4, 4.0), mats["stone_parapet"])
	_add_static_box(shell, Vector3(-1.3, 0.90, 2.9), Vector3(3.4, 1.9, 0.60), mats["stone_moss"])
	_add_static_box(shell, Vector3(-0.6, 2.8, -1.1), Vector3(6.6, 0.26, 0.30), mats["wood_dark"], Vector3(0.0, 0.14, -0.26))
	_add_crates_and_barrels(shell, Vector3(1.4, 0.0, 1.4), mats, rng)


func _build_gothic_chapel(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var chapel := Node3D.new()
	chapel.name = "BrokenGothicChapel"
	chapel.position = pos
	chapel.rotation.y = yaw
	parent.add_child(chapel)

	_add_static_box(chapel, Vector3(0.0, 0.14, 0.0), Vector3(8.6, 0.38, 13.0), mats["flagstone"])

	# Stepped Belltower Spire rising ~18m above the coastal bluff (Church of Elleh silhouette!)
	_add_static_box(chapel, Vector3(-2.8, 4.0, -4.4), Vector3(3.8, 8.0, 3.8), mats["stone_dark"])
	_add_static_box(chapel, Vector3(-2.8, 9.8, -4.4), Vector3(2.8, 4.2, 2.8), mats["stone_light"])
	_add_static_box(chapel, Vector3(-2.8, 13.6, -4.4), Vector3(1.9, 3.6, 1.9), mats["stone_moss"])
	var spire := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.08
	scyl.bottom_radius = 1.15
	scyl.height = 4.2
	scyl.radial_segments = 4
	spire.mesh = scyl
	spire.material_override = mats["stone_dark"]
	spire.position = Vector3(-2.8, 17.2, -4.4)
	spire.rotation.y = PI * 0.25
	chapel.add_child(spire)

	for side: float in [-3.6, 3.6]:
		for bi in range(4):
			var bz := -5.0 + float(bi) * 3.3
			var ph := 5.2 if bi < 3 else 3.8
			_add_static_box(chapel, Vector3(side, ph * 0.5, bz), Vector3(0.85, ph, 0.85), mats["stone_light"])
			if bi < 3:
				_add_static_box(chapel, Vector3(side, 5.2, bz + 0.95), Vector3(0.76, 1.55, 1.3), mats["stone_dark"], Vector3(0.45, 0.0, 0.0))
				_add_static_box(chapel, Vector3(side, 5.2, bz + 2.35), Vector3(0.76, 1.55, 1.3), mats["stone_dark"], Vector3(-0.45, 0.0, 0.0))

	_add_static_box(chapel, Vector3(0.0, 5.4, -5.5), Vector3(8.0, 1.1, 0.9), mats["stone_light"])
	_add_mesh_box(chapel, Vector3(0.0, 5.4, -5.98), Vector3(7.0, 0.72, 0.08), mats["gothic_frieze"])
	_add_static_box(chapel, Vector3(0.0, 2.6, 5.8), Vector3(8.0, 5.2, 0.9), mats["stone_dark"])
	_add_mesh_box(chapel, Vector3(0.0, 2.9, 5.30), Vector3(1.9, 2.1, 0.08), mats["crypt_skull"])
	_add_brazier(chapel, Vector3(0.0, 0.34, 2.6), mats, 2.4)


# ---------------------------------------------------------------------------
# POINT 4 — HIGHLAND RIDGE CROSSROADS, SOUL SHRINE & GUIDE STORY NPC (Vaelen)
# ---------------------------------------------------------------------------

func _build_point4_hilltop_and_npc(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point4_HilltopCrossroads"
	zone.position = Vector3(-32.0, 22.0, -48.0)
	parent.add_child(zone)

	# Weathered stone overlook bastion walls along the ridge edge
	_add_static_box(zone, Vector3(8.5, 0.65, 8.2), Vector3(9.5, 1.3, 0.8), mats["stone_parapet"], Vector3(0.0, -0.35, 0.0))
	_add_static_box(zone, Vector3(13.0, 0.70, 0.5), Vector3(0.8, 1.4, 9.5), mats["stone_moss"], Vector3(0.0, 0.12, 0.0))
	# Weathered timber crossroads signpost (purely physical, no arcade text clutter)
	_add_static_box(zone, Vector3(-1.5, 1.55, -4.5), Vector3(0.36, 3.1, 0.36), mats["wood_bark"])
	_add_mesh_box(zone, Vector3(-2.3, 2.65, -4.5), Vector3(1.6, 0.28, 0.10), mats["wood_planks"])
	_add_mesh_box(zone, Vector3(-0.7, 2.20, -4.5), Vector3(1.6, 0.28, 0.10), mats["wood_planks"], Vector3(0.0, -0.62, 0.0))

	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point4_HilltopShrine"
	shrine.position = Vector3(8.8, 0.0, 3.5)
	shrine.rotation.y = deg_to_rad(-125.0)
	zone.add_child(shrine)

	var bench := BENCH_SCENE.instantiate()
	bench.position = Vector3(6.2, 0.0, 6.8)
	bench.rotation.y = deg_to_rad(-28.0)
	zone.add_child(bench)

	var lamp := LAMP_POST_SCENE.instantiate()
	lamp.position = Vector3(-6.2, 0.0, 4.5)
	zone.add_child(lamp)

	if not Engine.is_editor_hint():
		var npc := NPC_STORY_SCENE.instantiate()
		npc.name = "GuideNPC_Vaelen"
		npc.position = Vector3(-4.2, 0.1, 1.2)
		npc.rotation.y = deg_to_rad(30.0)
		npc.set("npc_name", "Vaelen the Warden")
		npc.set("is_dedicated_npc", true)
		npc.set("npc_role", "story")
		npc.set("tunic_color", Color(0.28, 0.34, 0.22))
		npc.set("dialogue_tree", _build_guide_npc_dialogue())
		zone.add_child(npc)


func _build_guide_npc_dialogue() -> Dictionary:
	return {
		"start": {
			"text": "Still breathing after the Wither Storm? You rose from the Awakening Altar on the southern headland, didn't you? Few ever cross that mist alive.",
			"choices": [
				{"text": "Where am I? What is this island?", "next": "about_yves"},
				{"text": "How do I cross over to the mainland?", "next": "about_bridge"},
				{"text": "Who am I? Why did the altar summon me?", "next": "about_origin"},
				{"text": "I'll press on.", "next": ""}
			]
		},
		"about_yves": {
			"text": "You stand on Yves Isles — a sacred, storm-shrouded archipelago off the coast of Hearthshore. Mainlanders whisper that these mountains are cursed, so they sealed the Great Bridge and left the dead to wander.",
			"choices": [
				{"text": "How do I unseal the bridge?", "next": "about_bridge"},
				{"text": "Let's talk about something else.", "next": "start"},
				{"text": "Understood.", "next": ""}
			]
		},
		"about_bridge": {
			"text": "Follow the cliff ridge northeast and you'll reach the Sacred Bridge Gate — locked tight by mainland wards. Its Sacred Bridge Key was dragged west into the mountain dungeon beneath the ruined citadel by a stone-and-shard colossus.",
			"choices": [
				{"text": "Tell me about the mountain dungeon.", "next": "about_dungeon"},
				{"text": "Back to other questions.", "next": "start"},
				{"text": "I'll claim that key.", "next": ""}
			]
		},
		"about_dungeon": {
			"text": "Enter the twin-towered gatehouse carved into the cliff directly west of here. Pull the crypt lever to raise the inner portcullis, then face the Shard Golem in the shattered dome. Watch its high sweeping spin — crouch low or roll clean through it!",
			"choices": [
				{"text": "And once I have the key?", "next": "after_key"},
				{"text": "Let's go back.", "next": "start"},
				{"text": "I'm ready.", "next": ""}
			]
		},
		"after_key": {
			"text": "An eastern mountain shortcut opens right out of the boss chamber onto the northern cliff trail straight to the Sacred Bridge. Unlock the gate and cross into Hearthshore Coast — your true journey across Witherfeld begins there.",
			"choices": [
				{"text": "Thank you, Warden.", "next": ""}
			]
		},
		"about_origin": {
			"text": "Your name and past were swallowed by the storm, wanderer. Yet the shattered Withershards answered your call, and the Soul Shrines burn bright for you alone. Answers wait beyond Hearthshore, not on these rocks.",
			"choices": [
				{"text": "Then I need to reach Hearthshore.", "next": "about_bridge"},
				{"text": "I'll find the truth myself.", "next": ""}
			]
		}
	}


# ---------------------------------------------------------------------------
# POINT 5 — TWIN-TOWERED CLIFFSIDE GATEHOUSE, DEEP MOUNTAIN CRYPT & GOTHIC CITADEL
# ---------------------------------------------------------------------------

func _build_point5_dungeon(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point5_CliffsideDungeon"
	parent.add_child(zone)

	# 1. Ruined Approach Battlements lining the 50m highland road from Point 4 -> Cliff Gatehouse
	for bx: float in [-50.0, -64.0]:
		_add_static_box(zone, Vector3(bx, 22.8, -54.0), Vector3(7.0, 2.2, 1.1), mats["stone_moss"], Vector3(0.0, 0.12, 0.0))
		_add_static_box(zone, Vector3(bx + 3.0, 22.7, -42.0), Vector3(6.5, 2.0, 1.1), mats["stone_parapet"], Vector3(0.0, -0.10, 0.0))

	# 2. Monumental Twin-Towered Cliffside Gatehouse carved into the mountain face at (-82, 22.0, -48)
	var gatehouse := Node3D.new()
	gatehouse.name = "TwinTowerCliffGatehouse"
	gatehouse.position = Vector3(-82.0, 22.0, -48.0)
	zone.add_child(gatehouse)

	for side_z: float in [-5.4, 5.4]:
		_add_static_box(gatehouse, Vector3(0.0, 9.0, side_z), Vector3(5.4, 18.6, 5.0), mats["stone_dark"])
		_add_static_box(gatehouse, Vector3(0.0, 18.6, side_z), Vector3(6.0, 0.9, 5.6), mats["stone_light"])
		for cx: float in [-2.2, 0.0, 2.2]:
			_add_static_box(gatehouse, Vector3(cx, 19.6, side_z - 2.2), Vector3(1.1, 1.2, 0.8), mats["stone_light"])
			_add_static_box(gatehouse, Vector3(cx, 19.6, side_z + 2.2), Vector3(1.1, 1.2, 0.8), mats["stone_light"])
	# Tall pointed gothic archway span (clear opening width 5.8m, height 5.6m!)
	_add_static_box(gatehouse, Vector3(0.0, 9.2, 0.0), Vector3(5.2, 6.8, 6.2), mats["stone_light"])
	_add_mesh_box(gatehouse, Vector3(2.65, 6.6, 0.0), Vector3(0.14, 1.3, 5.8), mats["gothic_frieze"])
	_add_static_box(gatehouse, Vector3(0.0, 5.4, -2.1), Vector3(5.0, 1.8, 1.5), mats["stone_dark"], Vector3(0.42, 0.0, 0.0))
	_add_static_box(gatehouse, Vector3(0.0, 5.4, 2.1), Vector3(5.0, 1.8, 1.5), mats["stone_dark"], Vector3(-0.42, 0.0, 0.0))
	# Massive sheer mountain cliff shoulders flanking the gatehouse
	_add_static_box(gatehouse, Vector3(-4.0, 6.5, -16.0), Vector3(16.0, 24.0, 18.0), mats["cliff_rock"], Vector3(0.08, 0.14, 0.05))
	_add_static_box(gatehouse, Vector3(-4.0, 6.0, 16.0), Vector3(16.0, 22.0, 18.0), mats["cliff_rock"], Vector3(-0.06, -0.18, 0.04))
	_add_brazier(gatehouse, Vector3(3.6, 0.0, -3.4), mats, 2.6)
	_add_brazier(gatehouse, Vector3(3.6, 0.0, 3.4), mats, 2.6)

	# 3. Wide Descending Stone Crypt Stairs: (-83.0, 22.0, -48.0) -> (-96.0, 18.0, -48.0)
	var ramp_steps := 14
	for rs in range(ramp_steps):
		var t := float(rs) / float(ramp_steps - 1)
		var rx := lerpf(-83.0, -96.0, t)
		var ry := lerpf(21.95, DUNGEON_FLOOR_Y, t)
		_add_static_box(zone, Vector3(rx, ry - 0.18, -48.0), Vector3(1.25, 0.38, 6.0), mats["stair_stone"])
	_add_static_box(zone, Vector3(-89.5, 22.8, -51.4), Vector3(15.0, 10.6, 1.0), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-89.5, 22.8, -44.6), Vector3(15.0, 10.6, 1.0), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-89.5, 26.8, -48.0), Vector3(15.4, 1.2, 8.0), mats["stone_dark"])

	# 4. Crypt Hall 1 (22m x 10m Vaulted Nave): X in [-118, -96], Z in [-53, -43]
	_build_dungeon_corridor(
		zone, "CryptHall_1",
		Vector3(-107.0, DUNGEON_FLOOR_Y, -48.0),
		Vector3(22.5, 6.4, 10.0),
		{"west": true, "east": false, "north": false, "south": true},
		mats
	)
	# Close north wall of Hall 1 EXCEPT 6.0m opening into Lever Gate (X in [-117.0, -111.0])
	_add_static_box(zone, Vector3(-103.5, DUNGEON_FLOOR_Y + 3.2, -53.0), Vector3(15.6, 6.4, 0.9), mats["dungeon_wall"])
	_add_mesh_box(zone, Vector3(-103.5, DUNGEON_FLOOR_Y + 2.6, -52.48), Vector3(2.2, 2.4, 0.08), mats["crypt_skull"])
	_add_mesh_box(zone, Vector3(-106.0, DUNGEON_FLOOR_Y + 0.04, -48.0), Vector3(2.6, 0.04, 2.6), mats["rust_grate"])
	_add_mesh_box(zone, Vector3(-117.7, DUNGEON_FLOOR_Y + 2.4, -48.0), Vector3(0.08, 2.8, 2.8), mats["blood_wall"])
	_add_wall_sconce(zone, Vector3(-100.0, DUNGEON_FLOOR_Y + 3.2, -43.5), mats)
	_add_wall_sconce(zone, Vector3(-109.0, DUNGEON_FLOOR_Y + 3.2, -43.5), mats)
	_add_wall_sconce(zone, Vector3(-105.0, DUNGEON_FLOOR_Y + 3.2, -52.4), mats)

	# 5. Lever-Operated Sliding Portcullis Gate at (-114.0, 18.0, -54.5)
	var gate := SLIDING_GATE_SCENE.instantiate()
	gate.name = "DungeonLeverGate"
	gate.position = Vector3(-114.0, DUNGEON_FLOOR_Y, -54.5)
	gate.set("include_lever", true)
	gate.set("lever_offset", Vector3(2.4, 0.0, 2.6))
	gate.set("frame_color", Color(0.46, 0.48, 0.44))
	zone.add_child(gate)

	# 6. Crypt Hall 2A (31m North Catacomb): X in [-118, -110], Z in [-84, -53]
	_build_dungeon_corridor(
		zone, "CryptHall_2A",
		Vector3(-114.0, DUNGEON_FLOOR_Y, -68.5),
		Vector3(8.0, 6.4, 31.0),
		{"west": false, "east": true, "north": true, "south": false},
		mats
	)
	# Close west wall of Hall 2A EXCEPT 7.6m turn into Hall 2B (Z in [-87.8, -80.2])
	_add_static_box(zone, Vector3(-118.0, DUNGEON_FLOOR_Y + 3.2, -66.6), Vector3(0.9, 6.4, 27.2), mats["dungeon_wall"])
	_add_mesh_box(zone, Vector3(-110.4, DUNGEON_FLOOR_Y + 2.6, -64.0), Vector3(0.08, 2.6, 2.6), mats["prison_bars"])
	_add_mesh_box(zone, Vector3(-110.4, DUNGEON_FLOOR_Y + 2.6, -74.0), Vector3(0.08, 2.6, 2.6), mats["prison_bars"])
	_add_mesh_box(zone, Vector3(-114.0, DUNGEON_FLOOR_Y + 5.2, -68.0), Vector3(6.8, 0.95, 0.14), mats["crypt_chevron"])
	_add_wall_sconce(zone, Vector3(-110.6, DUNGEON_FLOOR_Y + 3.2, -60.0), mats)
	_add_wall_sconce(zone, Vector3(-110.6, DUNGEON_FLOOR_Y + 3.2, -70.0), mats)
	_add_wall_sconce(zone, Vector3(-110.6, DUNGEON_FLOOR_Y + 3.2, -80.0), mats)

	# 7. Crypt Hall 2B (34m Grand Boss Approach Gallery): X in [-152, -118], Z in [-88, -80]
	_build_dungeon_corridor(
		zone, "CryptHall_2B",
		Vector3(-135.0, DUNGEON_FLOOR_Y, -84.0),
		Vector3(34.5, 6.4, 8.0),
		{"west": true, "east": false, "north": false, "south": true},
		mats
	)
	# Close north wall of Hall 2B EXCEPT grand 6.8m Boss Rotunda Archway (X in [-151.4, -144.6])
	_add_static_box(zone, Vector3(-131.3, DUNGEON_FLOOR_Y + 3.2, -88.0), Vector3(26.8, 6.4, 0.9), mats["dungeon_wall"])
	_add_mesh_box(zone, Vector3(-130.0, DUNGEON_FLOOR_Y + 2.4, -80.4), Vector3(2.8, 2.6, 0.08), mats["diamond_grate"])
	_add_mesh_box(zone, Vector3(-140.0, DUNGEON_FLOOR_Y + 2.4, -80.4), Vector3(2.8, 2.6, 0.08), mats["crypt_skull"])
	_add_wall_sconce(zone, Vector3(-124.0, DUNGEON_FLOOR_Y + 3.2, -80.5), mats)
	_add_wall_sconce(zone, Vector3(-135.0, DUNGEON_FLOOR_Y + 3.2, -80.5), mats)
	_add_wall_sconce(zone, Vector3(-146.0, DUNGEON_FLOOR_Y + 3.2, -80.5), mats)

	# Boss Rotunda Entry Tunnel Portal connecting (-148, 18.0, -88) -> (-148, 18.0, -96.5)
	_build_dungeon_corridor(
		zone, "BossEntryTunnel",
		Vector3(-148.0, DUNGEON_FLOOR_Y, -92.5),
		Vector3(7.6, 6.4, 9.2),
		{"west": true, "east": true, "north": false, "south": false},
		mats
	)
	_add_brazier(zone, Vector3(-150.6, DUNGEON_FLOOR_Y, -95.2), mats, 2.2)
	_add_brazier(zone, Vector3(-145.4, DUNGEON_FLOOR_Y, -95.2), mats, 2.2)

	# 8. Colossal Storm-Lashed Gothic Citadel & Mountain Massif Crowning the Dungeon Roof (Image 4!)
	_build_mountain_citadel_cap(zone, mats)

	# 9. Runtime Dungeon Enemies & Pickups
	if not Engine.is_editor_hint():
		_spawn_skeleton(zone, "CryptSkeleton_1", Vector3(-102.0, DUNGEON_FLOOR_Y + 0.1, -47.5), deg_to_rad(90.0), 80.0, 13.0)
		_spawn_skeleton(zone, "CryptSkeleton_2", Vector3(-111.0, DUNGEON_FLOOR_Y + 0.1, -49.0), deg_to_rad(65.0), 85.0, 14.0)
		_spawn_skeleton(zone, "CryptSkeleton_3", Vector3(-114.0, DUNGEON_FLOOR_Y + 0.1, -64.0), deg_to_rad(180.0), 85.0, 14.0)
		_spawn_skeleton(zone, "CryptSkeleton_4", Vector3(-114.0, DUNGEON_FLOOR_Y + 0.1, -78.0), deg_to_rad(165.0), 90.0, 14.0)
		_spawn_skeleton(zone, "CryptSkeleton_5", Vector3(-136.0, DUNGEON_FLOOR_Y + 0.1, -84.0), deg_to_rad(90.0), 95.0, 15.0)

		var vial := PICKUP_PEDESTAL_SCENE.instantiate()
		vial.name = "DungeonCrimsonVial"
		vial.position = Vector3(-99.5, DUNGEON_FLOOR_Y, -51.0)
		vial.set("item_name", "Crimson Vial")
		vial.set("item_id", "crimson_vial")
		vial.set("grant_withershards", 0)
		vial.set("respawn_ticks", 0)
		vial.set("glow_color", Color(0.95, 0.28, 0.28, 1.0))
		zone.add_child(vial)

		var shard_pick := PICKUP_PEDESTAL_SCENE.instantiate()
		shard_pick.name = "DungeonWitherShard"
		shard_pick.position = Vector3(-144.0, DUNGEON_FLOOR_Y, -82.0)
		shard_pick.set("item_name", "Wither Shard (+75)")
		shard_pick.set("item_id", "")
		shard_pick.set("grant_withershards", 75)
		shard_pick.set("respawn_ticks", 0)
		shard_pick.set("glow_color", Color(0.38, 0.96, 0.80, 1.0))
		zone.add_child(shard_pick)


func _build_dungeon_corridor(parent: Node3D, node_name: String, center: Vector3, size: Vector3, walls: Dictionary, mats: Dictionary) -> void:
	var room := Node3D.new()
	room.name = node_name
	room.position = center
	parent.add_child(room)

	var hx := size.x * 0.5
	var hy := size.y
	var hz := size.z * 0.5

	_add_static_box(room, Vector3(0.0, -0.35, 0.0), Vector3(size.x + 1.2, 0.70, size.z + 1.2), mats["dungeon_floor"])
	_add_static_box(room, Vector3(0.0, hy + 0.45, 0.0), Vector3(size.x + 1.4, 0.90, size.z + 1.4), mats["stone_dark"])

	if bool(walls.get("north", false)):
		_add_static_box(room, Vector3(0.0, hy * 0.5, -hz), Vector3(size.x + 1.0, hy, 0.9), mats["dungeon_wall"])
	if bool(walls.get("south", false)):
		_add_static_box(room, Vector3(0.0, hy * 0.5, hz), Vector3(size.x + 1.0, hy, 0.9), mats["dungeon_wall"])
	if bool(walls.get("west", false)):
		_add_static_box(room, Vector3(-hx, hy * 0.5, 0.0), Vector3(0.9, hy, size.z + 1.0), mats["dungeon_wall"])
	if bool(walls.get("east", false)):
		_add_static_box(room, Vector3(hx, hy * 0.5, 0.0), Vector3(0.9, hy, size.z + 1.0), mats["dungeon_wall"])

	if size.x >= size.z:
		var beam_n := maxi(2, int(size.x / 4.8))
		for bi in range(beam_n):
			var bx := lerpf(-hx + 2.0, hx - 2.0, float(bi) / float(maxi(1, beam_n - 1)))
			_add_mesh_box(room, Vector3(bx, hy - 0.30, 0.0), Vector3(0.55, 0.60, size.z - 0.4), mats["wood_dungeon"])
	else:
		var beam_n := maxi(2, int(size.z / 4.8))
		for bi in range(beam_n):
			var bz := lerpf(-hz + 2.0, hz - 2.0, float(bi) / float(maxi(1, beam_n - 1)))
			_add_mesh_box(room, Vector3(0.0, hy - 0.30, bz), Vector3(size.x - 0.4, 0.60, 0.55), mats["wood_dungeon"])


func _build_mountain_citadel_cap(parent: Node3D, mats: Dictionary) -> void:
	# Colossal Storm-Lashed Gothic Citadel perched atop Main Yves Isle's western cliff mountain (Image 4!)
	# Forms an unforgettable skyline silhouette visible from 300+ meters away at Point 1, Point 3 & Hearthshore!
	var cap := Node3D.new()
	cap.name = "CliffCitadelSilhouette"
	parent.add_child(cap)

	# Massive dark-slate crag blocks capping the dungeon vaults so exterior mountain silhouette is continuous
	var crags := [
		{"p": Vector3(-106.0, 31.0, -48.0), "s": Vector3(28.0, 12.0, 22.0), "r": Vector3(0.06, 0.10, -0.08)},
		{"p": Vector3(-116.0, 34.0, -68.0), "s": Vector3(24.0, 16.0, 36.0), "r": Vector3(-0.07, -0.14, 0.06)},
		{"p": Vector3(-134.0, 35.0, -84.0), "s": Vector3(38.0, 18.0, 22.0), "r": Vector3(0.05, 0.16, 0.08)},
		{"p": Vector3(-164.0, 38.0, -64.0), "s": Vector3(36.0, 22.0, 34.0), "r": Vector3(-0.08, 0.08, -0.12)},
	]
	for cr in crags:
		_add_static_box(cap, cr["p"], cr["s"], mats["cliff_rock"], cr["r"])

	# Towering Gothic Abbey / Stormveil Castle Spires & Buttresses rising to Y = 78m (Image 4 homage!)
	var spires := [
		{"p": Vector3(-126.0, 40.0, -64.0), "r": 5.2, "h": 28.0, "cone": 12.0}, # Central cathedral keep spire (Y=80m!)
		{"p": Vector3(-112.0, 37.0, -54.0), "r": 4.2, "h": 22.0, "cone": 8.0},
		{"p": Vector3(-140.0, 41.0, -76.0), "r": 4.6, "h": 24.0, "cone": 9.5},
		{"p": Vector3(-136.0, 39.0, -52.0), "r": 3.4, "h": 19.0, "cone": 7.5},
		{"p": Vector3(-118.0, 38.0, -78.0), "r": 3.8, "h": 20.0, "cone": 0.0},
	]
	for sp in spires:
		var tp: Vector3 = sp["p"]
		var tr: float = float(sp["r"])
		var th: float = float(sp["h"])
		var ch: float = float(sp["cone"])
		_add_static_cylinder(cap, tp + Vector3(0.0, th * 0.5, 0.0), tr * 0.88, tr, th, 8, mats["stone_dark"])
		if ch > 0.5:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.15
			cm.bottom_radius = tr * 1.05
			cm.height = ch
			cm.radial_segments = 6
			cone.mesh = cm
			cone.material_override = mats["stone_dark"]
			cone.position = tp + Vector3(0.0, th + ch * 0.5, 0.0)
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cap.add_child(cone)
		else:
			for bi in range(6):
				var a := (TAU / 6.0) * float(bi)
				_add_mesh_box(cap, tp + Vector3(cos(a) * tr * 0.84, th + 0.9, sin(a) * tr * 0.84), Vector3(1.6, 1.9, 1.2), mats["stone_light"], Vector3(0.0, -a, 0.0))

	# Ruined Gothic Nave Gables & Curtain Walls linking the citadel towers
	_add_mesh_box(cap, Vector3(-124.0, 48.0, -64.0), Vector3(24.0, 12.0, 6.5), mats["stone_dark"], Vector3(0.0, 0.42, 0.0))
	_add_mesh_box(cap, Vector3(-132.0, 49.0, -72.0), Vector3(22.0, 11.0, 5.5), mats["stone_light"], Vector3(0.0, -0.58, 0.0))


# ---------------------------------------------------------------------------
# POINT 6 — COLOSSAL SUNKEN SHATTERED-DOME BOSS CAVERN (44m Diameter Arena!)
# ---------------------------------------------------------------------------

func _build_point6_boss_rotunda(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point6_BossRotunda"
	var center := Vector3(-148.0, DUNGEON_FLOOR_Y, -118.0)
	zone.position = center
	parent.add_child(zone)

	# Monumental 44m-diameter flat circular stone boss floor
	_add_static_cylinder(zone, Vector3(0.0, -0.35, 0.0), 22.8, 23.4, 0.70, 16, mats["dungeon_floor"])
	_add_mesh_box(zone, Vector3(0.0, 0.03, 0.0), Vector3(9.0, 0.04, 9.0), mats["flagstone"], Vector3(0.0, PI * 0.25, 0.0))

	# 14-sided towering ruined circular cavern walls (leaving South entry & East shortcut open!)
	var seg_count := 14
	var wall_r := 22.2
	for si in range(seg_count):
		var ang := (TAU / float(seg_count)) * float(si)
		# si == 3 (+Z south-ish entry at ang~77..102 deg) -> use exact angular check!
		var deg_a := fposmod(rad_to_deg(ang), 360.0)
		if absf(deg_a - 90.0) < 16.0 or deg_a < 16.0 or deg_a > 344.0:
			continue
		var wx := cos(ang) * wall_r
		var wz := sin(ang) * wall_r
		var wh := 13.5 if (si % 2 == 0) else 11.5
		_add_static_box(
			zone,
			Vector3(wx, wh * 0.5, wz),
			Vector3(2.2, wh, 10.6),
			mats["stone_dark"] if si % 2 == 0 else mats["dungeon_wall"],
			Vector3(0.0, -ang, 0.0)
		)
		# Fractured shattered dome ribs leaning inward over the cavern
		_add_mesh_box(
			zone,
			Vector3(wx * 0.88, wh + 1.8, wz * 0.88),
			Vector3(5.8, 1.4, 1.6),
			mats["stone_light"],
			Vector3(0.0, -ang, 0.44)
		)
		if si % 2 == 1:
			_add_crystal_shard(
				zone,
				Vector3(wx * 0.90, 0.85, wz * 0.90),
				0.34,
				rng.randf_range(2.2, 3.8),
				Vector3(rng.randf_range(-0.25, 0.25), -ang, rng.randf_range(-0.28, 0.28)),
				mats["shard_cyan"] if si % 4 == 1 else mats["shard_gold"]
			)

	# Colossal golden-jade Wither Storm god-ray pouring through the shattered skylight dome
	var boss_shaft := PsxLightShaft.new()
	boss_shaft.name = "BossDomeLightShaft"
	boss_shaft.shaft_shape = "cone"
	boss_shaft.light_color = Color(0.92, 0.88, 0.56, 1.0)
	boss_shaft.beam_alpha = 0.16
	boss_shaft.length = 34.0
	boss_shaft.top_size = Vector2(5.2, 5.2)
	boss_shaft.bottom_size = Vector2(16.0, 16.0)
	boss_shaft.radial_segments = 6
	boss_shaft.mote_count = 16
	boss_shaft.position = Vector3(-2.0, 32.0, -2.5)
	boss_shaft.rotation = Vector3(-0.12, 0.0, -0.10)
	zone.add_child(boss_shaft)

	var boss_mist := PsxMistCard.new()
	boss_mist.name = "BossRotundaMist"
	boss_mist.mist_color = Color(0.58, 0.68, 0.54, 1.0)
	boss_mist.mist_alpha = 0.20
	boss_mist.card_size = Vector2(30.0, 4.4)
	boss_mist.layer_count = 3
	boss_mist.drift_speed = 0.015
	zone.add_child(boss_mist)

	# East Boss Shortcut Exit Portal (+X at x = 21.8) -> opens onto the 160m northern coastal cliff trail to Point 7!
	_add_static_box(zone, Vector3(24.4, -0.35, 0.0), Vector3(6.4, 0.70, 6.8), mats["flagstone"])
	_add_static_box(zone, Vector3(21.8, 3.4, -3.8), Vector3(1.8, 6.8, 1.8), mats["stone_dark"])
	_add_static_box(zone, Vector3(21.8, 3.4, 3.8), Vector3(1.8, 6.8, 1.8), mats["stone_dark"])
	_add_static_box(zone, Vector3(21.8, 6.4, 0.0), Vector3(2.2, 1.3, 9.6), mats["stone_light"])
	_add_brazier(zone, Vector3(19.8, 0.0, -3.6), mats, 2.2)
	_add_brazier(zone, Vector3(19.8, 0.0, 3.6), mats, 2.2)

	var shortcut_gate := StaticBody3D.new()
	shortcut_gate.name = "BossShortcutPortcullis"
	shortcut_gate.position = Vector3(21.8, 2.6, 0.0)
	zone.add_child(shortcut_gate)
	_add_mesh_box(shortcut_gate, Vector3.ZERO, Vector3(0.48, 5.2, 5.8), mats["gate_portcullis"])
	var sc_col := CollisionShape3D.new()
	var sc_box := BoxShape3D.new()
	sc_box.size = Vector3(0.52, 5.2, 5.8)
	sc_col.shape = sc_box
	shortcut_gate.add_child(sc_col)
	_boss_shortcut_gate = shortcut_gate
	_boss_shortcut_closed_y = shortcut_gate.position.y

	# Runtime Boss: SHARD GOLEM
	if not Engine.is_editor_hint():
		var boss := SHARD_GOLEM_SCENE.instantiate()
		boss.name = "YvesBoss_ShardGolem"
		boss.position = Vector3(0.0, 0.10, -4.5)
		boss.rotation.y = 0.0 # Faces +Z (South toward entering player)
		if boss.has_signal("boss_defeated"):
			boss.boss_defeated.connect(_on_dungeon_boss_defeated)
		zone.add_child(boss)


func _on_dungeon_boss_defeated(_boss: Node3D = null) -> void:
	if _boss_defeated_handled:
		return
	_boss_defeated_handled = true
	_boss_shortcut_open = true

	if _bridge_key_beacon != null and is_instance_valid(_bridge_key_beacon):
		_bridge_key_beacon.visible = true

	var player := get_node_or_null("Player")
	if player == null:
		player = get_tree().root.find_child("Player", true, false)
	if player:
		if player.has_method("grant_item"):
			player.grant_item(BRIDGE_KEY_ID, 1, false)
		elif "inventory" in player and player.inventory != null and player.inventory.has_method("add_world_item"):
			player.inventory.add_world_item(BRIDGE_KEY_ID, 1)
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"SHARD GOLEM VANQUISHED  ·  SACRED BRIDGE KEY RECOVERED",
				Color(0.98, 0.90, 0.46),
				135
			)


# ---------------------------------------------------------------------------
# POINT 7 — FORTIFIED SACRED BRIDGE GATEHOUSE & 86m MONUMENTAL GREAT BRIDGE
# ---------------------------------------------------------------------------

func _build_point7_sacred_bridge(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point7_SacredBridge"
	parent.add_child(zone)

	# 1. Fortified Sea-Cliff Gatehouse at (34.0, 15.0, -124.0)
	var gh := Node3D.new()
	gh.name = "SacredBridgeGatehouse"
	gh.position = Vector3(34.0, 15.0, -124.0)
	zone.add_child(gh)

	for side_z: float in [-4.4, 4.4]:
		_add_static_box(gh, Vector3(0.0, 7.0, side_z), Vector3(4.2, 14.4, 3.8), mats["stone_dark"])
		_add_static_box(gh, Vector3(0.0, 14.4, side_z), Vector3(4.8, 0.8, 4.4), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 7.2, 0.0), Vector3(4.2, 4.0, 5.4), mats["stone_light"])
	_add_mesh_box(gh, Vector3(-2.14, 5.8, 0.0), Vector3(0.12, 1.1, 5.0), mats["gothic_frieze"])
	_add_brazier(gh, Vector3(-3.0, 0.0, -3.2), mats, 2.5)
	_add_brazier(gh, Vector3(-3.0, 0.0, 3.2), mats, 2.5)

	# Key-locked Iron Portcullis
	var portcullis := StaticBody3D.new()
	portcullis.name = "SacredPortcullisGate"
	portcullis.position = Vector3(0.0, 2.6, 0.0)
	gh.add_child(portcullis)
	_add_mesh_box(portcullis, Vector3.ZERO, Vector3(0.50, 5.2, 5.4), mats["iron_door"])
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(0.54, 5.2, 5.4)
	gcol.shape = gbox
	portcullis.add_child(gcol)

	var seal := MeshInstance3D.new()
	seal.name = "MainlandWardSeal"
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.16, 4.9, 5.0)
	seal.mesh = sbm
	seal.material_override = mats["ward_seal"]
	seal.position = Vector3(-0.42, 2.5, 0.0)
	gh.add_child(seal)

	# Key-Lock Pedestal on West approach side
	var lock_ped := StaticBody3D.new()
	lock_ped.name = "SacredBridgeLockPedestal"
	lock_ped.position = Vector3(-2.8, 0.0, -1.9)
	lock_ped.set_script(LOCKED_GATE_SCRIPT)
	lock_ped.set("gate_title", "Sacred Bridge Gate")
	lock_ped.set("required_key_id", BRIDGE_KEY_ID)
	lock_ped.set("required_key_name", "Sacred Bridge Key")
	lock_ped.set("interact_range", 3.8)
	lock_ped.set("gate_lift_height", 5.2)
	lock_ped.set("linked_gate_path", NodePath("../SacredPortcullisGate"))
	lock_ped.set("seal_visual_path", NodePath("../MainlandWardSeal"))
	gh.add_child(lock_ped)
	_add_mesh_box(lock_ped, Vector3(0.0, 0.70, 0.0), Vector3(0.80, 1.40, 0.80), mats["stone_light"])
	_add_mesh_box(lock_ped, Vector3(0.0, 1.48, 0.0), Vector3(0.44, 0.18, 0.44), mats["shard_gold"])
	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.84, 1.45, 0.84)
	pcol.shape = pbox
	pcol.position.y = 0.72
	lock_ped.add_child(pcol)

	# Soaring Golden Beacon above Point 7 (visible across the whole island once Shard Golem falls!)
	var beacon := PsxLightShaft.new()
	beacon.name = "SacredBridgeKeyBeacon"
	beacon.shaft_shape = "cone"
	beacon.light_color = Color(1.0, 0.88, 0.42, 1.0)
	beacon.beam_alpha = 0.24
	beacon.length = 52.0
	beacon.top_size = Vector2(2.0, 2.0)
	beacon.bottom_size = Vector2(7.5, 7.5)
	beacon.spawn_dust_motes = false
	beacon.position = Vector3(0.0, 58.0, 0.0)
	beacon.visible = false
	gh.add_child(beacon)
	_bridge_key_beacon = beacon

	# 2. Monumental 86m 6-Arch Great Bridge across the stormy strait to Mainland Hearthshore!
	_build_arched_stone_bridge(
		zone,
		"GreatBridge_YvesToMainland",
		Vector3(36.0, 15.0, -124.0),
		Vector3(124.0, 9.0, -124.0),
		6.0,
		6,
		mats
	)


# ---------------------------------------------------------------------------
# POINT 8 — CONTINUOUS MAINLAND HEARTHSHORE COASTAL SETTLEMENT (Chapter I End!)
# ---------------------------------------------------------------------------

func _build_point8_hearthshore_coast(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point8_HearthshoreCoast"
	parent.add_child(zone)

	# 1. Hearthshore Coastal Town Arrival Gatehouse at (128, 9.0, -124)
	var arch := Node3D.new()
	arch.name = "HearthshoreArrivalArch"
	arch.position = Vector3(128.0, 9.0, -124.0)
	zone.add_child(arch)
	_add_static_box(arch, Vector3(0.0, 3.6, -3.8), Vector3(2.0, 7.2, 2.0), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 3.6, 3.8), Vector3(2.0, 7.2, 2.0), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 7.0, 0.0), Vector3(2.4, 1.4, 9.8), mats["stone_parapet"])
	_add_mesh_box(arch, Vector3(-1.24, 7.0, 0.0), Vector3(0.10, 0.90, 8.2), mats["gothic_frieze"])
	_add_brazier(arch, Vector3(-1.5, 0.0, -3.8), mats, 2.5)
	_add_brazier(arch, Vector3(-1.5, 0.0, 3.8), mats, 2.5)

	# 2. Chapter I Completion Area3D Trigger right inside the coastal settlement gate!
	var trigger := Area3D.new()
	trigger.name = "Chapter1CompleteTrigger"
	trigger.position = Vector3(134.0, 10.5, -124.0)
	zone.add_child(trigger)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(7.0, 7.0, 14.0)
	tcol.shape = tbox
	trigger.add_child(tcol)
	if not Engine.is_editor_hint():
		trigger.body_entered.connect(_on_hearthshore_reached)

	# 3. Hearthshore Coastal Village Spread Naturally Along the Bay (70m wide settlement!)
	var inn := HOUSE_SCENE.instantiate()
	inn.name = "HearthshoreInnHouse"
	inn.position = Vector3(180.0, 6.5, -110.0)
	inn.rotation.y = PI # Faces north toward village road & harbor bay
	zone.add_child(inn)

	_build_coastal_cottage(zone, "HearthshoreFishingCottage_1", Vector3(184.0, 6.5, -138.0), deg_to_rad(-28.0), mats)
	_build_coastal_cottage(zone, "HearthshoreFishingCottage_2", Vector3(154.0, 6.5, -108.0), deg_to_rad(165.0), mats)

	# 4. Sheltered Harbor Bay Wooden Pier & Moored Fishing Boats (Image 1!)
	var pier := Node3D.new()
	pier.name = "HearthshoreWoodenPier"
	pier.position = Vector3(158.0, 2.2, -148.0)
	zone.add_child(pier)
	_add_static_box(pier, Vector3(0.0, 0.0, -9.0), Vector3(4.8, 0.32, 18.0), mats["wood_planks"])
	_add_static_box(pier, Vector3(-5.0, 0.0, -15.5), Vector3(10.0, 0.32, 4.4), mats["wood_planks"])
	for px: float in [-2.0, 2.0]:
		for pz: float in [-2.0, -7.0, -12.0, -17.0]:
			_add_static_cylinder(pier, Vector3(px, -3.5, pz), 0.26, 0.30, 7.2, 6, mats["wood_bark"])
	var pier_lamp := LAMP_POST_SCENE.instantiate()
	pier_lamp.position = Vector3(1.8, 0.16, -16.8)
	pier.add_child(pier_lamp)
	_add_crates_and_barrels(pier, Vector3(-1.4, 0.16, -14.5), mats, rng)

	# Anchored low-poly wooden fishing boats bobbing calmly in the sheltered Hearthshore Bay (Image 1!)
	for bp in [
		{"p": Vector3(144.0, 0.15, -164.0), "yaw": 0.4},
		{"p": Vector3(132.0, 0.15, -158.0), "yaw": -0.7},
		{"p": Vector3(152.0, 0.15, -174.0), "yaw": 1.2},
		{"p": Vector3(138.0, 0.15, -178.0), "yaw": -0.3},
		{"p": Vector3(162.0, 0.15, -170.0), "yaw": 0.8},
	]:
		_build_anchored_boat(zone, bp["p"], float(bp["yaw"]), mats)

	# 5. Coastal Soul Shrine, Village Lamps, Benches & Crates
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point8_HearthshoreShrine"
	shrine.position = Vector3(162.0, 6.5, -118.0)
	shrine.rotation.y = deg_to_rad(-145.0)
	zone.add_child(shrine)

	for lp in [Vector3(152.0, 6.5, -129.0), Vector3(172.0, 6.5, -120.0), Vector3(160.0, 4.4, -138.0)]:
		var vl := LAMP_POST_SCENE.instantiate()
		vl.position = lp
		zone.add_child(vl)
	var v_bench := BENCH_SCENE.instantiate()
	v_bench.position = Vector3(167.0, 6.5, -117.5)
	v_bench.rotation.y = deg_to_rad(-160.0)
	zone.add_child(v_bench)
	_add_crates_and_barrels(zone, Vector3(154.0, 6.5, -120.0), mats, rng)
	_add_crates_and_barrels(zone, Vector3(174.0, 6.5, -130.0), mats, rng)

	# 6. Natural Inland Chapter 1 Boundary — Storm-Collapsed Mountain Pass & Mainland Toll Gate at (204, 9.5, -124)
	var boundary := Node3D.new()
	boundary.name = "MainlandInlandPassBoundary"
	boundary.position = Vector3(204.0, 9.5, -124.0)
	zone.add_child(boundary)
	_add_static_box(boundary, Vector3(0.0, 5.5, -5.2), Vector3(3.4, 11.4, 3.2), mats["stone_dark"])
	_add_static_box(boundary, Vector3(0.0, 5.5, 5.2), Vector3(3.4, 11.4, 3.2), mats["stone_dark"])
	_add_static_box(boundary, Vector3(0.0, 9.5, 0.0), Vector3(3.6, 2.8, 13.6), mats["stone_light"])
	# Massive natural storm-landslide boulders choking the eastern mountain road beyond Chapter 1
	_add_static_box(boundary, Vector3(2.2, 2.6, -1.6), Vector3(5.2, 5.6, 5.8), mats["cliff_rock"], Vector3(0.18, 0.35, -0.14))
	_add_static_box(boundary, Vector3(2.8, 2.2, 2.4), Vector3(5.6, 4.8, 5.2), mats["cliff_rock"], Vector3(-0.14, -0.40, 0.16))
	_add_static_box(boundary, Vector3(5.5, 4.5, 0.0), Vector3(6.8, 9.4, 14.0), mats["cliff_rock"], Vector3(0.06, 0.10, -0.12))
	var pass_mist := PsxMistCard.new()
	pass_mist.mist_color = Color(0.64, 0.68, 0.54, 1.0)
	pass_mist.mist_alpha = 0.24
	pass_mist.card_size = Vector2(22.0, 8.0)
	pass_mist.layer_count = 2
	pass_mist.position = Vector3(6.0, 4.0, 0.0)
	boundary.add_child(pass_mist)

	# 7. Runtime Ambient Coastal Villagers
	if not Engine.is_editor_hint():
		var v1 := NPC_AMBIENT_SCENE.instantiate()
		v1.name = "HearthshoreVillager_1"
		v1.position = Vector3(156.0, 6.6, -123.0)
		v1.rotation.y = deg_to_rad(-80.0)
		v1.set("npc_name", "Maren the Fisher")
		v1.set("is_dedicated_npc", false)
		v1.set("npc_role", "ambient")
		v1.set("tunic_color", Color(0.24, 0.38, 0.42))
		v1.set("ambient_lines", PackedStringArray([
			"By the tides — someone actually unlocked the Yves Isles Great Bridge!",
			"We sealed that crossing years ago when the Wither Storm swallowed the southern altar.",
			"The eastern mountain pass collapsed in the last gale. Rest at Hearthshore Shrine, traveler."
		]))
		zone.add_child(v1)

		var v2 := NPC_AMBIENT_SCENE.instantiate()
		v2.name = "HearthshoreVillager_2"
		v2.position = Vector3(169.0, 6.6, -127.0)
		v2.rotation.y = deg_to_rad(-35.0)
		v2.set("npc_name", "Corin the Dockhand")
		v2.set("is_dedicated_npc", false)
		v2.set("npc_role", "ambient")
		v2.set("tunic_color", Color(0.46, 0.34, 0.24))
		v2.set("ambient_lines", PackedStringArray([
			"Welcome to Hearthshore Coast! Boats barely leave the bay with the storm churning out there.",
			"You slew whatever was hoarding the bridge key inside that mountain citadel? Incredible."
		]))
		zone.add_child(v2)


func _build_coastal_cottage(parent: Node3D, node_name: String, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var c := Node3D.new()
	c.name = node_name
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	_add_static_box(c, Vector3(0.0, 0.34, 0.0), Vector3(8.0, 0.68, 6.2), mats["cobble"])
	_add_static_box(c, Vector3(0.0, 2.25, 0.0), Vector3(7.6, 3.3, 5.8), mats["plaster"])
	for tx: float in [-3.75, 0.0, 3.75]:
		_add_mesh_box(c, Vector3(tx, 2.25, 2.94), Vector3(0.28, 3.3, 0.14), mats["wood_dark"])
		_add_mesh_box(c, Vector3(tx, 2.25, -2.94), Vector3(0.28, 3.3, 0.14), mats["wood_dark"])
	_add_static_box(c, Vector3(0.0, 4.7, -1.55), Vector3(8.4, 0.36, 4.0), mats["roof_slate"], Vector3(0.46, 0.0, 0.0))
	_add_static_box(c, Vector3(0.0, 4.7, 1.55), Vector3(8.4, 0.36, 4.0), mats["roof_slate"], Vector3(-0.46, 0.0, 0.0))
	_add_mesh_box(c, Vector3(-1.5, 1.75, 2.96), Vector3(1.15, 2.2, 0.10), mats["wood_planks"])
	_add_mesh_box(c, Vector3(1.5, 2.25, 2.96), Vector3(1.15, 1.05, 0.10), mats["ember"])
	var wlight := OmniLight3D.new()
	wlight.position = Vector3(1.5, 2.3, 3.9)
	wlight.light_color = Color(1.0, 0.72, 0.36)
	wlight.light_energy = 1.9
	wlight.omni_range = 10.0
	c.add_child(wlight)


func _build_anchored_boat(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var boat := Node3D.new()
	boat.position = pos
	boat.rotation.y = yaw
	parent.add_child(boat)
	_add_mesh_box(boat, Vector3(0.0, 0.22, 0.0), Vector3(1.8, 0.65, 4.4), mats["wood_dark"])
	_add_mesh_box(boat, Vector3(0.0, 0.56, 0.0), Vector3(1.5, 0.12, 3.8), mats["wood_planks"])
	_add_mesh_box(boat, Vector3(0.0, 2.0, -0.3), Vector3(0.14, 3.4, 0.14), mats["wood_dark"])


func _on_hearthshore_reached(body: Node3D) -> void:
	if _chapter_complete_triggered:
		return
	if body == null or (body.name != "Player" and not body.is_in_group("player")):
		return
	_chapter_complete_triggered = true
	if "player_hud" in body and body.player_hud != null and body.player_hud.has_method("set_zone_name"):
		body.player_hud.set_zone_name("HEARTHSHORE COAST")
	if body.has_signal("banner_requested"):
		body.banner_requested.emit(
			"HEARTHSHORE COAST  ·  CHAPTER I COMPLETE (YVES ISLES)",
			Color(1.0, 0.90, 0.50),
			150
		)


# ---------------------------------------------------------------------------
# DISTANT HORIZON SILHOUETTES (Colossal Broken Aqueducts & Leaning Watchtowers)
# ---------------------------------------------------------------------------

func _build_horizon_landmarks(parent: Node3D, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "HorizonSilhouettes"
	parent.add_child(root)

	# 1. Colossal Broken Pointed-Arch Viaducts marching across the misty northern sea (Z = -246)
	var aq_z := -246.0
	var arch_xs := [-160.0, -124.0, -88.0, -42.0, -6.0, 36.0, 74.0]
	for idx in range(arch_xs.size()):
		var ax: float = arch_xs[idx]
		var arch_root := Node3D.new()
		arch_root.position = Vector3(ax, SEA_LEVEL_Y - 8.0, aq_z)
		root.add_child(arch_root)

		var pillar_h := 44.0 if (idx % 2 == 0) else 39.0
		_add_static_box(arch_root, Vector3(-11.0, pillar_h * 0.5, 0.0), Vector3(5.6, pillar_h, 6.4), mats["stone_dark"])
		_add_static_box(arch_root, Vector3(11.0, pillar_h * 0.5, 0.0), Vector3(5.6, pillar_h, 6.4), mats["stone_dark"])
		if idx != 2 and idx != 5:
			_add_static_box(arch_root, Vector3(0.0, pillar_h + 2.2, 0.0), Vector3(28.0, 5.2, 6.8), mats["stone_light"])
			_add_static_box(arch_root, Vector3(-6.4, pillar_h - 3.0, 0.0), Vector3(5.0, 5.2, 6.0), mats["stone_dark"], Vector3(0.0, 0.0, -0.58))
			_add_static_box(arch_root, Vector3(6.4, pillar_h - 3.0, 0.0), Vector3(5.0, 5.2, 6.0), mats["stone_dark"], Vector3(0.0, 0.0, 0.58))
		else:
			_add_static_box(arch_root, Vector3(-7.0, pillar_h + 1.4, 0.0), Vector3(10.0, 4.4, 6.4), mats["stone_light"], Vector3(0.0, 0.0, -0.14))

		if idx % 2 == 0:
			var shaft := PsxLightShaft.new()
			shaft.shaft_shape = "frustum"
			shaft.light_color = Color(0.95, 0.90, 0.58, 1.0)
			shaft.beam_alpha = 0.11
			shaft.length = 48.0
			shaft.top_size = Vector2(10.0, 5.0)
			shaft.bottom_size = Vector2(20.0, 10.0)
			shaft.spawn_dust_motes = false
			shaft.position = Vector3(0.0, pillar_h - 1.5, 1.5)
			shaft.rotation = Vector3(-0.30, 0.0, 0.16)
			arch_root.add_child(shaft)

		var aq_mist := PsxMistCard.new()
		aq_mist.mist_color = Color(0.66, 0.68, 0.52, 1.0)
		aq_mist.mist_alpha = 0.22
		aq_mist.card_size = Vector2(44.0, 14.0)
		aq_mist.layer_count = 2
		aq_mist.drift_speed = 0.008
		aq_mist.position = Vector3(0.0, 9.0, 5.0)
		arch_root.add_child(aq_mist)

	# 2. Leaning & Crumbling Watchtowers on the misty coastal ridges & eastern mainland bluffs
	var towers := [
		{"pos": Vector2(12.0, -76.0), "r": 3.4, "h": 17.5, "tilt": Vector3(0.05, 0.0, -0.14), "spire": false},
		{"pos": Vector2(-86.0, 26.0), "r": 3.2, "h": 16.0, "tilt": Vector3(0.06, 0.2, 0.15), "spire": true},
		{"pos": Vector2(218.0, -92.0), "r": 4.2, "h": 22.0, "tilt": Vector3(-0.04, 0.3, -0.12), "spire": false},
		{"pos": Vector2(226.0, -162.0), "r": 4.6, "h": 19.5, "tilt": Vector3(0.04, -0.2, 0.08), "spire": false},
		{"pos": Vector2(108.0, 174.0), "r": 2.9, "h": 13.5, "tilt": Vector3(-0.05, 0.4, -0.10), "spire": false},
	]
	for t in towers:
		var tp: Vector2 = t["pos"]
		var ty := maxf(get_terrain_height(tp.x, tp.y), 2.0)
		var tower := StaticBody3D.new()
		tower.position = Vector3(tp.x, ty - 2.0, tp.y)
		tower.rotation = t["tilt"]
		root.add_child(tower)

		var tr: float = float(t["r"])
		var th: float = float(t["h"])
		_add_static_cylinder(tower, Vector3(0.0, th * 0.5, 0.0), tr * 0.90, tr, th, 8, mats["stone_dark"])
		if bool(t["spire"]):
			var cone := CylinderMesh.new()
			cone.top_radius = 0.08
			cone.bottom_radius = tr * 1.12
			cone.height = 5.4
			cone.radial_segments = 8
			var smi := MeshInstance3D.new()
			smi.mesh = cone
			smi.material_override = mats["stone_moss"]
			smi.position.y = th + 2.6
			tower.add_child(smi)
		else:
			for bi in range(6):
				var a := (TAU / 6.0) * float(bi)
				if bi == 2:
					continue
				_add_mesh_box(
					tower,
					Vector3(cos(a) * tr * 0.82, th + 0.65, sin(a) * tr * 0.82),
					Vector3(1.25, 1.4, 1.0),
					mats["stone_light"],
					Vector3(0.0, -a, 0.0)
				)


# ---------------------------------------------------------------------------
# ARCHED STONE VIADUCT BRIDGE BUILDER
# ---------------------------------------------------------------------------

func _build_arched_stone_bridge(
	parent: Node3D,
	bridge_name: String,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	arch_count: int,
	mats: Dictionary
) -> void:
	var root := Node3D.new()
	root.name = bridge_name
	var mid := (start_pos + end_pos) * 0.5
	var delta := end_pos - start_pos
	var horiz_len := Vector2(delta.x, delta.z).length()
	var total_len := delta.length()
	var yaw := atan2(delta.x, delta.z)
	var pitch := -atan2(delta.y, horiz_len)

	root.position = mid
	root.rotation = Vector3(0.0, yaw, 0.0)
	parent.add_child(root)

	var deck_holder := Node3D.new()
	deck_holder.rotation.x = pitch
	root.add_child(deck_holder)

	_add_static_box(deck_holder, Vector3(0.0, -0.28, 0.0), Vector3(width, 0.56, total_len + 4.4), mats["flagstone"])

	var half_w := width * 0.5 + 0.28
	var segs := maxi(4, int(total_len / 5.5))
	for si in range(segs):
		var zc := lerpf(-total_len * 0.47, total_len * 0.47, float(si) / float(maxi(1, segs - 1)))
		var p_len := (total_len / float(segs)) * 0.88
		if not (segs >= 8 and si == 3):
			_add_static_box(deck_holder, Vector3(-half_w, 0.66, zc), Vector3(0.62, 1.32, p_len), mats["stone_parapet"])
		if not (segs >= 8 and si == 6):
			_add_static_box(deck_holder, Vector3(half_w, 0.66, zc), Vector3(0.62, 1.32, p_len), mats["stone_parapet"])

	for pi in range(arch_count + 1):
		var t := float(pi) / float(arch_count)
		var pz := lerpf(-horiz_len * 0.46, horiz_len * 0.46, t)
		var deck_y := lerpf(start_pos.y - mid.y, end_pos.y - mid.y, t)
		var pier_h := (deck_y + mid.y) - (SEABED_Y - 2.0)
		var pier_cy := deck_y - pier_h * 0.5 - 0.40
		_add_static_box(root, Vector3(0.0, pier_cy, pz), Vector3(width + 1.0, pier_h, 2.8), mats["stone_dark"])
		if pi < arch_count:
			var span_z := (horiz_len * 0.92) / float(arch_count)
			var arch_z := pz + span_z * 0.5
			_add_mesh_box(root, Vector3(0.0, deck_y - 2.2, arch_z - span_z * 0.28), Vector3(width + 0.5, 3.6, 2.0), mats["stone_light"], Vector3(0.52, 0.0, 0.0))
			_add_mesh_box(root, Vector3(0.0, deck_y - 2.2, arch_z + span_z * 0.28), Vector3(width + 0.5, 3.6, 2.0), mats["stone_light"], Vector3(-0.52, 0.0, 0.0))

	for end_sign: float in [-1.0, 1.0]:
		var bz: float = end_sign * (horiz_len * 0.5 - 0.6)
		var by: float = (end_pos.y - mid.y) if end_sign > 0.0 else (start_pos.y - mid.y)
		_add_brazier(root, Vector3(-half_w - 0.15, by, bz), mats, 2.2)
		_add_brazier(root, Vector3(half_w + 0.15, by, bz), mats, 2.2)


# ---------------------------------------------------------------------------
# TREES (Limgrave Golden-Amber Autumn Oaks + Highland Dark Olive Pines)
# ---------------------------------------------------------------------------

func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trees_root := Node3D.new()
	trees_root.name = "Trees"
	parent.add_child(trees_root)

	# Authentic furrowed vertical oak bark (UV-mapped psx_wood.png — zero mossy plank mush!)
	var trunk_mat := PsxTexturePalette.make_psx_uv_material(Color(0.96, 0.88, 0.78), "wood", Vector2(2.0, 2.8))
	var branch_mat := PsxTexturePalette.make_psx_uv_material(Color(0.84, 0.76, 0.68), "wood", Vector2(1.5, 2.0))
	# Rich layered PS1/PS2 dark-fantasy foliage (darker shaded understory + warm sunlit upper crowns!)
	var gold_crown := PsxTexturePalette.make_psx_uv_material(Color(1.08, 0.76, 0.26), "leaves", Vector2(2.4, 1.8))
	var gold_under := PsxTexturePalette.make_psx_uv_material(Color(0.68, 0.44, 0.16), "leaves", Vector2(2.2, 1.6))
	var amber_crown := PsxTexturePalette.make_psx_uv_material(Color(0.94, 0.58, 0.22), "leaves", Vector2(2.4, 1.8))
	var olive_crown := PsxTexturePalette.make_psx_uv_material(Color(0.62, 0.74, 0.48), "leaves", Vector2(2.4, 1.8))
	var olive_under := PsxTexturePalette.make_psx_uv_material(Color(0.36, 0.48, 0.34), "leaves", Vector2(2.2, 1.6))
	var pine_crown := PsxTexturePalette.make_psx_uv_material(Color(0.46, 0.62, 0.46), "leaves", Vector2(2.6, 1.8))
	var pine_under := PsxTexturePalette.make_psx_uv_material(Color(0.28, 0.40, 0.34), "leaves", Vector2(2.4, 1.6))

	# Hero golden-oak groves framing the Gothic Chapel, Hamlet Meadow & Starter Islet Hills
	var hero_trees := [
		Vector2(-6.0, 30.0), Vector2(-4.0, 18.0), Vector2(-12.0, 10.0), Vector2(-24.0, 14.0),
		Vector2(-74.0, 44.0), Vector2(-78.0, 24.0), Vector2(-58.0, 56.0),
		Vector2(-16.0, -40.0), Vector2(-18.0, -60.0), Vector2(-46.0, -34.0),
		Vector2(62.0, 186.0), Vector2(96.0, 170.0), Vector2(40.0, 162.0), Vector2(72.0, 142.0),
		Vector2(188.0, -124.0), Vector2(194.0, -104.0), Vector2(170.0, -96.0),
	]
	for hp in hero_trees:
		var hy := get_terrain_height(hp.x, hp.y)
		if hy < 2.2:
			continue
		var top_m: Material = gold_crown if rng.randf() < 0.6 else amber_crown
		_place_tree(trees_root, Vector3(hp.x, hy - 0.28, hp.y), rng.randf_range(1.15, 1.70), rng.randf_range(0.0, TAU), false, trunk_mat, branch_mat, top_m, gold_under)

	var placed := 0
	var attempts := 0
	while placed < tree_count and attempts < tree_count * 12:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 14.0, terrain_max_x - 14.0)
		var z := rng.randf_range(terrain_min_z + 14.0, terrain_max_z - 14.0)
		if is_in_cleared_playzone(x, z, 2.8) or get_road_distance(x, z) < 5.6:
			continue
		if get_terrain_slope_y(x, z) < 0.78:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.5 or y > 36.0:
			continue

		var is_golden := rng.randf() < 0.48
		var is_pine := (not is_golden) and (rng.randf() < 0.58)
		var top_m: Material = (gold_crown if rng.randf() < 0.55 else amber_crown) if is_golden else (pine_crown if is_pine else olive_crown)
		var bot_m: Material = gold_under if is_golden else (pine_under if is_pine else olive_under)
		_place_tree(trees_root, Vector3(x, y - 0.28, z), rng.randf_range(0.95, 1.85), rng.randf_range(0.0, TAU), is_pine, trunk_mat, branch_mat, top_m, bot_m)
		placed += 1


func _place_tree(
	parent: Node3D,
	pos: Vector3,
	scale_f: float,
	yaw: float,
	is_pine: bool,
	trunk_mat: Material,
	branch_mat: Material,
	crown_mat: Material,
	under_mat: Material
) -> void:
	var tree_body := StaticBody3D.new()
	tree_body.position = pos
	tree_body.rotation.y = yaw
	tree_body.scale = Vector3.ONE * scale_f
	parent.add_child(tree_body)

	var trunk_col := CollisionShape3D.new()
	var col_cyl := CylinderShape3D.new()
	col_cyl.radius = 0.34
	col_cyl.height = 3.4
	trunk_col.shape = col_cyl
	trunk_col.position.y = 1.7
	tree_body.add_child(trunk_col)

	if is_pine:
		_populate_pine_tree(tree_body, trunk_mat, crown_mat, under_mat)
	else:
		_populate_canopy_tree(tree_body, trunk_mat, branch_mat, crown_mat, under_mat)


func _populate_pine_tree(tree: Node3D, trunk_mat: Material, crown_mat: Material, under_mat: Material) -> void:
	# Tapered gnarled pine trunk with root flare (Bark_ prefix skips box-edge shader)
	var trunk := MeshInstance3D.new()
	trunk.name = "Bark_PineTrunk"
	var tm := CylinderMesh.new()
	tm.top_radius = 0.12
	tm.bottom_radius = 0.34
	tm.height = 3.6
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.75
	tree.add_child(trunk)

	# 4 staggered tilted overhanging pine bough skirts (darker shadowed lower tiers -> sunlit crown)
	var tiers := [
		{"y": 2.55, "r": 2.05, "h": 1.65, "tilt": Vector3(0.06, 0.2, -0.05), "dark": true},
		{"y": 3.65, "r": 1.68, "h": 1.75, "tilt": Vector3(-0.05, 0.9, 0.06), "dark": true},
		{"y": 4.80, "r": 1.24, "h": 1.70, "tilt": Vector3(0.05, 1.8, -0.04), "dark": false},
		{"y": 5.95, "r": 0.78, "h": 1.65, "tilt": Vector3(-0.03, 2.5, 0.03), "dark": false},
	]
	for ti in range(tiers.size()):
		var tier: Dictionary = tiers[ti]
		var bough := MeshInstance3D.new()
		bough.name = "Foliage_PineTier_%d" % ti
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = float(tier["r"])
		cm.height = float(tier["h"])
		cm.radial_segments = 7
		cm.rings = 1
		bough.mesh = cm
		bough.material_override = under_mat if bool(tier["dark"]) else crown_mat
		bough.position.y = float(tier["y"])
		bough.rotation = tier["tilt"]
		tree.add_child(bough)


func _populate_canopy_tree(tree: Node3D, trunk_mat: Material, branch_mat: Material, crown_mat: Material, under_mat: Material) -> void:
	# Flared dark-bark oak trunk + 3 splayed branching limbs (zero smooth plastic spheres!)
	var trunk := MeshInstance3D.new()
	trunk.name = "Bark_OakTrunk"
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.48
	tm.height = 3.1
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.50
	trunk.rotation.z = 0.07
	tree.add_child(trunk)

	var limbs := [
		{"pos": Vector3(0.55, 3.05, 0.30), "rot": Vector3(0.32, 0.4, -0.58), "h": 1.75},
		{"pos": Vector3(-0.52, 2.95, -0.25), "rot": Vector3(-0.28, -0.6, 0.55), "h": 1.65},
		{"pos": Vector3(-0.10, 3.25, 0.45), "rot": Vector3(0.52, 0.2, 0.14), "h": 1.55},
	]
	for li in range(limbs.size()):
		var lb: Dictionary = limbs[li]
		var br := MeshInstance3D.new()
		br.name = "Bark_Limb_%d" % li
		var bm := CylinderMesh.new()
		bm.top_radius = 0.09
		bm.bottom_radius = 0.18
		bm.height = float(lb["h"])
		bm.radial_segments = 5
		bm.rings = 1
		br.mesh = bm
		br.material_override = branch_mat
		br.position = lb["pos"]
		br.rotation = lb["rot"]
		tree.add_child(br)

	# Layered faceted polygonal umbrella boughs (flattened irregular 7-sided canopies, darker underneath!)
	var boughs := [
		{"pos": Vector3(0.25, 3.70, 0.15), "r_top": 1.35, "r_bot": 2.35, "h": 1.15, "rot": Vector3(0.08, 0.3, -0.06), "dark": true},
		{"pos": Vector3(-1.05, 3.50, -0.55), "r_top": 0.95, "r_bot": 1.65, "h": 0.95, "rot": Vector3(-0.12, 1.2, 0.14), "dark": true},
		{"pos": Vector3(1.15, 3.55, 0.55), "r_top": 0.90, "r_bot": 1.55, "h": 0.92, "rot": Vector3(0.10, 2.1, -0.14), "dark": true},
		{"pos": Vector3(0.15, 4.45, 0.05), "r_top": 0.55, "r_bot": 2.05, "h": 1.25, "rot": Vector3(-0.06, 0.8, 0.05), "dark": false},
		{"pos": Vector3(-0.65, 4.25, 0.55), "r_top": 0.45, "r_bot": 1.42, "h": 0.98, "rot": Vector3(0.10, 1.9, 0.08), "dark": false},
		{"pos": Vector3(0.85, 4.20, -0.45), "r_top": 0.42, "r_bot": 1.38, "h": 0.95, "rot": Vector3(-0.08, 2.7, -0.09), "dark": false},
	]
	for bi in range(boughs.size()):
		var bg: Dictionary = boughs[bi]
		var canopy := MeshInstance3D.new()
		canopy.name = "Foliage_OakBough_%d" % bi
		var cm := CylinderMesh.new()
		cm.top_radius = float(bg["r_top"])
		cm.bottom_radius = float(bg["r_bot"])
		cm.height = float(bg["h"])
		cm.radial_segments = 7
		cm.rings = 1
		canopy.mesh = cm
		canopy.material_override = under_mat if bool(bg["dark"]) else crown_mat
		canopy.position = bg["pos"]
		canopy.rotation = bg["rot"]
		tree.add_child(canopy)


# ---------------------------------------------------------------------------
# HIGHLAND SHRUBS, GRANITE OUTCROPS & BOULDERS
# ---------------------------------------------------------------------------

func _build_bushes(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "Bushes"
	parent.add_child(root)

	var bush_dark := PsxTexturePalette.make_psx_uv_material(Color(0.42, 0.56, 0.40), "leaves", Vector2(2.0, 1.6))
	var bush_mid := PsxTexturePalette.make_psx_uv_material(Color(0.64, 0.74, 0.48), "leaves", Vector2(2.0, 1.6))
	var bush_gold := PsxTexturePalette.make_psx_uv_material(Color(0.96, 0.68, 0.24), "leaves", Vector2(2.0, 1.6))

	var mound_mesh := CylinderMesh.new()
	mound_mesh.top_radius = 0.24
	mound_mesh.bottom_radius = 0.78
	mound_mesh.height = 0.78
	mound_mesh.radial_segments = 6
	mound_mesh.rings = 1

	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 12.0, terrain_max_x - 12.0)
		var z := rng.randf_range(terrain_min_z + 12.0, terrain_max_z - 12.0)
		if is_in_cleared_playzone(x, z, 0.8) or get_road_distance(x, z) < 3.6:
			continue
		if get_terrain_slope_y(x, z) < 0.74:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.0 or y > 34.0:
			continue

		var bush := Node3D.new()
		bush.position = Vector3(x, y + 0.14, z)
		bush.rotation.y = rng.randf_range(0.0, TAU)
		var s := rng.randf_range(0.75, 1.55)
		bush.scale = Vector3(s, s * rng.randf_range(0.75, 1.05), s)
		root.add_child(bush)

		var mat := bush_gold if rng.randf() < 0.26 else (bush_dark if rng.randf() < 0.52 else bush_mid)
		for oi in range(3):
			var off: Vector3 = [Vector3.ZERO, Vector3(0.45, -0.06, 0.22), Vector3(-0.38, -0.08, -0.24)][oi]
			var m := MeshInstance3D.new()
			m.name = "Foliage_Bush_%d" % oi
			m.mesh = mound_mesh
			m.material_override = mat
			m.position = off
			m.rotation = Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(0.0, TAU), rng.randf_range(-0.14, 0.14))
			m.scale = Vector3.ONE * rng.randf_range(0.65, 1.05)
			bush.add_child(m)
		placed += 1


func _build_rocks_and_outcrops(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "RocksAndOutcrops"
	parent.add_child(root)

	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0
	boulder_mesh.height = 1.32
	boulder_mesh.radial_segments = 5
	boulder_mesh.rings = 2

	var placed := 0
	var attempts := 0
	while placed < rock_count and attempts < rock_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 12.0, terrain_max_x - 12.0)
		var z := rng.randf_range(terrain_min_z + 12.0, terrain_max_z - 12.0)
		if is_in_cleared_playzone(x, z, 2.0) or get_road_distance(x, z) < 4.6:
			continue
		var y := get_terrain_height(x, z)
		if y < -0.5:
			continue

		# Broad weathered grey Scottish granite slabs & coastal boulders (Image 1 foreground!)
		var sx := rng.randf_range(1.4, 5.2)
		var sy := rng.randf_range(0.65, 2.6)
		var sz := rng.randf_range(1.4, 4.6)

		var body := StaticBody3D.new()
		body.position = Vector3(x, y + sy * 0.12, z)
		body.rotation = Vector3(rng.randf_range(-0.20, 0.20), rng.randf_range(0.0, TAU), rng.randf_range(-0.20, 0.20))
		root.add_child(body)

		var mi := MeshInstance3D.new()
		mi.mesh = boulder_mesh
		mi.material_override = mats["granite_pale"] if rng.randf() < 0.45 else mats["cliff_rock"]
		mi.scale = Vector3(sx, sy, sz)
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(sx * 1.35, sy * 1.05, sz * 1.35)
		col.shape = box
		body.add_child(col)
		placed += 1


# ---------------------------------------------------------------------------
# SWAYING 1-TRIANGLE LIMGRAVE GRASS + WILDFLOWER ACCENTS (Single Draw Call)
# ---------------------------------------------------------------------------

func _build_grass_and_wildflowers(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.10)
	blade_mesh.surface_set_material(0, PsxTexturePalette.make_grass_flake_material(0.14, 2.1))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade_mesh
	mm.instance_count = grass_count

	# Focus grass sampling densely across the 3 playable meadow basins (Starter Islet, Main Isle, Hearthshore Coast)
	var meadow_zones := [
		Rect2(-10.0, 102.0, 130.0, 120.0),   # Starter Islet moorland
		Rect2(-120.0, -145.0, 170.0, 225.0), # Main Yves Isle valleys, chapel & ridge
		Rect2(124.0, -172.0, 96.0, 100.0),   # Hearthshore Coastal meadows
	]

	var placed := 0
	var attempts := 0
	var max_attempts := grass_count * 6
	var clump_center := Vector2.ZERO
	var clump_left := 0
	var actual_min_h := 99.0
	var actual_max_h := 0.0

	while placed < grass_count and attempts < max_attempts:
		attempts += 1
		var x := 0.0
		var z := 0.0
		if clump_left > 0:
			var ang := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(0.06, 0.48)
			x = clump_center.x + cos(ang) * r
			z = clump_center.y + sin(ang) * r
			clump_left -= 1
		else:
			var zroll := rng.randf()
			var rect: Rect2 = meadow_zones[0] if zroll < 0.25 else (meadow_zones[1] if zroll < 0.80 else meadow_zones[2])
			x = rng.randf_range(rect.position.x, rect.position.x + rect.size.x)
			z = rng.randf_range(rect.position.y, rect.position.y + rect.size.y)
			if rng.randf() < 0.72:
				clump_center = Vector2(x, z)
				clump_left = rng.randi_range(3, 5)

		if is_in_cleared_playzone(x, z, 0.0) or get_road_distance(x, z) < 3.6:
			continue
		if get_terrain_slope_y(x, z) < 0.80:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.4 or y > 28.0:
			continue

		var yaw := rng.randf_range(0.0, TAU)
		var lean_x := rng.randf_range(-0.22, 0.24)
		var roll_z := rng.randf_range(-0.14, 0.14)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean_x) * Basis(Vector3.FORWARD, roll_z)

		var h_m := rng.randf_range(PsxTexturePalette.MIN_GRASS_HEIGHT, PsxTexturePalette.MAX_GRASS_HEIGHT)
		var w_m := rng.randf_range(0.56, 1.18) * lerpf(0.80, 1.20, (h_m - PsxTexturePalette.MIN_GRASS_HEIGHT) / maxf(0.05, PsxTexturePalette.MAX_GRASS_HEIGHT - PsxTexturePalette.MIN_GRASS_HEIGHT))
		var d_m := rng.randf_range(0.65, 1.50)
		actual_min_h = minf(actual_min_h, h_m)
		actual_max_h = maxf(actual_max_h, h_m)
		mm.set_instance_transform(
			placed,
			Transform3D(rot.scaled_local(Vector3(w_m, h_m, d_m)), Vector3(x, y - 0.03, z))
		)
		if rng.randf() < 0.03:
			mm.set_instance_color(placed, Color(0.88, 0.62, 1.06) if rng.randf() < 0.65 else Color(1.12, 1.06, 0.86))
		else:
			mm.set_instance_color(placed, PsxTexturePalette.sample_natural_grass_tone(rng))
		placed += 1

	mm.visible_instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("min_blade_height", actual_min_h)
	mmi.set_meta("max_blade_height", actual_max_h)
	parent.add_child(mmi)


# ---------------------------------------------------------------------------
# SHARED ARCHITECTURE, PROP & ENTITY HELPERS
# ---------------------------------------------------------------------------

func _spawn_skeleton(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var enemy := SKELETON_ENEMY_SCENE.instantiate()
	enemy.name = node_name
	enemy.position = pos
	enemy.rotation.y = yaw
	enemy.set("max_hp", hp_val)
	enemy.set("attack_damage", dmg_val)
	parent.add_child(enemy)


func _add_brazier(parent: Node3D, pos: Vector3, mats: Dictionary, energy: float = 2.0) -> void:
	_add_static_box(parent, pos + Vector3(0.0, 0.58, 0.0), Vector3(0.68, 1.16, 0.68), mats["stone_dark"])
	_add_mesh_box(parent, pos + Vector3(0.0, 1.24, 0.0), Vector3(0.50, 0.24, 0.50), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 1.62, 0.0)
	light.light_color = Color(1.0, 0.68, 0.30)
	light.light_energy = energy
	light.omni_range = 10.5
	light.shadow_enabled = false
	parent.add_child(light)


func _add_wall_sconce(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	_add_mesh_box(parent, pos, Vector3(0.26, 0.36, 0.26), mats["iron"])
	_add_mesh_box(parent, pos + Vector3(0.0, 0.26, 0.0), Vector3(0.24, 0.24, 0.24), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.38, 0.0)
	light.light_color = Color(1.0, 0.66, 0.28)
	light.light_energy = 2.6
	light.omni_range = 13.0
	light.shadow_enabled = false
	parent.add_child(light)


func _add_crystal_shard(parent: Node3D, pos: Vector3, rad: float, height: float, rot: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = rad
	cm.height = height
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.45, 0.0)
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_crates_and_barrels(parent: Node3D, pos: Vector3, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	_add_static_box(parent, pos + Vector3(0.0, 0.42, 0.0), Vector3(0.86, 0.84, 0.86), mats["crate"], Vector3(0.0, rng.randf_range(0.0, 1.1), 0.0))
	var barrel := StaticBody3D.new()
	barrel.position = pos + Vector3(0.95, 0.48, 0.25)
	parent.add_child(barrel)
	var bm := CylinderMesh.new()
	bm.top_radius = 0.30
	bm.bottom_radius = 0.32
	bm.height = 0.96
	bm.radial_segments = 7
	var bmi := MeshInstance3D.new()
	bmi.mesh = bm
	bmi.material_override = mats["barrel"]
	barrel.add_child(bmi)
	var bcol := CollisionShape3D.new()
	var bcs := CylinderShape3D.new()
	bcs.radius = 0.33
	bcs.height = 0.96
	bcol.shape = bcs
	barrel.add_child(bcol)


func _add_mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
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


func _add_static_cylinder(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	segs: int,
	mat: Material
) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = maxf(top_r, bot_r)
	cs.height = height
	col.shape = cs
	sb.add_child(col)
