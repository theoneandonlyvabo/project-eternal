@tool
extends Node3D

# ETERNAFALL — Chapter 1 / Arc 1: WAKESHORE (Skyrim-Scale 644m x 581m Open-World Archipelago, Nodes 1 -> 8)
# Geographic & Visual Fusion (PSX x Elden Ring x Skyrim):
#   - Island 1 (Stormwake Islet): Separate offshore granite awakening island (Y = 0..22.5m) with sunken
#     Wither Storm Altar (Y=16.5m), starter driftwood stick, organic curving moorland footpath, Wither Hounds & Wraith.
#   - Bridge 1 (Wakeshore Strait Viaduct): 51m arched stone bridge with heavy cliffside abutments & cutwater piers.
#   - Island 2 (Main Wakeshore Island, ~340m x 300m): Believable once-inhabited coastal island across stepped
#     elevations — sheltered fishing cove & wooden jetty (Y=2.2m), abandoned 3-terrace settlement "Wakeshore Hollow"
#     (Y=8.5..12.5m, stone well, empty cottages, barn, paddocks, Rusted Broadsword), eastern bluff Ruined Chapel
#     (Y=15.5m, hidden Ancient Steel Sword exploration reward), climbing ruined colonnade & 26-step stairway ->
#   - Watchman's Promontory (Y=23.0m): Solitary isolated house of The Island Keeper (SOLE NPC on Wakeshore!),
#     strategically sited to overlook Stormwake Strait (S), Mountain Dungeon (W), and Sealed Mainland Bridge (NE).
#     Teaches Conjure Light (first spell), explains The Crater/Withershards/Lucian, delivers final testament at
#     the bridge after Shard Golem falls, and literally vanishes into emerald Withershard mist.
#   - Mountain Dungeon Exterior & Clean Shell (Point 5 -> 6): Monumental twin-tower Cliffside Gatehouse carved into
#     a 68m western mountain massif crowned by an 82m ruined Gothic Citadel; clean vaulted interior shell ready for
#     upcoming dungeon puzzle breakdown, leading to the 44m Shattered-Dome Shard Golem Boss Cavern (drops golem_heart).
#   - Bridge 2 (Sealed Great Bridge, 86m 6-Arch Viaduct) -> Mainland Hearthshore Coastal Landing (Point 8, Ch. 1 End).

@export var terrain_min_x: float = -280.0
@export var terrain_max_x: float = 364.0
@export var terrain_min_z: float = -301.0
@export var terrain_max_z: float = 280.0
@export var cell_size: float = 3.5
@export var tree_count: int = 340
@export var bush_count: int = 440
@export var rock_count: int = 280
@export var grass_count: int = 72000
@export var world_seed: int = 1337

const GENERATED_CONTAINER_NAME := "_GeneratedWakeshore"
const SEA_LEVEL_Y: float = 0.0
const SEABED_Y: float = -14.0
const DUNGEON_FLOOR_Y: float = 18.0
const DUNGEON_LOWER_Y: float = 14.0
const BRIDGE_KEY_ID: String = "golem_heart"

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const HOUSE_SCENE: PackedScene = preload("res://scenes/props/timber_cottage.tscn")
const BENCH_SCENE: PackedScene = preload("res://scenes/props/bench.tscn")
const LAMP_POST_SCENE: PackedScene = preload("res://scenes/props/lamp_post.tscn")

const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_PEDESTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const WEAPON_PICKUP_SCRIPT: Script = preload("res://scripts/world/weapon_pickup.gd")

const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const SHARD_GOLEM_SCENE: PackedScene = preload("res://scenes/entities/bosses/boss_shard_golem.tscn")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/entities/npcs/npc_story.tscn")

const LOCKED_GATE_SCRIPT: Script = preload("res://scripts/world/interactable_locked_gate.gd")
const BARROW_BUILDER_SCRIPT := preload("res://scripts/world/wakeshore_barrow_builder.gd")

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

var _keeper_npc: Node3D = null
var _keeper_moved_to_bridge: bool = false
var _keeper_testament_pending_vanish: bool = false
var _keeper_vanished: bool = false
var _conjure_light_taught: bool = false

var _last_dry_pos: Vector3 = Vector3(86.0, 17.2, 195.0)
var _tide_cooldown_ticks: int = 0
var _dungeon_atmosphere: DungeonAtmosphereZone = null


func _ready() -> void:
	_rebuild_world()
	_storm_rng.randomize()
	if _sun_light:
		_base_sun_energy = _sun_light.light_energy
		_base_sun_color = _sun_light.light_color
	if not Engine.is_editor_hint():
		call_deferred("_setup_wakeshore_cold_open")


func _setup_wakeshore_cold_open() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	_last_dry_pos = player.global_position
	var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw:
		# Aim NW (+36 deg) from Stormwake Altar down the coastal footpath, across Bridge 1,
		# over Wakeshore Hollow, up to the Old Man's isolated ridge house & western Citadel Peak!
		cam_yaw.rotation.y = deg_to_rad(36.0)
	var vis := player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = atan2(-sin(deg_to_rad(36.0)), -cos(deg_to_rad(36.0)))

	# Apply Canon Chapter 1 cold-open loadout: unarmed, zero spells, clutching Glowing Withershard!
	if "inventory" in player and player.inventory != null and player.inventory.has_method("apply_wakeshore_cold_open_loadout"):
		player.inventory.apply_wakeshore_cold_open_loadout()
	if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("set_zone_name"):
		player.player_hud.set_zone_name("WAKESHORE")

	# Connect dialogue action & close hooks for Conjure Light training + Keeper final testament vanish
	if player.has_signal("dialogue_action_requested") and not player.dialogue_action_requested.is_connected(_on_dialogue_action_requested):
		player.dialogue_action_requested.connect(_on_dialogue_action_requested)
	if player.has_signal("dialogue_ended") and not player.dialogue_ended.is_connected(_on_dialogue_ended):
		player.dialogue_ended.connect(_on_dialogue_ended)

	# Immediate cold-open Narrator (Older Eterna) whisper — text-only, zero voiceover
	if player.has_signal("banner_requested"):
		player.banner_requested.emit(
			"\"Arise from the storm. Follow the path—the green stone remembers what you forgot.\"",
			Color(0.68, 0.94, 0.78),
			150
		)


func _on_dialogue_action_requested(action_id: String, _npc: Node3D) -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	if action_id == "teach_conjure_light" and not _conjure_light_taught:
		_conjure_light_taught = true
		if "inventory" in player and player.inventory != null and player.inventory.has_method("learn_spell"):
			player.inventory.learn_spell("conjure_light", true)
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"SPELL LEARNED: CONJURE LIGHT  ·  PRESS [1 / D-PAD UP] TO ILLUMINATE THE DARK",
				Color(0.86, 0.98, 0.72),
				135
			)
	elif action_id == "keeper_testament_done":
		_keeper_testament_pending_vanish = true


func _on_dialogue_ended(npc: Node3D) -> void:
	if _keeper_testament_pending_vanish and not _keeper_vanished and npc != null and npc == _keeper_npc:
		_vanish_island_keeper()


func _vanish_island_keeper() -> void:
	if _keeper_vanished:
		return
	_keeper_vanished = true
	_keeper_testament_pending_vanish = false
	var vanish_pos := Vector3(24.0, 15.0, -121.0)
	if _keeper_npc != null and is_instance_valid(_keeper_npc):
		vanish_pos = _keeper_npc.global_position
		_keeper_npc.queue_free()
		_keeper_npc = null

	# Emerald Withershard mist burst revealing his uncanny nature as a Withershard projection!
	var burst := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.75
	sm.height = 1.9
	sm.radial_segments = 8
	sm.rings = 4
	burst.mesh = sm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.46, 1.0, 0.74, 0.85)
	burst.material_override = bmat
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.global_position = vanish_pos + Vector3(0.0, 1.05, 0.0)

	var light := OmniLight3D.new()
	light.light_color = Color(0.46, 1.0, 0.74)
	light.light_energy = 3.6
	light.omni_range = 12.0
	light.shadow_enabled = false
	burst.add_child(light)

	var tw := burst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3(2.8, 2.2, 2.8), 0.75)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.78)
	tw.tween_property(light, "light_energy", 0.0, 0.78)
	tw.chain().tween_callback(burst.queue_free)

	var player := get_node_or_null("Player")
	if player and player.has_signal("banner_requested"):
		player.banner_requested.emit(
			"THE OLD MAN DISSOLVES INTO EMERALD MIST  ·  NOTHING REMAINS BUT THE WIND",
			Color(0.56, 0.96, 0.76),
			140
		)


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
		player.global_position = _last_dry_pos + Vector3(0.0, 0.35, 0.0)
		player.velocity = Vector3.ZERO
		if _tide_cooldown_ticks == 0 and player.has_signal("banner_requested"):
			_tide_cooldown_ticks = 90
			player.banner_requested.emit("THE WITHER STORM TIDE FORCES YOU BACK TO SHORE", Color(0.64, 0.86, 0.88), 75)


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
	var indoor_blend := _dungeon_atmosphere.blend_t if (_dungeon_atmosphere != null and is_instance_valid(_dungeon_atmosphere)) else 0.0
	if _sun_light and indoor_blend < 0.95:
		var outdoor_w := 1.0 - indoor_blend
		_sun_light.light_energy = lerpf(_dungeon_atmosphere.indoor_sun_energy if _dungeon_atmosphere != null else 0.12, _base_sun_energy + strength * 0.26, outdoor_w)
		_sun_light.light_color = _base_sun_color.lerp(Color(0.95, 1.0, 0.80, 1.0), clampf(strength * 0.45 * outdoor_w, 0.0, 0.5))


# ---------------------------------------------------------------------------
# SKYRIM-SCALE WAKESHORE ARCHIPELAGO TOPOGRAPHY (Multi-Tier Elevation & Paths)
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


static func _starter_islet_mask(x: float, z: float) -> float:
	# Island 1 — Stormwake Islet (~175m x 155m): Separate rocky offshore awakening island
	var p := Vector2(x, z)
	var rel := Vector2((x - 58.0) / 78.0, (z - 168.0) / 68.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.11 * sin(ang * 2.0 + 0.5) + 0.075 * cos(ang * 3.0 - 0.9) + 0.045 * sin(ang * 5.0 + 0.4)
	var m_core := 1.0 - smoothstep(0.56 + warp, 1.08 + warp, rel.length())

	# Natural granite bridgehead headland tapering solidly to (10, 102)
	var m_spit := 1.0 - smoothstep(10.0, 22.0, Vector2(x - 16.0, z - 108.0).length())
	var m_path := 1.0 - smoothstep(16.0, 30.0, _seg_dist(p, Vector2(46.0, 142.0), Vector2(12.0, 104.0)))
	var m := maxf(m_core, maxf(m_spit, m_path))

	# Sheltered NE sandy cove around (104, 130) & clean Bridge 1 sea channel cut
	var cove := 1.0 - smoothstep(14.0, 30.0, Vector2(x - 104.0, z - 130.0).length())
	var ch1_cut := 1.0 - smoothstep(4.5, 9.5, _seg_dist(p, Vector2(3.0, 95.0), Vector2(-19.0, 73.0)))
	return clampf(m * (1.0 - cove * 0.86) * (1.0 - ch1_cut), 0.0, 1.0)


static func _main_isle_mask(x: float, z: float) -> float:
	# Island 2 — Main Wakeshore Island (~340m x 300m): Believable coastal island with coves,
	# terraced settlement valley, eastern chapel bluff, 23m Watchman's Promontory & 68m western massif!
	var p := Vector2(x, z)
	var rel := Vector2((x + 88.0) / 148.0, (z + 46.0) / 132.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.095 * sin(ang * 2.0 - 0.7) + 0.07 * cos(ang * 3.0 + 0.5) + 0.04 * sin(ang * 5.0 - 0.3)
	var m_core := 1.0 - smoothstep(0.60 + warp, 1.08 + warp, rel.length())

	# SE Bridge 1 Landing Headland + sheltered fisherman's cove beach
	var m_se := 1.0 - smoothstep(14.0, 26.0, Vector2(x + 26.0, z - 66.0).length())
	var m_cove_land := 1.0 - smoothstep(14.0, 28.0, Vector2(x + 8.0, z - 52.0).length())
	var m_se_road := 1.0 - smoothstep(20.0, 34.0, _seg_dist(p, Vector2(-26.0, 66.0), Vector2(-50.0, 38.0)))
	# Eastern Sea-Bluff Chapel Headland around (-12, 22)
	var m_chapel := 1.0 - smoothstep(20.0, 38.0, Vector2(x + 12.0, z - 22.0).length())
	# Massive NW Boss Mountain Massif around (-148, -118) + Western Barrow Crypt cliff massif around (-162, -56)
	var m_boss := 1.0 - smoothstep(38.0, 64.0, Vector2(x + 148.0, z + 118.0).length())
	var m_west_crypt := 1.0 - smoothstep(26.0, 48.0, Vector2(x + 162.0, z + 56.0).length())
	# Solid NE Highland Ridges linking Watchman's Promontory (-28, -46) & Boss Shortcut (-124, -118) to Bridge 2 (34, -124)
	var m_ridge_p4_p7 := 1.0 - smoothstep(24.0, 42.0, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(30.0, -124.0)))
	var m_ridge_p6_p7 := 1.0 - smoothstep(20.0, 38.0, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(30.0, -124.0)))
	var m_ne := 1.0 - smoothstep(13.0, 21.0, Vector2(x - 28.0, z + 124.0).length())

	var m := maxf(
		maxf(m_core, maxf(m_se, maxf(m_cove_land, m_se_road))),
		maxf(maxf(m_chapel, maxf(m_boss, m_west_crypt)), maxf(m_ne, maxf(m_ridge_p4_p7, m_ridge_p6_p7)))
	)
	# Organic curving sea bays + clean Bridge 1 & Bridge 2 ocean straits
	var east_bay := 1.0 - smoothstep(16.0, 32.0, Vector2(x - 28.0, z + 26.0).length())
	var south_cove := 1.0 - smoothstep(16.0, 32.0, Vector2(x + 84.0, z - 80.0).length())
	var ch1_cut := 1.0 - smoothstep(4.5, 9.5, _seg_dist(p, Vector2(3.0, 95.0), Vector2(-19.0, 73.0)))
	var ch2_cut := smoothstep(37.0, 42.0, x) * (1.0 - smoothstep(18.0, 34.0, absf(z + 124.0)))
	return clampf(m * (1.0 - east_bay * 0.88) * (1.0 - south_cove * 0.80) * (1.0 - ch1_cut) * (1.0 - ch2_cut), 0.0, 1.0)


static func _mainland_coast_mask(x: float, z: float) -> float:
	# Continuous Eastern Continental Coastline (Mainland Hearthshore) spanning all Z
	var coast_x := 142.0 + sin(z * 0.017) * 24.0 + cos(z * 0.041 + 0.9) * 11.0
	var bridge_pull := 1.0 - smoothstep(18.0, 48.0, absf(z + 124.0))
	coast_x = lerpf(coast_x, 122.0, bridge_pull * 0.88)
	var bay_d := Vector2((x - 144.0) / 34.0, (z + 168.0) / 30.0).length()
	var bay_cut := 1.0 - smoothstep(0.65, 1.15, bay_d)

	var m := smoothstep(coast_x - 16.0, coast_x + 12.0, x)
	var ch2_cut := (1.0 - smoothstep(118.0, 123.0, x)) * (1.0 - smoothstep(18.0, 34.0, absf(z + 124.0)))
	return clampf(m * (1.0 - bay_cut * 0.95) * (1.0 - ch2_cut), 0.0, 1.0)


static func get_dungeon_excavation_mask(x: float, z: float) -> float:
	# Cleanly excavates terrain beneath Y = 18.0m upper barrow wings + Y = 14.0m lower caverns + Boss Rotunda
	var p := Vector2(x, z)
	# Entry Crypt Hub + South Antechamber + Trap Corridor (Y = 18.0m)
	var d_entry := _seg_dist(p, Vector2(-99.0, -48.0), Vector2(-121.0, -48.0))
	var d_south := _seg_dist(p, Vector2(-108.0, -36.0), Vector2(-156.0, -35.0))
	# North Sanctum Lock Gallery + Boss Entry Tunnel (Y = 18.0m)
	var d_sanctum := _seg_dist(p, Vector2(-132.0, -78.0), Vector2(-154.0, -78.0))
	var d_boss_tun := _seg_dist(p, Vector2(-148.0, -84.0), Vector2(-148.0, -98.0))
	var hall_d := minf(minf(d_entry, d_south), minf(d_sanctum, d_boss_tun))
	var m_upper := 1.0 - smoothstep(8.2, 13.5, hall_d)
	var m_rotunda := 1.0 - smoothstep(23.5, 30.0, p.distance_to(Vector2(-148.0, -118.0)))
	return maxf(maxf(m_upper, m_rotunda), get_dungeon_lower_excavation_mask(x, z))


static func get_dungeon_lower_excavation_mask(x: float, z: float) -> float:
	# Deeply excavates terrain beneath Y = 14.0m lower-tier stream cavern, 2-tier rotunda basin,
	# western relic crypt, secret reliquary vault, and descending/climbing cavern stairways!
	var p := Vector2(x, z)
	var d_cavern := _seg_dist(p, Vector2(-104.0, -72.0), Vector2(-126.0, -74.0))
	var d_n_stairs := _seg_dist(p, Vector2(-108.0, -58.0), Vector2(-108.0, -68.0))
	var d_basin := _seg_dist(p, Vector2(-126.0, -57.0), Vector2(-142.0, -57.0))
	var d_crypt := _seg_dist(p, Vector2(-148.0, -55.0), Vector2(-174.0, -55.0))
	var d_sw_stairs := _seg_dist(p, Vector2(-155.0, -48.0), Vector2(-155.0, -38.0))
	var low_d := minf(minf(d_cavern, d_n_stairs), minf(minf(d_basin, d_crypt), d_sw_stairs))
	return 1.0 - smoothstep(11.5, 16.5, low_d)


static func get_road_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 999.0
	# Island 1: Awakening Crest (84, 190) -> Winding Moorland Footpath -> Bridge 1 Headland (10, 102)
	d = minf(d, _seg_dist(p, Vector2(84.0, 190.0), Vector2(64.0, 166.0)))
	d = minf(d, _seg_dist(p, Vector2(64.0, 166.0), Vector2(46.0, 142.0)))
	d = minf(d, _seg_dist(p, Vector2(46.0, 142.0), Vector2(26.0, 118.0)))
	d = minf(d, _seg_dist(p, Vector2(26.0, 118.0), Vector2(10.0, 102.0)))
	# Island 2: Bridge 1 Landing (-26, 66) -> Fisherman's Cove Slipway & Wakeshore Hollow Settlement
	d = minf(d, _seg_dist(p, Vector2(-26.0, 66.0), Vector2(-4.0, 52.0))) # Cove jetty slipway
	d = minf(d, _seg_dist(p, Vector2(-26.0, 66.0), Vector2(-50.0, 38.0)))
	d = minf(d, _seg_dist(p, Vector2(-50.0, 38.0), Vector2(-64.0, 36.0))) # West village lane
	d = minf(d, _seg_dist(p, Vector2(-50.0, 38.0), Vector2(-48.0, 22.0)))
	# Eastern Sea-Bluff Chapel & Graveyard Path
	d = minf(d, _seg_dist(p, Vector2(-48.0, 30.0), Vector2(-30.0, 26.0)))
	d = minf(d, _seg_dist(p, Vector2(-30.0, 26.0), Vector2(-12.0, 22.0)))
	# Hillside Colonnade & Grand Stairway climbing to Watchman's Promontory (-28, -46)
	d = minf(d, _seg_dist(p, Vector2(-48.0, 22.0), Vector2(-42.0, 4.0)))
	d = minf(d, _seg_dist(p, Vector2(-42.0, 4.0), Vector2(-35.0, -14.0)))
	d = minf(d, _seg_dist(p, Vector2(-35.0, -14.0), Vector2(-30.0, -32.0)))
	d = minf(d, _seg_dist(p, Vector2(-30.0, -32.0), Vector2(-28.0, -46.0)))
	# Watchman's Promontory -> Old Man's Isolated Cottage Yard (-17, -49)
	d = minf(d, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(-18.0, -48.0)))
	# Watchman's Promontory -> West Highland Causeway to Mountain Dungeon Gatehouse (-84, -48)
	d = minf(d, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(-84.0, -48.0)))
	# Watchman's Promontory -> NE Coastal Cliff Ridge Road to Sealed Great Bridge (34, -124)
	d = minf(d, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(-4.0, -84.0)))
	d = minf(d, _seg_dist(p, Vector2(-4.0, -84.0), Vector2(18.0, -110.0)))
	d = minf(d, _seg_dist(p, Vector2(18.0, -110.0), Vector2(34.0, -124.0)))
	# Point 6 Boss Shortcut Cliff Trail -> Bridge 2 (34, -124)
	d = minf(d, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(-72.0, -122.0)))
	d = minf(d, _seg_dist(p, Vector2(-72.0, -122.0), Vector2(-14.0, -124.0)))
	d = minf(d, _seg_dist(p, Vector2(-14.0, -124.0), Vector2(34.0, -124.0)))
	# Mainland Hearthshore Coast Landing, Harbor Road & Inland Pass
	d = minf(d, _seg_dist(p, Vector2(124.0, -124.0), Vector2(204.0, -124.0)))
	d = minf(d, _seg_dist(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0)))
	return d


static func is_in_cleared_playzone(x: float, z: float, extra_pad: float = 0.0) -> bool:
	var p := Vector2(x, z)
	if get_terrain_height(x, z) < 1.8:
		return true
	# Island 1: Awakening Crest & Moorland Footpath / Shepherd Ruin
	if p.distance_to(Vector2(84.0, 190.0)) < (16.0 + extra_pad):
		return true
	if p.distance_to(Vector2(55.0, 152.0)) < (10.0 + extra_pad):
		return true
	if p.distance_to(Vector2(10.0, 102.0)) < (9.5 + extra_pad):
		return true
	# Island 2: Bridge 1 Landing, Cove Jetty, Abandoned Settlement Cottages & Square
	if p.distance_to(Vector2(-26.0, 66.0)) < (10.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-4.0, 52.0)) < (9.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-50.0, 38.0)) < (13.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-68.0, 36.0)) < (10.0 + extra_pad) or p.distance_to(Vector2(-66.0, 52.0)) < (8.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-62.0, 18.0)) < (8.5 + extra_pad) or p.distance_to(Vector2(-34.0, 44.0)) < (8.5 + extra_pad):
		return true
	# Eastern Sea-Bluff Chapel & Graveyard Knoll
	if p.distance_to(Vector2(-12.0, 22.0)) < (13.5 + extra_pad):
		return true
	# Colonnade & Grand Stairway
	if _seg_dist(p, Vector2(-48.0, 22.0), Vector2(-30.0, -32.0)) < (7.2 + extra_pad):
		return true
	# Watchman's Promontory & Old Man's Isolated House Terrace
	if p.distance_to(Vector2(-28.0, -46.0)) < (15.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-16.0, -49.0)) < (12.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-82.0, -48.0)) < (15.0 + extra_pad):
		return true
	if p.distance_to(Vector2(-70.0, -48.0)) < (10.5 + extra_pad):
		return true
	# Mountain Dungeon & Boss Rotunda
	if get_dungeon_excavation_mask(x, z) > 0.03:
		return true
	# Sealed Mainland Bridge Gatehouse
	if p.distance_to(Vector2(34.0, -124.0)) < (13.0 + extra_pad):
		return true
	# Mainland Hearthshore Settlement, Harbor & Toll Pass
	if p.distance_to(Vector2(166.0, -124.0)) < (18.0 + extra_pad):
		return true
	if x >= (172.0 - extra_pad) and x <= (189.0 + extra_pad) and z >= (-118.0 - extra_pad) and z <= (-102.0 + extra_pad):
		return true
	if p.distance_to(Vector2(184.0, -138.0)) < (9.5 + extra_pad) or p.distance_to(Vector2(154.0, -108.0)) < (9.5 + extra_pad):
		return true
	if p.distance_to(Vector2(158.0, -148.0)) < (10.0 + extra_pad) or p.distance_to(Vector2(204.0, -124.0)) < (10.0 + extra_pad):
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
	# Layered natural Highland topography (broad coastal ridges + knolls + weathered granite strata)
	var macro_hills := sin(x * 0.022 + 0.4) * cos(z * 0.020 - 0.3) * 3.8 + cos((x * 0.7 - z * 0.6) * 0.015) * 2.8
	var med_knolls := sin(x * 0.058 + 1.1) * sin(z * 0.054 - 0.7) * 1.5
	var micro_rock := sin(x * 0.14) * cos(z * 0.13) * 0.42
	var rolling := macro_hills + med_knolls + micro_rock

	var land_h := 4.0

	if m_a >= m_b and m_a >= m_c:
		# A. ISLAND 1 — STORMWAKE ISLET (Distinct elevated hills flanking a sculpted coastal descent!)
		var altar_hill := (1.0 - smoothstep(18.0, 56.0, p.distance_to(Vector2(84.0, 190.0)))) * 11.5
		var sw_bluff := (1.0 - smoothstep(16.0, 52.0, p.distance_to(Vector2(16.0, 184.0)))) * 16.5
		var east_knoll := (1.0 - smoothstep(12.0, 36.0, p.distance_to(Vector2(114.0, 178.0)))) * 12.0
		var mid_saddle_ridge := (1.0 - smoothstep(10.0, 32.0, p.distance_to(Vector2(30.0, 152.0)))) * 9.0
		land_h = maxf(0.5, 4.2 + rolling * 0.55 + altar_hill + sw_bluff + east_knoll + mid_saddle_ridge)

		# Sculpted Awakening Crest (Y=16.5m) -> Organic Winding Descent -> Bridgehead A (Y=6.5m)
		var f_p1 := 1.0 - smoothstep(13.5, 27.0, p.distance_to(Vector2(84.0, 190.0)))
		land_h = lerpf(land_h, 16.5, f_p1)

		var f_s1 := 1.0 - smoothstep(5.5, 16.0, _seg_dist(p, Vector2(84.0, 190.0), Vector2(64.0, 166.0)))
		land_h = lerpf(land_h, lerpf(16.5, 12.2, _seg_t(p, Vector2(84.0, 190.0), Vector2(64.0, 166.0))), f_s1)

		var f_s2 := 1.0 - smoothstep(6.0, 17.0, _seg_dist(p, Vector2(64.0, 166.0), Vector2(46.0, 142.0)))
		land_h = lerpf(land_h, lerpf(12.2, 9.4, _seg_t(p, Vector2(64.0, 166.0), Vector2(46.0, 142.0))), f_s2)

		var f_ruin := 1.0 - smoothstep(7.0, 16.0, p.distance_to(Vector2(55.0, 152.0)))
		land_h = lerpf(land_h, 11.2, f_ruin)

		var f_s3 := 1.0 - smoothstep(5.5, 15.0, _seg_dist(p, Vector2(46.0, 142.0), Vector2(26.0, 118.0)))
		land_h = lerpf(land_h, lerpf(9.4, 7.6, _seg_t(p, Vector2(46.0, 142.0), Vector2(26.0, 118.0))), f_s3)

		var f_s4 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(26.0, 118.0), Vector2(10.0, 102.0)))
		land_h = lerpf(land_h, lerpf(7.6, 6.5, _seg_t(p, Vector2(26.0, 118.0), Vector2(10.0, 102.0))), f_s4)

		var f_br_a := 1.0 - smoothstep(7.0, 15.0, p.distance_to(Vector2(10.0, 102.0)))
		land_h = lerpf(land_h, 6.5, f_br_a)

		var shore_curve := smoothstep(0.02, 0.54, m_a)
		return lerpf(SEABED_Y, land_h, shore_curve)

	elif m_c >= m_b:
		# C. CONTINUOUS MAINLAND HEARTHSHORE COASTLINE (Point 8 + Unscalable Highland Mountain Wall)
		var inland_rise := smoothstep(188.0, 295.0, x) * 52.0
		var north_wall := smoothstep(-165.0, -240.0, z) * smoothstep(145.0, 210.0, x) * 44.0
		var south_wall := smoothstep(-85.0, -10.0, z) * smoothstep(145.0, 215.0, x) * 38.0
		var crag_noise := (absf(sin(x * 0.055) * cos(z * 0.050)) * 9.5) * smoothstep(195.0, 255.0, x)
		land_h = maxf(0.4, 5.2 + rolling * 0.65 + inland_rise + north_wall + south_wall + crag_noise)

		var f_br_c := 1.0 - smoothstep(9.0, 20.0, p.distance_to(Vector2(124.0, -124.0)))
		land_h = lerpf(land_h, 9.0, f_br_c)

		var f_arr := 1.0 - smoothstep(8.0, 18.0, _seg_dist(p, Vector2(124.0, -124.0), Vector2(166.0, -124.0)))
		land_h = lerpf(land_h, lerpf(9.0, 6.5, _seg_t(p, Vector2(124.0, -124.0), Vector2(166.0, -124.0))), f_arr)

		var f_vil := 1.0 - smoothstep(22.0, 38.0, p.distance_to(Vector2(168.0, -124.0)))
		land_h = lerpf(land_h, 6.5, f_vil)

		var f_harbor := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0)))
		land_h = lerpf(land_h, lerpf(6.5, 2.2, _seg_t(p, Vector2(162.0, -124.0), Vector2(158.0, -148.0))), f_harbor)

		var f_toll := 1.0 - smoothstep(7.0, 16.0, _seg_dist(p, Vector2(166.0, -124.0), Vector2(206.0, -124.0)))
		land_h = lerpf(land_h, lerpf(6.5, 9.5, _seg_t(p, Vector2(166.0, -124.0), Vector2(206.0, -124.0))), f_toll)

		var shore_curve := smoothstep(0.02, 0.52, m_c)
		return lerpf(SEABED_Y, land_h, shore_curve)

	else:
		# B. ISLAND 2 — MAIN WAKESHORE ISLAND:
		# Rich stepped coastal elevations from sheltered cove (2.2m) -> terraced settlement valley (9.5..11.5m)
		# -> eastern sea-bluff chapel (15.5m) -> 23m Watchman's Promontory -> 68m western mountain massif!
		var west_tilt := smoothstep(14.0, -195.0, x) * 35.0
		var mountain_massif := smoothstep(-68.0, -155.0, x) * (1.0 - smoothstep(55.0, 118.0, absf(z + 68.0))) * 20.0
		var crag_peaks := (absf(sin(x * 0.048) * cos(z * 0.044)) * 9.0) * smoothstep(-74.0, -145.0, x)
		var ridge_shoulder := smoothstep(12.0, -34.0, z) * smoothstep(-95.0, -14.0, x) * 11.5
		var sw_meadow_hill := (1.0 - smoothstep(18.0, 56.0, p.distance_to(Vector2(-98.0, 52.0)))) * 14.0
		land_h = maxf(0.6, 5.8 + rolling * 0.72 + west_tilt + mountain_massif + crag_peaks + ridge_shoulder + sw_meadow_hill)

		# 1. Bridge 1 SE Headland (Y=7.0m) + Sheltered Fisherman's Cove Slipway down to Beach (Y=2.2m)
		var f_se := 1.0 - smoothstep(9.0, 20.0, p.distance_to(Vector2(-26.0, 66.0)))
		land_h = lerpf(land_h, 7.0, f_se)

		var f_cove_rd := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-26.0, 66.0), Vector2(-4.0, 52.0)))
		land_h = lerpf(land_h, lerpf(7.0, 2.2, _seg_t(p, Vector2(-26.0, 66.0), Vector2(-4.0, 52.0))), f_cove_rd)
		var f_cove_pad := 1.0 - smoothstep(7.0, 14.0, p.distance_to(Vector2(-4.0, 52.0)))
		land_h = lerpf(land_h, 2.2, f_cove_pad)

		# 2. Abandoned Terraced Settlement — Wakeshore Hollow (Y = 9.5m..11.2m stepped terraces!)
		var f_p3_road := 1.0 - smoothstep(7.5, 19.0, _seg_dist(p, Vector2(-26.0, 66.0), Vector2(-50.0, 38.0)))
		land_h = lerpf(land_h, lerpf(7.0, 9.5, _seg_t(p, Vector2(-26.0, 66.0), Vector2(-50.0, 38.0))), f_p3_road)

		var f_square := 1.0 - smoothstep(15.0, 30.0, p.distance_to(Vector2(-50.0, 38.0)))
		land_h = lerpf(land_h, 9.5, f_square)

		# West Village Upper Terrace (Y=10.5m) for empty stone cottages & smokehouse
		var f_west_ter := 1.0 - smoothstep(11.0, 24.0, _seg_dist(p, Vector2(-67.0, 50.0), Vector2(-64.0, 18.0)))
		land_h = lerpf(land_h, 10.6, f_west_ter)
		var f_east_ter := 1.0 - smoothstep(8.0, 18.0, p.distance_to(Vector2(-34.0, 44.0)))
		land_h = lerpf(land_h, 9.8, f_east_ter)

		# 3. Winding Ascent to Eastern Sea-Bluff Ruined Chapel & Graveyard (Y = 15.5m!)
		var f_ch_rd1 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-48.0, 30.0), Vector2(-30.0, 26.0)))
		land_h = lerpf(land_h, lerpf(9.5, 12.4, _seg_t(p, Vector2(-48.0, 30.0), Vector2(-30.0, 26.0))), f_ch_rd1)
		var f_ch_rd2 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-30.0, 26.0), Vector2(-12.0, 22.0)))
		land_h = lerpf(land_h, lerpf(12.4, 15.5, _seg_t(p, Vector2(-30.0, 26.0), Vector2(-12.0, 22.0))), f_ch_rd2)
		var f_chapel := 1.0 - smoothstep(12.0, 24.0, p.distance_to(Vector2(-12.0, 22.0)))
		land_h = lerpf(land_h, 15.5, f_chapel)

		# 4. North Village Road & Ruined Colonnade climbing (9.5m -> 16.0m) to Stairway Foot (-35, -14)
		var f_n_vil := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(-50.0, 38.0), Vector2(-48.0, 22.0)))
		land_h = lerpf(land_h, lerpf(9.5, 9.8, _seg_t(p, Vector2(-50.0, 38.0), Vector2(-48.0, 22.0))), f_n_vil)
		var f_col1 := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(-48.0, 22.0), Vector2(-42.0, 4.0)))
		land_h = lerpf(land_h, lerpf(9.8, 12.8, _seg_t(p, Vector2(-48.0, 22.0), Vector2(-42.0, 4.0))), f_col1)
		var f_col2 := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(-42.0, 4.0), Vector2(-35.0, -14.0)))
		land_h = lerpf(land_h, lerpf(12.8, 16.0, _seg_t(p, Vector2(-42.0, 4.0), Vector2(-35.0, -14.0))), f_col2)

		# 5. Watchman's Promontory & Old Man's Isolated House Bastion (Y = 23.0m commanding all 3 sightlines!)
		var f_p4 := 1.0 - smoothstep(15.0, 28.0, p.distance_to(Vector2(-26.0, -46.0)))
		land_h = lerpf(land_h, 23.0, f_p4)
		var f_keeper_pad := 1.0 - smoothstep(12.5, 24.0, p.distance_to(Vector2(-16.0, -49.0)))
		land_h = lerpf(land_h, 23.0, f_keeper_pad)

		# Grand Brazier Stairway ramp depressed cleanly -0.55m beneath all 26 stone steps (ZERO terrain clip!)
		var f_stairs := 1.0 - smoothstep(4.5, 10.5, _seg_dist(p, Vector2(-35.0, -14.0), Vector2(-30.0, -32.0)))
		land_h = lerpf(land_h, lerpf(15.45, 22.45, _seg_t(p, Vector2(-35.0, -14.0), Vector2(-30.0, -32.0))), f_stairs)
		var f_stair_top := 1.0 - smoothstep(5.5, 13.0, _seg_dist(p, Vector2(-30.0, -32.0), Vector2(-28.0, -46.0)))
		land_h = lerpf(land_h, 23.0, f_stair_top)

		# 6. Highland Causeway West to Mountain Dungeon Gatehouse: (-28, -46) 23.0m -> (-84, -48) 23.5m
		var f_gh_rd := 1.0 - smoothstep(7.0, 16.0, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(-84.0, -48.0)))
		land_h = lerpf(land_h, lerpf(23.0, 23.5, _seg_t(p, Vector2(-28.0, -46.0), Vector2(-84.0, -48.0))), f_gh_rd)

		# 7. Coastal Cliff Ridge Road NE to Sealed Great Bridge: (-28, -46) 23.0m -> (34, -124) 15.0m
		var f_r1 := 1.0 - smoothstep(6.5, 17.0, _seg_dist(p, Vector2(-28.0, -46.0), Vector2(-4.0, -84.0)))
		land_h = lerpf(land_h, lerpf(23.0, 19.0, _seg_t(p, Vector2(-28.0, -46.0), Vector2(-4.0, -84.0))), f_r1)
		var f_r2 := 1.0 - smoothstep(6.5, 17.0, _seg_dist(p, Vector2(-4.0, -84.0), Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, lerpf(19.0, 15.0, _seg_t(p, Vector2(-4.0, -84.0), Vector2(34.0, -124.0))), f_r2)

		# 8. Boss Shortcut Northern Cliff Trail: (-124, -118) 18.0m -> (34, -124) 15.0m
		var f_sc := 1.0 - smoothstep(6.5, 16.0, _seg_dist(p, Vector2(-124.0, -118.0), Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, lerpf(18.0, 15.0, _seg_t(p, Vector2(-124.0, -118.0), Vector2(34.0, -124.0))), f_sc)

		# 9. Sealed Great Bridge Promontory (Y = 15.0m)
		var f_p7 := 1.0 - smoothstep(10.5, 22.0, p.distance_to(Vector2(34.0, -124.0)))
		land_h = lerpf(land_h, 15.0, f_p7)

		# 10. Clean Two-Tier Mountain Dungeon Excavation (Upper Y=18.0m & Lower Y=14.0m) + Entry Stair depression
		var d_mask := get_dungeon_excavation_mask(x, z)
		land_h = lerpf(land_h, DUNGEON_FLOOR_Y - 0.95, d_mask)
		var d_low_mask := get_dungeon_lower_excavation_mask(x, z)
		land_h = lerpf(land_h, DUNGEON_LOWER_Y - 1.25, d_low_mask)

		var f_ramp := 1.0 - smoothstep(5.5, 11.5, _seg_dist(p, Vector2(-84.0, -48.0), Vector2(-98.0, -48.0)))
		land_h = lerpf(land_h, lerpf(22.9, DUNGEON_FLOOR_Y - 0.85, _seg_t(p, Vector2(-84.0, -48.0), Vector2(-98.0, -48.0))), f_ramp)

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
	_keeper_npc = null
	_dungeon_atmosphere = null
	_boss_shortcut_open = false
	_boss_defeated_handled = false
	_chapter_complete_triggered = false
	_keeper_moved_to_bridge = false
	_keeper_testament_pending_vanish = false
	_keeper_vanished = false
	_conjure_light_taught = false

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
	_build_walkway_details(container, rng, mats)
	_build_point1_awakening_altar(container, rng, mats)
	_build_point2_stormwake_path(container, rng, mats)
	_build_bridge_1_strait(container, mats)
	_build_point3_wakeshore_settlement(container, rng, mats)
	_build_point4_keepers_promontory(container, rng, mats)
	_build_point5_dungeon_shell(container, mats, rng)
	_build_point6_boss_rotunda(container, rng, mats)
	_build_point7_mainland_bridge(container, mats)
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

	var shard_emerald_mat := StandardMaterial3D.new()
	shard_emerald_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_emerald_mat.albedo_color = Color(0.36, 0.98, 0.68)

	var shard_gold_mat := StandardMaterial3D.new()
	shard_gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_gold_mat.albedo_color = Color(0.96, 0.88, 0.44)

	var ward_seal_mat := StandardMaterial3D.new()
	ward_seal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ward_seal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ward_seal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ward_seal_mat.albedo_color = Color(0.38, 0.98, 0.68, 0.56)

	return {
		"stone_light": PsxTexturePalette.make_psx_material(Color(1.76, 1.70, 1.54), "psx_cracked_ashlar", 0.34),
		"stone_dark": PsxTexturePalette.make_psx_material(Color(1.26, 1.32, 1.35), "psx_slate_bricks", 0.34),
		"stone_moss": PsxTexturePalette.make_psx_material(Color(1.46, 1.52, 1.38), "psx_mossy_teal_bricks", 0.36),
		"stone_parapet": PsxTexturePalette.make_psx_material(Color(1.56, 1.52, 1.34), "psx_mossy_ashlar", 0.36),
		"cliff_rock": PsxTexturePalette.make_psx_material(Color(0.84, 0.88, 0.90), "bedrock", 0.28),
		"granite_pale": PsxTexturePalette.make_psx_material(Color(1.06, 1.08, 1.04), "bedrock", 0.34),
		"cobble": PsxTexturePalette.make_psx_material(Color(1.62, 1.56, 1.40), "psx_mossy_cobble", 0.52),
		"flagstone": PsxTexturePalette.make_psx_material(Color(1.22, 1.24, 1.12), "psx_mossy_flagstone", 0.48),
		"stair_stone": PsxTexturePalette.make_psx_stair_material(Color(0.94, 0.96, 0.90), "psx_stair_stone"),
		"stair_dungeon": PsxTexturePalette.make_psx_stair_material(Color(1.42, 1.46, 1.50), "psx_stair_bricks"),
		"dungeon_wall": PsxTexturePalette.make_psx_material(Color(1.10, 1.14, 1.18), "psx_slate_bricks", 0.36),
		"dungeon_floor": PsxTexturePalette.make_psx_material(Color(1.28, 1.28, 1.22), "psx_mossy_cobble", 0.46),
		"gothic_frieze": PsxTexturePalette.make_psx_material(Color(2.20, 2.12, 1.92), "psx_gothic_frieze", 0.42),
		"crypt_skull": PsxTexturePalette.make_psx_prop_material(Color(1.85, 1.78, 1.62), "psx_crypt_skull"),
		"crypt_chevron": PsxTexturePalette.make_psx_material(Color(1.90, 1.84, 1.72), "psx_crypt_chevron", 0.48),
		"diamond_grate": PsxTexturePalette.make_psx_prop_material(Color(1.55, 1.56, 1.58), "psx_diamond_grate"),
		"rust_grate": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.38, 1.32), "psx_rust_grate"),
		"iron_door": PsxTexturePalette.make_psx_prop_material(Color(1.50, 1.50, 1.52), "psx_iron_door"),
		"prison_bars": PsxTexturePalette.make_psx_prop_material(Color(1.45, 1.48, 1.52), "psx_prison_bars"),
		"wood_dark": PsxTexturePalette.make_psx_material(Color(1.10, 1.02, 0.90), "psx_dirty_wood", 0.58),
		"wood_planks": PsxTexturePalette.make_psx_material(Color(1.14, 1.06, 0.94), "psx_medieval_planks", 0.54),
		"wood_bark": PsxTexturePalette.make_psx_uv_material(Color(1.04, 0.96, 0.86), "wood", Vector2(2.0, 2.6)),
		"wood_dungeon": PsxTexturePalette.make_psx_material(Color(1.20, 1.10, 1.00), "psx_dark_planks", 0.56),
		"plaster": PsxTexturePalette.make_psx_material(Color(1.18, 1.12, 1.00), "psx_cracked_plaster", 0.45),
		"plaster_weathered": PsxTexturePalette.make_psx_material(Color(0.96, 0.94, 0.86), "psx_cracked_plaster", 0.48),
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.74, 0.78, 0.82), "roof", 0.52),
		"iron": PsxTexturePalette.make_psx_material(Color(1.42, 1.46, 1.52), "psx_riveted_iron", 0.82),
		"crate": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "crate_medieval"),
		"barrel": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "barrel_medieval"),
		"gate_portcullis": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "gate_portcullis"),
		"ember": ember_mat,
		"shard_emerald": shard_emerald_mat,
		"shard_gold": shard_gold_mat,
		"ward_seal": ward_seal_mat,
	}


# ---------------------------------------------------------------------------
# FAST PACKED-ARRAY 644m x 581m FACETED PSX TERRAIN (3.5m Resolution)
# ---------------------------------------------------------------------------

func _build_terrain_fast(parent: Node3D) -> void:
	var cols_x := int(roundf((terrain_max_x - terrain_min_x) / cell_size))
	var cols_z := int(roundf((terrain_max_z - terrain_min_z) / cell_size))
	var vx_count := cols_x + 1
	var vz_count := cols_z + 1
	var grid_n := vx_count * vz_count

	var heights := PackedFloat32Array()
	heights.resize(grid_n)
	for gz in range(vz_count):
		var wz := terrain_min_z + float(gz) * cell_size
		var row_off := gz * vx_count
		for gx in range(vx_count):
			var wx := terrain_min_x + float(gx) * cell_size
			heights[row_off + gx] = get_terrain_height(wx, wz)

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
			var concavity := avg_nb - h_c
			v_normals[row_off + gx] = n
			v_colors[row_off + gx] = _sample_terrain_layers(Vector3(wx, h_c, wz), n, concavity)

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
	mesh.surface_set_material(0, PsxTexturePalette.make_terrain_splat_material(
		"grass",
		"dirt",
		"bedrock",
		Color(0.86, 0.90, 0.60),
		Color(0.98, 0.88, 0.72),
		Color(0.84, 0.88, 0.90),
		"psx_mossy_cobble",
		Color(1.66, 1.60, 1.44),
		0.26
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
	var road_d := get_road_distance(pos.x, pos.z)
	var p := Vector2(pos.x, pos.z)

	# Layer 1: Mossy Highland Grass over Slate Bedrock
	var flat_enough := smoothstep(0.76, 0.93, normal.y)
	var above_shore := smoothstep(0.6, 2.8, pos.y)
	var below_peak := 1.0 - smoothstep(26.0, 39.0, pos.y)
	var granite_n := sin(pos.x * 0.082) * cos(pos.z * 0.074) + 0.45 * sin((pos.x + pos.z) * 0.042)
	var outcrop_clear := 1.0 - smoothstep(0.72, 1.12, granite_n) * 0.92
	var grass_w := clampf(flat_enough * above_shore * below_peak * outcrop_clear, 0.0, 1.0)

	# Layer 2: Damp Dirt / Coastal Sand over Grass & Bedrock
	var road_dirt := 1.0 - smoothstep(1.9, 6.2, road_d)
	var beach_sand := (1.0 - smoothstep(0.0, 2.5, absf(pos.y - 0.65))) * smoothstep(0.80, 0.94, normal.y)
	var hamlet_earth := (1.0 - smoothstep(11.0, 24.0, p.distance_to(Vector2(-50.0, 38.0)))) * 0.65
	var village_earth := (1.0 - smoothstep(14.0, 26.0, p.distance_to(Vector2(166.0, -124.0)))) * 0.72
	var dirt_w := clampf(maxf(maxf(road_dirt, beach_sand * 0.92), maxf(hamlet_earth, village_earth)), 0.0, 1.0)

	# Layer 3: Weathered Cobblestone Pavement along roads, terraces & squares
	var road_pave := (1.0 - smoothstep(1.2, 3.3, road_d)) * 0.88
	var plaza_p4 := (1.0 - smoothstep(6.5, 15.5, p.distance_to(Vector2(-26.0, -46.0)))) * 0.85
	var plaza_p3 := (1.0 - smoothstep(5.5, 12.5, p.distance_to(Vector2(-50.0, 38.0)))) * 0.78
	var plaza_p8 := (1.0 - smoothstep(8.0, 17.0, p.distance_to(Vector2(166.0, -124.0)))) * 0.85
	var altar_p1 := (1.0 - smoothstep(6.0, 12.0, p.distance_to(Vector2(84.0, 190.0)))) * 0.82
	var pave_w := clampf(maxf(maxf(road_pave, plaza_p4), maxf(plaza_p3, maxf(plaza_p8, altar_p1))), 0.0, 1.0)

	# Layer B: Baked Per-Vertex AO / Crevice Shadow & Wet Shoreline Darkening
	var ao := clampf(1.0 - concavity * 0.14, 0.60, 1.06)
	var wet_shore := 1.0 - smoothstep(-0.8, 1.9, pos.y)
	ao *= lerpf(1.0, 0.70, wet_shore)
	ao *= lerpf(1.0, 0.90, clampf(road_dirt * (1.0 - road_pave), 0.0, 1.0))

	return Color(dirt_w, grass_w, ao, pave_w)


# ---------------------------------------------------------------------------
# SEA SURFACE, SEA STACKS, NATURAL SEA-ARCH & COASTAL MIST
# ---------------------------------------------------------------------------

func _build_sea_water_and_stacks(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "CoastalSeaAndStacks"
	parent.add_child(root)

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

	var stacks := [
		# Framing Bridge 1 Strait between Stormwake Islet & Main Wakeshore
		{"p": Vector3(-32.0, 0.0, 110.0), "r": 7.5, "h": 34.0, "tilt": Vector3(0.08, 0.4, -0.14)},
		{"p": Vector3(24.0, 0.0, 62.0), "r": 5.5, "h": 24.0, "tilt": Vector3(-0.06, 1.2, 0.12)},
		{"p": Vector3(54.0, 0.0, 82.0), "r": 9.0, "h": 38.0, "tilt": Vector3(0.05, 0.2, 0.10)},
		# Monumental Twin Sea Sentinels flanking Great Bridge 2 Strait (7 -> 8)
		{"p": Vector3(72.0, 0.0, -90.0), "r": 9.5, "h": 46.0, "tilt": Vector3(-0.06, 0.8, 0.10)},
		{"p": Vector3(88.0, 0.0, -158.0), "r": 10.5, "h": 52.0, "tilt": Vector3(0.08, -0.5, -0.12)},
		# Western & Southern wave-lashed sea needles framing Main Wakeshore Peak
		{"p": Vector3(-242.0, 0.0, -78.0), "r": 12.0, "h": 58.0, "tilt": Vector3(0.10, 0.3, 0.16)},
		{"p": Vector3(-226.0, 0.0, -162.0), "r": 10.0, "h": 44.0, "tilt": Vector3(-0.08, 1.1, 0.12)},
		{"p": Vector3(-164.0, 0.0, 84.0), "r": 11.0, "h": 42.0, "tilt": Vector3(0.06, -0.4, -0.10)},
		{"p": Vector3(-68.0, 0.0, 178.0), "r": 13.0, "h": 48.0, "tilt": Vector3(-0.07, 0.6, 0.14)},
		{"p": Vector3(118.0, 0.0, 236.0), "r": 11.0, "h": 36.0, "tilt": Vector3(0.04, 1.5, -0.12)},
		# Distant northern skerries
		{"p": Vector3(-84.0, 0.0, -214.0), "r": 14.0, "h": 48.0, "tilt": Vector3(0.06, 0.9, -0.11)},
		{"p": Vector3(12.0, 0.0, -206.0), "r": 9.0, "h": 34.0, "tilt": Vector3(-0.05, -0.7, 0.09)},
		{"p": Vector3(106.0, 0.0, -222.0), "r": 11.5, "h": 40.0, "tilt": Vector3(0.08, 0.2, 0.08)},
	]
	for st in stacks:
		_build_jagged_sea_stack(root, st["p"], float(st["r"]), float(st["h"]), st["tilt"], mats["cliff_rock"], rng)

	# Giant Natural Coastal Sea-Arch Stack in the Eastern Bay
	var arch_stack := Node3D.new()
	arch_stack.name = "BaySeaArchStack"
	arch_stack.position = Vector3(58.0, SEA_LEVEL_Y, -24.0)
	arch_stack.rotation.y = deg_to_rad(24.0)
	root.add_child(arch_stack)
	_add_static_box(arch_stack, Vector3(-8.5, 16.0, 0.0), Vector3(7.5, 42.0, 9.0), mats["cliff_rock"], Vector3(0.04, 0.0, -0.10))
	_add_static_box(arch_stack, Vector3(8.5, 11.0, 0.0), Vector3(6.5, 32.0, 8.0), mats["cliff_rock"], Vector3(-0.03, 0.0, 0.12))
	_add_static_box(arch_stack, Vector3(-1.5, 29.0, 0.0), Vector3(22.0, 7.5, 8.5), mats["cliff_rock"], Vector3(0.0, 0.0, -0.18))
	_add_static_cylinder(arch_stack, Vector3(-7.5, 44.0, 0.0), 0.6, 5.2, 22.0, 6, mats["cliff_rock"])

	for mp in [
		Vector3(-8.0, 2.2, 84.0),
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
	_add_static_cylinder(stack, Vector3(0.0, height * 0.5, 0.0), rad * 0.16, rad, height + 10.0, 6, mat)
	_add_static_cylinder(stack, Vector3(rad * 0.62, height * 0.28, rad * 0.25), rad * 0.20, rad * 0.65, height * 0.62 + 8.0, 5, mat)
	_add_static_cylinder(stack, Vector3(-rad * 0.55, height * 0.22, -rad * 0.35), rad * 0.24, rad * 0.58, height * 0.48 + 8.0, 5, mat)
	if rng.randf() < 0.5:
		_add_mesh_box(stack, Vector3(0.0, height * 0.72, 0.0), Vector3(rad * 0.7, height * 0.28, rad * 0.6), mat, Vector3(0.18, rng.randf_range(0.0, TAU), -0.14))


# ---------------------------------------------------------------------------
# HAND-SCULPTED WALKWAY CURBS, RETAINING WALLS & TRAIL CAIRNS (Skyrim x Elden Ring)
# ---------------------------------------------------------------------------

func _build_walkway_details(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	# Grounds every walkway with weathered stone kerb markers, hillside retaining walls,
	# and trail cairns along outer bends without ever obstructing the walking lane!
	var root := Node3D.new()
	root.name = "WalkwayCairnsAndCurbs"
	parent.add_child(root)

	# Trailhead stone cairns marking elevation crests & turns across both islands
	var cairns := [
		Vector2(69.5, 179.0), Vector2(59.0, 161.0), Vector2(41.5, 136.0), Vector2(18.0, 110.0),
		Vector2(-32.0, 58.0), Vector2(-39.0, 29.0), Vector2(-23.0, 26.5),
		Vector2(-44.0, 11.0), Vector2(-14.0, -68.0), Vector2(9.0, -100.0),
		Vector2(-96.0, -121.0), Vector2(-42.0, -123.5), Vector2(8.0, -124.5),
	]
	for cp in cairns:
		var cy := get_terrain_height(cp.x, cp.y)
		if cy < 2.0:
			continue
		var c := Node3D.new()
		c.position = Vector3(cp.x, cy - 0.15, cp.y)
		c.rotation.y = rng.randf_range(0.0, TAU)
		root.add_child(c)
		_add_static_box(c, Vector3(0.0, 0.30, 0.0), Vector3(0.95, 0.65, 0.90), mats["stone_dark"])
		_add_mesh_box(c, Vector3(0.04, 0.74, -0.02), Vector3(0.64, 0.34, 0.62), mats["stone_moss"], Vector3(0.05, 0.3, -0.04))
		_add_mesh_box(c, Vector3(-0.02, 1.02, 0.02), Vector3(0.38, 0.24, 0.38), mats["granite_pale"], Vector3(-0.04, -0.5, 0.06))

	# Low weathered stone retaining walls hugging downhill slopes along ridge walkways!
	var retaining_segs := [
		# Stormwake coastal cliff walkway outer curb
		{"a": Vector2(36.0, 128.0), "b": Vector2(16.0, 108.0), "side": 1.0, "off": 3.4},
		# Eastern Bluff Chapel cliff-side parapet
		{"a": Vector2(-36.0, 27.0), "b": Vector2(-20.0, 23.0), "side": 1.0, "off": 3.2},
		# NE Coastal Cliff Ridge Road (Old Man's Promontory -> Bridge 2) ocean-side stone kerb wall
		{"a": Vector2(-18.0, -62.0), "b": Vector2(14.0, -104.0), "side": 1.0, "off": 3.6},
		# Northern Boss Shortcut cliff-edge stone guard boulders
		{"a": Vector2(-112.0, -119.0), "b": Vector2(-30.0, -123.5), "side": -1.0, "off": 3.8},
	]
	for seg in retaining_segs:
		var a: Vector2 = seg["a"]
		var b: Vector2 = seg["b"]
		var side: float = float(seg["side"])
		var off: float = float(seg["off"])
		var dir2 := (b - a).normalized()
		var perp := Vector2(-dir2.y, dir2.x) * side
		var yaw := atan2(dir2.x, dir2.y)
		var count := maxi(3, int(a.distance_to(b) / 7.5))
		for i in range(count):
			if i % 3 == 2:
				continue # Weathered gaps so walls read as centuries-old ruins, not modern highways
			var t := (float(i) + 0.5) / float(count)
			var p2 := a.lerp(b, t) + perp * off
			var wy := get_terrain_height(p2.x, p2.y)
			if wy < 3.0:
				continue
			_add_static_box(
				root,
				Vector3(p2.x, wy - 0.10, p2.y),
				Vector3(0.76, 1.75, 5.2),
				mats["stone_parapet"] if i % 2 == 0 else mats["stone_moss"],
				Vector3(0.0, yaw + rng.randf_range(-0.06, 0.06), 0.0)
			)


# ---------------------------------------------------------------------------
# POINT 1 — STORMWAKE AWAKENING ALTAR (Separate Outer Island Crest, Y = 16.5m)
# ---------------------------------------------------------------------------

func _build_point1_awakening_altar(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point1_AwakeningAltar"
	var center := Vector3(84.0, get_terrain_height(84.0, 190.0), 190.0)
	zone.position = center
	parent.add_child(zone)

	# Sunken stepped granite summoning dais embedded deep into the crest
	_add_static_cylinder(zone, Vector3(0.0, -0.35, 0.0), 5.8, 6.6, 1.40, 12, mats["stone_dark"])
	_add_static_cylinder(zone, Vector3(0.0, 0.36, 0.0), 4.1, 4.4, 0.20, 12, mats["flagstone"])
	_add_static_box(zone, Vector3(0.0, 0.78, -2.0), Vector3(2.4, 0.80, 1.25), mats["stone_light"])
	_add_mesh_box(zone, Vector3(0.0, 0.82, -1.34), Vector3(1.8, 0.66, 0.08), mats["gothic_frieze"])

	# Glowing green Withershards erupting around the altar (matching the green stone in Eterna's hand!)
	var shard_clusters := [
		{"pos": Vector3(-3.0, 0.42, -2.4), "h": 2.1, "r": 0.28, "tilt": Vector3(0.24, 0.5, 0.28), "gold": false},
		{"pos": Vector3(-3.6, 0.32, -1.5), "h": 1.25, "r": 0.18, "tilt": Vector3(-0.18, 1.1, 0.35), "gold": false},
		{"pos": Vector3(3.1, 0.45, -2.2), "h": 2.2, "r": 0.30, "tilt": Vector3(0.22, -0.4, -0.32), "gold": false},
		{"pos": Vector3(3.7, 0.30, -1.0), "h": 1.1, "r": 0.17, "tilt": Vector3(0.32, 0.8, -0.22), "gold": false},
		{"pos": Vector3(-4.2, 0.36, 1.9), "h": 1.6, "r": 0.22, "tilt": Vector3(-0.26, 0.2, 0.30), "gold": true},
		{"pos": Vector3(4.1, 0.38, 2.0), "h": 1.75, "r": 0.24, "tilt": Vector3(-0.20, -0.9, -0.26), "gold": false},
		{"pos": Vector3(0.0, 1.32, -2.0), "h": 1.40, "r": 0.22, "tilt": Vector3(0.10, 0.3, -0.14), "gold": false},
	]
	for sc in shard_clusters:
		_add_crystal_shard(zone, sc["pos"], float(sc["r"]), float(sc["h"]), sc["tilt"], mats["shard_gold"] if bool(sc["gold"]) else mats["shard_emerald"])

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
		var sh_mat: Material = mats["shard_gold"] if (i == 2) else mats["shard_emerald"]
		_add_crystal_shard(holder, Vector3.ZERO, 0.16, 0.82 + float(i % 3) * 0.18, Vector3(0.28, float(i), -0.22), sh_mat)
		_floating_shards.append(holder)
		_shard_base_ys.append(fpos.y)

	# 6 weathered broken standing monoliths ringing the crest (keeping both NW Vista & SE spawn camera wide open!)
	var obelisk_angles := [0.18, 0.78, 2.38, 3.22, 4.92, 5.62]
	for oi in range(obelisk_angles.size()):
		var ang: float = obelisk_angles[oi]
		var ox := cos(ang) * 9.4
		var oz := sin(ang) * 9.4
		var oh := rng.randf_range(3.8, 7.2)
		_add_static_box(zone, Vector3(ox, oh * 0.5 - 0.6, oz), Vector3(1.3, oh + 0.8, 1.3), mats["stone_dark"], Vector3(rng.randf_range(-0.08, 0.08), -ang, rng.randf_range(-0.10, 0.10)))
		if oi % 2 == 0:
			_add_crystal_shard(zone, Vector3(ox, oh - 0.3, oz), 0.16, 0.78, Vector3(0.15, ang, 0.12), mats["shard_emerald"])

	# Overhead Wither Storm emerald god-ray & swirling mystical ground mist
	var altar_beam := PsxLightShaft.new()
	altar_beam.name = "AwakeningStormShaft"
	altar_beam.shaft_shape = "cone"
	altar_beam.light_color = Color(0.54, 0.96, 0.72, 1.0)
	altar_beam.beam_alpha = 0.22
	altar_beam.length = 24.0
	altar_beam.top_size = Vector2(2.2, 2.2)
	altar_beam.bottom_size = Vector2(9.8, 9.8)
	altar_beam.radial_segments = 6
	altar_beam.mote_count = 16
	altar_beam.position = Vector3(-0.8, 22.0, -2.0)
	altar_beam.rotation = Vector3(-0.14, 0.0, -0.10)
	zone.add_child(altar_beam)

	var altar_mist := PsxMistCard.new()
	altar_mist.name = "AltarStormMist"
	altar_mist.mist_color = Color(0.50, 0.88, 0.68, 1.0)
	altar_mist.mist_alpha = 0.22
	altar_mist.card_size = Vector2(18.0, 3.2)
	altar_mist.layer_count = 3
	altar_mist.drift_speed = 0.020
	altar_mist.position = Vector3(0.0, 0.2, -1.0)
	zone.add_child(altar_mist)

	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(0.0, 2.8, -1.8)
	altar_light.light_color = Color(0.42, 0.96, 0.72)
	altar_light.light_energy = 2.8
	altar_light.omni_range = 16.0
	altar_light.shadow_enabled = false
	zone.add_child(altar_light)

	# First Soul Shrine beside the awakening crest
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point1_SoulShrine"
	shrine.position = Vector3(7.4, 0.0, -3.4)
	shrine.rotation.y = deg_to_rad(-115.0)
	zone.add_child(shrine)


# ---------------------------------------------------------------------------
# POINT 2 — STORMWAKE ISLET WINDING DESCENT, STARTER STICK, HOUNDS & WRAITH
# ---------------------------------------------------------------------------

func _build_point2_stormwake_path(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	# Organic coastal moorland trail winding down from the 16.5m Awakening Crest to the 6.5m Strait Bridgehead
	# Zero boxed tutorial corridors — purely natural ruins, boulders, early driftwood stick, Hounds & Wraith!
	var zone := Node3D.new()
	zone.name = "Point2_StormwakeDescent"
	parent.add_child(zone)

	var trail_dir := (Vector3(10.0, 0.0, 102.0) - Vector3(84.0, 0.0, 190.0)).normalized()
	var trail_yaw := atan2(trail_dir.x, trail_dir.z)

	# 1. Weathered Stone Waygate framing the descent off the Awakening Crest at (73, 177)
	var gate_y := get_terrain_height(73.0, 177.0)
	var waygate := Node3D.new()
	waygate.name = "StormwakeWaygate"
	waygate.position = Vector3(73.0, gate_y, 177.0)
	waygate.rotation.y = trail_yaw
	zone.add_child(waygate)
	_add_static_box(waygate, Vector3(-3.2, 2.0, 0.0), Vector3(1.15, 5.2, 1.15), mats["stone_dark"])
	_add_static_box(waygate, Vector3(3.2, 1.6, 0.0), Vector3(1.15, 4.4, 1.15), mats["stone_moss"])
	_add_static_box(waygate, Vector3(-1.3, 4.4, 0.0), Vector3(4.5, 0.85, 1.25), mats["stone_light"], Vector3(0.0, 0.0, -0.10))
	_add_brazier(waygate, Vector3(-3.4, 0.0, -1.6), mats, 1.9)

	# 2. Starter Stick Weapon leaned against a roadside stone cairn right past the waygate!
	var stick_pos := Vector3(68.5, get_terrain_height(68.5, 171.5), 171.5)
	_add_static_box(zone, stick_pos + Vector3(0.0, -0.10, 0.0), Vector3(1.3, 0.90, 1.3), mats["stone_parapet"])
	if not Engine.is_editor_hint():
		_spawn_weapon_pickup(zone, "StarterDriftwoodStick", "starter_stick", "Weathered Driftwood Stick", stick_pos + Vector3(0.0, 0.35, 0.0))

	# 3. Ruined Shepherd's Stone Fold & Watch-Hearth overlooking the heather saddle at (55, 152)
	var ruin_y := get_terrain_height(55.0, 152.0)
	var fold := Node3D.new()
	fold.name = "StormwakeShepherdRuin"
	fold.position = Vector3(55.0, ruin_y, 152.0)
	fold.rotation.y = trail_yaw + 0.25
	zone.add_child(fold)
	_add_static_box(fold, Vector3(-4.4, 0.65, -2.0), Vector3(0.85, 2.5, 8.2), mats["stone_moss"])
	_add_static_box(fold, Vector3(-1.8, 0.95, -5.8), Vector3(5.6, 3.1, 0.85), mats["stone_dark"])
	_add_static_box(fold, Vector3(4.2, 0.35, 1.6), Vector3(0.75, 1.9, 6.4), mats["stone_parapet"])
	_add_crates_and_barrels(fold, Vector3(-2.6, 0.0, -3.6), mats, rng)

	# 4. Storm-Weathered Bridgehead Watch-Arch guarding the Strait Approach at (22, 114)
	var arch_y := get_terrain_height(22.0, 114.0)
	var br_arch := Node3D.new()
	br_arch.name = "BridgeheadWatchArch"
	br_arch.position = Vector3(22.0, arch_y, 114.0)
	br_arch.rotation.y = trail_yaw
	zone.add_child(br_arch)
	_add_static_box(br_arch, Vector3(-3.6, 2.2, 0.0), Vector3(1.6, 5.8, 1.6), mats["stone_dark"])
	_add_static_box(br_arch, Vector3(3.6, 2.2, 0.0), Vector3(1.6, 5.8, 1.6), mats["stone_dark"])
	_add_static_box(br_arch, Vector3(0.0, 4.9, 0.0), Vector3(9.2, 1.1, 1.8), mats["stone_light"])
	_add_static_cylinder(br_arch, Vector3(-6.2, 2.6, -1.8), 2.0, 2.5, 6.8, 8, mats["stone_moss"])
	_add_brazier(br_arch, Vector3(-3.6, 0.0, -2.0), mats, 2.0)

	# 5. Early Anomalous Fodder Mobs: Wither Hounds & First Floating Wraith!
	if not Engine.is_editor_hint():
		_spawn_wither_hound(zone, "StormwakeHound_1", Vector3(49.0, get_terrain_height(49.0, 145.0) + 0.1, 145.0), deg_to_rad(145.0), 55.0, 10.0)
		_spawn_wither_hound(zone, "StormwakeHound_2", Vector3(37.0, get_terrain_height(37.0, 131.0) + 0.1, 131.0), deg_to_rad(130.0), 60.0, 11.0)
		_spawn_wraith(zone, "StormwakeBridgeWraith", Vector3(24.5, get_terrain_height(24.5, 116.5) + 0.15, 116.5), deg_to_rad(135.0), 68.0, 12.0)


# ---------------------------------------------------------------------------
# BRIDGE 1 — WAKESHORE STRAIT 51m ARCHED STONE VIADUCT (Stormwake -> Main Isle)
# ---------------------------------------------------------------------------

func _build_bridge_1_strait(parent: Node3D, mats: Dictionary) -> void:
	_build_arched_stone_bridge(
		parent,
		"Bridge_StormwakeToMainWakeshore",
		Vector3(10.0, 6.5, 102.0),
		Vector3(-26.0, 7.0, 66.0),
		5.4,
		4,
		mats
	)


# ---------------------------------------------------------------------------
# POINT 3 — ABANDONED TERRACED SETTLEMENT "WAKESHORE HOLLOW", COVE & BLUFF CHAPEL
# (Zero Living NPCs — Believable Once-Inhabited Coastal Settlement!)
# ---------------------------------------------------------------------------

func _build_point3_wakeshore_settlement(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point3_WakeshoreHollow"
	parent.add_child(zone)

	# 1. Bridgehead Landing Customs Watch-Post at (-31, 7.2, 62)
	var lp_y := get_terrain_height(-31.0, 62.0)
	_add_static_box(zone, Vector3(-32.5, lp_y + 1.0, 61.5), Vector3(3.8, 3.6, 3.6), mats["stone_dark"], Vector3(0.0, deg_to_rad(32.0), 0.0))
	var cove_lamp := LAMP_POST_SCENE.instantiate()
	cove_lamp.position = Vector3(-29.0, get_terrain_height(-29.0, 63.0), 63.0)
	zone.add_child(cove_lamp)
	_add_crates_and_barrels(zone, Vector3(-21.0, get_terrain_height(-21.0, 63.0), 63.0), mats, rng)

	# 2. Sheltered Fisherman's Cove & Weathered Wooden Jetty down the cobbled slipway at (-4, 2.2, 52)
	var jetty := Node3D.new()
	jetty.name = "WakeshoreFishermanJetty"
	jetty.position = Vector3(-4.0, 2.2, 52.0)
	jetty.rotation.y = deg_to_rad(-122.0)
	zone.add_child(jetty)
	_add_static_box(jetty, Vector3(0.0, 0.0, -7.0), Vector3(4.2, 0.30, 14.0), mats["wood_planks"])
	for jx: float in [-1.7, 1.7]:
		for jz: float in [-1.5, -5.5, -9.5, -13.2]:
			_add_static_cylinder(jetty, Vector3(jx, -3.2, jz), 0.24, 0.28, 6.8, 6, mats["wood_bark"])
	_add_crates_and_barrels(jetty, Vector3(-1.2, 0.16, -11.5), mats, rng)
	_build_anchored_boat(zone, Vector3(10.0, 0.12, 46.0), deg_to_rad(42.0), mats)
	_build_anchored_boat(zone, Vector3(6.5, 0.12, 58.0), deg_to_rad(-28.0), mats)

	# 3. Village Square & Ancient Stone Well at (-50, 9.5, 38)
	var well := Node3D.new()
	well.name = "WakeshoreVillageWell"
	well.position = Vector3(-50.0, get_terrain_height(-50.0, 38.0), 38.0)
	zone.add_child(well)
	_add_static_cylinder(well, Vector3(0.0, 0.45, 0.0), 1.35, 1.48, 1.30, 8, mats["stone_parapet"])
	_add_mesh_box(well, Vector3(-1.15, 1.65, 0.0), Vector3(0.22, 2.2, 0.22), mats["wood_dark"])
	_add_mesh_box(well, Vector3(1.15, 1.65, 0.0), Vector3(0.22, 2.2, 0.22), mats["wood_dark"])
	_add_mesh_box(well, Vector3(0.0, 2.85, -0.52), Vector3(2.8, 0.20, 1.3), mats["roof_slate"], Vector3(0.45, 0.0, 0.0))
	_add_mesh_box(well, Vector3(0.0, 2.85, 0.52), Vector3(2.8, 0.20, 1.3), mats["roof_slate"], Vector3(-0.45, 0.0, 0.0))
	var sq_lamp := LAMP_POST_SCENE.instantiate()
	sq_lamp.position = Vector3(-45.5, get_terrain_height(-45.5, 39.0), 39.0)
	zone.add_child(sq_lamp)

	# 4. Abandoned Terraced Coastal Cottages, Smokehouse & Ruined Shells (deep stone foundations, zero floating!)
	# All empty & silent — nobody lives here anymore!
	_build_abandoned_cottage(zone, "AbandonedCottage_West", Vector3(-68.0, get_terrain_height(-68.0, 36.0), 36.0), deg_to_rad(86.0), mats, rng)
	_build_abandoned_cottage(zone, "AbandonedSmokehouse_East", Vector3(-34.0, get_terrain_height(-34.0, 44.0), 44.0), deg_to_rad(-118.0), mats, rng)
	_build_ruined_cottage_shell(zone, "RuinedCottage_South", Vector3(-66.0, get_terrain_height(-66.0, 52.0), 52.0), deg_to_rad(32.0), mats, rng)
	_build_ruined_cottage_shell(zone, "RuinedCottage_North", Vector3(-62.0, get_terrain_height(-62.0, 18.0), 18.0), deg_to_rad(105.0), mats, rng)

	# Low weathered dry-stone pasture & terrace retaining walls framing the abandoned hamlet
	for wp in [
		{"p": Vector2(-58.0, 48.0), "len": 11.5, "rot": 0.30},
		{"p": Vector2(-41.0, 50.0), "len": 9.5, "rot": -0.45},
		{"p": Vector2(-60.0, 27.0), "len": 11.0, "rot": 0.12},
		{"p": Vector2(-39.0, 34.0), "len": 8.0, "rot": 1.15},
		{"p": Vector2(-56.0, 12.0), "len": 10.5, "rot": -0.22},
	]:
		var pos2: Vector2 = wp["p"]
		var wy := get_terrain_height(pos2.x, pos2.y)
		_add_static_box(zone, Vector3(pos2.x, wy + 0.15, pos2.y), Vector3(float(wp["len"]), 1.65, 0.76), mats["stone_parapet"], Vector3(0.0, float(wp["rot"]), 0.0))

	# 5. Fallen Militia Barricade & Rusted Broadsword along main village road at (-47.5, 22.0)
	var b_pos := Vector3(-47.5, get_terrain_height(-47.5, 22.0), 22.0)
	_add_static_box(zone, b_pos + Vector3(-2.6, 0.40, 0.6), Vector3(2.8, 0.95, 0.65), mats["wood_dark"], Vector3(0.0, 0.35, 0.08))
	_add_static_box(zone, b_pos + Vector3(2.5, 0.38, -0.5), Vector3(2.4, 0.90, 0.65), mats["stone_moss"], Vector3(0.0, -0.42, 0.0))
	if not Engine.is_editor_hint():
		_spawn_weapon_pickup(zone, "WakeshoreRustedBroadsword", "rusted_broadsword", "Rusted Broadsword", b_pos + Vector3(-1.4, 0.02, 0.1))

	# 6. Eastern Sea-Bluff Ruined Coastal Chapel & Graveyard Knoll (-12, 15.5, 22)
	_build_gothic_chapel(zone, Vector3(-12.0, 15.5, 22.0), deg_to_rad(-98.0), mats)
	# Weathered tilted stone headstones bordering the bluff churchyard path
	for gp in [
		Vector2(-24.0, 19.0), Vector2(-21.0, 17.0), Vector2(-18.5, 31.0),
		Vector2(-14.0, 32.5), Vector2(-26.5, 29.5), Vector2(-9.0, 12.0),
	]:
		var gy := get_terrain_height(gp.x, gp.y)
		_add_static_box(zone, Vector3(gp.x, gy + 0.35, gp.y), Vector3(0.56, 1.35, 0.22), mats["stone_dark"], Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(0.0, TAU), rng.randf_range(-0.14, 0.14)))

	# 7. Ancient Ruined Pillar Colonnade ascending north out of the settlement (-47, 16) -> (-36, -12)
	var col_root := Node3D.new()
	col_root.name = "RuinedPillarColonnade"
	zone.add_child(col_root)
	var col_a := Vector2(-46.5, 16.0)
	var col_b := Vector2(-36.0, -12.0)
	var col_dir2 := (col_b - col_a).normalized()
	var col_perp := Vector2(-col_dir2.y, col_dir2.x)
	var col_yaw := atan2(col_dir2.x, col_dir2.y)
	for pi in range(7):
		var t := float(pi) / 6.0
		var cp := col_a.lerp(col_b, t)
		var lpos := cp + col_perp * 3.9
		var rpos := cp - col_perp * 3.9
		var ly := get_terrain_height(lpos.x, lpos.y)
		var ry := get_terrain_height(rpos.x, rpos.y)
		var lh := 5.6 - float(pi % 2) * 0.9
		var rh := 5.0 + float((pi + 1) % 2) * 1.1
		_add_static_box(col_root, Vector3(lpos.x, ly + lh * 0.5 - 0.6, lpos.y), Vector3(1.1, lh + 1.0, 1.1), mats["stone_light"], Vector3(0.0, col_yaw, 0.0))
		_add_static_box(col_root, Vector3(rpos.x, ry + rh * 0.5 - 0.6, rpos.y), Vector3(1.1, rh + 1.0, 1.1), mats["stone_light"], Vector3(0.0, col_yaw, 0.0))
		if pi == 1 or pi == 4:
			var mid_y := minf(ly + lh, ry + rh)
			_add_static_box(col_root, Vector3(cp.x, mid_y + 0.2, cp.y), Vector3(9.4, 0.95, 1.2), mats["stone_parapet"], Vector3(0.0, col_yaw, 0.0))
		if pi == 0 or pi == 3:
			var bp_l := cp + col_perp * 2.85
			var bp_r := cp - col_perp * 2.85
			_add_brazier(col_root, Vector3(bp_l.x, get_terrain_height(bp_l.x, bp_l.y), bp_l.y), mats, 2.2)
			_add_brazier(col_root, Vector3(bp_r.x, get_terrain_height(bp_r.x, bp_r.y), bp_r.y), mats, 2.2)

	# 8. Grand Weathered Stone Stairway (smooth sloped ramp with PS1/N64 stair texture — NEVER literal steps!)
	var stair_start := Vector3(-35.0, 16.0, -14.0)
	var stair_end := Vector3(-30.0, 23.0, -32.0)
	var s_delta := stair_end - stair_start
	var s_horiz := Vector2(s_delta.x, s_delta.z).length()
	var s_yaw := atan2(s_delta.x, s_delta.z)
	var stairs := Node3D.new()
	stairs.name = "PromontoryStoneStairs"
	stairs.position = stair_start
	stairs.rotation.y = s_yaw
	zone.add_child(stairs)

	ModularStairs.build_sloped_stair_between(
		stairs,
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, s_delta.y, s_horiz),
		5.4,
		26,
		mats["stair_stone"],
		mats["stone_parapet"],
		0.95,
		8.0,
		1.0,
		"PromontoryStairSlope"
	)
	var pitch_ang := atan2(s_delta.y, s_horiz)
	_add_static_box(stairs, Vector3(-3.0, s_delta.y * 0.5 + 0.45, s_horiz * 0.5), Vector3(0.80, 3.2, s_delta.length() + 1.6), mats["stone_parapet"], Vector3(-pitch_ang, 0.0, 0.0))
	_add_static_box(stairs, Vector3(3.0, s_delta.y * 0.5 + 0.45, s_horiz * 0.5), Vector3(0.80, 3.2, s_delta.length() + 1.6), mats["stone_parapet"], Vector3(-pitch_ang, 0.0, 0.0))
	_add_brazier(stairs, Vector3(-3.0, 0.0, -0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(3.0, 0.0, -0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(-3.0, s_delta.y, s_horiz + 0.8), mats, 2.2)
	_add_brazier(stairs, Vector3(3.0, s_delta.y, s_horiz + 0.8), mats, 2.2)

	# 9. Runtime Exploration Reward (Ancient Steel Sword + Chapel Chest) & Haunting Settlement Mobs
	if not Engine.is_editor_hint():
		# Optional hidden explorer's reward inside the Ruined Sea-Bluff Chapel!
		_spawn_weapon_pickup(zone, "ExplorerAncientSteelSword", "ancient_steel_sword", "Ancient Steel Sword", Vector3(-9.5, 15.72, 21.8))

		var chest := TREASURE_CHEST_SCENE.instantiate()
		chest.name = "ChapelTreasureChest"
		chest.position = Vector3(-11.2, 15.65, 24.4)
		chest.rotation.y = deg_to_rad(-95.0)
		chest.set("loot_name", "Wakeshore Chapel Relic")
		chest.set("loot_item_id", "iron_relic")
		chest.set("bonus_coins", 85)
		chest.set("bonus_withershards", 60)
		zone.add_child(chest)

		# Anomalous Wither Hounds & Floating Wraiths haunting the silent empty settlement & bluff chapel
		_spawn_wither_hound(zone, "HollowHound_1", Vector3(-56.0, get_terrain_height(-56.0, 43.0) + 0.1, 43.0), deg_to_rad(115.0), 65.0, 12.0)
		_spawn_wither_hound(zone, "HollowHound_2", Vector3(-42.0, get_terrain_height(-42.0, 29.0) + 0.1, 29.0), deg_to_rad(155.0), 68.0, 12.0)
		_spawn_wraith(zone, "HollowLaneWraith", Vector3(-44.0, get_terrain_height(-44.0, 8.0) + 0.15, 8.0), deg_to_rad(175.0), 75.0, 14.0)
		_spawn_wraith(zone, "ChapelBluffWraith", Vector3(-20.0, get_terrain_height(-20.0, 23.0) + 0.15, 23.0), deg_to_rad(-100.0), 82.0, 15.0)


func _build_abandoned_cottage(parent: Node3D, node_name: String, pos: Vector3, yaw: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	# Grounded empty weathered timber-and-stone village dwelling (zero glowing windows — uninhabited!)
	var c := Node3D.new()
	c.name = node_name
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	# Deep stone plinth extending -2.2m down so zero corners ever float on hillside terraces
	_add_static_box(c, Vector3(0.0, -0.85, 0.0), Vector3(8.4, 2.50, 6.6), mats["cobble"])
	_add_static_box(c, Vector3(0.0, 2.15, 0.0), Vector3(7.8, 3.50, 6.0), mats["plaster_weathered"])
	for tx: float in [-3.85, 0.0, 3.85]:
		_add_mesh_box(c, Vector3(tx, 2.15, 3.04), Vector3(0.28, 3.50, 0.14), mats["wood_dark"])
		_add_mesh_box(c, Vector3(tx, 2.15, -3.04), Vector3(0.28, 3.50, 0.14), mats["wood_dark"])
	# Steep mossy slate gable roof + stone chimney
	_add_static_box(c, Vector3(0.0, 4.75, -1.65), Vector3(8.8, 0.36, 4.2), mats["roof_slate"], Vector3(0.48, 0.0, 0.0))
	_add_static_box(c, Vector3(0.0, 4.75, 1.65), Vector3(8.8, 0.36, 4.2), mats["roof_slate"], Vector3(-0.48, 0.0, 0.0))
	_add_static_box(c, Vector3(2.8, 4.8, -1.8), Vector3(1.25, 4.2, 1.25), mats["stone_dark"])
	# Boarded-up dark timber door & shuttered unlit windows
	_add_mesh_box(c, Vector3(-1.4, 1.65, 3.06), Vector3(1.20, 2.25, 0.12), mats["wood_planks"])
	_add_mesh_box(c, Vector3(-1.4, 1.70, 3.14), Vector3(1.45, 0.22, 0.08), mats["wood_dark"], Vector3(0.0, 0.0, 0.18))
	_add_mesh_box(c, Vector3(1.5, 2.20, 3.06), Vector3(1.20, 1.10, 0.12), mats["wood_dark"])
	_add_crates_and_barrels(c, Vector3(2.6, 0.40, 3.6), mats, rng)


func _build_ruined_cottage_shell(parent: Node3D, node_name: String, pos: Vector3, yaw: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var shell := Node3D.new()
	shell.name = node_name
	shell.position = pos
	shell.rotation.y = yaw
	parent.add_child(shell)
	_add_static_box(shell, Vector3(0.0, -0.95, 0.0), Vector3(6.8, 2.2, 6.4), mats["stone_dark"])
	_add_static_box(shell, Vector3(-3.0, 1.65, 0.0), Vector3(0.60, 3.4, 6.0), mats["stone_moss"])
	_add_static_box(shell, Vector3(0.0, 2.0, -2.9), Vector3(6.4, 4.1, 0.60), mats["stone_dark"])
	_add_static_box(shell, Vector3(-1.8, 3.4, -3.1), Vector3(1.5, 5.2, 1.4), mats["stone_light"])
	_add_static_box(shell, Vector3(3.0, 1.15, -0.9), Vector3(0.60, 2.4, 4.0), mats["stone_parapet"])
	_add_static_box(shell, Vector3(-1.3, 0.90, 2.9), Vector3(3.4, 1.9, 0.60), mats["stone_moss"])
	_add_static_box(shell, Vector3(-0.6, 2.8, -1.1), Vector3(6.6, 0.26, 0.30), mats["wood_dark"], Vector3(0.0, 0.14, -0.26))
	_add_crates_and_barrels(shell, Vector3(1.4, 0.15, 1.4), mats, rng)


func _build_gothic_chapel(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var chapel := Node3D.new()
	chapel.name = "BrokenGothicChapel"
	chapel.position = pos
	chapel.rotation.y = yaw
	parent.add_child(chapel)

	# Deep masonry bluff plinth extending -2.6m down into the sea-bluff granite
	_add_static_box(chapel, Vector3(0.0, -1.15, 0.0), Vector3(9.4, 2.90, 13.8), mats["stone_dark"])
	_add_static_box(chapel, Vector3(0.0, 0.22, 0.0), Vector3(8.6, 0.34, 13.0), mats["flagstone"])

	# Stepped Belltower Spire rising ~18m above the eastern coastal bluff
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
	_add_brazier(chapel, Vector3(0.0, 0.36, 2.6), mats, 2.4)


# ---------------------------------------------------------------------------
# POINT 4 — WATCHMAN'S PROMONTORY & THE ISLAND KEEPER'S ISOLATED HOUSE (Y = 23.0m)
# Strategic Placement: Commands sightlines over Stormwake Strait (S),
# Mountain Dungeon Gatehouse (W), AND Sealed Mainland Bridge (NE)!
# SOLE NPC ON ALL OF WAKESHORE (Intentionally Uncanny Solitude!)
# ---------------------------------------------------------------------------

func _build_point4_keepers_promontory(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point4_WatchmansPromontory"
	zone.position = Vector3(-28.0, 23.0, -46.0)
	parent.add_child(zone)

	# 1. Isolated Royal Watcher's Cottage (TimberCottage) on deep stone bastion plinth at local (+12, 0, -3)
	#    World pos: (-16, 23.0, -49), facing SW toward the crossroads, stairs, and Stormwake Strait!
	_add_static_box(zone, Vector3(12.0, -1.65, -3.0), Vector3(14.5, 3.30, 13.5), mats["stone_dark"], Vector3(0.0, deg_to_rad(-122.0), 0.0))
	var keeper_house := HOUSE_SCENE.instantiate()
	keeper_house.name = "IslandKeeperIsolatedHouse"
	keeper_house.position = Vector3(12.0, 0.0, -3.0)
	keeper_house.rotation.y = deg_to_rad(-122.0)
	zone.add_child(keeper_house)

	# 2. Stone Watch-Overlook Parapet Walls framing the commanding cliff promontory
	_add_static_box(zone, Vector3(6.5, 0.55, 9.8), Vector3(10.5, 1.5, 0.85), mats["stone_parapet"], Vector3(0.0, -0.32, 0.0))
	_add_static_box(zone, Vector3(14.5, 0.60, 5.2), Vector3(0.85, 1.6, 8.8), mats["stone_moss"], Vector3(0.0, 0.18, 0.0))
	_add_brazier(zone, Vector3(10.5, 0.0, 8.2), mats, 2.3)

	# Physical timber crossroads signpost pointing West (Dungeon) & NE (Sealed Bridge)
	_add_static_box(zone, Vector3(-2.5, 1.55, -5.2), Vector3(0.36, 3.1, 0.36), mats["wood_bark"])
	_add_mesh_box(zone, Vector3(-3.3, 2.65, -5.2), Vector3(1.6, 0.28, 0.10), mats["wood_planks"])
	_add_mesh_box(zone, Vector3(-1.7, 2.20, -5.2), Vector3(1.6, 0.28, 0.10), mats["wood_planks"], Vector3(0.0, -0.62, 0.0))

	# 2nd Soul Shrine perched on the windswept watch-balcony
	var shrine := SOUL_SHRINE_SCENE.instantiate()
	shrine.name = "Point4_PromontoryShrine"
	shrine.position = Vector3(2.8, 0.0, 7.6)
	shrine.rotation.y = deg_to_rad(-135.0)
	zone.add_child(shrine)

	var bench := BENCH_SCENE.instantiate()
	bench.position = Vector3(-1.0, 0.0, 8.8)
	bench.rotation.y = deg_to_rad(-165.0)
	zone.add_child(bench)

	var lamp := LAMP_POST_SCENE.instantiate()
	lamp.position = Vector3(5.2, 0.0, 1.4)
	zone.add_child(lamp)
	_add_crates_and_barrels(zone, Vector3(8.0, 0.0, 3.8), mats, rng)

	# 3. SOLE NPC ON WAKESHORE: The Unnamed Old Man (The Island Keeper — Withershard Projection!)
	if not Engine.is_editor_hint():
		var npc := NPC_STORY_SCENE.instantiate()
		npc.name = "TheIslandKeeper"
		npc.position = Vector3(4.2, 0.1, -0.4)
		npc.set("initial_facing_yaw", deg_to_rad(-115.0))
		npc.set("npc_name", "Old Man")
		npc.set("is_dedicated_npc", true)
		npc.set("npc_role", "story")
		npc.set("loot_pool_id", "npc_island_keeper")
		npc.set("tunic_color", Color(0.24, 0.34, 0.28))
		npc.set("dialogue_tree", _build_keeper_cottage_dialogue())
		zone.add_child(npc)
		_keeper_npc = npc


func _build_keeper_cottage_dialogue() -> Dictionary:
	return {
		"start": {
			"text": "...Forty-five years. Forty-five years I have watched this strait, and not a soul has stepped out of the Wither Storm—until you. And in your hand... you woke holding a green Withershard.",
			"choices": [
				{"text": "Who are you? Why are you the only one on this island?", "next": "about_keeper"},
				{"text": "What is this green stone I woke up holding?", "next": "about_withershards"},
				{"text": "How do I cross the bridge to the mainland?", "next": "about_crossing"},
				{"text": "I'll come back.", "next": ""}
			]
		},
		"about_keeper": {
			"text": "An old envoy sent by Theron himself, long before he vanished and Lucian took the throne. I built my house on this high bluff so my eyes never leave the storm strait, the mountain vault, or the mainland bridge. Wakeshore draws disaster straight from The Crater—everyone else fled decades ago.",
			"choices": [
				{"text": "The Crater? What fell there?", "next": "about_withershards"},
				{"text": "Why won't you let anyone cross to the mainland?", "next": "about_crossing"},
				{"text": "Back to other questions.", "next": "start"},
				{"text": "Farewell for now.", "next": ""}
			]
		},
		"about_withershards": {
			"text": "When The Crater struck Witherfeld, the very concept of power fell with it—scattering Withershards. Folk mistake them for magic stones, yet magic can be learned by any mortal. Withershards are enchanting stones of reality itself—glimpses of past, future, and truth. Every twisted beast here is animated by them; slay them, and their shards imbue into your spirit, changing what you understand.",
			"choices": [
				{"text": "Then how do I reach the mainland?", "next": "about_crossing"},
				{"text": "Tell me more about your vigil.", "next": "about_keeper"},
				{"text": "I understand.", "next": ""}
			]
		},
		"about_crossing": {
			"text": "My oath was to keep Wakeshore sealed—at first I meant to bar your way too. Yet the mainland grows tenser every season under Lucian, and legend says anyone who walks out of the Wither Storm can endure its power. Perhaps you are the answer I prayed for... Go west into the mountain dungeon. The glowing green stone that powers the Great Bridge seal was last seen in its deepest chamber.",
			"choices": [
				{"text": "It looks pitch-dark inside that mountain. Can you teach me anything?", "next": "teach_light", "action": "teach_conjure_light"},
				{"text": "What lies inside the dungeon?", "next": "about_dungeon"},
				{"text": "Back to other questions.", "next": "start"},
				{"text": "I'll recover the stone.", "next": ""}
			]
		},
		"teach_light": {
			"text": "Magic itself is no mystery of the Crater—it can be taught. Take this modest illumination: Conjure Light. Raise it when the stone vaults swallow the sky, and claim the glowing green core waiting at the end of the dungeon.",
			"choices": [
				{"text": "What should I expect inside the mountain?", "next": "about_dungeon"},
				{"text": "Thank you, old man. I'll head west.", "next": ""}
			]
		},
		"about_dungeon": {
			"text": "Follow the highland causeway straight west into the twin-towered gatehouse under the ruined peak. Fight through the anomalous creatures and puzzles inside until you reach the shattered dome at the end—whatever glows green there will break the seal on the Great Bridge northeast of here.",
			"choices": [
				{"text": "Teach me Conjure Light before I go.", "next": "teach_light", "action": "teach_conjure_light"},
				{"text": "I'm ready.", "next": ""}
			]
		}
	}


func _build_keeper_testament_dialogue() -> Dictionary:
	return {
		"start": {
			"text": "So that glowing stone was never resting on an altar—it was the living heart of a colossus... And still you brought it back. You truly walked out of the Wither Storm.",
			"choices": [
				{"text": "The bridge seal can be broken now. Aren't you coming?", "next": "testament_warning"}
			]
		},
		"testament_warning": {
			"text": "My watch ends at this stone, wanderer. Listen closely—the mainland beyond this bridge is far deadlier than these hollow rocks. Lucian's white zealots hunt those who pray at the Soul Shrines, and older storms are waking. When you reach the major city of Hearthshore, seek out a trusted contact there [Person X]—they will tell you what the crown hides.",
			"choices": [
				{"text": "Wait—who really are you? How did you survive alone here for 45 years?", "next": "testament_farewell"}
			]
		},
		"testament_farewell": {
			"text": "Remember what I told you of Withershards... remnants left behind when something dies yet refuses to vanish. My oath to Theron is finally answered. Cross to Hearthshore, and do not look back...",
			"action": "keeper_testament_done",
			"choices": [
				{"text": "...Farewell.", "next": ""}
			]
		}
	}


# ---------------------------------------------------------------------------
# POINT 5 — WAKESHORE BARROW: TWO-TIER MULTI-LOOP MOUNTAIN DUNGEON
# (Reverse-engineered from Dungeons - Revisited + locked Puzzles A & B!)
# ---------------------------------------------------------------------------

func _build_point5_dungeon_shell(parent: Node3D, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var zone := Node3D.new()
	zone.name = "Point5_MountainDungeonExteriorAndShell"
	parent.add_child(zone)

	# 1. Ruined Highland Approach Battlements along the 56m road (-28,-46) -> (-84,-48)
	for bx: float in [-46.0, -60.0, -72.0]:
		var by_n := get_terrain_height(bx, -54.0)
		var by_s := get_terrain_height(bx + 2.0, -42.0)
		_add_static_box(zone, Vector3(bx, by_n + 0.7, -54.0), Vector3(7.2, 2.8, 1.15), mats["stone_moss"], Vector3(0.0, 0.12, 0.0))
		_add_static_box(zone, Vector3(bx + 2.0, by_s + 0.6, -42.0), Vector3(6.6, 2.6, 1.15), mats["stone_parapet"], Vector3(0.0, -0.10, 0.0))

	# 2. Monumental Twin-Towered Cliffside Gatehouse carved straight into the 68m mountain face at (-84, 23.5, -48)
	var gatehouse := Node3D.new()
	gatehouse.name = "TwinTowerCliffGatehouse"
	gatehouse.position = Vector3(-84.0, 23.5, -48.0)
	zone.add_child(gatehouse)

	for side_z: float in [-5.4, 5.4]:
		_add_static_box(gatehouse, Vector3(0.0, 8.5, side_z), Vector3(5.6, 21.0, 5.2), mats["stone_dark"])
		_add_static_box(gatehouse, Vector3(0.0, 19.2, side_z), Vector3(6.2, 0.9, 5.8), mats["stone_light"])
		for cx: float in [-2.2, 0.0, 2.2]:
			_add_static_box(gatehouse, Vector3(cx, 20.2, side_z - 2.2), Vector3(1.1, 1.2, 0.8), mats["stone_light"])
			_add_static_box(gatehouse, Vector3(cx, 20.2, side_z + 2.2), Vector3(1.1, 1.2, 0.8), mats["stone_light"])
	_add_static_box(gatehouse, Vector3(0.0, 9.2, 0.0), Vector3(5.4, 6.8, 6.2), mats["stone_light"])
	_add_mesh_box(gatehouse, Vector3(2.74, 6.6, 0.0), Vector3(0.14, 1.3, 5.8), mats["gothic_frieze"])
	_add_static_box(gatehouse, Vector3(0.0, 5.4, -2.1), Vector3(5.0, 1.8, 1.5), mats["stone_dark"], Vector3(0.42, 0.0, 0.0))
	_add_static_box(gatehouse, Vector3(0.0, 5.4, 2.1), Vector3(5.0, 1.8, 1.5), mats["stone_dark"], Vector3(-0.42, 0.0, 0.0))
	# Layered jagged granite mountain buttresses anchoring the gatehouse organically into the 68m massif
	for side_s: float in [-1.0, 1.0]:
		_add_static_cylinder(gatehouse, Vector3(-5.5, 4.0, side_s * 12.2), 3.4, 7.6, 17.0, 6, mats["cliff_rock"])
		_add_static_cylinder(gatehouse, Vector3(-11.0, 8.5, side_s * 17.5), 4.6, 9.8, 25.0, 6, mats["cliff_rock"])
		_add_static_cylinder(gatehouse, Vector3(-3.2, 1.2, side_s * 9.5), 2.2, 4.8, 9.5, 5, mats["granite_pale"])
		_add_crystal_shard(gatehouse, Vector3(2.9, 0.4, side_s * 4.6), 0.22, 1.55, Vector3(side_s * 0.22, 0.4, -0.18), mats["shard_emerald"])
	_add_brazier(gatehouse, Vector3(4.2, 0.0, -3.4), mats, 3.2)
	_add_brazier(gatehouse, Vector3(4.2, 0.0, 3.4), mats, 3.2)

	# 3. Wide Descending Stone Crypt Entry Stairs (smooth sloped ramp with PS1 stair texture): (-84.5, 23.4, -48) -> (-98.5, 18.0, -48)
	ModularStairs.build_sloped_stair_between(
		zone,
		Vector3(-84.5, 23.4, -48.0),
		Vector3(-98.5, DUNGEON_FLOOR_Y, -48.0),
		6.2,
		16,
		mats["stair_dungeon"],
		mats["dungeon_wall"],
		0.85,
		4.0,
		2.0,
		"CryptEntryStairSlope"
	)
	_add_static_box(zone, Vector3(-91.5, 23.4, -51.5), Vector3(16.0, 12.0, 1.0), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-91.5, 23.4, -44.5), Vector3(16.0, 12.0, 1.0), mats["dungeon_wall"])
	_add_static_box(zone, Vector3(-91.5, 28.0, -48.0), Vector3(16.4, 1.2, 8.2), mats["stone_dark"])

	# 4. Full Two-Tier Multi-Loop Wakeshore Barrow Interior (Atmosphere, Loops, Overpass, Traps, Secrets, Puzzles A & B)
	_dungeon_atmosphere = BARROW_BUILDER_SCRIPT.build_barrow(zone, mats, rng)

	# 5. Colossal Ruined Gothic Citadel Silhouette crowning the 68m mountain roof
	_build_mountain_citadel_cap(zone, mats)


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
	var cap := Node3D.new()
	cap.name = "CliffCitadelSilhouette"
	parent.add_child(cap)

	var crags := [
		{"p": Vector3(-106.0, 35.0, -48.0), "s": Vector3(28.0, 12.0, 22.0), "r": Vector3(0.06, 0.10, -0.08)},
		{"p": Vector3(-114.0, 39.0, -72.0), "s": Vector3(26.0, 15.0, 28.0), "r": Vector3(-0.07, -0.14, 0.06)},
		{"p": Vector3(-142.0, 38.0, -82.0), "s": Vector3(38.0, 16.0, 22.0), "r": Vector3(0.05, 0.16, 0.08)},
		{"p": Vector3(-164.0, 41.5, -58.0), "s": Vector3(38.0, 20.0, 34.0), "r": Vector3(-0.08, 0.08, -0.12)},
		{"p": Vector3(-138.0, 34.0, -35.0), "s": Vector3(48.0, 14.0, 16.0), "r": Vector3(0.04, -0.06, 0.05)},
	]
	for cr in crags:
		_add_static_box(cap, cr["p"], cr["s"], mats["cliff_rock"], cr["r"])

	var spires := [
		{"p": Vector3(-126.0, 41.0, -64.0), "r": 5.2, "h": 29.0, "cone": 12.0},
		{"p": Vector3(-112.0, 38.0, -54.0), "r": 4.2, "h": 22.0, "cone": 8.0},
		{"p": Vector3(-140.0, 42.0, -76.0), "r": 4.6, "h": 24.0, "cone": 9.5},
		{"p": Vector3(-136.0, 40.0, -52.0), "r": 3.4, "h": 19.0, "cone": 7.5},
		{"p": Vector3(-118.0, 39.0, -78.0), "r": 3.8, "h": 20.0, "cone": 0.0},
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

	_add_mesh_box(cap, Vector3(-124.0, 49.0, -64.0), Vector3(24.0, 12.0, 6.5), mats["stone_dark"], Vector3(0.0, 0.42, 0.0))
	_add_mesh_box(cap, Vector3(-132.0, 50.0, -72.0), Vector3(22.0, 11.0, 5.5), mats["stone_light"], Vector3(0.0, -0.58, 0.0))


# ---------------------------------------------------------------------------
# POINT 6 — COLOSSAL SUNKEN SHATTERED-DOME BOSS CAVERN (Shard Golem Heart Twist!)
# ---------------------------------------------------------------------------

func _build_point6_boss_rotunda(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point6_BossRotunda"
	var center := Vector3(-148.0, DUNGEON_FLOOR_Y, -118.0)
	zone.position = center
	parent.add_child(zone)

	_add_static_cylinder(zone, Vector3(0.0, -0.35, 0.0), 22.8, 23.4, 0.70, 16, mats["dungeon_floor"])
	_add_mesh_box(zone, Vector3(0.0, 0.03, 0.0), Vector3(9.0, 0.04, 9.0), mats["flagstone"], Vector3(0.0, PI * 0.25, 0.0))

	var seg_count := 14
	var wall_r := 22.2
	for si in range(seg_count):
		var ang := (TAU / float(seg_count)) * float(si)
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
				mats["shard_emerald"] if si % 4 == 1 else mats["shard_gold"]
			)

	var boss_shaft := PsxLightShaft.new()
	boss_shaft.name = "BossDomeLightShaft"
	boss_shaft.shaft_shape = "cone"
	boss_shaft.light_color = Color(0.58, 0.96, 0.72, 1.0)
	boss_shaft.beam_alpha = 0.18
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
	boss_mist.mist_color = Color(0.48, 0.78, 0.58, 1.0)
	boss_mist.mist_alpha = 0.20
	boss_mist.card_size = Vector2(30.0, 4.4)
	boss_mist.layer_count = 3
	boss_mist.drift_speed = 0.015
	zone.add_child(boss_mist)

	# East Boss Shortcut Exit Portal (+X) opening onto the 160m northern sea-cliff trail to Bridge 2!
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

	if not Engine.is_editor_hint():
		var boss := SHARD_GOLEM_SCENE.instantiate()
		boss.name = "WakeshoreBoss_ShardGolem"
		boss.position = Vector3(0.0, 0.10, -4.5)
		boss.rotation.y = 0.0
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

	# Move The Old Man from his isolated cottage to the Sealed Great Bridgehead to deliver his final testament!
	_move_keeper_to_bridge_for_testament()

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
				"SHARD GOLEM VANQUISHED  ·  SHARD GOLEM HEART CLAIMED",
				Color(0.48, 1.0, 0.72),
				140
			)


func _move_keeper_to_bridge_for_testament() -> void:
	if _keeper_moved_to_bridge or _keeper_vanished:
		return
	if _keeper_npc == null or not is_instance_valid(_keeper_npc):
		return
	if _keeper_npc.has_method("is_dead") and bool(_keeper_npc.is_dead()):
		return
	_keeper_moved_to_bridge = true
	_keeper_npc.global_position = Vector3(24.0, get_terrain_height(24.0, -121.0) + 0.1, -121.0)
	_keeper_npc.rotation.y = 0.0
	if _keeper_npc.has_method("set_facing_world_yaw"):
		_keeper_npc.call("set_facing_world_yaw", deg_to_rad(-82.0), 1.0)
	_keeper_npc.set("dialogue_tree", _build_keeper_testament_dialogue())


# ---------------------------------------------------------------------------
# POINT 7 — FORTIFIED SEALED GREAT BRIDGE GATEHOUSE & 86m 6-ARCH GREAT BRIDGE
# ---------------------------------------------------------------------------

func _build_point7_mainland_bridge(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point7_SealedGreatBridge"
	parent.add_child(zone)

	var gh := Node3D.new()
	gh.name = "MainlandBridgeGatehouse"
	gh.position = Vector3(34.0, 15.0, -124.0)
	zone.add_child(gh)

	for side_z: float in [-4.4, 4.4]:
		_add_static_box(gh, Vector3(0.0, 6.2, side_z), Vector3(4.4, 16.4, 4.0), mats["stone_dark"])
		_add_static_box(gh, Vector3(0.0, 14.6, side_z), Vector3(5.0, 0.8, 4.6), mats["stone_light"])
		for cx: float in [-1.7, 0.0, 1.7]:
			_add_static_box(gh, Vector3(cx, 15.5, side_z - 1.7), Vector3(0.95, 1.1, 0.72), mats["stone_light"])
			_add_static_box(gh, Vector3(cx, 15.5, side_z + 1.7), Vector3(0.95, 1.1, 0.72), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 7.2, 0.0), Vector3(4.2, 4.0, 5.4), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 4.8, -2.0), Vector3(3.8, 1.5, 1.3), mats["stone_dark"], Vector3(0.45, 0.0, 0.0))
	_add_static_box(gh, Vector3(0.0, 4.8, 2.0), Vector3(3.8, 1.5, 1.3), mats["stone_dark"], Vector3(-0.45, 0.0, 0.0))
	_add_mesh_box(gh, Vector3(-2.14, 5.8, 0.0), Vector3(0.12, 1.1, 5.0), mats["gothic_frieze"])
	_add_crystal_shard(gh, Vector3(-2.4, 0.3, -2.7), 0.20, 1.35, Vector3(-0.20, 0.3, 0.16), mats["shard_emerald"])
	_add_crystal_shard(gh, Vector3(-2.4, 0.3, 2.7), 0.18, 1.20, Vector3(0.22, -0.4, 0.14), mats["shard_emerald"])
	_add_brazier(gh, Vector3(-3.2, 0.0, -3.4), mats, 2.8)
	_add_brazier(gh, Vector3(-3.2, 0.0, 3.4), mats, 2.8)

	var portcullis := StaticBody3D.new()
	portcullis.name = "MainlandPortcullisGate"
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

	var lock_ped := StaticBody3D.new()
	lock_ped.name = "MainlandBridgeSealPedestal"
	lock_ped.position = Vector3(-2.8, 0.0, -1.9)
	lock_ped.set_script(LOCKED_GATE_SCRIPT)
	lock_ped.set("gate_title", "Wakeshore Mainland Seal")
	lock_ped.set("required_key_id", BRIDGE_KEY_ID)
	lock_ped.set("required_key_name", "Shard Golem Heart")
	lock_ped.set("locked_hint_banner", "BRIDGE SEALED  ·  POWER IT WITH THE GLOWING STONE FROM THE MOUNTAIN DUNGEON")
	lock_ped.set("unlocked_banner", "BRIDGE SEAL BROKEN  ·  THE OLD MAN APPROACHES BEFORE YOU CROSS")
	lock_ped.set("interact_range", 3.8)
	lock_ped.set("gate_lift_height", 5.2)
	lock_ped.set("linked_gate_path", NodePath("../MainlandPortcullisGate"))
	lock_ped.set("seal_visual_path", NodePath("../MainlandWardSeal"))
	if lock_ped.has_signal("gate_unlocked"):
		lock_ped.gate_unlocked.connect(_on_mainland_bridge_unlocked)
	gh.add_child(lock_ped)
	_add_mesh_box(lock_ped, Vector3(0.0, 0.70, 0.0), Vector3(0.80, 1.40, 0.80), mats["stone_light"])
	_add_mesh_box(lock_ped, Vector3(0.0, 1.48, 0.0), Vector3(0.44, 0.18, 0.44), mats["shard_emerald"])
	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.84, 1.45, 0.84)
	pcol.shape = pbox
	pcol.position.y = 0.72
	lock_ped.add_child(pcol)

	var beacon := PsxLightShaft.new()
	beacon.name = "MainlandBridgeBeacon"
	beacon.shaft_shape = "cone"
	beacon.light_color = Color(0.50, 1.0, 0.74, 1.0)
	beacon.beam_alpha = 0.24
	beacon.length = 52.0
	beacon.top_size = Vector2(2.0, 2.0)
	beacon.bottom_size = Vector2(7.5, 7.5)
	beacon.spawn_dust_motes = false
	beacon.position = Vector3(0.0, 58.0, 0.0)
	beacon.visible = false
	gh.add_child(beacon)
	_bridge_key_beacon = beacon

	# Monumental 86m 6-Arch Great Bridge across the stormy strait to Mainland Hearthshore
	_build_arched_stone_bridge(
		zone,
		"GreatBridge_WakeshoreToMainland",
		Vector3(36.0, 15.0, -124.0),
		Vector3(124.0, 9.0, -124.0),
		6.0,
		6,
		mats
	)


func _on_mainland_bridge_unlocked(_actor: Node3D) -> void:
	_move_keeper_to_bridge_for_testament()


# ---------------------------------------------------------------------------
# POINT 8 — MAINLAND HEARTHSHORE COASTAL ARRIVAL (Chapter I End!)
# ---------------------------------------------------------------------------

func _build_point8_hearthshore_coast(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "Point8_HearthshoreCoast"
	parent.add_child(zone)

	var arch := Node3D.new()
	arch.name = "HearthshoreArrivalArch"
	arch.position = Vector3(128.0, 9.0, -124.0)
	zone.add_child(arch)
	_add_static_box(arch, Vector3(0.0, 3.0, -3.8), Vector3(2.2, 8.8, 2.2), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 3.0, 3.8), Vector3(2.2, 8.8, 2.2), mats["stone_light"])
	_add_static_box(arch, Vector3(0.0, 7.0, 0.0), Vector3(2.4, 1.4, 9.8), mats["stone_parapet"])
	_add_mesh_box(arch, Vector3(-1.24, 7.0, 0.0), Vector3(0.10, 0.90, 8.2), mats["gothic_frieze"])
	_add_brazier(arch, Vector3(-1.5, 0.0, -3.8), mats, 2.5)
	_add_brazier(arch, Vector3(-1.5, 0.0, 3.8), mats, 2.5)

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

	var inn := HOUSE_SCENE.instantiate()
	inn.name = "HearthshoreInnHouse"
	inn.position = Vector3(180.0, 6.5, -110.0)
	inn.rotation.y = PI
	zone.add_child(inn)

	_build_coastal_cottage(zone, "HearthshoreFishingCottage_1", Vector3(184.0, 6.5, -138.0), deg_to_rad(-28.0), mats)
	_build_coastal_cottage(zone, "HearthshoreFishingCottage_2", Vector3(154.0, 6.5, -108.0), deg_to_rad(165.0), mats)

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

	for bp in [
		{"p": Vector3(144.0, 0.15, -164.0), "yaw": 0.4},
		{"p": Vector3(132.0, 0.15, -158.0), "yaw": -0.7},
		{"p": Vector3(152.0, 0.15, -174.0), "yaw": 1.2},
		{"p": Vector3(138.0, 0.15, -178.0), "yaw": -0.3},
		{"p": Vector3(162.0, 0.15, -170.0), "yaw": 0.8},
	]:
		_build_anchored_boat(zone, bp["p"], float(bp["yaw"]), mats)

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

	var boundary := Node3D.new()
	boundary.name = "MainlandInlandPassBoundary"
	boundary.position = Vector3(204.0, 9.5, -124.0)
	zone.add_child(boundary)
	_add_static_box(boundary, Vector3(0.0, 5.5, -5.2), Vector3(3.4, 11.4, 3.2), mats["stone_dark"])
	_add_static_box(boundary, Vector3(0.0, 5.5, 5.2), Vector3(3.4, 11.4, 3.2), mats["stone_dark"])
	_add_static_box(boundary, Vector3(0.0, 9.5, 0.0), Vector3(3.6, 2.8, 13.6), mats["stone_light"])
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


func _build_coastal_cottage(parent: Node3D, node_name: String, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var c := Node3D.new()
	c.name = node_name
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	_add_static_box(c, Vector3(0.0, -0.60, 0.0), Vector3(8.2, 2.00, 6.4), mats["cobble"])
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
	wlight.shadow_enabled = false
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
			"HEARTHSHORE COAST  ·  CHAPTER I COMPLETE (WAKESHORE)",
			Color(1.0, 0.90, 0.50),
			150
		)


# ---------------------------------------------------------------------------
# DISTANT HORIZON SILHOUETTES (Broken Aqueducts & Leaning Watchtowers)
# ---------------------------------------------------------------------------

func _build_horizon_landmarks(parent: Node3D, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "HorizonSilhouettes"
	parent.add_child(root)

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

	var towers := [
		{"pos": Vector2(12.0, -76.0), "r": 3.4, "h": 17.5, "tilt": Vector3(0.05, 0.0, -0.14), "spire": false},
		{"pos": Vector2(-94.0, 26.0), "r": 3.2, "h": 16.0, "tilt": Vector3(0.06, 0.2, 0.15), "spire": true},
		{"pos": Vector2(218.0, -92.0), "r": 4.2, "h": 22.0, "tilt": Vector3(-0.04, 0.3, -0.12), "spire": false},
		{"pos": Vector2(226.0, -162.0), "r": 4.6, "h": 19.5, "tilt": Vector3(0.04, -0.2, 0.08), "spire": false},
		{"pos": Vector2(114.0, 178.0), "r": 2.9, "h": 14.5, "tilt": Vector3(-0.05, 0.4, -0.10), "spire": false},
	]
	for t in towers:
		var tp: Vector2 = t["pos"]
		var ty := maxf(get_terrain_height(tp.x, tp.y), 2.0)
		var tower := StaticBody3D.new()
		tower.position = Vector3(tp.x, ty - 2.4, tp.y)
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
# ARCHED STONE VIADUCT BRIDGE BUILDER (Grounded Abutments + Cutwater Piers!)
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

	# Heavy cobblestone bridge deck with generous shore overlap (+5.2m) so both ends embed cleanly into terrain
	_add_static_box(deck_holder, Vector3(0.0, -0.32, 0.0), Vector3(width, 0.64, total_len + 5.2), mats["flagstone"])

	var half_w := width * 0.5 + 0.28
	var segs := maxi(4, int(total_len / 5.5))
	for si in range(segs):
		var zc := lerpf(-total_len * 0.47, total_len * 0.47, float(si) / float(maxi(1, segs - 1)))
		var p_len := (total_len / float(segs)) * 1.02
		if not (segs >= 10 and si == 4):
			_add_static_box(deck_holder, Vector3(-half_w, 0.62, zc), Vector3(0.66, 1.24, p_len), mats["stone_parapet"])
		if not (segs >= 10 and si == 9):
			_add_static_box(deck_holder, Vector3(half_w, 0.62, zc), Vector3(0.66, 1.24, p_len), mats["stone_parapet"])
		if si % 3 == 0:
			_add_mesh_box(deck_holder, Vector3(-half_w, 0.78, zc), Vector3(0.92, 1.56, 0.92), mats["stone_light"])
			_add_mesh_box(deck_holder, Vector3(half_w, 0.78, zc), Vector3(0.92, 1.56, 0.92), mats["stone_light"])

	# Deep cutwater piers + flanking masonry abutments anchoring both ends into coastal rock
	for pi in range(arch_count + 1):
		var t := float(pi) / float(arch_count)
		var pz := lerpf(-horiz_len * 0.47, horiz_len * 0.47, t)
		var deck_y := lerpf(start_pos.y - mid.y, end_pos.y - mid.y, t)
		var pier_h := (deck_y + mid.y) - (SEABED_Y - 2.0)
		var pier_cy := deck_y - pier_h * 0.5 - 0.40
		var is_abutment := (pi == 0 or pi == arch_count)
		var pier_w := width + (3.2 if is_abutment else 1.2)
		var pier_d := 4.4 if is_abutment else 2.8
		_add_static_box(root, Vector3(0.0, pier_cy, pz), Vector3(pier_w, pier_h, pier_d), mats["stone_dark"])
		# Cutwater triangular stone buttresses on mid-channel piers
		if not is_abutment:
			_add_mesh_box(root, Vector3(-pier_w * 0.52, pier_cy - 1.2, pz), Vector3(1.5, pier_h - 2.4, 1.5), mats["stone_moss"], Vector3(0.0, PI * 0.25, 0.0))
			_add_mesh_box(root, Vector3(pier_w * 0.52, pier_cy - 1.2, pz), Vector3(1.5, pier_h - 2.4, 1.5), mats["stone_moss"], Vector3(0.0, PI * 0.25, 0.0))
		if pi < arch_count:
			var span_z := (horiz_len * 0.94) / float(arch_count)
			var arch_z := pz + span_z * 0.5
			_add_mesh_box(root, Vector3(0.0, deck_y - 2.2, arch_z - span_z * 0.28), Vector3(width + 0.5, 3.6, 2.0), mats["stone_light"], Vector3(0.52, 0.0, 0.0))
			_add_mesh_box(root, Vector3(0.0, deck_y - 2.2, arch_z + span_z * 0.28), Vector3(width + 0.5, 3.6, 2.0), mats["stone_light"], Vector3(-0.52, 0.0, 0.0))

	for end_sign: float in [-1.0, 1.0]:
		var bz: float = end_sign * (horiz_len * 0.5 - 0.6)
		var by: float = (end_pos.y - mid.y) if end_sign > 0.0 else (start_pos.y - mid.y)
		_add_brazier(root, Vector3(-half_w - 0.20, by, bz), mats, 2.2)
		_add_brazier(root, Vector3(half_w + 0.20, by, bz), mats, 2.2)


# ---------------------------------------------------------------------------
# TREES (Limgrave Golden-Amber Autumn Oaks + Highland Dark Olive Pines)
# ---------------------------------------------------------------------------

func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trees_root := Node3D.new()
	trees_root.name = "Trees"
	parent.add_child(trees_root)

	var trunk_mat := PsxTexturePalette.make_psx_uv_material(Color(0.96, 0.88, 0.78), "wood", Vector2(2.0, 2.8))
	var branch_mat := PsxTexturePalette.make_psx_uv_material(Color(0.84, 0.76, 0.68), "wood", Vector2(1.5, 2.0))
	var gold_crown := PsxTexturePalette.make_psx_uv_material(Color(1.08, 0.76, 0.26), "leaves", Vector2(2.4, 1.8))
	var gold_under := PsxTexturePalette.make_psx_uv_material(Color(0.68, 0.44, 0.16), "leaves", Vector2(2.2, 1.6))
	var amber_crown := PsxTexturePalette.make_psx_uv_material(Color(0.94, 0.58, 0.22), "leaves", Vector2(2.4, 1.8))
	var olive_crown := PsxTexturePalette.make_psx_uv_material(Color(0.62, 0.74, 0.48), "leaves", Vector2(2.4, 1.8))
	var olive_under := PsxTexturePalette.make_psx_uv_material(Color(0.36, 0.48, 0.34), "leaves", Vector2(2.2, 1.6))
	var pine_crown := PsxTexturePalette.make_psx_uv_material(Color(0.46, 0.62, 0.46), "leaves", Vector2(2.6, 1.8))
	var pine_under := PsxTexturePalette.make_psx_uv_material(Color(0.28, 0.40, 0.34), "leaves", Vector2(2.4, 1.6))

	# Hero golden-oak groves framing Chapel Bluff, Wakeshore Hollow, Keeper's Promontory & Stormwake Hills
	var hero_trees := [
		Vector2(-2.0, 28.0), Vector2(-1.0, 14.0), Vector2(-12.0, 8.0), Vector2(-24.0, 11.0),
		Vector2(-78.0, 44.0), Vector2(-80.0, 24.0), Vector2(-58.0, 62.0),
		Vector2(-4.0, -44.0), Vector2(-16.0, -64.0), Vector2(-46.0, -34.0),
		Vector2(66.0, 196.0), Vector2(102.0, 180.0), Vector2(40.0, 166.0), Vector2(76.0, 146.0),
		Vector2(188.0, -124.0), Vector2(194.0, -104.0), Vector2(170.0, -96.0),
	]
	for hp in hero_trees:
		var hy := get_terrain_height(hp.x, hp.y)
		if hy < 2.2:
			continue
		var top_m: Material = gold_crown if rng.randf() < 0.6 else amber_crown
		_place_tree(trees_root, Vector3(hp.x, hy - 0.30, hp.y), rng.randf_range(1.15, 1.70), rng.randf_range(0.0, TAU), false, trunk_mat, branch_mat, top_m, gold_under)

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
		_place_tree(trees_root, Vector3(x, y - 0.30, z), rng.randf_range(0.95, 1.85), rng.randf_range(0.0, TAU), is_pine, trunk_mat, branch_mat, top_m, bot_m)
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

	# Hero sculpted granite rock formations framing hill crests, coves & cliff bends (Skyrim/Hebrides feel)
	var hero_outcrops := [
		{"p": Vector2(18.0, 182.0), "s": Vector3(6.8, 3.8, 5.4)},
		{"p": Vector2(102.0, 164.0), "s": Vector3(5.6, 2.8, 4.8)},
		{"p": Vector2(30.0, 148.0), "s": Vector3(5.2, 3.2, 4.6)},
		{"p": Vector2(-8.0, 42.0), "s": Vector3(5.0, 2.4, 4.4)},
		{"p": Vector2(-82.0, 44.0), "s": Vector3(6.4, 3.6, 5.2)},
		{"p": Vector2(-4.0, -34.0), "s": Vector3(5.8, 3.4, 5.0)},
		{"p": Vector2(-58.0, -34.0), "s": Vector3(6.2, 4.0, 5.4)},
		{"p": Vector2(-18.0, -96.0), "s": Vector3(6.6, 3.8, 5.6)},
	]
	for ho in hero_outcrops:
		var hp: Vector2 = ho["p"]
		var hs: Vector3 = ho["s"]
		var hy := get_terrain_height(hp.x, hp.y)
		if hy < 0.0:
			continue
		var body := StaticBody3D.new()
		body.position = Vector3(hp.x, hy - hs.y * 0.14, hp.y)
		body.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))
		root.add_child(body)
		var mi := MeshInstance3D.new()
		mi.mesh = boulder_mesh
		mi.material_override = mats["granite_pale"]
		mi.scale = hs
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(hs.x * 1.35, hs.y * 1.05, hs.z * 1.35)
		col.shape = box
		body.add_child(col)

	var placed := 0
	var attempts := 0
	while placed < rock_count and attempts < rock_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 12.0, terrain_max_x - 12.0)
		var z := rng.randf_range(terrain_min_z + 12.0, terrain_max_z - 12.0)
		if is_in_cleared_playzone(x, z, 2.0) or get_road_distance(x, z) < 4.5:
			continue
		var y := get_terrain_height(x, z)
		if y < -0.5:
			continue
		var slope_y := get_terrain_slope_y(x, z)
		if slope_y < 0.70:
			continue

		var sx := rng.randf_range(1.4, 5.2)
		var sy := rng.randf_range(0.65, 2.6)
		var sz := rng.randf_range(1.4, 4.6)

		var embed := lerpf(sy * 0.36, sy * 0.06, clampf((slope_y - 0.70) / 0.25, 0.0, 1.0))
		var body := StaticBody3D.new()
		body.position = Vector3(x, y - embed, z)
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
# SWAYING 1-TRIANGLE LIMGRAVE GRASS + WILDFLOWERS (Single Draw Call)
# ---------------------------------------------------------------------------

func _build_grass_and_wildflowers(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.10)
	blade_mesh.surface_set_material(0, PsxTexturePalette.make_grass_flake_material(0.14, 2.1))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade_mesh
	mm.instance_count = grass_count

	var meadow_zones := [
		Rect2(-12.0, 98.0, 142.0, 130.0),    # Stormwake Islet moorland
		Rect2(-124.0, -148.0, 178.0, 232.0), # Main Wakeshore valleys, chapel & ridge
		Rect2(124.0, -172.0, 96.0, 100.0),   # Hearthshore Coast meadows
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
			var rect: Rect2 = meadow_zones[0] if zroll < 0.26 else (meadow_zones[1] if zroll < 0.80 else meadow_zones[2])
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

func _spawn_weapon_pickup(parent: Node3D, node_name: String, weapon_id: String, display_name: String, pos: Vector3) -> void:
	var wp := Node3D.new()
	wp.name = node_name
	wp.set_script(WEAPON_PICKUP_SCRIPT)
	wp.set("weapon_id", weapon_id)
	wp.set("weapon_display_name", display_name)
	wp.position = pos
	parent.add_child(wp)


func _spawn_wither_hound(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var enemy := WITHER_HOUND_SCENE.instantiate()
	enemy.name = node_name
	enemy.position = pos
	enemy.set("initial_facing_yaw", yaw)
	enemy.set("max_hp", hp_val)
	enemy.set("attack_damage", dmg_val)
	parent.add_child(enemy)


func _spawn_wraith(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var enemy := WRAITH_ENEMY_SCENE.instantiate()
	enemy.name = node_name
	enemy.position = pos
	enemy.set("initial_facing_yaw", yaw)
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


func _add_wall_sconce(parent: Node3D, pos: Vector3, mats: Dictionary, energy: float = 2.2) -> void:
	_add_mesh_box(parent, pos, Vector3(0.26, 0.36, 0.26), mats["iron"])
	_add_mesh_box(parent, pos + Vector3(0.0, 0.26, 0.0), Vector3(0.24, 0.24, 0.24), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.38, 0.0)
	light.light_color = Color(1.0, 0.66, 0.28)
	light.light_energy = energy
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
