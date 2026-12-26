@tool
extends Node3D

# ETERNAFALL — Chapter 1: YVES ISLES (Points 1 -> 8 Total Reconstruction)
# Visual Direction: Elden Ring Limgrave / Stormveil golden-ochre & storm-jade PSX aesthetic
#   Point 1 (31, 61)   : Mystical Wither Storm Awakening Altar + shattered Withershards + Soul Shrine
#   Point 2 (26->12)   : Control Onboarding Trail (Move/Sprint -> Jump -> 1.34m Vault -> Roll -> 1.44m Crouch)
#   Bridge 2->3        : Ancient stone arch bridge across misty sea strait
#   Point 3 (-8, 14)   : Ruined Hamlet, Broken Gothic Chapel & Stepped Belltower, Pillar Hallway, Skeletons
#   Point 4 (-6, -16)  : Elevated Hilltop Crossroads, Soul Shrine, Guide Story NPC (Vaelen)
#   Point 5 (-20->-50) : Twin-Towered Cliffside Gatehouse & Enclosed Subterranean Crypt Dungeon + Lever Gate
#   Point 6 (-50, -52) : Sunken Shattered-Dome Boss Rotunda (Shard Golem -> Sacred Bridge Key + Shortcut)
#   Point 7 (10, -38)  : Fortified Sacred Mainland Bridge & Key-Locked Portcullis Gate
#   Point 8 (68, -38)  : Hearthshore Coastal Settlement (Mainland Arrival · Chapter I Complete)

@export var terrain_min_x: float = -96.0
@export var terrain_max_x: float = 114.0
@export var terrain_min_z: float = -102.0
@export var terrain_max_z: float = 90.0
@export var cell_size: float = 2.5
@export var tree_count: int = 135
@export var bush_count: int = 210
@export var rock_count: int = 95
@export var grass_count: int = 62000
@export var world_seed: int = 1337

const GENERATED_CONTAINER_NAME := "_GeneratedYvesIsles"
const SEA_LEVEL_Y: float = -2.2
const SEABED_Y: float = -5.6
const DUNGEON_FLOOR_Y: float = 5.0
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
var _next_flash_timer: float = 5.2
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.56
var _base_sun_energy: float = 0.90
var _base_sun_color: Color = Color(0.96, 0.90, 0.72, 1.0)

var _floating_shards: Array[Node3D] = []
var _shard_base_ys: Array[float] = []
var _shard_phase: float = 0.0

var _boss_shortcut_gate: StaticBody3D = null
var _boss_shortcut_closed_y: float = 7.1
var _boss_shortcut_open: bool = false
var _bridge_key_beacon: Node3D = null
var _boss_defeated_handled: bool = false
var _chapter_complete_triggered: bool = false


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
	var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw:
		# Aim NNW (+28 deg) so Point 1 Altar -> Strait -> Chapel -> Cliff Gatehouse -> Aqueducts frame the First Step
		cam_yaw.rotation.y = deg_to_rad(28.0)
	var vis := player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = atan2(-sin(deg_to_rad(28.0)), -cos(deg_to_rad(28.0)))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)
	_update_floating_shards(delta)
	if _boss_shortcut_open and _boss_shortcut_gate != null and is_instance_valid(_boss_shortcut_gate):
		var target_y := _boss_shortcut_closed_y + 4.8
		_boss_shortcut_gate.position.y = move_toward(_boss_shortcut_gate.position.y, target_y, 2.8 * delta)


func _update_floating_shards(delta: float) -> void:
	if _floating_shards.is_empty():
		return
	_shard_phase += delta
	for i in range(_floating_shards.size()):
		var shard := _floating_shards[i]
		if shard == null or not is_instance_valid(shard):
			continue
		var base_y: float = _shard_base_ys[i]
		shard.position.y = base_y + sin(_shard_phase * 1.85 + float(i) * 1.15) * 0.22
		shard.rotation.y += delta * (0.45 if i % 2 == 0 else -0.38)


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
# TOPOGRAPHY & HEIGHTFIELD (3 Landmasses matching Witherfeld Map Points 1 -> 8)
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


static func _island_a_mask(x: float, z: float) -> float:
	# Starter Islet (Points 1 & 2): organic ellipse around (24, 54) + NW bridgehead lobe (11.5, 39.5)
	var rel := Vector2((x - 24.0) / 21.0, (z - 54.0) / 19.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.06 * sin(ang * 3.0 + 0.7) + 0.04 * cos(ang * 5.0 - 0.4)
	var m_main := 1.0 - smoothstep(0.82 + warp, 1.06 + warp, rel.length())
	var d_lobe := Vector2(x - 11.5, z - 39.5).length()
	var m_lobe := 1.0 - smoothstep(4.6, 7.2, d_lobe)
	return maxf(m_main, m_lobe)


static func _island_b_mask(x: float, z: float) -> float:
	# Main Yves Isle (Points 3..7): core ellipse + SE landing + chapel headland + NW Boss Rotunda crag + NE Sacred Headland
	var rel := Vector2((x + 24.0) / 46.0, (z + 18.0) / 46.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.05 * sin(ang * 3.0 - 0.6) + 0.035 * cos(ang * 5.0 + 0.9)
	var m_core := 1.0 - smoothstep(0.84 + warp, 1.05 + warp, rel.length())

	var m_se_land := 1.0 - smoothstep(5.4, 8.2, Vector2(x + 1.0, z - 26.5).length())
	var m_chapel := 1.0 - smoothstep(10.0, 14.5, Vector2(x - 0.5, z - 11.5).length())
	var m_rotunda := 1.0 - smoothstep(20.5, 26.5, Vector2(x + 50.0, z + 52.0).length())
	var m_headland := 1.0 - smoothstep(8.2, 12.2, Vector2(x - 10.0, z + 38.0).length())

	return maxf(maxf(m_core, m_se_land), maxf(maxf(m_chapel, m_rotunda), m_headland))


static func _island_c_mask(x: float, z: float) -> float:
	# Mainland Hearthshore Coastal Settlement (Point 8): coastal peninsula around (74, -38) with NW harbor cove
	var rel := Vector2((x - 76.0) / 28.0, (z + 38.0) / 26.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.05 * sin(ang * 4.0 + 0.3)
	var m_main := 1.0 - smoothstep(0.84 + warp, 1.06 + warp, rel.length())
	var m_bridge_land := 1.0 - smoothstep(6.2, 9.6, Vector2(x - 53.5, z + 38.0).length())
	var m := maxf(m_main, m_bridge_land)
	# Carve out NW harbor cove so the Wooden Pier (62, -51) juts out over water!
	var cove_d := Vector2((x - 60.5) / 8.5, (z + 54.0) / 7.5).length()
	var cove_cut := 1.0 - smoothstep(0.75, 1.15, cove_d)
	return clampf(m * (1.0 - cove_cut), 0.0, 1.0)


static func get_dungeon_excavation_mask(x: float, z: float) -> float:
	# Returns 1.0 inside the excavated subterranean dungeon halls & Boss Rotunda footprint
	# (depresses terrain smoothly below Y=5.0m floor slabs so ZERO terrain ever clips dungeon interiors!)
	var p := Vector2(x, z)
	var d_h1 := _seg_dist(p, Vector2(-24.0, -16.0), Vector2(-38.0, -16.0))
	var d_h2 := _seg_dist(p, Vector2(-38.0, -16.0), Vector2(-38.0, -32.0))
	var d_h3 := _seg_dist(p, Vector2(-38.0, -32.0), Vector2(-50.0, -32.0))
	var d_entry := _seg_dist(p, Vector2(-50.0, -32.0), Vector2(-50.0, -40.0))
	var hall_d := minf(minf(d_h1, d_h2), minf(d_h3, d_entry))
	var m_halls := 1.0 - smoothstep(4.6, 7.6, hall_d)
	var m_rotunda := 1.0 - smoothstep(17.5, 21.5, p.distance_to(Vector2(-50.0, -52.0)))
	return maxf(m_halls, m_rotunda)


static func get_road_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 999.0
	# Point 1 -> Point 2 Onboarding Trail -> Bridgehead A
	d = minf(d, _seg_dist(p, Vector2(31.0, 61.0), Vector2(25.0, 52.0)))
	d = minf(d, _seg_dist(p, Vector2(25.0, 52.0), Vector2(11.0, 38.5)))
	# Point 3 Landing -> Hamlet Plaza -> Pillar Hallway -> Stair Foot
	d = minf(d, _seg_dist(p, Vector2(-1.0, 26.5), Vector2(-8.0, 14.0)))
	d = minf(d, _seg_dist(p, Vector2(-8.0, 14.0), Vector2(-6.0, 0.0)))
	d = minf(d, _seg_dist(p, Vector2(-8.0, 14.0), Vector2(-14.0, 14.0)))
	d = minf(d, _seg_dist(p, Vector2(-8.0, 14.0), Vector2(0.0, 12.0)))
	# Point 3 -> Point 4 Stairway
	d = minf(d, _seg_dist(p, Vector2(-6.0, 0.0), Vector2(-6.0, -16.0)))
	# Point 4 -> Point 5 Dungeon Gatehouse
	d = minf(d, _seg_dist(p, Vector2(-6.0, -16.0), Vector2(-21.0, -16.0)))
	# Point 4 -> Point 7 Sacred Bridge Headland
	d = minf(d, _seg_dist(p, Vector2(-6.0, -16.0), Vector2(4.0, -28.0)))
	d = minf(d, _seg_dist(p, Vector2(4.0, -28.0), Vector2(11.5, -38.0)))
	# Point 6 Boss Shortcut -> Point 7
	d = minf(d, _seg_dist(p, Vector2(-34.0, -52.0), Vector2(-16.0, -46.0)))
	d = minf(d, _seg_dist(p, Vector2(-16.0, -46.0), Vector2(4.0, -40.0)))
	d = minf(d, _seg_dist(p, Vector2(4.0, -40.0), Vector2(10.0, -38.0)))
	# Point 8 Hearthshore Village Roads & Pier Approach
	d = minf(d, _seg_dist(p, Vector2(52.0, -38.0), Vector2(72.0, -38.0)))
	d = minf(d, _seg_dist(p, Vector2(66.0, -38.0), Vector2(64.0, -45.5)))
	d = minf(d, _seg_dist(p, Vector2(70.0, -38.0), Vector2(74.0, -31.5)))
	return d


static func is_in_cleared_playzone(x: float, z: float, extra_pad: float = 0.0) -> bool:
	var p := Vector2(x, z)
	# Underwater or steep coastal edge
	if get_terrain_height(x, z) < 1.2:
		return true
	# Point 1 Awakening Altar sanctuary
	if p.distance_to(Vector2(31.0, 61.5)) < (10.5 + extra_pad):
		return true
	# Point 2 Onboarding Trail corridor
	if _seg_dist(p, Vector2(27.0, 54.0), Vector2(10.5, 38.0)) < (5.2 + extra_pad):
		return true
	# Point 3 Hamlet Plaza, Cottage plot, Ruined shell, Chapel, Pillar Hallway
	if p.distance_to(Vector2(-8.0, 14.0)) < (7.5 + extra_pad):
		return true
	if x >= (-26.5 - extra_pad) and x <= (-12.0 + extra_pad) and z >= (8.0 - extra_pad) and z <= (20.5 + extra_pad):
		return true
	if p.distance_to(Vector2(2.5, 11.5)) < (8.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-16.0, 5.5)) < (5.5 + extra_pad):
		return true
	# Point 3->4 Stairway & Point 4 Hilltop Crossroads
	if _seg_dist(p, Vector2(-6.0, 1.0), Vector2(-6.0, -16.0)) < (5.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-6.0, -16.0)) < (10.5 + extra_pad):
		return true
	# Point 5 Dungeon & Point 6 Boss Rotunda (keep trees/grass out of interior!)
	if get_dungeon_excavation_mask(x, z) > 0.05:
		return true
	if p.distance_to(Vector2(-20.0, -16.0)) < (6.5 + extra_pad):
		return true
	# Point 6->7 Shortcut Trail & Point 7 Sacred Bridge Headland
	if _seg_dist(p, Vector2(-34.0, -52.0), Vector2(-16.0, -46.0)) < (4.5 + extra_pad):
		return true
	if _seg_dist(p, Vector2(-16.0, -46.0), Vector2(10.0, -38.0)) < (4.5 + extra_pad):
		return true
	if p.distance_to(Vector2(10.0, -38.0)) < (8.5 + extra_pad):
		return true
	# Point 8 Hearthshore Coastal Settlement plaza, houses & pier
	if p.distance_to(Vector2(66.0, -38.0)) < (12.0 + extra_pad):
		return true
	if x >= (67.5 - extra_pad) and x <= (81.5 + extra_pad) and z >= (-35.5 - extra_pad) and z <= (-21.0 + extra_pad):
		return true
	if p.distance_to(Vector2(76.0, -47.0)) < (7.5 + extra_pad):
		return true
	if p.distance_to(Vector2(62.5, -48.0)) < (6.5 + extra_pad):
		return true
	return false


static func get_terrain_height(x: float, z: float) -> float:
	var m_a := _island_a_mask(x, z)
	var m_b := _island_b_mask(x, z)
	var m_c := _island_c_mask(x, z)
	var land_mask := maxf(maxf(m_a, m_b), m_c)

	if land_mask <= 0.001:
		return SEABED_Y

	var p := Vector2(x, z)
	var micro_roll := (sin(x * 0.065) * cos(z * 0.058) * 0.95 + sin(x * 0.13 + z * 0.09) * 0.42)
	var land_h := 3.0

	# Choose dominant landmass elevation
	if m_a >= m_b and m_a >= m_c:
		# Island A — Starter Islet (Points 1 & 2): flat 3.0m coastal terrace with rocky western rim bump
		land_h = 3.0 + micro_roll * 0.45
		var rim_crag := smoothstep(0.60, 0.85, Vector2((x - 24.0) / 21.0, (z - 54.0) / 19.0).length()) * smoothstep(26.0, 38.0, x)
		land_h += rim_crag * 2.4
		# Flatten Point 1 Altar & Point 2 Onboarding Trail to crisp 3.0m
		var f_altar := 1.0 - smoothstep(8.5, 13.5, p.distance_to(Vector2(31.0, 61.5)))
		var f_trail := 1.0 - smoothstep(4.0, 7.5, _seg_dist(p, Vector2(31.0, 61.0), Vector2(11.0, 38.5)))
		land_h = lerpf(land_h, 3.0, maxf(f_altar, f_trail))

	elif m_c >= m_b:
		# Landmass C — Mainland Hearthshore Coast (Point 8): 5.0m village terrace + eastern inland misty hills
		land_h = 5.0 + micro_roll * 0.65
		var east_hills := smoothstep(84.0, 102.0, x) * (7.5 + sin(z * 0.14) * 1.8)
		var south_bluff := smoothstep(-26.0, -16.0, z) * 3.8
		land_h += east_hills + south_bluff
		# Flatten village arrival, harbor square & house plots to crisp 5.0m
		var f_village := 1.0 - smoothstep(12.5, 18.5, p.distance_to(Vector2(67.0, -38.0)))
		var f_bridge_c := 1.0 - smoothstep(5.0, 9.0, p.distance_to(Vector2(53.0, -38.0)))
		var f_house_c := 1.0 - smoothstep(6.0, 10.0, p.distance_to(Vector2(74.0, -28.0)))
		var f_cottage_c := 1.0 - smoothstep(5.5, 9.0, p.distance_to(Vector2(76.0, -47.0)))
		land_h = lerpf(land_h, 5.0, maxf(maxf(f_village, f_bridge_c), maxf(f_house_c, f_cottage_c)))

	else:
		# Island B — Main Yves Isle (Points 3, 4, 5, 6, 7)
		# Lower SE Meadow = 3.0m | Elevated Hilltop & NE Headland = 7.0m
		var hill_t := smoothstep(1.0, -10.5, z) * smoothstep(-30.0, -14.0, x)
		# Extend hilltop slightly north-west along the northern cliff ridge toward shortcut
		var north_terrace := smoothstep(-10.0, -24.0, z) * smoothstep(-28.0, -10.0, x)
		var terrace_t := clampf(maxf(hill_t, north_terrace), 0.0, 1.0)
		land_h = lerpf(3.0, 7.0, terrace_t) + micro_roll * 0.72

		# Dramatic jagged Stormveil-style western cliff crags OUTSIDE the dungeon cavity!
		var west_mountain := smoothstep(-18.0, -34.0, x) * (1.0 - smoothstep(26.0, 42.0, absf(z + 24.0)))
		var jagged := (absf(sin(x * 0.16) * cos(z * 0.14)) * 3.5)
		land_h += west_mountain * (6.2 + jagged)

		# Flatten Point 3 Lower Hamlet, Landing, Cottage & Chapel to 3.0m
		var f_p3_land := 1.0 - smoothstep(5.5, 9.0, p.distance_to(Vector2(-1.0, 26.5)))
		var f_p3_plaza := 1.0 - smoothstep(11.5, 16.5, p.distance_to(Vector2(-9.0, 12.0)))
		var f_p3_house := 1.0 - smoothstep(7.0, 11.5, p.distance_to(Vector2(-20.0, 14.5)))
		var f_p3_chapel := 1.0 - smoothstep(6.5, 10.5, p.distance_to(Vector2(2.5, 11.5)))
		land_h = lerpf(land_h, 3.0, maxf(maxf(f_p3_land, f_p3_plaza), maxf(f_p3_house, f_p3_chapel)))

		# Smooth Point 3->4 Stairway Ramp underneath steps: (-6, 0.0) Y=3.0 -> (-6, -9.6) Y=7.0
		var stair_d := _seg_dist(p, Vector2(-6.0, 0.0), Vector2(-6.0, -9.6))
		var f_stair := 1.0 - smoothstep(2.8, 5.8, stair_d)
		var stair_prog := _seg_t(p, Vector2(-6.0, 0.0), Vector2(-6.0, -9.6))
		land_h = lerpf(land_h, lerpf(3.0, 7.0, stair_prog), f_stair)

		# Flatten Point 4 Hilltop Crossroads, Gatehouse Approach, Ridge Road & Point 7 Headland to 7.0m
		var f_p4 := 1.0 - smoothstep(9.5, 14.0, p.distance_to(Vector2(-6.0, -16.0)))
		var f_gate_app := 1.0 - smoothstep(3.8, 7.0, _seg_dist(p, Vector2(-6.0, -16.0), Vector2(-21.0, -16.0)))
		var f_ridge_rd := 1.0 - smoothstep(3.8, 7.2, _seg_dist(p, Vector2(-6.0, -16.0), Vector2(4.0, -28.0)))
		var f_ridge_rd2 := 1.0 - smoothstep(3.8, 7.2, _seg_dist(p, Vector2(4.0, -28.0), Vector2(10.5, -38.0)))
		var f_p7 := 1.0 - smoothstep(7.5, 11.5, p.distance_to(Vector2(10.0, -38.0)))
		land_h = lerpf(land_h, 7.0, maxf(maxf(f_p4, f_gate_app), maxf(maxf(f_ridge_rd, f_ridge_rd2), f_p7)))

		# Smooth Point 6 Boss Shortcut Trail: (-34, -52) Y=5.0 -> (-14, -46) Y=7.0 -> (10, -38) Y=7.0
		var sc_d1 := _seg_dist(p, Vector2(-34.0, -52.0), Vector2(-14.0, -45.5))
		var f_sc1 := 1.0 - smoothstep(3.4, 6.8, sc_d1)
		var sc_prog := _seg_t(p, Vector2(-34.0, -52.0), Vector2(-14.0, -45.5))
		land_h = lerpf(land_h, lerpf(DUNGEON_FLOOR_Y, 7.0, sc_prog), f_sc1)

		var sc_d2 := _seg_dist(p, Vector2(-14.0, -45.5), Vector2(10.0, -38.0))
		var f_sc2 := 1.0 - smoothstep(3.4, 6.8, sc_d2)
		land_h = lerpf(land_h, 7.0, f_sc2)

		# Excavate Point 5 Dungeon & Point 6 Boss Rotunda cleanly below Y=5.0m floor slabs!
		var d_mask := get_dungeon_excavation_mask(x, z)
		land_h = lerpf(land_h, DUNGEON_FLOOR_Y - 0.35, d_mask)

		# Smooth entry ramp transition right at Gatehouse threshold (-21, -16) Y=7.0 -> (-27, -16) Y=4.7
		var r_d := _seg_dist(p, Vector2(-20.5, -16.0), Vector2(-27.0, -16.0))
		var f_ramp := 1.0 - smoothstep(2.8, 5.2, r_d)
		var r_prog := _seg_t(p, Vector2(-20.5, -16.0), Vector2(-27.0, -16.0))
		land_h = lerpf(land_h, lerpf(6.85, DUNGEON_FLOOR_Y - 0.35, r_prog), f_ramp)

	# Sharp jagged coastal cliff drop from island rim into misty sea
	var cliff_curve := smoothstep(0.0, 0.86, land_mask)
	return lerpf(SEABED_Y, land_h, cliff_curve)


static func get_terrain_slope_y(x: float, z: float) -> float:
	var eps := 1.0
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

	_build_terrain(container)
	_build_sea_water(container)
	_build_road_flagstones(container, rng, mats)
	_build_point1_awakening_altar(container, rng, mats)
	_build_point2_onboarding_trail(container, mats)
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
	_build_rocks_and_slabs(container, rng, mats)
	_build_grass_and_wildflowers(container, rng)


func _create_palette_materials() -> Dictionary:
	# Limgrave golden-ochre + storm-jade calibrated PSX materials (32x32 repeating + 64x64 gothic details)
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
		"stone_light": PsxTexturePalette.make_psx_material(Color(1.76, 1.70, 1.54), "psx_cracked_ashlar", 0.36),
		"stone_dark": PsxTexturePalette.make_psx_material(Color(1.30, 1.36, 1.38), "psx_slate_bricks", 0.36),
		"stone_moss": PsxTexturePalette.make_psx_material(Color(1.46, 1.52, 1.38), "psx_mossy_teal_bricks", 0.38),
		"stone_parapet": PsxTexturePalette.make_psx_material(Color(1.56, 1.52, 1.34), "psx_mossy_ashlar", 0.38),
		"cliff_rock": PsxTexturePalette.make_psx_material(Color(1.24, 1.30, 1.28), "psx_cliff_rock", 0.30),
		"cobble": PsxTexturePalette.make_psx_material(Color(1.62, 1.56, 1.40), "psx_mossy_cobble", 0.52),
		"flagstone": PsxTexturePalette.make_psx_material(Color(1.22, 1.24, 1.12), "psx_mossy_flagstone", 0.48),
		"stair_stone": PsxTexturePalette.make_psx_material(Color(0.80, 0.78, 0.72), "psx_stair_stone", 0.46),
		"dungeon_wall": PsxTexturePalette.make_psx_material(Color(1.18, 1.22, 1.26), "psx_slate_bricks", 0.38),
		"dungeon_floor": PsxTexturePalette.make_psx_material(Color(1.35, 1.34, 1.28), "psx_mossy_cobble", 0.48),
		"gothic_frieze": PsxTexturePalette.make_psx_material(Color(2.20, 2.12, 1.92), "psx_gothic_frieze", 0.42),
		"crypt_skull": PsxTexturePalette.make_psx_prop_material(Color(1.85, 1.78, 1.62), "psx_crypt_skull"),
		"crypt_chevron": PsxTexturePalette.make_psx_material(Color(1.90, 1.84, 1.72), "psx_crypt_chevron", 0.48),
		"diamond_grate": PsxTexturePalette.make_psx_prop_material(Color(1.55, 1.56, 1.58), "psx_diamond_grate"),
		"rust_grate": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.38, 1.32), "psx_rust_grate"),
		"iron_door": PsxTexturePalette.make_psx_prop_material(Color(1.50, 1.50, 1.52), "psx_iron_door"),
		"prison_bars": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.48, 1.52), "psx_prison_bars"),
		"blood_wall": PsxTexturePalette.make_psx_prop_material(Color(1.55, 1.38, 1.32), "psx_blood_wall"),
		"wood_dark": PsxTexturePalette.make_psx_material(Color(0.95, 0.88, 0.78), "psx_mossy_wood", 0.64),
		"wood_planks": PsxTexturePalette.make_psx_material(Color(1.04, 0.96, 0.84), "psx_old_planks", 0.58),
		"wood_dungeon": PsxTexturePalette.make_psx_material(Color(1.25, 1.15, 1.05), "psx_dark_planks", 0.56),
		"plaster": PsxTexturePalette.make_psx_material(Color(1.18, 1.12, 1.00), "psx_cracked_plaster", 0.45),
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.76, 0.80, 0.82), "roof", 0.52),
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
# TERRAIN & MISTY COASTAL SEA
# ---------------------------------------------------------------------------

func _build_terrain(parent: Node3D) -> void:
	var cols_x := int((terrain_max_x - terrain_min_x) / cell_size)
	var cols_z := int((terrain_max_z - terrain_min_z) / cell_size)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz in range(cols_z):
		for gx in range(cols_x):
			var x0 := terrain_min_x + gx * cell_size
			var z0 := terrain_min_z + gz * cell_size
			var x1 := x0 + cell_size
			var z1 := z0 + cell_size

			var p00 := Vector3(x0, get_terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, get_terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, get_terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, get_terrain_height(x1, z1), z1)

			_add_flat_triangle(st, p00, p10, p11)
			_add_flat_triangle(st, p00, p11, p01)

	var mesh := st.commit()
	# Limgrave golden-olive moss, warm sandstone paths, dark storm-slate coastal cliffs
	mesh.surface_set_material(0, PsxTexturePalette.make_terrain_splat_material(
		"psx_moss_ground",
		"psx_sandstone_dirt",
		"psx_cliff_rock",
		Color(2.25, 2.20, 1.55),
		Color(1.06, 0.98, 0.84),
		Color(1.26, 1.32, 1.30)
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


func _add_flat_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var center := (a + b + c) / 3.0
	var color := _sample_terrain_color(center, normal)
	for pt in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(pt)


func _sample_terrain_color(pos: Vector3, normal: Vector3) -> Color:
	var road_t := 1.0 - smoothstep(1.9, 4.4, get_road_distance(pos.x, pos.z))
	var altar_t := 1.0 - smoothstep(4.5, 9.5, Vector2(pos.x - 31.0, pos.z - 61.5).length())
	var plaza_t := 1.0 - smoothstep(5.0, 11.5, Vector2(pos.x - 67.0, pos.z + 38.0).length())
	var dirt_w := clampf(maxf(road_t, maxf(altar_t * 0.75, plaza_t * 0.72)), 0.0, 1.0)
	var shore_rock := 1.0 - smoothstep(-0.5, 1.8, pos.y)
	var cliff_w := clampf(maxf(smoothstep(0.08, 0.28, 1.0 - normal.y) * 0.96, shore_rock * 0.9), 0.0, 1.0)
	var grass_w := clampf(1.0 - maxf(dirt_w, cliff_w), 0.05, 1.0)
	return Color(dirt_w, grass_w, cliff_w, 1.0)


func _build_sea_water(parent: Node3D) -> void:
	var water_root := Node3D.new()
	water_root.name = "CoastalSea"
	parent.add_child(water_root)

	# Storm-jade coastal ocean plane + seabed fallback collider so nothing falls infinitely
	var sea_mat := StandardMaterial3D.new()
	sea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sea_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea_mat.albedo_color = Color(0.16, 0.27, 0.26, 0.86)
	sea_mat.roughness = 1.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(460.0, 460.0)
	plane.subdivide_width = 16
	plane.subdivide_depth = 16
	var water_mi := MeshInstance3D.new()
	water_mi.name = "SeaSurface"
	water_mi.mesh = plane
	water_mi.material_override = sea_mat
	water_mi.position = Vector3(10.0, SEA_LEVEL_Y, -6.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(water_mi)

	# Mist ribbons hovering over both ocean straits
	for mp in [
		Vector3(5.0, SEA_LEVEL_Y + 0.6, 32.5),
		Vector3(24.0, SEA_LEVEL_Y + 0.8, -38.0),
		Vector3(40.0, SEA_LEVEL_Y + 0.8, -38.0),
		Vector3(-12.0, SEA_LEVEL_Y + 1.0, 38.0),
		Vector3(58.0, SEA_LEVEL_Y + 0.7, -54.0),
	]:
		var mist := PsxMistCard.new()
		mist.mist_color = Color(0.62, 0.66, 0.52, 1.0)
		mist.mist_alpha = 0.22
		mist.card_size = Vector2(20.0, 4.4)
		mist.layer_count = 2
		mist.drift_speed = 0.011
		mist.position = mp
		water_root.add_child(mist)


func _build_road_flagstones(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "RoadFlagstones"
	parent.add_child(root)

	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.35, 0.14, 1.05)

	var segments := [
		[Vector2(29.0, 56.0), Vector2(12.5, 40.0)],
		[Vector2(-2.0, 25.0), Vector2(-8.0, 14.0)],
		[Vector2(-8.0, 14.0), Vector2(-6.0, 1.2)],
		[Vector2(-6.0, -10.5), Vector2(-6.0, -15.5)],
		[Vector2(-8.0, -16.0), Vector2(-19.0, -16.0)],
		[Vector2(-4.0, -18.5), Vector2(4.0, -28.0)],
		[Vector2(4.0, -28.0), Vector2(9.0, -37.5)],
		[Vector2(-31.5, -51.2), Vector2(-14.0, -45.5)],
		[Vector2(-14.0, -45.5), Vector2(7.5, -38.5)],
		[Vector2(54.0, -38.0), Vector2(72.0, -38.0)],
	]
	var idx := 0
	for seg in segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var dist := a.distance_to(b)
		var steps := maxi(2, int(dist / 2.2))
		for s in range(steps + 1):
			var t := float(s) / float(steps)
			var pos2 := a.lerp(b, t) + Vector2(rng.randf_range(-0.65, 0.65), rng.randf_range(-0.65, 0.65))
			var ry := get_terrain_height(pos2.x, pos2.y)
			if ry < 1.5:
				continue
			var slab := MeshInstance3D.new()
			slab.mesh = slab_mesh
			slab.material_override = mats["cobble"] if (idx % 2 == 0) else mats["flagstone"]
			slab.position = Vector3(pos2.x, ry - 0.02, pos2.y)
			slab.rotation = Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(0.0, TAU), rng.randf_range(-0.04, 0.04))
			slab.scale = Vector3(rng.randf_range(0.75, 1.25), 1.0, rng.randf_range(0.75, 1.25))
			root.add_child(slab)
			idx += 1


# ---------------------------------------------------------------------------
# POINT 1 — MYSTICAL WITHER STORM AWAKENING ALTAR (Starter Islet SE)
# ---------------------------------------------------------------------------

func _build_point1_awakening_altar(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point1_AwakeningAltar"
	var center := Vector3(31.0, 3.0, 61.0)
	zone.position = center
	parent.add_child(zone)

	# Stepped circular ancient stone summoning dais
	_add_static_cylinder(zone, Vector3(0.0, 0.14, 0.0), 4.6, 4.9, 0.28, 10, mats["stone_dark"])
	_add_static_cylinder(zone, Vector3(0.0, 0.32, 0.0), 3.3, 3.5, 0.16, 10, mats["flagstone"])
	# Central carved stone altar table with 64x64 gothic relief
	_add_static_box(zone, Vector3(0.0, 0.72, -1.6), Vector3(2.2, 0.72, 1.15), mats["stone_light"])
	_add_mesh_box(zone, Vector3(0.0, 0.74, -1.00), Vector3(1.6, 0.62, 0.08), mats["gothic_frieze"])

	# Shattered glowing Withershard crystal clusters ringing & hovering above the summoning stone
	var shard_clusters := [
		{"pos": Vector3(-2.4, 0.45, -2.0), "h": 1.65, "r": 0.24, "tilt": Vector3(0.24, 0.5, 0.28), "gold": false},
		{"pos": Vector3(-2.9, 0.35, -1.4), "h": 1.05, "r": 0.16, "tilt": Vector3(-0.18, 1.1, 0.35), "gold": true},
		{"pos": Vector3(2.5, 0.48, -1.8), "h": 1.85, "r": 0.26, "tilt": Vector3(0.22, -0.4, -0.32), "gold": false},
		{"pos": Vector3(2.9, 0.32, -0.9), "h": 0.95, "r": 0.15, "tilt": Vector3(0.32, 0.8, -0.22), "gold": false},
		{"pos": Vector3(-3.3, 0.40, 1.5), "h": 1.35, "r": 0.20, "tilt": Vector3(-0.26, 0.2, 0.30), "gold": true},
		{"pos": Vector3(3.2, 0.42, 1.6), "h": 1.50, "r": 0.22, "tilt": Vector3(-0.20, -0.9, -0.26), "gold": false},
		{"pos": Vector3(0.0, 1.25, -1.6), "h": 1.20, "r": 0.20, "tilt": Vector3(0.10, 0.3, -0.14), "gold": false},
	]
	for sc in shard_clusters:
		_add_crystal_shard(zone, sc["pos"], float(sc["r"]), float(sc["h"]), sc["tilt"], mats["shard_gold"] if bool(sc["gold"]) else mats["shard_cyan"])

	# Surreal floating fractured Withershards gently orbiting/bobbing in the Wither Storm draft
	var float_spots := [
		Vector3(-1.3, 2.5, -1.6),
		Vector3(1.4, 2.9, -1.5),
		Vector3(0.1, 3.5, -2.3),
		Vector3(-2.2, 2.2, 0.6),
		Vector3(2.1, 2.4, 0.8),
	]
	for i in range(float_spots.size()):
		var fpos: Vector3 = float_spots[i]
		var holder := Node3D.new()
		holder.position = fpos
		zone.add_child(holder)
		var sh_mat: Material = mats["shard_gold"] if (i == 2) else mats["shard_cyan"]
		_add_crystal_shard(holder, Vector3.ZERO, 0.14, 0.72 + float(i % 3) * 0.16, Vector3(0.28, float(i), -0.22), sh_mat)
		_floating_shards.append(holder)
		_shard_base_ys.append(fpos.y)

	# 5 broken carved monolith obelisks framing the surreal sanctuary (leaving NW vista wide open!)
	var obelisk_angles := [0.22, 0.95, 2.05, 3.05, 4.95]
	for oi in range(obelisk_angles.size()):
		var ang: float = obelisk_angles[oi]
		var ox := cos(ang) * 6.8
		var oz := sin(ang) * 6.8
		var oh := rng.randf_range(3.2, 5.8)
		_add_static_box(zone, Vector3(ox, oh * 0.5 - 0.1, oz), Vector3(1.1, oh, 1.1), mats["stone_dark"], Vector3(rng.randf_range(-0.08, 0.08), -ang, rng.randf_range(-0.10, 0.10)))
		if oi % 2 == 0:
			_add_crystal_shard(zone, Vector3(ox, oh - 0.1, oz), 0.14, 0.65, Vector3(0.15, ang, 0.12), mats["shard_cyan"])

	# Overhead surreal golden-jade Wither Storm light shaft & swirling low mist cards
	var altar_beam := PsxLightShaft.new()
	altar_beam.name = "AwakeningStormShaft"
	altar_beam.shaft_shape = "cone"
	altar_beam.light_color = Color(0.62, 0.96, 0.76, 1.0)
	altar_beam.beam_alpha = 0.20
	altar_beam.length = 16.0
	altar_beam.top_size = Vector2(1.8, 1.8)
	altar_beam.bottom_size = Vector2(7.6, 7.6)
	altar_beam.radial_segments = 6
	altar_beam.mote_count = 16
	altar_beam.position = Vector3(-0.6, 15.2, -1.6)
	altar_beam.rotation = Vector3(-0.14, 0.0, -0.10)
	zone.add_child(altar_beam)

	var altar_mist := PsxMistCard.new()
	altar_mist.name = "AltarStormMist"
	altar_mist.mist_color = Color(0.56, 0.84, 0.70, 1.0)
	altar_mist.mist_alpha = 0.24
	altar_mist.card_size = Vector2(14.0, 2.8)
	altar_mist.layer_count = 3
	altar_mist.drift_speed = 0.022
	altar_mist.position = Vector3(0.0, 0.15, -0.8)
	zone.add_child(altar_mist)

	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(0.0, 2.4, -1.4)
	altar_light.light_color = Color(0.48, 0.94, 0.76)
	altar_light.light_energy = 2.6
	altar_light.omni_range = 12.0
	zone.add_child(altar_light)

	# First Soul Shrine at Point 1 overlooking the awakening stone
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point1_SoulShrine"
	shrine.position = Vector3(5.2, 0.0, -2.5)
	shrine.rotation.y = deg_to_rad(-115.0)
	zone.add_child(shrine)

	# Starter Broadsword pickup resting on a weathered altar plinth
	_add_static_box(zone, Vector3(-4.0, 0.25, -2.8), Vector3(1.1, 0.50, 1.1), mats["stone_parapet"])
	if not Engine.is_editor_hint():
		var sword := BROADSWORD_PICKUP_SCENE.instantiate()
		sword.name = "StarterBroadsword"
		sword.position = Vector3(-4.0, 0.50, -2.8)
		zone.add_child(sword)


# ---------------------------------------------------------------------------
# POINT 2 — CONTROL ONBOARDING TRAIL (Move -> Jump -> Vault -> Roll -> Crouch)
# ---------------------------------------------------------------------------

func _build_point2_onboarding_trail(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point2_OnboardingTrail"
	parent.add_child(zone)

	# Trail axis runs NW from (26.5, 3.0, 53.5) -> (11.5, 3.0, 39.0)
	var trail_start := Vector3(26.5, 3.0, 53.5)
	var trail_end := Vector3(11.5, 3.0, 39.0)
	var trail_vec := trail_end - trail_start
	var trail_len := trail_vec.length()
	var trail_dir := trail_vec.normalized()
	var trail_yaw := atan2(trail_dir.x, trail_dir.z)

	var lane := Node3D.new()
	lane.name = "OnboardingLane"
	lane.position = trail_start
	lane.rotation.y = trail_yaw
	zone.add_child(lane)

	# Low ruined stone boundary walls framing the onboarding passage naturally
	_add_static_box(lane, Vector3(-3.0, 1.05, trail_len * 0.48), Vector3(0.75, 2.1, trail_len * 0.92), mats["stone_moss"])
	_add_static_box(lane, Vector3(3.0, 1.05, trail_len * 0.48), Vector3(0.75, 2.1, trail_len * 0.92), mats["stone_moss"])

	# Stage 1 (z = 1.5m): Ruined stone archway introducing Move / Sprint
	_add_static_box(lane, Vector3(-2.3, 1.9, 1.5), Vector3(0.9, 3.8, 0.9), mats["stone_dark"])
	_add_static_box(lane, Vector3(2.3, 1.9, 1.5), Vector3(0.9, 3.8, 0.9), mats["stone_dark"])
	_add_static_box(lane, Vector3(0.0, 3.85, 1.5), Vector3(5.6, 0.72, 1.0), mats["stone_light"])
	_add_brazier(lane, Vector3(-2.3, 0.0, 0.5), mats, 1.6)
	_add_brazier(lane, Vector3(2.3, 0.0, 0.5), mats, 1.6)
	_add_tablet_sign(lane, Vector3(0.0, 4.55, 1.5), "MOVE [WASD / L3]  ·  SPRINT [HOLD SHIFT / B]")

	# Stage 2 (z = 5.4m): 0.82m Broken Wall -> Jump Obstacle (A / Space)
	_add_static_box(lane, Vector3(0.0, 0.41, 5.4), Vector3(5.2, 0.82, 0.55), mats["stone_parapet"])
	_add_tablet_sign(lane, Vector3(0.0, 1.55, 5.4), "JUMP [SPACE / A]")

	# Stage 3 (z = 9.4m): 1.34m 3/4-Height Ruin Parapet -> Vault Obstacle (A / Space)
	_add_static_box(lane, Vector3(0.0, 0.67, 9.4), Vector3(5.2, 1.34, 0.48), mats["stone_light"])
	_add_mesh_box(lane, Vector3(0.0, 1.35, 9.4), Vector3(5.22, 0.08, 0.52), mats["stair_stone"])
	_add_tablet_sign(lane, Vector3(0.0, 2.05, 9.4), "VAULT 3/4 WALL [SPACE / A]")

	# Stage 4 (z = 13.4m): Fallen Ruin Pillars Roll-Through Gap (Tap Shift / B)
	_add_static_box(lane, Vector3(-1.85, 1.15, 13.4), Vector3(1.5, 2.3, 0.9), mats["stone_dark"], Vector3(0.0, 0.0, -0.18))
	_add_static_box(lane, Vector3(1.85, 1.15, 13.4), Vector3(1.5, 2.3, 0.9), mats["stone_dark"], Vector3(0.0, 0.0, 0.18))
	_add_static_box(lane, Vector3(0.0, 2.45, 13.4), Vector3(5.4, 0.75, 1.0), mats["stone_moss"], Vector3(0.0, 0.0, 0.06))
	_add_tablet_sign(lane, Vector3(0.0, 3.25, 13.4), "ROLL THROUGH DANGER [TAP SHIFT / B]")

	# Stage 5 (z = 18.2m): 1.44m Ruined Stone Crouch Tunnel (L3 / C) emerging right at Bridgehead A
	var tunnel := CROUCH_TUNNEL_SCENE.instantiate()
	tunnel.name = "OnboardingCrouchTunnel"
	tunnel.position = Vector3(0.0, 0.0, 18.2)
	tunnel.set("clearance_height", 1.44)
	tunnel.set("opening_width", 2.8)
	tunnel.set("tunnel_length", 4.4)
	tunnel.set("total_height", 2.95)
	tunnel.set("wall_color", Color(0.58, 0.60, 0.54))
	tunnel.set("lintel_color", Color(0.76, 0.68, 0.52))
	lane.add_child(tunnel)
	_add_tablet_sign(lane, Vector3(0.0, 3.45, 16.0), "CROUCH UNDER RUIN [C / L3]")


# ---------------------------------------------------------------------------
# BRIDGE 2 -> 3 (Starter Islet NW -> Main Yves Isle SE across misty sea strait)
# ---------------------------------------------------------------------------

func _build_bridge_2_to_3(parent: Node3D, mats: Dictionary) -> void:
	var start_pos := Vector3(11.0, 3.0, 38.5)
	var end_pos := Vector3(-1.0, 3.0, 26.5)
	_build_arched_stone_bridge(parent, "Bridge_StarterToYves", start_pos, end_pos, 4.4, 2, mats)


# ---------------------------------------------------------------------------
# POINT 3 — RUINED HAMLET, GOTHIC CHAPEL, PILLAR HALLWAY & BRAZIER STAIRWAY
# ---------------------------------------------------------------------------

func _build_point3_ruined_hamlet(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point3_RuinedHamlet"
	parent.add_child(zone)

	# 1. Weathered Hamlet Cottage (DarkFantasyHouse) on west side of Point 3 clearing
	var cottage := HOUSE_SCENE.instantiate()
	cottage.name = "YvesHamletHouse"
	cottage.position = Vector3(-20.0, 3.0, 14.5)
	cottage.rotation.y = PI * 0.5 # Front porch faces +X toward hamlet road
	zone.add_child(cottage)

	# 2. Ruined Stone Cottage Shell north of the cottage
	var shell := Node3D.new()
	shell.name = "RuinedCottageShell"
	shell.position = Vector3(-16.0, 3.0, 5.5)
	shell.rotation.y = deg_to_rad(14.0)
	zone.add_child(shell)
	_add_static_box(shell, Vector3(-2.6, 1.55, 0.0), Vector3(0.55, 3.1, 5.2), mats["stone_moss"])
	_add_static_box(shell, Vector3(0.0, 1.75, -2.5), Vector3(5.6, 3.5, 0.55), mats["stone_dark"])
	_add_static_box(shell, Vector3(2.6, 1.10, -0.8), Vector3(0.55, 2.2, 3.4), mats["stone_parapet"])
	_add_static_box(shell, Vector3(-1.2, 0.85, 2.5), Vector3(2.8, 1.7, 0.55), mats["stone_moss"])
	# Fallen timber roof rafter
	_add_static_box(shell, Vector3(-0.6, 2.6, -1.0), Vector3(5.8, 0.24, 0.28), mats["wood_dark"], Vector3(0.0, 0.12, -0.26))
	_add_crates_and_barrels(shell, Vector3(1.2, 0.0, 1.2), mats, rng)

	# 3. Iconic Broken Gothic Chapel & Stepped Belltower (Reference Images 1, 3, 5, 6, 7!)
	_build_gothic_chapel(zone, Vector3(2.5, 3.0, 11.5), deg_to_rad(-95.0), mats)

	# 4. Stone Pillar Colonnade / Ruined Hallway guiding the player from Hamlet Plaza up to the Stairs
	var hall := Node3D.new()
	hall.name = "RuinedPillarHallway"
	hall.position = Vector3(-6.8, 3.0, 11.0)
	zone.add_child(hall)
	for pi in range(5):
		var pz := -float(pi) * 2.45
		var lh := 4.8 - float(pi % 2) * 0.7
		var rh := 4.4 + float((pi + 1) % 2) * 0.9
		_add_static_box(hall, Vector3(-3.0, lh * 0.5, pz), Vector3(0.95, lh, 0.95), mats["stone_light"])
		_add_static_box(hall, Vector3(3.0, rh * 0.5, pz), Vector3(0.95, rh, 0.95), mats["stone_light"])
		# Occasional intact lintel arch spanning overhead
		if pi == 0 or pi == 3:
			_add_static_box(hall, Vector3(0.0, minf(lh, rh) + 0.45, pz), Vector3(7.1, 0.85, 1.05), mats["stone_parapet"])
			_add_mesh_box(hall, Vector3(0.0, minf(lh, rh) + 0.45, pz + 0.55), Vector3(6.4, 0.58, 0.08), mats["gothic_frieze"])
		# Broken side stone dwarf walls between columns
		if pi < 4:
			_add_static_box(hall, Vector3(-3.0, 0.52, pz - 1.2), Vector3(0.45, 1.04, 1.6), mats["stone_moss"])
			if pi != 1:
				_add_static_box(hall, Vector3(3.0, 0.48, pz - 1.2), Vector3(0.45, 0.96, 1.6), mats["stone_moss"])

	_add_crates_and_barrels(zone, Vector3(-3.2, 3.0, 16.5), mats, rng)
	_add_crates_and_barrels(zone, Vector3(-11.2, 3.0, 11.2), mats, rng)

	var lamp_p3 := LAMP_POST_SCENE.instantiate()
	lamp_p3.position = Vector3(-12.2, 3.0, 16.2)
	lamp_p3.rotation.y = deg_to_rad(35.0)
	zone.add_child(lamp_p3)

	# 5. Grand Weathered Stone Stairway + Flanking Braziers ascending Point 3 (Y=3.0) -> Point 4 (Y=7.0) (Image 8!)
	var stairs := Node3D.new()
	stairs.name = "HilltopBrazierStairs"
	stairs.position = Vector3(-6.0, 3.0, 0.0)
	zone.add_child(stairs)
	var step_count := 13
	for si in range(step_count):
		var sy := (float(si) + 0.5) * (4.0 / float(step_count))
		var sz := -float(si) * 0.76
		_add_static_box(stairs, Vector3(0.0, sy - 0.16, sz), Vector3(4.4, 0.34, 0.86), mats["stair_stone"])
	# Sloped crumbling flanking stone parapets
	_add_static_box(stairs, Vector3(-2.45, 2.3, -4.6), Vector3(0.62, 2.8, 10.6), mats["stone_parapet"], Vector3(0.38, 0.0, 0.0))
	_add_static_box(stairs, Vector3(2.45, 2.3, -4.6), Vector3(0.62, 2.8, 10.6), mats["stone_parapet"], Vector3(0.38, 0.0, 0.0))
	_add_brazier(stairs, Vector3(-2.5, 0.0, 0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(2.5, 0.0, 0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(-2.5, 4.0, -9.8), mats, 2.2)
	_add_brazier(stairs, Vector3(2.5, 4.0, -9.8), mats, 2.2)
	_add_crates_and_barrels(stairs, Vector3(-3.8, 0.0, 1.4), mats, rng)

	# 6. Runtime Enemies & Optional Chapel Treasure Chest
	if not Engine.is_editor_hint():
		var chest := TREASURE_CHEST_SCENE.instantiate()
		chest.name = "ChapelTreasureChest"
		chest.position = Vector3(4.4, 3.0, 11.5)
		chest.rotation.y = deg_to_rad(-90.0)
		chest.set("loot_name", "Yves Chapel Relic")
		chest.set("loot_item_id", "iron_relic")
		chest.set("bonus_coins", 85)
		chest.set("bonus_withershards", 45)
		zone.add_child(chest)

		_spawn_skeleton(zone, "HamletSkeleton_1", Vector3(-8.5, 3.1, 15.5), deg_to_rad(140.0), 70.0, 11.0)
		_spawn_skeleton(zone, "HamletSkeleton_2", Vector3(-2.5, 3.1, 10.8), deg_to_rad(-120.0), 75.0, 12.0)
		_spawn_skeleton(zone, "HallwaySkeleton_3", Vector3(-6.8, 3.1, 4.2), deg_to_rad(180.0), 80.0, 13.0)


func _build_gothic_chapel(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var chapel := Node3D.new()
	chapel.name = "BrokenGothicChapel"
	chapel.position = pos
	chapel.rotation.y = yaw
	parent.add_child(chapel)

	# Raised ruined nave floor slab
	_add_static_box(chapel, Vector3(0.0, 0.12, 0.0), Vector3(7.4, 0.24, 11.0), mats["flagstone"])

	# Stepped Belltower Spire rising ~14.5m on the front-north side (Limgrave Church of Elleh silhouette!)
	_add_static_box(chapel, Vector3(-2.4, 3.2, -3.6), Vector3(3.2, 6.4, 3.2), mats["stone_dark"])
	_add_static_box(chapel, Vector3(-2.4, 8.0, -3.6), Vector3(2.4, 3.4, 2.4), mats["stone_light"])
	_add_static_box(chapel, Vector3(-2.4, 11.0, -3.6), Vector3(1.6, 2.8, 1.6), mats["stone_moss"])
	# Pointed broken belltower spire tip
	var spire := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.06
	scyl.bottom_radius = 0.95
	scyl.height = 3.2
	scyl.radial_segments = 4
	spire.mesh = scyl
	spire.material_override = mats["stone_dark"]
	spire.position = Vector3(-2.4, 13.8, -3.6)
	spire.rotation.y = PI * 0.25
	chapel.add_child(spire)

	# Pointed Gothic Nave Side Arches (3 bays on East & West flanks)
	for side in [-3.1, 3.1]:
		for bi in range(4):
			var bz := -4.2 + float(bi) * 2.8
			var ph := 4.4 if bi < 3 else 3.2
			_add_static_box(chapel, Vector3(side, ph * 0.5, bz), Vector3(0.75, ph, 0.75), mats["stone_light"])
			if bi < 3:
				# Pointed arch voussoirs between bays
				_add_static_box(chapel, Vector3(side, 4.4, bz + 0.8), Vector3(0.68, 1.35, 1.1), mats["stone_dark"], Vector3(0.45, 0.0, 0.0))
				_add_static_box(chapel, Vector3(side, 4.4, bz + 2.0), Vector3(0.68, 1.35, 1.1), mats["stone_dark"], Vector3(-0.45, 0.0, 0.0))

	# Broken Front Entrance Portal & Apse Back Wall
	_add_static_box(chapel, Vector3(0.0, 4.6, -4.6), Vector3(6.8, 0.9, 0.8), mats["stone_light"])
	_add_mesh_box(chapel, Vector3(0.0, 4.6, -5.04), Vector3(6.0, 0.64, 0.08), mats["gothic_frieze"])
	_add_static_box(chapel, Vector3(0.0, 2.2, 4.8), Vector3(6.8, 4.4, 0.8), mats["stone_dark"])
	_add_mesh_box(chapel, Vector3(0.0, 2.5, 4.36), Vector3(1.6, 1.8, 0.08), mats["crypt_skull"])

	# Warm chapel sanctuary fire
	_add_brazier(chapel, Vector3(0.0, 0.24, 2.2), mats, 2.2)


# ---------------------------------------------------------------------------
# POINT 4 — HILLTOP CROSSROADS, SOUL SHRINE & GUIDE STORY NPC (Vaelen)
# ---------------------------------------------------------------------------

func _build_point4_hilltop_and_npc(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point4_HilltopCrossroads"
	zone.position = Vector3(-6.0, 7.0, -16.0)
	parent.add_child(zone)

	# Low weathered stone overlook parapet along the southern & eastern terrace rim
	_add_static_box(zone, Vector3(4.8, 0.55, 5.6), Vector3(5.8, 1.1, 0.65), mats["stone_parapet"], Vector3(0.0, -0.35, 0.0))
	_add_static_box(zone, Vector3(8.2, 0.62, 0.8), Vector3(0.65, 1.24, 6.2), mats["stone_moss"], Vector3(0.0, 0.15, 0.0))
	# Waystone signpost marking West -> Dungeon and NE -> Sealed Mainland Bridge
	_add_static_box(zone, Vector3(-0.6, 1.35, -3.2), Vector3(0.32, 2.7, 0.32), mats["wood_dark"])
	_add_mesh_box(zone, Vector3(-1.3, 2.35, -3.2), Vector3(1.4, 0.26, 0.10), mats["wood_planks"])
	_add_mesh_box(zone, Vector3(0.1, 1.95, -3.2), Vector3(1.4, 0.26, 0.10), mats["wood_planks"], Vector3(0.0, -0.55, 0.0))
	_add_tablet_sign(zone, Vector3(-0.6, 3.05, -3.2), "WEST: CLIFF DUNGEON  |  NORTHEAST: SACRED BRIDGE")

	# Second Soul Shrine on the hilltop overlook
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point4_HilltopShrine"
	shrine.position = Vector3(4.5, 0.0, 1.2)
	shrine.rotation.y = deg_to_rad(-125.0)
	zone.add_child(shrine)

	var bench := BENCH_SCENE.instantiate()
	bench.position = Vector3(2.8, 0.0, 3.8)
	bench.rotation.y = deg_to_rad(-28.0)
	zone.add_child(bench)

	var lamp := LAMP_POST_SCENE.instantiate()
	lamp.position = Vector3(-4.2, 0.0, 3.2)
	zone.add_child(lamp)

	# Guide Story NPC (Vaelen) explaining Yves Isles, the sealed mainland bridge & the stolen dungeon key
	if not Engine.is_editor_hint():
		var npc := NPC_STORY_SCENE.instantiate()
		npc.name = "GuideNPC_Vaelen"
		npc.position = Vector3(-3.4, 0.1, 0.8)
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
			"text": "Still breathing after the Wither Storm? You rose from the Awakening Altar on the southern rock, didn't you? Few ever cross that mist alive.",
			"choices": [
				{"text": "Where am I? What is this island?", "next": "about_yves"},
				{"text": "How do I cross over to the mainland?", "next": "about_bridge"},
				{"text": "Who am I? Why did the altar summon me?", "next": "about_origin"},
				{"text": "I'll press on.", "next": ""}
			]
		},
		"about_yves": {
			"text": "You stand on Yves Isles — a sacred, storm-shrouded threshold off the coast of Hearthshore. Mainlanders whisper that these ruins are cursed, so they sealed the Great Bridge and left the dead to wander.",
			"choices": [
				{"text": "How do I unseal the bridge?", "next": "about_bridge"},
				{"text": "Let's talk about something else.", "next": "start"},
				{"text": "Understood.", "next": ""}
			]
		},
		"about_bridge": {
			"text": "Follow the ridge northeast and you'll find the Sacred Bridge Gate — locked tight by mainland wards. Its Sacred Bridge Key was dragged west into the Cliffside Dungeon by a massive stone-and-shard beast.",
			"choices": [
				{"text": "Tell me about the Cliffside Dungeon.", "next": "about_dungeon"},
				{"text": "Back to other questions.", "next": "start"},
				{"text": "I'll claim that key.", "next": ""}
			]
		},
		"about_dungeon": {
			"text": "Enter the twin-towered gatehouse directly west of here. Pull the crypt lever to raise the inner portcullis, then face the Shard Golem in the shattered dome. Watch its high sweeping spin — crouch low or roll clean through it!",
			"choices": [
				{"text": "And once I have the key?", "next": "after_key"},
				{"text": "Let's go back.", "next": "start"},
				{"text": "I'm ready.", "next": ""}
			]
		},
		"after_key": {
			"text": "A northern shortcut gate opens right out of the boss chamber back toward the northeast ridge. Unlock the Sacred Bridge Gate and cross into Hearthshore Coast — your true journey across Witherfeld begins there.",
			"choices": [
				{"text": "Thank you, Warden.", "next": ""}
			]
		},
		"about_origin": {
			"text": "Your name and past were swallowed by the storm, wanderer. Yet the shattered Withershards answered your call, and the Soul Shrines burn bright for you alone. Answers wait beyond Hearthshore, not on this rock.",
			"choices": [
				{"text": "Then I need to reach Hearthshore.", "next": "about_bridge"},
				{"text": "I'll find the truth myself.", "next": ""}
			]
		}
	}


# ---------------------------------------------------------------------------
# POINT 5 — TWIN-TOWERED CLIFFSIDE GATEHOUSE & SUBTERRANEAN CRYPT DUNGEON
# ---------------------------------------------------------------------------

func _build_point5_dungeon(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point5_CliffsideDungeon"
	parent.add_child(zone)

	# 1. Iconic Twin-Towered Cliffside Gatehouse carved into dark rock (Reference Image 2!) at (-20, 7.0, -16)
	var gatehouse := Node3D.new()
	gatehouse.name = "TwinTowerCliffGatehouse"
	gatehouse.position = Vector3(-20.0, 7.0, -16.0)
	zone.add_child(gatehouse)

	# Flanking square stone bastions with crenellations
	for side_z in [-4.2, 4.2]:
		_add_static_box(gatehouse, Vector3(0.0, 6.8, side_z), Vector3(4.0, 14.2, 3.8), mats["stone_dark"])
		_add_static_box(gatehouse, Vector3(0.0, 14.1, side_z), Vector3(4.4, 0.7, 4.2), mats["stone_light"])
		for cx in [-1.6, 0.0, 1.6]:
			_add_static_box(gatehouse, Vector3(cx, 14.9, side_z - 1.6), Vector3(0.85, 0.95, 0.65), mats["stone_light"])
			_add_static_box(gatehouse, Vector3(cx, 14.9, side_z + 1.6), Vector3(0.85, 0.95, 0.65), mats["stone_light"])
	# Tall pointed gothic archway span between twin towers (clear opening width 4.6m, height 4.8m!)
	_add_static_box(gatehouse, Vector3(0.0, 7.6, 0.0), Vector3(4.0, 5.2, 4.8), mats["stone_light"])
	_add_mesh_box(gatehouse, Vector3(2.05, 5.6, 0.0), Vector3(0.12, 1.1, 4.6), mats["gothic_frieze"])
	_add_static_box(gatehouse, Vector3(0.0, 4.6, -1.7), Vector3(3.8, 1.5, 1.2), mats["stone_dark"], Vector3(0.42, 0.0, 0.0))
	_add_static_box(gatehouse, Vector3(0.0, 4.6, 1.7), Vector3(3.8, 1.5, 1.2), mats["stone_dark"], Vector3(-0.42, 0.0, 0.0))
	# Sheer rocky cliff buttresses anchoring gatehouse seamlessly into the mountain flank
	_add_static_box(gatehouse, Vector3(-1.5, 4.5, -10.5), Vector3(8.5, 15.0, 9.8), mats["cliff_rock"], Vector3(0.08, 0.14, 0.05))
	_add_static_box(gatehouse, Vector3(-1.5, 4.0, 10.2), Vector3(8.5, 14.0, 9.4), mats["cliff_rock"], Vector3(-0.06, -0.18, 0.04))
	_add_brazier(gatehouse, Vector3(2.8, 0.0, -2.8), mats, 2.4)
	_add_brazier(gatehouse, Vector3(2.8, 0.0, 2.8), mats, 2.4)

	# 2. Descending Stone Entry Stair-Ramp: (-21.0, 7.0, -16.0) -> (-27.0, 5.0, -16.0)
	var ramp_steps := 8
	for rs in range(ramp_steps):
		var t := float(rs) / float(ramp_steps - 1)
		var rx := lerpf(-20.8, -26.8, t)
		var ry := lerpf(6.95, DUNGEON_FLOOR_Y, t)
		_add_static_box(zone, Vector3(rx, ry - 0.16, -16.0), Vector3(1.05, 0.34, 4.8), mats["stair_stone"])
	# Entry tunnel walls & roof covering the ramp cleanly
	_add_static_box(zone, Vector3(-24.0, 8.8, -18.8), Vector3(8.0, 7.6, 0.8), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-24.0, 8.8, -13.2), Vector3(8.0, 7.6, 0.8), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-24.0, 11.4, -16.0), Vector3(8.2, 0.9, 6.4), mats["stone_dark"])

	# 3. Hall 1 — Crypt Nave: X in [-41, -27], Z in [-20, -12], Floor Y = 5.0, Ceiling Y = 10.6
	_build_dungeon_corridor(
		zone, "CryptHall_1",
		Vector3(-34.0, DUNGEON_FLOOR_Y, -16.0),
		Vector3(14.5, 5.6, 8.0),
		{"west": true, "east": false, "north": false, "south": true},
		mats
	)
	# Close northern wall of Hall 1 EXCEPT the 4.6m opening into the Gate Room (X in [-40.3, -35.7])
	_add_static_box(zone, Vector3(-31.2, DUNGEON_FLOOR_Y + 2.8, -20.0), Vector3(9.4, 5.6, 0.8), mats["dungeon_wall"])
	# Crypt reliefs, floor iron drain grate, wall sconces & blood-stained gothic niche
	_add_mesh_box(zone, Vector3(-31.5, DUNGEON_FLOOR_Y + 2.4, -19.52), Vector3(1.8, 2.0, 0.08), mats["crypt_skull"])
	_add_mesh_box(zone, Vector3(-34.0, DUNGEON_FLOOR_Y + 0.04, -16.0), Vector3(2.2, 0.04, 2.2), mats["rust_grate"])
	_add_mesh_box(zone, Vector3(-40.52, DUNGEON_FLOOR_Y + 2.2, -16.0), Vector3(0.08, 2.4, 2.4), mats["blood_wall"])
	_add_wall_sconce(zone, Vector3(-29.5, DUNGEON_FLOOR_Y + 2.8, -12.5), mats)
	_add_wall_sconce(zone, Vector3(-35.5, DUNGEON_FLOOR_Y + 2.8, -12.5), mats)
	_add_wall_sconce(zone, Vector3(-32.5, DUNGEON_FLOOR_Y + 2.8, -19.4), mats)

	# 4. Lever-Operated Sliding Portcullis Gate blocking North exit from Hall 1 into Hall 2!
	var gate := SLIDING_GATE_SCENE.instantiate()
	gate.name = "DungeonLeverGate"
	gate.position = Vector3(-38.0, DUNGEON_FLOOR_Y, -21.2)
	gate.set("include_lever", true)
	gate.set("lever_offset", Vector3(2.2, 0.0, 2.4))
	gate.set("frame_color", Color(0.46, 0.48, 0.44))
	zone.add_child(gate)

	# 5. Hall 2A — North Catacomb Passage: X in [-41, -35], Z in [-35, -20]
	_build_dungeon_corridor(
		zone, "CryptHall_2A",
		Vector3(-38.0, DUNGEON_FLOOR_Y, -27.5),
		Vector3(6.2, 5.6, 15.0),
		{"west": false, "east": true, "north": true, "south": false},
		mats
	)
	# Close west wall of Hall 2A EXCEPT the turn into Hall 2B (Z in [-34.8, -29.2])
	_add_static_box(zone, Vector3(-41.1, DUNGEON_FLOOR_Y + 2.8, -24.6), Vector3(0.8, 5.6, 9.2), mats["dungeon_wall"])
	_add_mesh_box(zone, Vector3(-35.3, DUNGEON_FLOOR_Y + 2.4, -27.0), Vector3(0.08, 2.2, 2.2), mats["prison_bars"])
	_add_mesh_box(zone, Vector3(-38.0, DUNGEON_FLOOR_Y + 4.4, -27.5), Vector3(5.4, 0.85, 0.12), mats["crypt_chevron"])
	_add_wall_sconce(zone, Vector3(-35.4, DUNGEON_FLOOR_Y + 2.8, -24.0), mats)
	_add_wall_sconce(zone, Vector3(-35.4, DUNGEON_FLOOR_Y + 2.8, -31.5), mats)

	# 6. Hall 2B — West Approach Corridor to Boss Rotunda: X in [-53, -41], Z in [-35, -29]
	_build_dungeon_corridor(
		zone, "CryptHall_2B",
		Vector3(-47.0, DUNGEON_FLOOR_Y, -32.0),
		Vector3(12.2, 5.6, 6.2),
		{"west": true, "east": false, "north": false, "south": true},
		mats
	)
	# Close north wall of Hall 2B EXCEPT the grand Boss Rotunda archway (X in [-52.6, -47.4])
	_add_static_box(zone, Vector3(-44.0, DUNGEON_FLOOR_Y + 2.8, -35.1), Vector3(6.4, 5.6, 0.8), mats["dungeon_wall"])
	_add_mesh_box(zone, Vector3(-47.0, DUNGEON_FLOOR_Y + 2.2, -29.3), Vector3(2.2, 2.2, 0.08), mats["diamond_grate"])
	_add_wall_sconce(zone, Vector3(-44.0, DUNGEON_FLOOR_Y + 2.8, -29.4), mats)
	_add_wall_sconce(zone, Vector3(-52.4, DUNGEON_FLOOR_Y + 2.8, -32.0), mats)

	# Boss Rotunda Entry Archway Portal at (-50, 5.0, -36.0)
	_add_static_box(zone, Vector3(-52.8, DUNGEON_FLOOR_Y + 2.8, -36.0), Vector3(1.2, 5.6, 2.2), mats["stone_dark"])
	_add_static_box(zone, Vector3(-47.2, DUNGEON_FLOOR_Y + 2.8, -36.0), Vector3(1.2, 5.6, 2.2), mats["stone_dark"])
	_add_static_box(zone, Vector3(-50.0, DUNGEON_FLOOR_Y + 5.4, -36.0), Vector3(6.8, 1.2, 2.4), mats["stone_light"])
	_add_mesh_box(zone, Vector3(-50.0, DUNGEON_FLOOR_Y + 5.4, -34.76), Vector3(5.6, 0.85, 0.08), mats["gothic_frieze"])
	_add_brazier(zone, Vector3(-52.2, DUNGEON_FLOOR_Y, -34.2), mats, 2.0)
	_add_brazier(zone, Vector3(-47.8, DUNGEON_FLOOR_Y, -34.2), mats, 2.0)

	# Exterior craggy mountain mass & Stormveil ruined citadel crown resting ON TOP of dungeon roof!
	_build_mountain_citadel_cap(zone, mats)

	# Runtime Dungeon Enemies & Pickups
	if not Engine.is_editor_hint():
		_spawn_skeleton(zone, "CryptSkeleton_1", Vector3(-31.5, DUNGEON_FLOOR_Y + 0.1, -15.5), deg_to_rad(90.0), 80.0, 13.0)
		_spawn_skeleton(zone, "CryptSkeleton_2", Vector3(-37.0, DUNGEON_FLOOR_Y + 0.1, -17.0), deg_to_rad(65.0), 85.0, 14.0)
		_spawn_skeleton(zone, "CryptSkeleton_3", Vector3(-38.0, DUNGEON_FLOOR_Y + 0.1, -28.0), deg_to_rad(180.0), 85.0, 14.0)
		_spawn_skeleton(zone, "CryptSkeleton_4", Vector3(-46.5, DUNGEON_FLOOR_Y + 0.1, -32.0), deg_to_rad(90.0), 90.0, 15.0)

		var vial := PICKUP_PEDESTAL_SCENE.instantiate()
		vial.name = "DungeonCrimsonVial"
		vial.position = Vector3(-29.0, DUNGEON_FLOOR_Y, -18.2)
		vial.set("item_name", "Crimson Vial")
		vial.set("item_id", "crimson_vial")
		vial.set("grant_withershards", 0)
		vial.set("respawn_ticks", 0)
		vial.set("glow_color", Color(0.95, 0.28, 0.28, 1.0))
		zone.add_child(vial)

		var shard_pick := PICKUP_PEDESTAL_SCENE.instantiate()
		shard_pick.name = "DungeonWitherShard"
		shard_pick.position = Vector3(-49.5, DUNGEON_FLOOR_Y, -30.5)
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

	# Solid stone floor slab & dark vaulted ceiling slab
	_add_static_box(room, Vector3(0.0, -0.25, 0.0), Vector3(size.x + 1.0, 0.50, size.z + 1.0), mats["dungeon_floor"])
	_add_static_box(room, Vector3(0.0, hy + 0.35, 0.0), Vector3(size.x + 1.2, 0.70, size.z + 1.2), mats["stone_dark"])

	if bool(walls.get("north", false)):
		_add_static_box(room, Vector3(0.0, hy * 0.5, -hz), Vector3(size.x + 0.8, hy, 0.8), mats["dungeon_wall"])
	if bool(walls.get("south", false)):
		_add_static_box(room, Vector3(0.0, hy * 0.5, hz), Vector3(size.x + 0.8, hy, 0.8), mats["dungeon_wall"])
	if bool(walls.get("west", false)):
		_add_static_box(room, Vector3(-hx, hy * 0.5, 0.0), Vector3(0.8, hy, size.z + 0.8), mats["dungeon_wall"])
	if bool(walls.get("east", false)):
		_add_static_box(room, Vector3(hx, hy * 0.5, 0.0), Vector3(0.8, hy, size.z + 0.8), mats["dungeon_wall"])

	# Ceiling wooden beams / stone ribs for crisp PSX dungeon depth
	if size.x >= size.z:
		var beam_n := maxi(2, int(size.x / 3.8))
		for bi in range(beam_n):
			var bx := lerpf(-hx + 1.5, hx - 1.5, float(bi) / float(maxi(1, beam_n - 1)))
			_add_mesh_box(room, Vector3(bx, hy - 0.25, 0.0), Vector3(0.45, 0.50, size.z - 0.4), mats["wood_dungeon"])
	else:
		var beam_n := maxi(2, int(size.z / 3.8))
		for bi in range(beam_n):
			var bz := lerpf(-hz + 1.5, hz - 1.5, float(bi) / float(maxi(1, beam_n - 1)))
			_add_mesh_box(room, Vector3(0.0, hy - 0.25, bz), Vector3(size.x - 0.4, 0.50, 0.45), mats["wood_dungeon"])


func _build_mountain_citadel_cap(parent: Node3D, mats: Dictionary) -> void:
	# Exterior jagged cliff crags & Stormveil-inspired castle towers capping the dungeon mountain
	# Visible dramatically on the skyline from Point 1, Point 3, and Point 4 (Images 1, 2, 5, 6, 7!)
	var cap := Node3D.new()
	cap.name = "CliffCitadelSilhouette"
	parent.add_child(cap)

	var crags := [
		{"p": Vector3(-34.0, 14.5, -16.0), "s": Vector3(18.0, 7.6, 12.0), "r": Vector3(0.06, 0.12, -0.08)},
		{"p": Vector3(-40.0, 15.2, -28.0), "s": Vector3(16.0, 8.8, 16.0), "r": Vector3(-0.08, -0.15, 0.06)},
		{"p": Vector3(-48.0, 14.8, -32.0), "s": Vector3(14.0, 7.8, 10.0), "r": Vector3(0.05, 0.20, 0.08)},
	]
	for cr in crags:
		_add_static_box(cap, cr["p"], cr["s"], mats["cliff_rock"], cr["r"])

	# Ruined Stormveil castle battlements & clustered round keep towers crowning the cliff!
	var keep_towers := [
		{"p": Vector3(-32.0, 18.0, -16.0), "r": 2.9, "h": 11.5},
		{"p": Vector3(-38.5, 19.0, -20.5), "r": 3.4, "h": 13.8},
		{"p": Vector3(-44.0, 18.5, -26.0), "r": 2.6, "h": 10.5},
		{"p": Vector3(-28.0, 17.5, -23.0), "r": 2.2, "h": 9.2},
	]
	for kt in keep_towers:
		var tp: Vector3 = kt["p"]
		var tr: float = float(kt["r"])
		var th: float = float(kt["h"])
		_add_static_cylinder(cap, tp + Vector3(0.0, th * 0.5, 0.0), tr * 0.92, tr, th, 8, mats["stone_dark"])
		for bi in range(6):
			var a := (TAU / 6.0) * float(bi)
			if bi == 3:
				continue
			_add_mesh_box(
				cap,
				tp + Vector3(cos(a) * tr * 0.84, th + 0.55, sin(a) * tr * 0.84),
				Vector3(1.1, 1.2, 0.85),
				mats["stone_light"],
				Vector3(0.0, -a, 0.0)
			)
	# Curtain wall connecting keep towers
	_add_mesh_box(cap, Vector3(-35.2, 22.0, -18.2), Vector3(8.5, 5.2, 1.8), mats["stone_dark"], Vector3(0.0, 0.55, 0.0))
	_add_mesh_box(cap, Vector3(-41.2, 22.4, -23.2), Vector3(8.2, 4.8, 1.8), mats["stone_light"], Vector3(0.0, 0.65, 0.0))


# ---------------------------------------------------------------------------
# POINT 6 — SUNKEN SHATTERED-DOME BOSS CHAMBER (Shard Golem -> Sacred Key + Shortcut)
# ---------------------------------------------------------------------------

func _build_point6_boss_rotunda(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point6_BossRotunda"
	var center := Vector3(-50.0, DUNGEON_FLOOR_Y, -52.0)
	zone.position = center
	parent.add_child(zone)

	# Wide circular flat stone arena floor (radius = 16.5m)
	_add_static_cylinder(zone, Vector3(0.0, -0.25, 0.0), 16.8, 17.2, 0.50, 14, mats["dungeon_floor"])
	_add_mesh_box(zone, Vector3(0.0, 0.03, 0.0), Vector3(6.4, 0.04, 6.4), mats["flagstone"], Vector3(0.0, PI * 0.25, 0.0))

	# 12-sided high ruined circular stone perimeter wall (leaving South entry & East shortcut open!)
	var seg_count := 12
	var wall_r := 16.2
	for si in range(seg_count):
		var ang := (TAU / float(seg_count)) * float(si)
		# si == 3 (+Z south entry from Hall 2B), si == 0 (+X east shortcut exit toward Point 7)
		if si == 3 or si == 0:
			continue
		var wx := cos(ang) * wall_r
		var wz := sin(ang) * wall_r
		var wh := 9.8 if (si % 2 == 0) else 8.4
		_add_static_box(
			zone,
			Vector3(wx, wh * 0.5, wz),
			Vector3(1.6, wh, 8.8),
			mats["stone_dark"] if si % 2 == 0 else mats["dungeon_wall"],
			Vector3(0.0, -ang, 0.0)
		)
		# Shattered inward-curving dome ribs crowning the wall
		_add_mesh_box(
			zone,
			Vector3(wx * 0.88, wh + 1.2, wz * 0.88),
			Vector3(4.2, 1.1, 1.3),
			mats["stone_light"],
			Vector3(0.0, -ang, 0.42)
		)
		# Glowing Withershard crystal veins jutting from the cavern perimeter
		if si % 2 == 1:
			_add_crystal_shard(
				zone,
				Vector3(wx * 0.90, 0.75, wz * 0.90),
				0.26,
				rng.randf_range(1.6, 2.8),
				Vector3(rng.randf_range(-0.25, 0.25), -ang, rng.randf_range(-0.28, 0.28)),
				mats["shard_cyan"] if si % 4 == 1 else mats["shard_gold"]
			)

	# Dramatic golden-jade storm god-ray pouring down through the shattered skylight dome
	var boss_shaft := PsxLightShaft.new()
	boss_shaft.name = "BossDomeLightShaft"
	boss_shaft.shaft_shape = "cone"
	boss_shaft.light_color = Color(0.92, 0.88, 0.56, 1.0)
	boss_shaft.beam_alpha = 0.16
	boss_shaft.length = 22.0
	boss_shaft.top_size = Vector2(3.8, 3.8)
	boss_shaft.bottom_size = Vector2(12.0, 12.0)
	boss_shaft.radial_segments = 6
	boss_shaft.mote_count = 16
	boss_shaft.position = Vector3(-1.5, 20.5, -2.0)
	boss_shaft.rotation = Vector3(-0.12, 0.0, -0.10)
	zone.add_child(boss_shaft)

	var boss_mist := PsxMistCard.new()
	boss_mist.name = "BossRotundaMist"
	boss_mist.mist_color = Color(0.58, 0.68, 0.54, 1.0)
	boss_mist.mist_alpha = 0.20
	boss_mist.card_size = Vector2(22.0, 3.4)
	boss_mist.layer_count = 3
	boss_mist.drift_speed = 0.015
	zone.add_child(boss_mist)

	# East Shortcut Exit Portal (+X at x = 15.8) — opens automatically when Shard Golem is defeated!
	_add_static_box(zone, Vector3(17.8, -0.25, 0.0), Vector3(4.6, 0.50, 5.2), mats["flagstone"])
	_add_static_box(zone, Vector3(15.6, 2.8, -3.2), Vector3(1.5, 5.6, 1.6), mats["stone_dark"])
	_add_static_box(zone, Vector3(15.6, 2.8, 3.2), Vector3(1.5, 5.6, 1.6), mats["stone_dark"])
	_add_static_box(zone, Vector3(15.6, 5.4, 0.0), Vector3(1.8, 1.1, 8.2), mats["stone_light"])
	_add_brazier(zone, Vector3(14.0, 0.0, -3.2), mats, 2.0)
	_add_brazier(zone, Vector3(14.0, 0.0, 3.2), mats, 2.0)

	var shortcut_gate := StaticBody3D.new()
	shortcut_gate.name = "BossShortcutPortcullis"
	shortcut_gate.position = Vector3(15.6, 2.25, 0.0)
	zone.add_child(shortcut_gate)
	_add_mesh_box(shortcut_gate, Vector3.ZERO, Vector3(0.42, 4.5, 4.8), mats["gate_portcullis"])
	var sc_col := CollisionShape3D.new()
	var sc_box := BoxShape3D.new()
	sc_box.size = Vector3(0.45, 4.5, 4.8)
	sc_col.shape = sc_box
	shortcut_gate.add_child(sc_col)
	_boss_shortcut_gate = shortcut_gate
	_boss_shortcut_closed_y = shortcut_gate.position.y

	# Runtime Boss: SHARD GOLEM
	if not Engine.is_editor_hint():
		var boss := SHARD_GOLEM_SCENE.instantiate()
		boss.name = "YvesBoss_ShardGolem"
		boss.position = Vector3(0.0, 0.08, -3.5)
		boss.rotation.y = 0.0 # Faces +Z (South toward the entering player!)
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
# POINT 7 — FORTIFIED SACRED MAINLAND BRIDGE & KEY-LOCKED PORTCULLIS GATE
# ---------------------------------------------------------------------------

func _build_point7_sacred_bridge(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point7_SacredBridge"
	parent.add_child(zone)

	# 1. Fortified Headland Gatehouse at (10.0, 7.0, -38.0) facing West (-X) -> East (+X) onto Great Bridge
	var gh := Node3D.new()
	gh.name = "SacredBridgeGatehouse"
	gh.position = Vector3(10.0, 7.0, -38.0)
	zone.add_child(gh)

	for side_z in [-3.8, 3.8]:
		_add_static_box(gh, Vector3(0.0, 5.2, side_z), Vector3(3.4, 10.6, 3.0), mats["stone_dark"])
		_add_static_box(gh, Vector3(0.0, 10.8, side_z), Vector3(3.8, 0.7, 3.4), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 6.2, 0.0), Vector3(3.4, 3.2, 4.8), mats["stone_light"])
	_add_mesh_box(gh, Vector3(-1.74, 5.2, 0.0), Vector3(0.10, 1.0, 4.4), mats["gothic_frieze"])
	_add_brazier(gh, Vector3(-2.4, 0.0, -2.9), mats, 2.4)
	_add_brazier(gh, Vector3(-2.4, 0.0, 2.9), mats, 2.4)

	# Key-locked Iron Portcullis blocking passage onto the Great Bridge
	var portcullis := StaticBody3D.new()
	portcullis.name = "SacredPortcullisGate"
	portcullis.position = Vector3(0.0, 2.35, 0.0)
	gh.add_child(portcullis)
	_add_mesh_box(portcullis, Vector3.ZERO, Vector3(0.45, 4.7, 4.8), mats["iron_door"])
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(0.48, 4.7, 4.8)
	gcol.shape = gbox
	portcullis.add_child(gcol)

	# Glowing Golden Mainland Ward Seal (hidden once unlocked)
	var seal := MeshInstance3D.new()
	seal.name = "MainlandWardSeal"
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.14, 4.4, 4.4)
	seal.mesh = sbm
	seal.material_override = mats["ward_seal"]
	seal.position = Vector3(-0.36, 2.25, 0.0)
	gh.add_child(seal)

	# Interactive Key-Lock Pedestal on West approach side of the gatehouse
	var lock_ped := StaticBody3D.new()
	lock_ped.name = "SacredBridgeLockPedestal"
	lock_ped.position = Vector3(-2.3, 0.0, -1.6)
	lock_ped.set_script(LOCKED_GATE_SCRIPT)
	lock_ped.set("gate_title", "Sacred Bridge Gate")
	lock_ped.set("required_key_id", BRIDGE_KEY_ID)
	lock_ped.set("required_key_name", "Sacred Bridge Key")
	lock_ped.set("interact_range", 3.6)
	lock_ped.set("gate_lift_height", 4.9)
	lock_ped.set("linked_gate_path", NodePath("../SacredPortcullisGate"))
	lock_ped.set("seal_visual_path", NodePath("../MainlandWardSeal"))
	gh.add_child(lock_ped)
	_add_mesh_box(lock_ped, Vector3(0.0, 0.65, 0.0), Vector3(0.72, 1.30, 0.72), mats["stone_light"])
	_add_mesh_box(lock_ped, Vector3(0.0, 1.38, 0.0), Vector3(0.40, 0.16, 0.40), mats["shard_gold"])
	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.75, 1.35, 0.75)
	pcol.shape = pbox
	pcol.position.y = 0.68
	lock_ped.add_child(pcol)

	# Golden guiding spirit beacon above Point 7 (activates after defeating Shard Golem!)
	var beacon := PsxLightShaft.new()
	beacon.name = "SacredBridgeKeyBeacon"
	beacon.shaft_shape = "cone"
	beacon.light_color = Color(1.0, 0.88, 0.42, 1.0)
	beacon.beam_alpha = 0.24
	beacon.length = 28.0
	beacon.top_size = Vector2(1.4, 1.4)
	beacon.bottom_size = Vector2(5.2, 5.2)
	beacon.spawn_dust_motes = false
	beacon.position = Vector3(0.0, 34.0, 0.0)
	beacon.visible = false
	gh.add_child(beacon)
	_bridge_key_beacon = beacon

	# 2. Monumental Great Sacred Bridge spanning East across the ocean strait to Mainland Point 8!
	_build_arched_stone_bridge(
		zone,
		"GreatBridge_YvesToMainland",
		Vector3(11.6, 7.0, -38.0),
		Vector3(52.4, 5.0, -38.0),
		5.2,
		4,
		mats
	)


# ---------------------------------------------------------------------------
# POINT 8 — HEARTHSHORE COASTAL SETTLEMENT (Mainland SW · Chapter I Complete!)
# ---------------------------------------------------------------------------

func _build_point8_hearthshore_coast(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point8_HearthshoreCoast"
	parent.add_child(zone)

	# 1. Coastal Village Arrival Archway at (53.8, 5.0, -38.0)
	var arch := Node3D.new()
	arch.name = "HearthshoreArrivalArch"
	arch.position = Vector3(53.8, 5.0, -38.0)
	zone.add_child(arch)
	_add_static_box(arch, Vector3(0.0, 2.8, -3.2), Vector3(1.6, 5.6, 1.6), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 2.8, 3.2), Vector3(1.6, 5.6, 1.6), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 5.6, 0.0), Vector3(1.8, 1.1, 8.2), mats["stone_parapet"])
	_add_mesh_box(arch, Vector3(-0.94, 5.6, 0.0), Vector3(0.08, 0.72, 7.0), mats["gothic_frieze"])
	_add_brazier(arch, Vector3(-1.1, 0.0, -3.2), mats, 2.4)
	_add_brazier(arch, Vector3(-1.1, 0.0, 3.2), mats, 2.4)
	_add_tablet_sign(arch, Vector3(-1.2, 6.45, 0.0), "HEARTHSHORE COAST")

	# 2. Chapter I Completion Area3D Trigger right inside the coastal settlement gate!
	var trigger := Area3D.new()
	trigger.name = "Chapter1CompleteTrigger"
	trigger.position = Vector3(56.5, 6.5, -38.0)
	zone.add_child(trigger)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(5.5, 6.0, 11.0)
	tcol.shape = tbox
	trigger.add_child(tcol)
	if not Engine.is_editor_hint():
		trigger.body_entered.connect(_on_hearthshore_reached)

	# 3. Hearthshore Village Plaza & Coastal Houses
	var main_house := HOUSE_SCENE.instantiate()
	main_house.name = "HearthshoreInnHouse"
	main_house.position = Vector3(74.0, 5.0, -28.0)
	main_house.rotation.y = PI # Faces -Z toward village square
	zone.add_child(main_house)

	# Second handcrafted coastal fisherman cottage at (76.0, 5.0, -47.0)
	var fisher := Node3D.new()
	fisher.name = "HearthshoreFishingCottage"
	fisher.position = Vector3(76.0, 5.0, -47.0)
	fisher.rotation.y = deg_to_rad(-28.0)
	zone.add_child(fisher)
	_add_static_box(fisher, Vector3(0.0, 0.30, 0.0), Vector3(7.4, 0.60, 5.8), mats["cobble"])
	_add_static_box(fisher, Vector3(0.0, 2.1, 0.0), Vector3(7.0, 3.2, 5.4), mats["plaster"])
	# Timber framing & pitched slate roof
	for tx in [-3.45, 0.0, 3.45]:
		_add_mesh_box(fisher, Vector3(tx, 2.1, 2.74), Vector3(0.26, 3.2, 0.14), mats["wood_dark"])
		_add_mesh_box(fisher, Vector3(tx, 2.1, -2.74), Vector3(0.26, 3.2, 0.14), mats["wood_dark"])
	_add_static_box(fisher, Vector3(0.0, 4.45, -1.45), Vector3(7.8, 0.34, 3.7), mats["roof_slate"], Vector3(0.46, 0.0, 0.0))
	_add_static_box(fisher, Vector3(0.0, 4.45, 1.45), Vector3(7.8, 0.34, 3.7), mats["roof_slate"], Vector3(-0.46, 0.0, 0.0))
	# Warm glowing cottage window & wooden door
	_add_mesh_box(fisher, Vector3(-1.4, 1.65, 2.76), Vector3(1.1, 2.1, 0.10), mats["wood_planks"])
	_add_mesh_box(fisher, Vector3(1.4, 2.15, 2.76), Vector3(1.1, 1.0, 0.10), mats["ember"])
	var wlight := OmniLight3D.new()
	wlight.position = Vector3(1.4, 2.2, 3.6)
	wlight.light_color = Color(1.0, 0.72, 0.36)
	wlight.light_energy = 1.8
	wlight.omni_range = 8.5
	fisher.add_child(wlight)

	# 4. Wooden Harbor Pier jutting NW over the coastal cove!
	var pier := Node3D.new()
	pier.name = "HearthshoreWoodenPier"
	pier.position = Vector3(63.0, 5.0, -45.0)
	zone.add_child(pier)
	# Short wooden stairs stepping down to the pier deck (Y=5.0 -> Y=3.6)
	for ps in range(5):
		_add_static_box(pier, Vector3(0.0, -float(ps) * 0.28 - 0.12, -float(ps) * 0.65), Vector3(3.4, 0.28, 0.72), mats["wood_planks"])
	# Pier timber walkway jutting over the cove water
	_add_static_box(pier, Vector3(-0.8, -1.45, -7.2), Vector3(4.2, 0.28, 9.2), mats["wood_planks"])
	for px in [-2.6, 1.0]:
		for pz in [-4.0, -7.2, -10.8]:
			_add_static_cylinder(pier, Vector3(px, -4.2, pz), 0.24, 0.28, 6.2, 6, mats["wood_dark"])
	var pier_lamp := LAMP_POST_SCENE.instantiate()
	pier_lamp.position = Vector3(0.8, -1.30, -10.6)
	pier.add_child(pier_lamp)
	_add_crates_and_barrels(pier, Vector3(-1.8, -1.30, -9.2), mats, rng)

	# 5. Coastal Soul Shrine, Warm Village Lamps, Benches & Harbor Crates
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point8_HearthshoreShrine"
	shrine.position = Vector3(64.5, 5.0, -34.2)
	shrine.rotation.y = deg_to_rad(-145.0)
	zone.add_child(shrine)

	var v_lamp1 := LAMP_POST_SCENE.instantiate()
	v_lamp1.position = Vector3(62.5, 5.0, -41.5)
	zone.add_child(v_lamp1)
	var v_lamp2 := LAMP_POST_SCENE.instantiate()
	v_lamp2.position = Vector3(71.0, 5.0, -35.8)
	zone.add_child(v_lamp2)
	var v_bench := BENCH_SCENE.instantiate()
	v_bench.position = Vector3(67.8, 5.0, -34.0)
	v_bench.rotation.y = deg_to_rad(-160.0)
	zone.add_child(v_bench)

	_add_crates_and_barrels(zone, Vector3(60.5, 5.0, -34.8), mats, rng)
	_add_crates_and_barrels(zone, Vector3(69.5, 5.0, -43.5), mats, rng)

	# 6. Runtime Ambient Coastal Villagers welcoming the traveler
	if not Engine.is_editor_hint():
		var v1 := NPC_AMBIENT_SCENE.instantiate()
		v1.name = "HearthshoreVillager_1"
		v1.position = Vector3(61.5, 5.1, -37.0)
		v1.rotation.y = deg_to_rad(-75.0)
		v1.set("npc_name", "Maren the Fisher")
		v1.set("is_dedicated_npc", false)
		v1.set("npc_role", "ambient")
		v1.set("tunic_color", Color(0.24, 0.38, 0.42))
		v1.set("ambient_lines", PackedStringArray([
			"By the tides — someone actually unlocked the Yves Isles bridge!",
			"We sealed that crossing years ago when the Wither Storm swallowed the altar.",
			"Rest at the Hearthshore Shrine, traveler. The roads north only grow darker."
		]))
		zone.add_child(v1)

		var v2 := NPC_AMBIENT_SCENE.instantiate()
		v2.name = "HearthshoreVillager_2"
		v2.position = Vector3(69.2, 5.1, -39.8)
		v2.rotation.y = deg_to_rad(-35.0)
		v2.set("npc_name", "Corin the Dockhand")
		v2.set("is_dedicated_npc", false)
		v2.set("npc_role", "ambient")
		v2.set("tunic_color", Color(0.46, 0.34, 0.24))
		v2.set("ambient_lines", PackedStringArray([
			"Welcome to Hearthshore Coast! Boats barely brave the strait anymore.",
			"You slew whatever was hoarding the bridge key in that cliff dungeon? Incredible."
		]))
		zone.add_child(v2)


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
# HORIZON SILHOUETTES: BROKEN POINTED-ARCH VIADUCTS & LEANING WATCHTOWERS
# ---------------------------------------------------------------------------

func _build_horizon_landmarks(parent: Node3D, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "HorizonSilhouettes"
	parent.add_child(root)

	# 1. Monumental Broken Pointed-Arch Viaducts looming in the golden-sage northern mist (Images 1, 2, 3, 5, 6, 7!)
	var aq_z := -86.0
	var arch_xs := [-56.0, -40.0, -24.0, -4.0, 12.0, 32.0]
	for idx in range(arch_xs.size()):
		var ax: float = arch_xs[idx]
		var arch_root := Node3D.new()
		arch_root.position = Vector3(ax, SEA_LEVEL_Y - 1.5, aq_z)
		root.add_child(arch_root)

		var pillar_h := 22.0 if (idx % 2 == 0) else 19.5
		_add_static_box(arch_root, Vector3(-5.2, pillar_h * 0.5, 0.0), Vector3(2.8, pillar_h, 3.2), mats["stone_dark"])
		_add_static_box(arch_root, Vector3(5.2, pillar_h * 0.5, 0.0), Vector3(2.8, pillar_h, 3.2), mats["stone_dark"])
		# Broken span gap on idx == 2 for iconic ruined silhouette!
		if idx != 2:
			_add_static_box(arch_root, Vector3(0.0, pillar_h + 1.2, 0.0), Vector3(13.6, 2.8, 3.4), mats["stone_light"])
			_add_mesh_box(arch_root, Vector3(0.0, pillar_h + 1.2, 1.78), Vector3(12.2, 1.8, 0.14), mats["gothic_frieze"])
			_add_static_box(arch_root, Vector3(-3.1, pillar_h - 1.5, 0.0), Vector3(2.5, 2.6, 3.0), mats["stone_dark"], Vector3(0.0, 0.0, -0.58))
			_add_static_box(arch_root, Vector3(3.1, pillar_h - 1.5, 0.0), Vector3(2.5, 2.6, 3.0), mats["stone_dark"], Vector3(0.0, 0.0, 0.58))
		else:
			_add_static_box(arch_root, Vector3(-3.4, pillar_h + 0.8, 0.0), Vector3(5.0, 2.2, 3.2), mats["stone_light"], Vector3(0.0, 0.0, -0.14))

		if idx % 2 == 0:
			var shaft := PsxLightShaft.new()
			shaft.shaft_shape = "frustum"
			shaft.light_color = Color(0.95, 0.90, 0.58, 1.0)
			shaft.beam_alpha = 0.12
			shaft.length = 24.0
			shaft.top_size = Vector2(5.0, 2.6)
			shaft.bottom_size = Vector2(9.6, 5.2)
			shaft.spawn_dust_motes = false
			shaft.position = Vector3(0.0, pillar_h - 0.8, 0.6)
			shaft.rotation = Vector3(-0.30, 0.0, 0.16)
			arch_root.add_child(shaft)

		var aq_mist := PsxMistCard.new()
		aq_mist.mist_color = Color(0.66, 0.68, 0.52, 1.0)
		aq_mist.mist_alpha = 0.24
		aq_mist.card_size = Vector2(20.0, 6.2)
		aq_mist.layer_count = 2
		aq_mist.drift_speed = 0.010
		aq_mist.position = Vector3(0.0, 3.2, 2.2)
		arch_root.add_child(aq_mist)

	# 2. Leaning & Crumbling Watchtowers in the misty hills & coastal bluffs (Image 8!)
	var towers := [
		{"pos": Vector2(92.0, -24.0), "r": 3.2, "h": 16.5, "tilt": Vector3(0.05, 0.0, -0.16), "spire": false},
		{"pos": Vector2(96.0, -48.0), "r": 3.6, "h": 14.0, "tilt": Vector3(-0.03, 0.2, 0.04), "spire": false},
		{"pos": Vector2(-58.0, 8.0), "r": 2.8, "h": 15.0, "tilt": Vector3(0.06, 0.0, 0.15), "spire": true},
		{"pos": Vector2(39.0, 56.0), "r": 2.5, "h": 11.5, "tilt": Vector3(-0.04, 0.4, -0.10), "spire": false},
	]
	for t in towers:
		var tp: Vector2 = t["pos"]
		var ty := maxf(get_terrain_height(tp.x, tp.y), 2.0)
		var tower := StaticBody3D.new()
		tower.position = Vector3(tp.x, ty - 1.5, tp.y)
		tower.rotation = t["tilt"]
		root.add_child(tower)

		var tr: float = float(t["r"])
		var th: float = float(t["h"])
		_add_static_cylinder(tower, Vector3(0.0, th * 0.5, 0.0), tr * 0.90, tr, th, 8, mats["stone_dark"])
		if bool(t["spire"]):
			var cone := CylinderMesh.new()
			cone.top_radius = 0.08
			cone.bottom_radius = tr * 1.12
			cone.height = 4.8
			cone.radial_segments = 8
			var smi := MeshInstance3D.new()
			smi.mesh = cone
			smi.material_override = mats["stone_moss"]
			smi.position.y = th + 2.3
			tower.add_child(smi)
		else:
			for bi in range(6):
				var a := (TAU / 6.0) * float(bi)
				if bi == 2:
					continue
				_add_mesh_box(
					tower,
					Vector3(cos(a) * tr * 0.82, th + 0.6, sin(a) * tr * 0.82),
					Vector3(1.15, 1.3, 0.95),
					mats["stone_light"],
					Vector3(0.0, -a, 0.0)
				)


# ---------------------------------------------------------------------------
# ARCHED STONE BRIDGE BUILDER (Reusable for Bridge 2->3 & Great Bridge 7->8)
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

	# Continuous sloped walkable flagstone deck (smooth zero-snag transition at both ends!)
	var deck_holder := Node3D.new()
	deck_holder.rotation.x = pitch
	root.add_child(deck_holder)

	_add_static_box(deck_holder, Vector3(0.0, -0.22, 0.0), Vector3(width, 0.48, total_len + 2.4), mats["flagstone"])

	# Low weathered crenellated stone parapets along both bridge flanks
	var half_w := width * 0.5 + 0.25
	var segs := maxi(3, int(total_len / 4.2))
	for si in range(segs):
		var zc := lerpf(-total_len * 0.46, total_len * 0.46, float(si) / float(maxi(1, segs - 1)))
		var p_len := (total_len / float(segs)) * 0.86
		# Occasional broken parapet gap on long bridges for ruined character
		if not (segs >= 6 and si == 3):
			_add_static_box(deck_holder, Vector3(-half_w, 0.62, zc), Vector3(0.55, 1.24, p_len), mats["stone_parapet"])
		if not (segs >= 6 and si == 5):
			_add_static_box(deck_holder, Vector3(half_w, 0.62, zc), Vector3(0.55, 1.24, p_len), mats["stone_parapet"])

	# Stone bridge piers plunging into the misty sea + gothic arch ribs beneath deck
	for pi in range(arch_count + 1):
		var t := float(pi) / float(arch_count)
		var pz := lerpf(-horiz_len * 0.45, horiz_len * 0.45, t)
		var deck_y := lerpf(start_pos.y - mid.y, end_pos.y - mid.y, t)
		var pier_h := (deck_y + mid.y) - (SEABED_Y - 1.0)
		var pier_cy := deck_y - pier_h * 0.5 - 0.35
		_add_static_box(root, Vector3(0.0, pier_cy, pz), Vector3(width + 0.8, pier_h, 2.0), mats["stone_dark"])
		if pi < arch_count:
			var span_z := (horiz_len * 0.90) / float(arch_count)
			var arch_z := pz + span_z * 0.5
			_add_mesh_box(root, Vector3(0.0, deck_y - 1.4, arch_z - span_z * 0.28), Vector3(width + 0.4, 2.2, 1.4), mats["stone_light"], Vector3(0.52, 0.0, 0.0))
			_add_mesh_box(root, Vector3(0.0, deck_y - 1.4, arch_z + span_z * 0.28), Vector3(width + 0.4, 2.2, 1.4), mats["stone_light"], Vector3(-0.52, 0.0, 0.0))

	# Warm bridgehead braziers at both ends
	for end_sign: float in [-1.0, 1.0]:
		var bz: float = end_sign * (horiz_len * 0.5 - 0.4)
		var by: float = (end_pos.y - mid.y) if end_sign > 0.0 else (start_pos.y - mid.y)
		_add_brazier(root, Vector3(-half_w - 0.1, by, bz), mats, 1.8)
		_add_brazier(root, Vector3(half_w + 0.1, by, bz), mats, 1.8)


# ---------------------------------------------------------------------------
# TREES (Limgrave Golden-Amber Autumn Oaks + Dark Storm-Olive Pines)
# ---------------------------------------------------------------------------

func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trees_root := Node3D.new()
	trees_root.name = "Trees"
	parent.add_child(trees_root)

	var trunk_mat := PsxTexturePalette.make_psx_material(Color(0.92, 0.86, 0.76), "psx_mossy_wood", 0.72)
	var gold_a := PsxTexturePalette.make_psx_material(Color(1.16, 0.82, 0.28), "leaves", 0.55)
	var gold_b := PsxTexturePalette.make_psx_material(Color(1.04, 0.68, 0.22), "leaves", 0.55)
	var olive_a := PsxTexturePalette.make_psx_material(Color(0.56, 0.72, 0.54), "leaves", 0.55)
	var olive_b := PsxTexturePalette.make_psx_material(Color(0.74, 0.84, 0.56), "leaves", 0.55)

	# Hand-placed iconic Limgrave golden autumn oak groves framing the Gothic Chapel & Hilltop (Images 1, 3, 5, 6, 7!)
	var hero_trees := [
		Vector2(8.5, 15.0), Vector2(9.2, 8.2), Vector2(5.5, 3.0),
		Vector2(-14.0, 21.0), Vector2(-24.0, 21.5), Vector2(-25.5, 6.0),
		Vector2(3.5, -12.0), Vector2(5.5, -20.5), Vector2(-14.5, -5.0),
		Vector2(18.0, 56.0), Vector2(36.0, 48.0), Vector2(20.5, 66.0),
		Vector2(78.0, -34.0), Vector2(84.0, -44.0), Vector2(68.0, -24.0),
	]
	for hp in hero_trees:
		var hy := get_terrain_height(hp.x, hp.y)
		if hy < 1.6:
			continue
		_place_tree(trees_root, Vector3(hp.x, hy - 0.18, hp.y), rng.randf_range(1.05, 1.45), rng.randf_range(0.0, TAU), true, false, trunk_mat, gold_a if rng.randf() < 0.6 else gold_b)

	var placed := 0
	var attempts := 0
	while placed < tree_count and attempts < tree_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 8.0, terrain_max_x - 8.0)
		var z := rng.randf_range(terrain_min_z + 8.0, terrain_max_z - 8.0)
		if is_in_cleared_playzone(x, z, 2.2) or get_road_distance(x, z) < 4.6:
			continue
		if get_terrain_slope_y(x, z) < 0.80:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.0:
			continue

		var is_golden := rng.randf() < 0.54
		var is_pine := (not is_golden) and (rng.randf() < 0.50)
		var lmat: Material = (gold_a if rng.randf() < 0.55 else gold_b) if is_golden else (olive_a if is_pine else olive_b)
		_place_tree(trees_root, Vector3(x, y - 0.18, z), rng.randf_range(0.85, 1.55), rng.randf_range(0.0, TAU), is_golden, is_pine, trunk_mat, lmat)
		placed += 1


func _place_tree(
	parent: Node3D,
	pos: Vector3,
	scale_f: float,
	yaw: float,
	_is_golden: bool,
	is_pine: bool,
	trunk_mat: Material,
	leaf_mat: Material
) -> void:
	var tree_body := StaticBody3D.new()
	tree_body.position = pos
	tree_body.rotation.y = yaw
	tree_body.scale = Vector3.ONE * scale_f
	parent.add_child(tree_body)

	var trunk_col := CollisionShape3D.new()
	var col_cyl := CylinderShape3D.new()
	col_cyl.radius = 0.32
	col_cyl.height = 3.2
	trunk_col.shape = col_cyl
	trunk_col.position.y = 1.6
	tree_body.add_child(trunk_col)

	if is_pine:
		_populate_pine_tree(tree_body, trunk_mat, leaf_mat)
	else:
		_populate_canopy_tree(tree_body, trunk_mat, leaf_mat)


func _populate_pine_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.13
	tm.bottom_radius = 0.27
	tm.height = 2.5
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.25
	tree.add_child(trunk)

	for tier in [{"y": 2.9, "r": 1.65, "h": 2.4}, {"y": 4.3, "r": 1.25, "h": 2.1}, {"y": 5.5, "r": 0.78, "h": 1.7}]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = float(tier["r"])
		cm.height = float(tier["h"])
		cm.radial_segments = 6
		cm.rings = 1
		cone.mesh = cm
		cone.material_override = leaf_mat
		cone.position.y = float(tier["y"])
		tree.add_child(cone)


func _populate_canopy_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.34
	tm.height = 3.1
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.55
	trunk.rotation.z = 0.08
	tree.add_child(trunk)

	var puffs := [
		{"pos": Vector3(0.15, 3.85, 0.0), "r": 1.65},
		{"pos": Vector3(1.15, 3.35, 0.55), "r": 1.15},
		{"pos": Vector3(-0.85, 3.55, -0.55), "r": 1.20},
		{"pos": Vector3(-0.25, 4.45, 0.45), "r": 1.05},
	]
	for puff in puffs:
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = float(puff["r"])
		sphere.height = float(puff["r"]) * 1.55
		sphere.radial_segments = 6
		sphere.rings = 3
		crown.mesh = sphere
		crown.material_override = leaf_mat
		crown.position = puff["pos"]
		tree.add_child(crown)


# ---------------------------------------------------------------------------
# BUSHES & ROCK OUTCROPS
# ---------------------------------------------------------------------------

func _build_bushes(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "Bushes"
	parent.add_child(root)

	var bush_dark := PsxTexturePalette.make_psx_material(Color(0.54, 0.68, 0.50), "leaves", 0.75)
	var bush_mid := PsxTexturePalette.make_psx_material(Color(0.76, 0.84, 0.56), "leaves", 0.75)
	var bush_gold := PsxTexturePalette.make_psx_material(Color(1.08, 0.78, 0.28), "leaves", 0.75)

	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.62
	puff_mesh.height = 0.90
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 2

	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 8:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 6.0, terrain_max_x - 6.0)
		var z := rng.randf_range(terrain_min_z + 6.0, terrain_max_z - 6.0)
		if is_in_cleared_playzone(x, z, 0.6) or get_road_distance(x, z) < 3.0:
			continue
		if get_terrain_slope_y(x, z) < 0.74:
			continue
		var y := get_terrain_height(x, z)
		if y < 1.8:
			continue

		var bush := Node3D.new()
		bush.position = Vector3(x, y + 0.16, z)
		bush.rotation.y = rng.randf_range(0.0, TAU)
		var s := rng.randf_range(0.65, 1.40)
		bush.scale = Vector3(s, s * rng.randf_range(0.75, 1.05), s)
		root.add_child(bush)

		var mat := bush_gold if rng.randf() < 0.28 else (bush_dark if rng.randf() < 0.52 else bush_mid)
		for off in [Vector3.ZERO, Vector3(0.42, -0.08, 0.20), Vector3(-0.36, -0.10, -0.22)]:
			var m := MeshInstance3D.new()
			m.mesh = puff_mesh
			m.material_override = mat
			m.position = off
			m.scale = Vector3.ONE * rng.randf_range(0.65, 1.0)
			bush.add_child(m)
		placed += 1


func _build_rocks_and_slabs(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Rocks"
	parent.add_child(root)

	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0
	boulder_mesh.height = 1.35
	boulder_mesh.radial_segments = 5
	boulder_mesh.rings = 2

	var placed := 0
	var attempts := 0
	while placed < rock_count and attempts < rock_count * 8:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 6.0, terrain_max_x - 6.0)
		var z := rng.randf_range(terrain_min_z + 6.0, terrain_max_z - 6.0)
		if is_in_cleared_playzone(x, z, 1.6) or get_road_distance(x, z) < 4.0:
			continue
		var y := get_terrain_height(x, z)
		if y < -1.0:
			continue

		var sx := rng.randf_range(0.95, 3.2)
		var sy := rng.randf_range(0.55, 1.85)
		var sz := rng.randf_range(0.95, 2.8)

		var body := StaticBody3D.new()
		body.position = Vector3(x, y + sy * 0.15, z)
		body.rotation = Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.0, TAU), rng.randf_range(-0.22, 0.22))
		root.add_child(body)

		var mi := MeshInstance3D.new()
		mi.mesh = boulder_mesh
		mi.material_override = mats["stone_parapet"] if rng.randf() < 0.38 else mats["cliff_rock"]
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

	var placed := 0
	var attempts := 0
	var max_attempts := grass_count * 5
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
			var r := rng.randf_range(0.05, 0.36)
			x = clump_center.x + cos(ang) * r
			z = clump_center.y + sin(ang) * r
			clump_left -= 1
		else:
			x = rng.randf_range(terrain_min_x + 4.0, terrain_max_x - 4.0)
			z = rng.randf_range(terrain_min_z + 4.0, terrain_max_z - 4.0)
			if rng.randf() < 0.68:
				clump_center = Vector2(x, z)
				clump_left = rng.randi_range(2, 4)

		if x < terrain_min_x + 4.0 or x > terrain_max_x - 4.0 or z < terrain_min_z + 4.0 or z > terrain_max_z - 4.0:
			continue
		if is_in_cleared_playzone(x, z, 0.0) or get_road_distance(x, z) < 3.1:
			continue
		if get_terrain_slope_y(x, z) < 0.80:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.2:
			continue

		var yaw := rng.randf_range(0.0, TAU)
		var lean_x := rng.randf_range(-0.22, 0.24)
		var roll_z := rng.randf_range(-0.14, 0.14)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean_x) * Basis(Vector3.FORWARD, roll_z)

		var h_m := rng.randf_range(PsxTexturePalette.MIN_GRASS_HEIGHT, PsxTexturePalette.MAX_GRASS_HEIGHT)
		var w_m := rng.randf_range(0.52, 1.10) * lerpf(0.78, 1.18, (h_m - PsxTexturePalette.MIN_GRASS_HEIGHT) / maxf(0.05, PsxTexturePalette.MAX_GRASS_HEIGHT - PsxTexturePalette.MIN_GRASS_HEIGHT))
		var d_m := rng.randf_range(0.60, 1.45)
		actual_min_h = minf(actual_min_h, h_m)
		actual_max_h = maxf(actual_max_h, h_m)
		mm.set_instance_transform(
			placed,
			Transform3D(rot.scaled_local(Vector3(w_m, h_m, d_m)), Vector3(x, y - 0.03, z))
		)
		# 3% lavender/pale wildflower tuft accents (matching Reference Image 7!)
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


func _add_brazier(parent: Node3D, pos: Vector3, mats: Dictionary, energy: float = 1.9) -> void:
	_add_static_box(parent, pos + Vector3(0.0, 0.55, 0.0), Vector3(0.64, 1.1, 0.64), mats["stone_dark"])
	_add_mesh_box(parent, pos + Vector3(0.0, 1.18, 0.0), Vector3(0.48, 0.22, 0.48), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 1.55, 0.0)
	light.light_color = Color(1.0, 0.68, 0.30)
	light.light_energy = energy
	light.omni_range = 9.0
	light.shadow_enabled = false
	parent.add_child(light)


func _add_wall_sconce(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	_add_mesh_box(parent, pos, Vector3(0.24, 0.34, 0.24), mats["iron"])
	_add_mesh_box(parent, pos + Vector3(0.0, 0.24, 0.0), Vector3(0.22, 0.22, 0.22), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.35, 0.0)
	light.light_color = Color(1.0, 0.66, 0.28)
	light.light_energy = 2.4
	light.omni_range = 11.5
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


func _add_tablet_sign(parent: Node3D, pos: Vector3, text: String) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 24
	lbl.outline_size = 8
	lbl.modulate = Color(0.96, 0.92, 0.74)
	lbl.outline_modulate = Color(0.08, 0.10, 0.09, 0.95)
	parent.add_child(lbl)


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
