@tool
extends Node3D

# ETERNAFALL — Chapter 1: WAKESHORE (Crescent-Bay Pastoral Island, ~30-Min Runtime, Up to Level 4)
# Traced directly from docs/assets/wakeshore_refs/ref_00_wakeshore_macro_map.jpg:
#   - 30% Settled Pastoral Ruins & Hilltop Abbey / 70% Untamed Wilderness (forests, sea cliffs, storm bay)
#   - Dense island-wide atmospheric fog + PSX emerald-green lightning + instant-death ocean water
#   - Zone A (SE Regular Outer Islet, non-C): Indoor Awakening Shrine -> dramatic cross-bay reveal ->
#     grounded starter_stick -> device-aware basic onboarding -> Rickety Wooden & Rope Suspension Bridge
#   - Zone B (East Arm -> North Triangle -> West Arm): Untamed forest + Stone Gateway -> Northern Triangle
#     (teasing Sealed Great Bridge) -> Abandoned Pastoral Village (3 enterable collapsed thatched huts,
#     1 enterable Barn, well, carts, gardens, zero bookshelves, Rusted Broadsword, Shrine #2) ->
#     Hidden off-path Church (Ancient Steel Sword + 2-Wraith ambush) -> Old Shepherd's lone intact house
#     on left/west of main road (Book of Conjure Light read -> cast practice + Underground Basement Easter Egg
#     hiding Wither Lantern AoE decay DPS spell!)
#   - Zone C (SW Hilltop Abbey -> Top-Down Catacombs/Quarry): Pitch-dark without Conjure Light, wall dart traps,
#     Fireball spell, Sanctum Key, 4-God Pantheon Symbol Lock, Pre-Boss Shrine #3, Emerald Boss Fog Gate,
#     Shard Golem dome (3 cover pillars) -> One-Way Shortcut exiting back near Village & Old Shepherd!
#   - Zone D (North Triangle Apex): Sturdy British stone Great Bridge sealed by Doctor-Doom-style ghostly
#     translucent emerald chains -> Old Shepherd vanishes leaving full Armor Set & Crook -> fight through
#     blinding Wither Storm gale across the bridge -> CHAPTER I COMPLETE (zero mainland landmass built!).

@export var landscape_only: bool = true:
	set(v):
		if landscape_only == v:
			return
		landscape_only = v
		_excavate_buildings = not landscape_only
		if is_inside_tree():
			_rebuild_world()
@export var show_dirt_trails: bool = true:
	set(v):
		if show_dirt_trails == v:
			return
		show_dirt_trails = v
		if is_inside_tree():
			_rebuild_world()
@export var show_fog_and_mist: bool = false:
	set(v):
		if show_fog_and_mist == v:
			return
		show_fog_and_mist = v
		if is_inside_tree():
			_rebuild_world()
@export var terrain_min_x: float = -210.0
@export var terrain_max_x: float = 210.0
@export var terrain_min_z: float = -220.0
@export var terrain_max_z: float = 200.0
@export var cell_size: float = 3.0
@export var tree_count: int = 340
@export var bush_count: int = 420
@export var rock_count: int = 240
@export var grass_count: int = 58000
@export var world_seed: int = 2026

static var _excavate_buildings: bool = false

const GENERATED_CONTAINER_NAME := "_GeneratedWakeshore"
const SEA_LEVEL_Y: float = 0.0
const SEABED_Y: float = -14.0
const BRIDGE_KEY_ID: String = "golem_heart"

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const LAMP_POST_SCENE: PackedScene = preload("res://scenes/props/lamp_post.tscn")
const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_PEDESTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const WEAPON_PICKUP_SCRIPT: Script = preload("res://scripts/world/weapon_pickup.gd")

const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/entities/npcs/npc_story.tscn")
const LOCKED_GATE_SCRIPT: Script = preload("res://scripts/world/interactable_locked_gate.gd")
const BARROW_BUILDER_SCRIPT := preload("res://scripts/world/wakeshore_barrow_builder.gd")

@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var _sun_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D")

var _storm_rng := RandomNumberGenerator.new()
var _next_flash_timer: float = 3.2
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.58
var _base_sun_energy: float = 0.76
var _base_sun_color: Color = Color(0.76, 0.84, 0.74, 1.0)

var _floating_shards: Array[Node3D] = []
var _shard_base_ys: Array[float] = []
var _shard_phase: float = 0.0

var _area_overlay: AreaTitleOverlay = null
var _dungeon_atmosphere: DungeonAtmosphereZone = null
var _boss_fog_gate: DungeonBossFogGate = null
var _boss_shortcut_gate: StaticBody3D = null
var _boss_shortcut_closed_y: float = 2.6
var _boss_shortcut_open: bool = false
var _bridge_chains: EmeraldChainBarrier = null
var _bridge_key_beacon: Node3D = null
var _bridge_storm_wall: Node3D = null
var _bridge_unsealed: bool = false

var _boss_defeated_handled: bool = false
var _chapter_complete_triggered: bool = false
var _church_ambush_triggered: bool = false

var _keeper_npc: Node3D = null
var _keeper_vanished: bool = false
var _keeper_loot_bundle: Node3D = null
var _conjure_book_given: bool = false
var _conjure_light_learned: bool = false
var _conjure_light_practiced: bool = false

var _onboard_shown: Dictionary = {}
var _ocean_death_cooldown: int = 0
var _church_ambush_parent: Node3D = null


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
		call_deferred("_setup_wakeshore_cold_open")


func _setup_wakeshore_cold_open() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	if landscape_only:
		# Pure landscape editing mode: spawn outdoors on the Main Crescent Island East Arm overlook
		# facing NW across the Central Storm Bay, crescent ridges, and SW mountain massif!
		var spawn_x := 68.0
		var spawn_z := 26.0
		player.global_position = Vector3(spawn_x, get_terrain_height(spawn_x, spawn_z) + 0.35, spawn_z)
		var cam_yaw_l := player.get_node_or_null("CameraYaw") as Node3D
		if cam_yaw_l:
			cam_yaw_l.rotation.y = deg_to_rad(42.0)
		var vis_l := player.get_node_or_null("Visual") as Node3D
		if vis_l:
			vis_l.rotation.y = atan2(-sin(deg_to_rad(42.0)), -cos(deg_to_rad(42.0)))
	else:
		# Place inside Indoor Awakening Shrine facing NW out the doorway across the stormy central bay!
		player.global_position = Vector3(111.5, 14.3, 129.5)
		var cam_yaw := player.get_node_or_null("CameraYaw") as Node3D
		if cam_yaw:
			cam_yaw.rotation.y = deg_to_rad(45.0)
		var vis := player.get_node_or_null("Visual") as Node3D
		if vis:
			vis.rotation.y = atan2(-sin(deg_to_rad(45.0)), -cos(deg_to_rad(45.0)))

	# Apply Canon Chapter 1 cold-open loadout: unarmed, 0 spells, clutching Glowing Withershard!
	if "inventory" in player and player.inventory != null and player.inventory.has_method("apply_wakeshore_cold_open_loadout"):
		player.inventory.apply_wakeshore_cold_open_loadout()
	if "player_hud" in player and player.player_hud != null and player.player_hud.has_method("set_zone_name"):
		player.player_hud.set_zone_name("WAKESHORE")

	if player.has_signal("dialogue_action_requested") and not player.dialogue_action_requested.is_connected(_on_dialogue_action_requested):
		player.dialogue_action_requested.connect(_on_dialogue_action_requested)
	if player.has_signal("spell_learned") and not player.spell_learned.is_connected(_on_player_spell_learned):
		player.spell_learned.connect(_on_player_spell_learned)
	if player.has_signal("spell_cast") and not player.spell_cast.is_connected(_on_player_spell_cast):
		player.spell_cast.connect(_on_player_spell_cast)
	if player.has_signal("player_respawned") and not player.player_respawned.is_connected(_on_player_respawned):
		player.player_respawned.connect(_on_player_respawned)

	# Fade-in from full black + centered WAKESHORE title (+ bare unattributed Narrator whisper in full mode!)
	if _area_overlay:
		var whisper := "" if landscape_only else "\"Step out into the wind. The green stone in your palm remembers what you forgot.\""
		_area_overlay.show_area_arrival(
			"WAKESHORE",
			true,
			"",
			whisper
		)


func _on_player_respawned() -> void:
	if _boss_fog_gate != null and is_instance_valid(_boss_fog_gate):
		_boss_fog_gate.on_player_respawned()
	if _area_overlay != null:
		var zname := "WAKESHORE CATACOMBS" if (_dungeon_atmosphere != null and _dungeon_atmosphere.is_player_inside) else "WAKESHORE"
		_area_overlay.show_area_arrival(zname, true, "", "")


func _on_dialogue_action_requested(action_id: String, _npc: Node3D) -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	if action_id == "give_conjure_book" and not _conjure_book_given:
		_conjure_book_given = true
		if "inventory" in player and player.inventory != null:
			player.inventory.add_world_item("tome_conjure_light", 1)
			player.inventory.active_consumable_id = "tome_conjure_light"
			player.inventory.quick_slots_changed.emit()
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"RECEIVED BOOK OF CONJURE LIGHT  ·  READ IT [I / R / D-PAD DOWN] TO LEARN THE SPELL",
				Color(0.86, 0.98, 0.72),
				150
			)
		_refresh_keeper_dialogue()
	elif action_id == "teach_conjure_light":
		# Direct compatibility fallback if triggered directly
		_conjure_book_given = true
		_conjure_light_learned = true
		if "inventory" in player and player.inventory != null:
			player.inventory.learn_spell("conjure_light", true)
		_refresh_keeper_dialogue()


func _on_player_spell_learned(spell_id: String) -> void:
	if spell_id != "conjure_light":
		return
	_conjure_light_learned = true
	_refresh_keeper_dialogue()
	var player := get_node_or_null("Player")
	if player and player.has_signal("banner_requested"):
		player.banner_requested.emit(
			"CONJURE LIGHT LEARNED  ·  CAST IT [1 / D-PAD UP] IN FRONT OF THE OLD SHEPHERD",
			Color(0.86, 0.98, 0.72),
			145
		)


func _on_player_spell_cast(spell_id: String) -> void:
	if spell_id != "conjure_light" or _conjure_light_practiced:
		return
	var player := get_node_or_null("Player") as Node3D
	if player == null:
		return
	# Complete practice objective if near Old Shepherd (or anywhere if book was already given)
	var near_keeper := (_keeper_npc != null and is_instance_valid(_keeper_npc) and player.global_position.distance_to(_keeper_npc.global_position) < 28.0)
	if near_keeper or _conjure_book_given:
		_conjure_light_practiced = true
		_refresh_keeper_dialogue()
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"THE OLD SHEPHERD NODS  ·  \"GOOD. NOW CLIMB TO THE SOUTHWEST ABBEY CATACOMBS.\"",
				Color(0.76, 0.98, 0.76),
				150
			)


func _vanish_island_keeper_with_gear() -> void:
	if _keeper_vanished:
		return
	_keeper_vanished = true
	var vanish_pos := Vector3(-78.0, get_terrain_height(-78.0, -10.0), -10.0)
	if _keeper_npc != null and is_instance_valid(_keeper_npc):
		vanish_pos = _keeper_npc.global_position
		_keeper_npc.queue_free()
		_keeper_npc = null

	# Leave Old Shepherd's full Armor Set & Ashwood Crook neatly folded where he stood!
	var container := get_node_or_null(GENERATED_CONTAINER_NAME)
	if container != null:
		var bundle := TREASURE_CHEST_SCENE.instantiate()
		bundle.name = "OldShepherdBelongings"
		bundle.position = vanish_pos + Vector3(0.0, 0.05, 0.0)
		bundle.set("loot_name", "Old Shepherd's Belongings")
		bundle.set("loot_item_id", "shepherd_crook")
		bundle.set("bonus_withershards", 95)
		bundle.set("bonus_coins", 40)
		if bundle.has_signal("chest_opened"):
			bundle.chest_opened.connect(_on_shepherd_belongings_looted)
		container.add_child(bundle)
		_keeper_loot_bundle = bundle

		# Emerald mist burst where he stood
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
		bmat.albedo_color = Color(0.36, 1.0, 0.64, 0.80)
		burst.material_override = bmat
		burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(burst)
		burst.global_position = vanish_pos + Vector3(0.0, 1.05, 0.0)
		var tw := burst.create_tween()
		tw.set_parallel(true)
		tw.tween_property(burst, "scale", Vector3(2.8, 2.2, 2.8), 0.75)
		tw.tween_property(bmat, "albedo_color:a", 0.0, 0.78)
		tw.chain().tween_callback(burst.queue_free)


func _on_shepherd_belongings_looted(_loot_name: String = "", _actor: Node3D = null) -> void:
	var player := get_node_or_null("Player")
	if player == null or not ("inventory" in player) or player.inventory == null:
		return
	player.inventory.add_gear("shepherd_hood", false)
	player.inventory.add_gear("shepherd_cloak", false)
	player.inventory.add_gear("shepherd_boots", false)
	player.inventory.add_gear("shepherd_crook", false)
	if player.has_signal("banner_requested"):
		player.banner_requested.emit(
			"CLAIMED OLD SHEPHERD'S FULL ARMOR SET & ASHWOOD CROOK",
			Color(0.56, 0.98, 0.72),
			140
		)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)
	_update_floating_shards(delta)
	_enforce_instant_death_ocean()
	_update_zone_a_onboarding()
	_apply_great_bridge_storm_wind(delta)

	if _boss_shortcut_open and _boss_shortcut_gate != null and is_instance_valid(_boss_shortcut_gate):
		var target_y := _boss_shortcut_closed_y + 5.2
		_boss_shortcut_gate.position.y = move_toward(_boss_shortcut_gate.position.y, target_y, 3.0 * delta)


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


func _update_zone_a_onboarding() -> void:
	if landscape_only or _area_overlay == null:
		return
	var player := get_node_or_null("Player") as Node3D
	if player == null:
		return
	var gp: bool = player.is_using_gamepad() if player.has_method("is_using_gamepad") else false
	var p2 := Vector2(player.global_position.x, player.global_position.z)

	if not _onboard_shown.has("move") and p2.distance_to(Vector2(107.0, 124.0)) < 6.5:
		_onboard_shown["move"] = true
		_area_overlay.show_onboarding_hint(
			"[L-STICK] Move  ·  Hold [B] Sprint" if gp else "[WASD] Move  ·  Hold [SHIFT] Sprint",
			135
		)
	elif not _onboard_shown.has("crouch") and p2.distance_to(Vector2(93.0, 108.0)) < 5.5:
		_onboard_shown["crouch"] = true
		_area_overlay.show_onboarding_hint(
			"Press [L3] to Crouch under fallen timber" if gp else "Press [C] to Crouch under fallen timber",
			120
		)
	elif not _onboard_shown.has("roll") and p2.distance_to(Vector2(82.0, 91.0)) < 5.5:
		_onboard_shown["roll"] = true
		_area_overlay.show_onboarding_hint(
			"Press [A] Jump  ·  Tap [B] Roll" if gp else "Press [SPACE] Jump  ·  Tap [CTRL / ALT] Roll",
			120
		)
	elif not _onboard_shown.has("attack") and p2.distance_to(Vector2(76.0, 77.0)) < 6.0:
		_onboard_shown["attack"] = true
		_area_overlay.show_onboarding_hint(
			"Press [R1] Light Attack  ·  [R2] Heavy Attack" if gp else "Press [LMB] Light Attack  ·  [Q] Heavy Attack",
			120
		)


func _apply_great_bridge_storm_wind(delta: float) -> void:
	if not _bridge_unsealed or _chapter_complete_triggered:
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if player == null:
		return
	# Once stepping onto the unsealed Great Bridge (Z < -138), howling Wither Storm winds push back!
	if absf(player.global_position.x - 4.0) < 7.0 and player.global_position.z < -138.0:
		var wind_depth := clampf((-138.0 - player.global_position.z) / 50.0, 0.0, 1.0)
		player.velocity.z += lerpf(1.4, 3.4, wind_depth) * delta * 30.0 * 0.14
		if _world_env and _world_env.environment:
			_world_env.environment.fog_depth_begin = lerpf(14.0, 2.0, wind_depth)
			_world_env.environment.fog_depth_end = lerpf(132.0, 22.0, wind_depth)
		if player.global_position.z <= -184.0:
			_trigger_chapter_1_complete(player)


func _trigger_chapter_1_complete(player: Node3D) -> void:
	if _chapter_complete_triggered:
		return
	_chapter_complete_triggered = true
	if _area_overlay:
		_area_overlay.start_chapter_complete(
			"CHAPTER I COMPLETE",
			"WAKESHORE  ·  THE WITHER STORM CARRIES YOU BEYOND THE BRIDGE"
		)
	if player and player.has_signal("banner_requested"):
		player.banner_requested.emit("CHAPTER I COMPLETE  ·  WAKESHORE", Color(0.56, 0.98, 0.72), 180)


func _update_floating_shards(delta: float) -> void:
	if _floating_shards.is_empty():
		return
	_shard_phase += delta
	for i in range(_floating_shards.size()):
		var shard := _floating_shards[i]
		if shard == null or not is_instance_valid(shard):
			continue
		shard.position.y = _shard_base_ys[i] + sin(_shard_phase * 1.75 + float(i) * 1.15) * 0.22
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
			_flash_duration = _storm_rng.randf_range(0.38, 0.68)
			_next_flash_timer = _storm_rng.randf_range(4.5, 10.5)
			var az := _storm_rng.randf_range(-2.6, 1.8)
			var el := _storm_rng.randf_range(0.22, 0.48)
			var ldir := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()
			sky_mat.set_shader_parameter("lightning_dir", ldir)
		return

	_flash_elapsed += delta
	var t := _flash_elapsed / _flash_duration
	var strength := 0.0
	if t >= 1.0:
		_flash_elapsed = -1.0
	else:
		var pulse_a := exp(-pow((t - 0.14) / 0.09, 2.0))
		var pulse_b := exp(-pow((t - 0.46) / 0.14, 2.0)) * 0.78
		strength = clampf(pulse_a + pulse_b, 0.0, 1.25)

	sky_mat.set_shader_parameter("lightning_strength", strength)
	var indoor_blend := _dungeon_atmosphere.blend_t if (_dungeon_atmosphere != null and is_instance_valid(_dungeon_atmosphere)) else 0.0
	if _sun_light and indoor_blend < 0.95:
		var outdoor_w := 1.0 - indoor_blend
		_sun_light.light_energy = lerpf(0.02, _base_sun_energy + strength * 0.42, outdoor_w)
		_sun_light.light_color = _base_sun_color.lerp(Color(0.36, 1.0, 0.60, 1.0), clampf(strength * 0.52 * outdoor_w, 0.0, 0.6))


# ---------------------------------------------------------------------------
# CRESCENT-BAY WAKESHORE TOPOGRAPHY (Traced from ref_00_wakeshore_macro_map.jpg)
#   - NO Mainland Massif! Ends cleanly at Northern Great Bridge into the storm.
#   - SE Awakening Islet (Regular rounded rocky island — NOT C-shaped!)
#   - Crescent Main Island curving East Arm -> North Triangle -> West Arm -> SW Massif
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
	# SE Awakening Islet: Regular natural oval rocky island (NOT C-shaped!), ~115m x 105m
	var p := Vector2(x, z)
	var rel := Vector2((x - 94.0) / 52.0, (z - 108.0) / 48.0)
	var ang := atan2(rel.y, rel.x)
	var warp := 0.09 * sin(ang * 2.0 + 0.4) + 0.06 * cos(ang * 3.0 - 0.8)
	var m_core := 1.0 - smoothstep(0.62 + warp, 1.06 + warp, rel.length())
	var m_spit := 1.0 - smoothstep(10.0, 22.0, _seg_dist(p, Vector2(84.0, 96.0), Vector2(70.0, 62.0)))
	var m := maxf(m_core, m_spit)
	# Clean ocean strait cut under Suspension Bridge 1 (Z in [30..58])
	var strait_cut := 1.0 - smoothstep(7.0, 14.0, _seg_dist(p, Vector2(70.0, 44.0), Vector2(68.0, 44.0)))
	var north_cut := 1.0 - smoothstep(54.0, 60.0, z)
	return clampf(m * (1.0 - strait_cut) * (1.0 - north_cut), 0.0, 1.0)


static func _main_isle_mask(x: float, z: float) -> float:
	# Main Crescent/Horseshoe Island wrapping around the Central Storm Bay (15, 25):
	#   - East Arm: (68, 26) -> (82, -14) -> (68, -50) -> (44, -70)
	#   - North Triangle & Saddle: (44, -70) -> (4, -126) -> (-44, -74)
	#   - West Arm (Village & Old Shepherd): (-44, -74) -> (-72, -14) -> (-66, 26) + Hidden Church Cove (-28, 14)
	#   - SW Mountain Massif (Abbey & Catacombs): (-88, 62) + (-120, 74)
	var p := Vector2(x, z)
	var m := 0.0
	# East Arm spine
	m = maxf(m, 1.0 - smoothstep(24.0, 44.0, _seg_dist(p, Vector2(74.0, 22.0), Vector2(78.0, -34.0))))
	m = maxf(m, 1.0 - smoothstep(26.0, 48.0, _seg_dist(p, Vector2(78.0, -34.0), Vector2(44.0, -72.0))))
	# North Triangle & Bridgehead Promontory
	m = maxf(m, 1.0 - smoothstep(28.0, 50.0, _seg_dist(p, Vector2(44.0, -72.0), Vector2(4.0, -118.0))))
	m = maxf(m, 1.0 - smoothstep(28.0, 50.0, _seg_dist(p, Vector2(4.0, -118.0), Vector2(-46.0, -74.0))))
	m = maxf(m, 1.0 - smoothstep(14.0, 24.0, p.distance_to(Vector2(4.0, -130.0))))
	# West Arm (Village, Gardens, Old Shepherd, Hidden Church Cove)
	m = maxf(m, 1.0 - smoothstep(32.0, 56.0, _seg_dist(p, Vector2(-46.0, -74.0), Vector2(-74.0, -14.0))))
	m = maxf(m, 1.0 - smoothstep(32.0, 56.0, _seg_dist(p, Vector2(-74.0, -14.0), Vector2(-68.0, 28.0))))
	m = maxf(m, 1.0 - smoothstep(18.0, 34.0, p.distance_to(Vector2(-32.0, 12.0)))) # Hidden Church Cove
	# Massive Southwest Headland (Abbey Hilltop + Subterranean Catacombs + Boss Dome!)
	m = maxf(m, 1.0 - smoothstep(46.0, 74.0, p.distance_to(Vector2(-98.0, 66.0))))
	m = maxf(m, 1.0 - smoothstep(34.0, 56.0, p.distance_to(Vector2(-128.0, 74.0))))
	m = maxf(m, 1.0 - smoothstep(26.0, 46.0, p.distance_to(Vector2(-52.0, 76.0))))

	# Carve open Central Storm Bay centered at (16, 30) & North ocean beyond Great Bridge (-137)
	var bay_cut := 1.0 - smoothstep(32.0, 50.0, Vector2((x - 16.0) / 1.02, (z - 30.0) / 1.12).length())
	var bridge1_strait := smoothstep(28.0, 36.0, z) * smoothstep(30.0, 48.0, x)
	var north_sea := (1.0 - smoothstep(-142.0, -135.0, z))
	var res := clampf(m * (1.0 - bay_cut * 0.94) * (1.0 - bridge1_strait) * (1.0 - north_sea), 0.0, 1.0)
	# Protect Hidden Church coastal cove promontory at (-36, 12) cleanly above sea level!
	var church_prom := 1.0 - smoothstep(14.0, 24.0, p.distance_to(Vector2(-36.0, 12.0)))
	return clampf(maxf(res, church_prom), 0.0, 1.0)


static func get_dungeon_excavation_mask(x: float, z: float) -> float:
	# Excavates terrain cleanly below every subterranean room while keeping Hilltop Abbey (-104, 96) solid at Y=27m!
	var p := Vector2(x, z)
	var d_r1 := _seg_dist(p, Vector2(-121.0, 96.0), Vector2(-130.0, 96.0))
	var d_r2 := _seg_dist(p, Vector2(-124.0, 70.0), Vector2(-154.0, 70.0))
	var d_r3 := _seg_dist(p, Vector2(-124.0, 46.0), Vector2(-142.0, 46.0))
	var d_r4 := _seg_dist(p, Vector2(-116.0, 52.0), Vector2(-96.0, 52.0))
	var d_st := minf(_seg_dist(p, Vector2(-127.0, 88.0), Vector2(-127.0, 78.0)), _seg_dist(p, Vector2(-133.0, 62.0), Vector2(-133.0, 54.0)))
	var d_sc := _seg_dist(p, Vector2(-80.0, 36.0), Vector2(-80.0, 28.0))
	var m_rooms := 1.0 - smoothstep(7.5, 11.8, minf(minf(d_r1, d_r2), minf(minf(d_r3, d_r4), minf(d_st, d_sc))))
	var m_dome := 1.0 - smoothstep(16.5, 21.5, p.distance_to(Vector2(-80.0, 52.0)))
	return maxf(m_rooms, m_dome)


static func get_road_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 999.0
	# Zone A: Awakening Shrine (110, 128) -> Onboarding -> Suspension Bridge 1 (70, 62)
	d = minf(d, _seg_dist(p, Vector2(110.0, 128.0), Vector2(96.0, 112.0)))
	d = minf(d, _seg_dist(p, Vector2(96.0, 112.0), Vector2(84.0, 96.0)))
	d = minf(d, _seg_dist(p, Vector2(84.0, 96.0), Vector2(76.0, 78.0)))
	d = minf(d, _seg_dist(p, Vector2(76.0, 78.0), Vector2(70.0, 62.0)))
	# Zone B East Arm: Bridge 1 Landing (68, 26) -> Forest -> Stone Gateway (44, -70)
	d = minf(d, _seg_dist(p, Vector2(68.0, 26.0), Vector2(78.0, -4.0)))
	d = minf(d, _seg_dist(p, Vector2(78.0, -4.0), Vector2(66.0, -38.0)))
	d = minf(d, _seg_dist(p, Vector2(66.0, -38.0), Vector2(44.0, -70.0)))
	# Northern Triangle Crossroads -> Sealed Great Bridge (4, -132)
	d = minf(d, _seg_dist(p, Vector2(44.0, -70.0), Vector2(24.0, -102.0)))
	d = minf(d, _seg_dist(p, Vector2(24.0, -102.0), Vector2(4.0, -132.0)))
	d = minf(d, _seg_dist(p, Vector2(4.0, -132.0), Vector2(-18.0, -102.0)))
	d = minf(d, _seg_dist(p, Vector2(24.0, -102.0), Vector2(-18.0, -102.0)))
	d = minf(d, _seg_dist(p, Vector2(-18.0, -102.0), Vector2(-44.0, -74.0)))
	# West Arm: Pastoral Village (-64, -14) + Old Shepherd Spur (-86, -12) + Crossroads (-66, 26)
	d = minf(d, _seg_dist(p, Vector2(-44.0, -74.0), Vector2(-62.0, -40.0)))
	d = minf(d, _seg_dist(p, Vector2(-62.0, -40.0), Vector2(-64.0, -14.0)))
	d = minf(d, _seg_dist(p, Vector2(-64.0, -14.0), Vector2(-84.0, -12.0))) # Old Shepherd lane
	d = minf(d, _seg_dist(p, Vector2(-64.0, -14.0), Vector2(-66.0, 26.0)))
	# Faint Side Track off Village toward Hidden Church Cove (-36, 12)
	d = minf(d, _seg_dist(p, Vector2(-64.0, 4.0), Vector2(-48.0, 9.0)) + 1.4)
	d = minf(d, _seg_dist(p, Vector2(-48.0, 9.0), Vector2(-36.0, 12.0)) + 1.4)
	# One-Way Dungeon Shortcut Return Trail (-80, 22) -> (-66, 16)
	d = minf(d, _seg_dist(p, Vector2(-80.0, 22.0), Vector2(-66.0, 16.0)))
	# Zone C Ascent Trail sweeping East/South rim up to Hilltop Abbey Gatehouse (-104, 96)
	d = minf(d, _seg_dist(p, Vector2(-66.0, 26.0), Vector2(-44.0, 52.0)))
	d = minf(d, _seg_dist(p, Vector2(-44.0, 52.0), Vector2(-56.0, 86.0)))
	d = minf(d, _seg_dist(p, Vector2(-56.0, 86.0), Vector2(-104.0, 96.0)))
	return d


static func is_in_cleared_playzone(x: float, z: float, extra_pad: float = 0.0) -> bool:
	var p := Vector2(x, z)
	if get_terrain_height(x, z) < 2.0:
		return true
	if not _excavate_buildings:
		return false
	# Zone A
	if p.distance_to(Vector2(110.0, 128.0)) < (14.5 + extra_pad):
		return true
	if p.distance_to(Vector2(70.0, 62.0)) < (9.5 + extra_pad):
		return true
	# Zone B East Landing, Stone Gateway, North Triangle & Great Bridge
	if p.distance_to(Vector2(68.0, 26.0)) < (9.5 + extra_pad):
		return true
	if p.distance_to(Vector2(44.0, -70.0)) < (10.5 + extra_pad):
		return true
	if p.distance_to(Vector2(4.0, -132.0)) < (14.0 + extra_pad):
		return true
	# Pastoral Village, Barn, Gardens & Old Shepherd House + Basement
	if p.distance_to(Vector2(-64.0, -14.0)) < (18.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-48.0, -22.0)) < (10.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-88.0, -12.0)) < (14.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-54.0, -36.0)) < (8.5 + extra_pad) or p.distance_to(Vector2(-74.0, -32.0)) < (8.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-66.0, 4.0)) < (8.5 + extra_pad):
		return true
	# Hidden Church
	if p.distance_to(Vector2(-36.0, 12.0)) < (11.5 + extra_pad):
		return true
	# Hilltop Abbey Gatehouse & Dungeon Footprint
	if p.distance_to(Vector2(-104.0, 96.0)) < (14.5 + extra_pad):
		return true
	if p.distance_to(Vector2(-80.0, 22.0)) < (9.5 + extra_pad):
		return true
	if get_dungeon_excavation_mask(x, z) > 0.03:
		return true
	return false


static func get_terrain_height(x: float, z: float) -> float:
	var m_a := _starter_islet_mask(x, z)
	var m_b := _main_isle_mask(x, z)
	var land_mask := maxf(m_a, m_b)
	if land_mask <= 0.001:
		return SEABED_Y

	var p := Vector2(x, z)
	var rolling := sin(x * 0.028 + 0.4) * cos(z * 0.026 - 0.3) * 3.2 + sin(x * 0.068 + 1.2) * sin(z * 0.064 - 0.6) * 1.2

	if m_a >= m_b:
		# ZONE A — SE AWAKENING ISLET (Regular coastal island, 14m Altar -> 8.5m Suspension Bridge)
		var se_crest := (1.0 - smoothstep(14.0, 46.0, p.distance_to(Vector2(110.0, 128.0)))) * 9.5
		var land_h := maxf(1.2, 5.2 + rolling * 0.48 + se_crest)

		var f_altar := 1.0 - smoothstep(13.0, 24.0, p.distance_to(Vector2(110.0, 128.0)))
		land_h = lerpf(land_h, 14.0, f_altar)

		var f_s1 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(110.0, 128.0), Vector2(96.0, 112.0)))
		land_h = lerpf(land_h, lerpf(14.0, 12.0, _seg_t(p, Vector2(110.0, 128.0), Vector2(96.0, 112.0))), f_s1)
		var f_s2 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(96.0, 112.0), Vector2(84.0, 96.0)))
		land_h = lerpf(land_h, lerpf(12.0, 10.4, _seg_t(p, Vector2(96.0, 112.0), Vector2(84.0, 96.0))), f_s2)
		var f_s3 := 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(84.0, 96.0), Vector2(76.0, 78.0)))
		land_h = lerpf(land_h, lerpf(10.4, 9.2, _seg_t(p, Vector2(84.0, 96.0), Vector2(76.0, 78.0))), f_s3)
		var f_s4 := 1.0 - smoothstep(5.5, 13.0, _seg_dist(p, Vector2(76.0, 78.0), Vector2(70.0, 62.0)))
		land_h = lerpf(land_h, lerpf(9.2, 8.5, _seg_t(p, Vector2(76.0, 78.0), Vector2(70.0, 62.0))), f_s4)
		var f_br1 := 1.0 - smoothstep(7.0, 14.0, p.distance_to(Vector2(70.0, 62.0)))
		land_h = lerpf(land_h, 8.5, f_br1)

		return lerpf(SEABED_Y, land_h, smoothstep(0.02, 0.50, m_a))

	# MAIN CRESCENT ISLAND: Natural coastal mountains framing outer rim (East, North, West, SW Abbey Peak)
	var east_ridge := smoothstep(82.0, 116.0, x) * 18.0
	var west_ridge := smoothstep(-86.0, -132.0, x) * 20.0
	var sw_abbey_peak := (1.0 - smoothstep(24.0, 72.0, p.distance_to(Vector2(-114.0, 84.0)))) * 26.0
	var north_knoll := (1.0 - smoothstep(10.0, 28.0, p.distance_to(Vector2(6.0, -108.0)))) * 10.5
	var land_h := maxf(1.5, 8.5 + rolling * 0.65 + east_ridge + west_ridge + sw_abbey_peak + north_knoll)

	# 1. East Arm Trail: Bridge 1 Landing (68, 26) 9.0m -> Stone Gateway (44, -70) 15.0m
	land_h = lerpf(land_h, 9.0, 1.0 - smoothstep(7.5, 16.0, p.distance_to(Vector2(68.0, 26.0))))
	land_h = lerpf(land_h, lerpf(9.0, 11.5, _seg_t(p, Vector2(68.0, 26.0), Vector2(78.0, -4.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(68.0, 26.0), Vector2(78.0, -4.0))))
	land_h = lerpf(land_h, lerpf(11.5, 13.5, _seg_t(p, Vector2(78.0, -4.0), Vector2(66.0, -38.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(78.0, -4.0), Vector2(66.0, -38.0))))
	land_h = lerpf(land_h, lerpf(13.5, 15.0, _seg_t(p, Vector2(66.0, -38.0), Vector2(44.0, -70.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(66.0, -38.0), Vector2(44.0, -70.0))))
	land_h = lerpf(land_h, 15.0, 1.0 - smoothstep(7.5, 15.0, p.distance_to(Vector2(44.0, -70.0))))

	# 2. North Triangle Crossroads & Great Bridge Promontory (Y=16.0m)
	land_h = lerpf(land_h, lerpf(15.0, 16.0, _seg_t(p, Vector2(44.0, -70.0), Vector2(24.0, -102.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(44.0, -70.0), Vector2(24.0, -102.0))))
	land_h = lerpf(land_h, 16.0, 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(24.0, -102.0), Vector2(4.0, -132.0))))
	land_h = lerpf(land_h, lerpf(16.0, 15.5, _seg_t(p, Vector2(4.0, -132.0), Vector2(-18.0, -102.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(4.0, -132.0), Vector2(-18.0, -102.0))))
	land_h = lerpf(land_h, lerpf(16.0, 15.5, _seg_t(p, Vector2(24.0, -102.0), Vector2(-18.0, -102.0))), 1.0 - smoothstep(5.0, 12.0, _seg_dist(p, Vector2(24.0, -102.0), Vector2(-18.0, -102.0))))
	land_h = lerpf(land_h, 16.0, 1.0 - smoothstep(10.0, 18.0, p.distance_to(Vector2(4.0, -132.0))))

	# 3. West Arm -> Pastoral Village (Y=11.5m) & Old Shepherd's Garden Terrace (Y=13.0m)
	land_h = lerpf(land_h, lerpf(15.5, 13.5, _seg_t(p, Vector2(-18.0, -102.0), Vector2(-44.0, -74.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-18.0, -102.0), Vector2(-44.0, -74.0))))
	land_h = lerpf(land_h, lerpf(13.5, 12.0, _seg_t(p, Vector2(-44.0, -74.0), Vector2(-62.0, -40.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-44.0, -74.0), Vector2(-62.0, -40.0))))
	land_h = lerpf(land_h, lerpf(12.0, 11.5, _seg_t(p, Vector2(-62.0, -40.0), Vector2(-64.0, -14.0))), 1.0 - smoothstep(6.0, 16.0, _seg_dist(p, Vector2(-62.0, -40.0), Vector2(-64.0, -14.0))))
	land_h = lerpf(land_h, 11.5, 1.0 - smoothstep(16.0, 28.0, p.distance_to(Vector2(-60.0, -16.0))))
	land_h = lerpf(land_h, 11.5, 1.0 - smoothstep(9.0, 18.0, p.distance_to(Vector2(-66.0, 4.0))))
	land_h = lerpf(land_h, 13.0, 1.0 - smoothstep(11.0, 22.0, p.distance_to(Vector2(-88.0, -12.0))))
	if _excavate_buildings:
		# Excavate Old Shepherd's Secret Underground Basement cleanly beneath rear cellar (-93.0, -11.4) -> leaves (-88, -12) solid 13.0m!
		var b_mask := 1.0 - smoothstep(2.4, 3.9, p.distance_to(Vector2(-93.0, -11.4)))
		land_h = lerpf(land_h, 8.2, b_mask)

	# 4. Off-Path Hidden Church Cove (-36, 12) at Y=9.0m
	land_h = lerpf(land_h, lerpf(11.5, 9.0, _seg_t(p, Vector2(-64.0, 4.0), Vector2(-36.0, 12.0))), 1.0 - smoothstep(4.5, 12.0, _seg_dist(p, Vector2(-64.0, 4.0), Vector2(-36.0, 12.0))))
	land_h = lerpf(land_h, 9.0, 1.0 - smoothstep(10.0, 19.0, p.distance_to(Vector2(-36.0, 12.0))))

	# 5. Village Crossroads -> Dungeon Shortcut Mouth (-80, 22, Y=12.0m) & SW Ascent Road -> Hilltop Abbey (-104, 96, Y=27.0m)
	land_h = lerpf(land_h, 12.0, 1.0 - smoothstep(6.0, 14.0, _seg_dist(p, Vector2(-66.0, 4.0), Vector2(-66.0, 26.0))))
	land_h = lerpf(land_h, 12.0, 1.0 - smoothstep(6.5, 14.0, _seg_dist(p, Vector2(-80.0, 22.0), Vector2(-66.0, 16.0))))
	land_h = lerpf(land_h, lerpf(12.0, 16.0, _seg_t(p, Vector2(-66.0, 26.0), Vector2(-44.0, 52.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-66.0, 26.0), Vector2(-44.0, 52.0))))
	land_h = lerpf(land_h, lerpf(16.0, 22.0, _seg_t(p, Vector2(-44.0, 52.0), Vector2(-56.0, 86.0))), 1.0 - smoothstep(5.5, 14.0, _seg_dist(p, Vector2(-44.0, 52.0), Vector2(-56.0, 86.0))))
	land_h = lerpf(land_h, lerpf(22.0, 27.0, _seg_t(p, Vector2(-56.0, 86.0), Vector2(-104.0, 96.0))), 1.0 - smoothstep(6.0, 15.0, _seg_dist(p, Vector2(-56.0, 86.0), Vector2(-104.0, 96.0))))
	land_h = lerpf(land_h, 27.0, 1.0 - smoothstep(10.0, 19.0, p.distance_to(Vector2(-104.0, 96.0))))

	if _excavate_buildings:
		# 6. Subterranean Catacombs / Quarry / Boss Dome Excavation (clears terrain cleanly beneath Y=12m floors!)
		var d_mask := get_dungeon_excavation_mask(x, z)
		if d_mask > 0.001:
			var target_ex := 10.6
			if z > 84.0:
				target_ex = 20.8
			elif z > 60.0 and x < -118.0:
				target_ex = 16.8
			elif x < -118.0:
				target_ex = 12.8
			land_h = lerpf(land_h, target_ex, d_mask)

	return lerpf(SEABED_Y, land_h, smoothstep(0.02, 0.46, m_b))


static func get_terrain_slope_y(x: float, z: float) -> float:
	var eps := 2.0
	var hx := get_terrain_height(x + eps, z) - get_terrain_height(x - eps, z)
	var hz := get_terrain_height(x, z + eps) - get_terrain_height(x, z - eps)
	return Vector3(-hx, 2.0 * eps, -hz).normalized().y


# ---------------------------------------------------------------------------
# MASTER WORLD BUILDER
# ---------------------------------------------------------------------------

func _rebuild_world() -> void:
	_excavate_buildings = not landscape_only
	_floating_shards.clear()
	_shard_base_ys.clear()
	_boss_shortcut_gate = null
	_boss_fog_gate = null
	_bridge_chains = null
	_bridge_key_beacon = null
	_bridge_storm_wall = null
	_keeper_npc = null
	_keeper_loot_bundle = null
	_dungeon_atmosphere = null
	_church_ambush_parent = null
	_boss_shortcut_open = false
	_boss_defeated_handled = false
	_chapter_complete_triggered = false
	_church_ambush_triggered = false
	_bridge_unsealed = false
	_keeper_vanished = false
	_conjure_book_given = false
	_conjure_light_learned = false
	_conjure_light_practiced = false
	_onboard_shown.clear()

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
	var mats := _create_palette_materials()

	_build_terrain_fast(container)
	_build_sea_water_and_storm_spires(container, rng, mats)
	if not landscape_only:
		_build_zone_a_awakening_islet(container, rng, mats)
		_build_bridge_1_rope_suspension(container, mats)
		_build_zone_b_east_arm_and_gateway(container, rng, mats)
		_build_zone_b_pastoral_village_and_shepherd(container, rng, mats)
		_build_zone_b_hidden_church(container, rng, mats)
		_build_zone_c_hilltop_abbey_and_catacombs(container, rng, mats)
		_build_zone_d_northern_great_bridge(container, mats)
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
	shard_emerald_mat.albedo_color = Color(0.32, 0.98, 0.62)

	var shard_gold_mat := StandardMaterial3D.new()
	shard_gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_gold_mat.albedo_color = Color(0.96, 0.86, 0.42)

	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mirror_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mirror_mat.albedo_color = Color(0.62, 0.70, 0.72)

	return {
		"stone_light": PsxTexturePalette.make_psx_material(Color(1.52, 1.48, 1.38), "psx_cracked_ashlar", 0.36),
		"stone_dark": PsxTexturePalette.make_psx_material(Color(1.12, 1.18, 1.18), "psx_slate_bricks", 0.36),
		"stone_moss": PsxTexturePalette.make_psx_material(Color(1.26, 1.34, 1.22), "psx_mossy_teal_bricks", 0.38),
		"cliff_rock": PsxTexturePalette.make_psx_material(Color(0.76, 0.82, 0.82), "bedrock", 0.28),
		"granite_pale": PsxTexturePalette.make_psx_material(Color(0.96, 1.00, 0.96), "bedrock", 0.34),
		"cobble": PsxTexturePalette.make_psx_material(Color(1.42, 1.38, 1.26), "psx_mossy_cobble", 0.52),
		"flagstone": PsxTexturePalette.make_psx_material(Color(1.16, 1.20, 1.10), "psx_mossy_flagstone", 0.48),
		"stair_stone": PsxTexturePalette.make_psx_stair_material(Color(0.92, 0.95, 0.88), "psx_stair_stone"),
		"stair_dungeon": PsxTexturePalette.make_psx_stair_material(Color(1.30, 1.36, 1.36), "psx_stair_bricks"),
		"dungeon_wall": PsxTexturePalette.make_psx_material(Color(1.04, 1.10, 1.12), "psx_slate_bricks", 0.38),
		"dungeon_floor": PsxTexturePalette.make_psx_material(Color(1.18, 1.20, 1.14), "psx_mossy_cobble", 0.46),
		"wood_dark": PsxTexturePalette.make_psx_material(Color(1.02, 0.94, 0.82), "psx_dirty_wood", 0.58),
		"wood_planks": PsxTexturePalette.make_psx_material(Color(1.10, 1.00, 0.88), "psx_medieval_planks", 0.54),
		"wood_bark": PsxTexturePalette.make_psx_uv_material(Color(0.96, 0.88, 0.78), "wood", Vector2(1.2, 1.8)),
		"wood_dungeon": PsxTexturePalette.make_psx_material(Color(1.12, 1.02, 0.92), "psx_dark_planks", 0.56),
		"thatch": PsxTexturePalette.make_psx_material(Color(0.98, 0.86, 0.54), "dirt", 0.52),
		"rope": PsxTexturePalette.make_psx_material(Color(0.84, 0.74, 0.54), "sand", 0.60),
		"plaster": PsxTexturePalette.make_psx_material(Color(1.12, 1.08, 0.96), "psx_cracked_plaster", 0.45),
		"plaster_weathered": PsxTexturePalette.make_psx_material(Color(0.88, 0.86, 0.78), "psx_cracked_plaster", 0.48),
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.68, 0.74, 0.76), "roof", 0.52),
		"garden_soil": PsxTexturePalette.make_psx_material(Color(0.62, 0.52, 0.40), "dirt", 0.52),
		"iron": PsxTexturePalette.make_psx_material(Color(1.32, 1.38, 1.42), "psx_riveted_iron", 0.58),
		"iron_door": PsxTexturePalette.make_psx_prop_material(Color(1.42, 1.44, 1.46), "psx_iron_door"),
		"gate_portcullis": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "gate_portcullis"),
		"crate": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "crate_medieval"),
		"barrel": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "barrel_medieval"),
		"mirror": mirror_mat,
		"ember": ember_mat,
		"shard_emerald": shard_emerald_mat,
		"shard_gold": shard_gold_mat,
	}


# ---------------------------------------------------------------------------
# FAST PACKED-ARRAY FACETED PSX TERRAIN (420m x 420m @ 3.0m Resolution)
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
			heights[row_off + gx] = get_terrain_height(terrain_min_x + float(gx) * cell_size, wz)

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
			v_normals[row_off + gx] = n
			v_colors[row_off + gx] = _sample_terrain_layers(Vector3(wx, h_c, wz), n, avg_nb - h_c)

	var vert_count := cols_x * cols_z * 6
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
			verts[vi] = Vector3(x0, heights[i00], z0); normals[vi] = v_normals[i00]; colors[vi] = v_colors[i00]
			verts[vi + 1] = Vector3(x1, heights[i10], z0); normals[vi + 1] = v_normals[i10]; colors[vi + 1] = v_colors[i10]
			verts[vi + 2] = Vector3(x1, heights[i11], z1); normals[vi + 2] = v_normals[i11]; colors[vi + 2] = v_colors[i11]
			verts[vi + 3] = Vector3(x0, heights[i00], z0); normals[vi + 3] = v_normals[i00]; colors[vi + 3] = v_colors[i00]
			verts[vi + 4] = Vector3(x1, heights[i11], z1); normals[vi + 4] = v_normals[i11]; colors[vi + 4] = v_colors[i11]
			verts[vi + 5] = Vector3(x0, heights[i01], z1); normals[vi + 5] = v_normals[i01]; colors[vi + 5] = v_colors[i01]
			vi += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Unmistakable pale sandy human footpath (Layer R: "sand") contrasting cleanly against deep mossy grass & slate rock!
	mesh.surface_set_material(0, PsxTexturePalette.make_terrain_splat_material(
		"grass",
		"sand",
		"bedrock",
		Color(0.56, 0.68, 0.48),
		Color(1.08, 0.98, 0.80),
		Color(0.68, 0.74, 0.74),
		"psx_mossy_cobble",
		Color(1.42, 1.38, 1.26),
		0.46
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

	var flat_enough := smoothstep(0.75, 0.92, normal.y)
	var above_shore := smoothstep(0.6, 2.8, pos.y)
	var below_peak := 1.0 - smoothstep(26.0, 38.0, pos.y)
	var grass_w := clampf(flat_enough * above_shore * below_peak, 0.0, 1.0)

	# Bright unmistakable sandy human footpath (ref_03!) + village yard earth
	var road_sand := (1.0 - smoothstep(2.4, 5.2, road_d)) if show_dirt_trails else 0.0
	var village_sand := 0.0 if landscape_only else (1.0 - smoothstep(10.0, 20.0, p.distance_to(Vector2(-62.0, -14.0)))) * 0.58
	var beach_sand := (1.0 - smoothstep(0.0, 2.2, absf(pos.y - 0.8))) * smoothstep(0.80, 0.94, normal.y) * 0.85
	var dirt_w := clampf(maxf(maxf(road_sand, village_sand), beach_sand), 0.0, 1.0)

	# Stone cobble ONLY at major stone ruins (omitted in pure landscape_only mode!)
	var pave_w := 0.0
	if not landscape_only:
		pave_w = maxf(pave_w, (1.0 - smoothstep(5.5, 11.0, p.distance_to(Vector2(110.0, 128.0)))) * 0.85)
		pave_w = maxf(pave_w, (1.0 - smoothstep(5.5, 10.5, p.distance_to(Vector2(44.0, -70.0)))) * 0.80)
		pave_w = maxf(pave_w, (1.0 - smoothstep(7.0, 13.0, p.distance_to(Vector2(4.0, -132.0)))) * 0.88)
		pave_w = maxf(pave_w, (1.0 - smoothstep(7.5, 15.0, p.distance_to(Vector2(-104.0, 96.0)))) * 0.88)

	var ao := clampf(1.0 - concavity * 0.14, 0.58, 1.05)
	ao *= lerpf(1.0, 0.68, 1.0 - smoothstep(-0.8, 1.9, pos.y))
	return Color(dirt_w, grass_w, ao, pave_w)


# ---------------------------------------------------------------------------
# SEA WATER, CENTRAL BAY SEA-TOWER, SWALLOWED-ISLAND SPIRES & HEAVY STORM MIST
# ---------------------------------------------------------------------------

func _build_sea_water_and_storm_spires(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "StormSeaAndSpires"
	parent.add_child(root)

	var sea_mat := StandardMaterial3D.new()
	sea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sea_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sea_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea_mat.albedo_color = Color(0.09, 0.19, 0.19, 0.90)
	sea_mat.roughness = 1.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(1400.0, 1400.0)
	plane.subdivide_width = 20
	plane.subdivide_depth = 20
	var water_mi := MeshInstance3D.new()
	water_mi.name = "SeaSurface"
	water_mi.mesh = plane
	water_mi.material_override = sea_mat
	water_mi.position = Vector3(0.0, SEA_LEVEL_Y, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)

	# Central Storm Bay Natural Rock Islet (+ Lonely Ruined Watch-Pillar when buildings enabled!)
	var lh := Node3D.new()
	lh.name = "CentralBayRockyIslet" if landscape_only else "CentralBayRuinedTower"
	lh.position = Vector3(12.0, SEA_LEVEL_Y, 16.0)
	root.add_child(lh)
	_add_static_cylinder(lh, Vector3(0.0, 1.5, 0.0), 5.0, 7.2, 12.0, 7, mats["cliff_rock"])
	if not landscape_only:
		_add_static_cylinder(lh, Vector3(0.0, 14.5, 0.0), 2.1, 2.7, 16.0, 7, mats["stone_dark"])
		_add_mesh_box(lh, Vector3(0.0, 23.0, 0.0), Vector3(1.2, 2.2, 1.2), mats["shard_emerald"])

	# Swallowed-Island Jagged Spires & Natural Sea Arches (ref_07, ref_08) surrounding Wakeshore!
	var spires := [
		{"p": Vector3(26.0, 0.0, 56.0), "r": 5.5, "h": 22.0, "tilt": Vector3(0.08, 0.5, -0.14)},
		{"p": Vector3(-6.0, 0.0, 74.0), "r": 7.0, "h": 28.0, "tilt": Vector3(-0.06, 1.2, 0.12)},
		{"p": Vector3(44.0, 0.0, 44.0), "r": 4.8, "h": 18.0, "tilt": Vector3(0.05, 0.2, 0.10)},
		{"p": Vector3(-174.0, 0.0, 32.0), "r": 11.0, "h": 54.0, "tilt": Vector3(0.10, 0.3, 0.16)},
		{"p": Vector3(-164.0, 0.0, -78.0), "r": 12.0, "h": 48.0, "tilt": Vector3(-0.08, 1.1, 0.12)},
		{"p": Vector3(162.0, 0.0, 38.0), "r": 10.5, "h": 44.0, "tilt": Vector3(0.06, -0.5, -0.12)},
		{"p": Vector3(148.0, 0.0, -76.0), "r": 11.5, "h": 52.0, "tilt": Vector3(-0.07, 0.8, 0.14)},
		{"p": Vector3(-56.0, 0.0, -188.0), "r": 12.5, "h": 56.0, "tilt": Vector3(0.06, 0.9, -0.11)},
		{"p": Vector3(68.0, 0.0, -194.0), "r": 13.0, "h": 58.0, "tilt": Vector3(-0.05, -0.7, 0.10)},
		{"p": Vector3(164.0, 0.0, 152.0), "r": 11.0, "h": 40.0, "tilt": Vector3(0.04, 1.5, -0.12)},
	]
	for sp in spires:
		var st := Node3D.new()
		st.position = sp["p"] + Vector3(0.0, -8.0, 0.0)
		st.rotation = sp["tilt"]
		root.add_child(st)
		var r: float = float(sp["r"])
		var h: float = float(sp["h"])
		_add_static_cylinder(st, Vector3(0.0, h * 0.5, 0.0), r * 0.16, r, h + 10.0, 6, mats["cliff_rock"])
		_add_static_cylinder(st, Vector3(r * 0.58, h * 0.25, r * 0.22), r * 0.22, r * 0.62, h * 0.58 + 8.0, 5, mats["cliff_rock"])

	# Natural Coastal Sea Arch framing the southern approach of the Central Bay (ref_07)
	var arch := Node3D.new()
	arch.position = Vector3(14.0, SEA_LEVEL_Y, 108.0)
	arch.rotation.y = deg_to_rad(18.0)
	root.add_child(arch)
	_add_static_box(arch, Vector3(-9.0, 14.0, 0.0), Vector3(7.0, 36.0, 8.5), mats["cliff_rock"], Vector3(0.04, 0.0, -0.10))
	_add_static_box(arch, Vector3(9.0, 11.0, 0.0), Vector3(6.5, 30.0, 8.0), mats["cliff_rock"], Vector3(-0.03, 0.0, 0.12))
	_add_static_box(arch, Vector3(-1.0, 26.0, 0.0), Vector3(22.0, 6.8, 8.0), mats["cliff_rock"], Vector3(0.0, 0.0, -0.14))

	# Dense island-wide low-lying PSX Storm Mist Ribbons across bay, forest, village & bridge
	if show_fog_and_mist:
		for mp in [
			Vector3(12.0, 3.0, 26.0), Vector3(68.0, 3.5, 44.0), Vector3(68.0, 11.5, -14.0),
			Vector3(44.0, 16.5, -70.0), Vector3(4.0, 17.5, -158.0), Vector3(-62.0, 13.0, -14.0),
			Vector3(-28.0, 10.5, 14.0), Vector3(-86.0, 14.5, 18.0), Vector3(-104.0, 29.0, 96.0),
		]:
			var mist := PsxMistCard.new()
			mist.mist_color = Color(0.28, 0.36, 0.32, 1.0)
			mist.mist_alpha = 0.28
			mist.card_size = Vector2(44.0, 8.5)
			mist.layer_count = 3
			mist.drift_speed = 0.011
			mist.position = mp
			root.add_child(mist)


# ---------------------------------------------------------------------------
# ZONE A — SE AWAKENING ISLET: INDOOR ALTAR, STICK ON GROUND & BASIC ONBOARDING
# ---------------------------------------------------------------------------

func _build_zone_a_awakening_islet(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneA_AwakeningIslet"
	parent.add_child(zone)

	# 1. INDOOR STONE AWAKENING SHRINE at (110, 14.0, 128), doorway opening NW toward Central Storm Bay!
	var shrine_room := Node3D.new()
	shrine_room.name = "IndoorAwakeningShrine"
	shrine_room.position = Vector3(110.0, 14.0, 128.0)
	shrine_room.rotation.y = deg_to_rad(-135.0) # Local +Z faces NW (-0.707, 0, -0.707) across the bay!
	zone.add_child(shrine_room)

	_add_static_box(shrine_room, Vector3(0.0, -0.30, 0.0), Vector3(10.8, 0.70, 10.8), mats["flagstone"])
	_add_static_box(shrine_room, Vector3(0.0, 5.2, 0.0), Vector3(11.0, 0.85, 11.0), mats["stone_dark"])
	# Back (-Z), Left (-X), Right (+X) solid weathered stone walls
	_add_static_box(shrine_room, Vector3(0.0, 2.5, -5.0), Vector3(10.4, 5.2, 0.85), mats["stone_dark"])
	_add_static_box(shrine_room, Vector3(-5.0, 2.5, 0.0), Vector3(0.85, 5.2, 10.4), mats["stone_dark"])
	_add_static_box(shrine_room, Vector3(5.0, 2.5, 0.0), Vector3(0.85, 5.2, 10.4), mats["stone_dark"])
	# Front wall (+Z = +5.0) with wide open dramatic doorway frame (X in [-1.8..+1.8])
	_add_static_box(shrine_room, Vector3(-3.5, 2.5, 5.0), Vector3(3.4, 5.2, 0.85), mats["stone_light"])
	_add_static_box(shrine_room, Vector3(3.5, 2.5, 5.0), Vector3(3.4, 5.2, 0.85), mats["stone_light"])
	_add_static_box(shrine_room, Vector3(0.0, 4.35, 5.0), Vector3(3.8, 1.5, 0.90), mats["stone_light"])
	# Central Awakening Stone Altar Slab & Floating Emerald Withershard behind spawn
	_add_static_box(shrine_room, Vector3(0.0, 0.52, -2.6), Vector3(2.8, 1.04, 1.4), mats["stone_light"])
	var core_shard := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03; cm.bottom_radius = 0.24; cm.height = 1.1; cm.radial_segments = 5
	core_shard.mesh = cm
	core_shard.material_override = mats["shard_emerald"]
	core_shard.position = Vector3(0.0, 1.85, -2.6)
	core_shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shrine_room.add_child(core_shard)
	_floating_shards.append(core_shard)
	_shard_base_ys.append(core_shard.position.y)

	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(0.0, 2.4, -1.8)
	altar_light.light_color = Color(0.36, 1.0, 0.66)
	altar_light.light_energy = 2.4
	altar_light.omni_range = 10.5
	altar_light.shadow_enabled = false
	shrine_room.add_child(altar_light)

	# 2. SHRINE #1 — Awakening Threshold Soul Shrine right outside the doorway!
	var shrine1 := SOUL_SHRINE_SCENE.instantiate()
	shrine1.name = "Shrine1_AwakeningIslet"
	shrine1.position = Vector3(100.0, get_terrain_height(100.0, 122.0), 122.0)
	shrine1.rotation.y = deg_to_rad(-135.0)
	zone.add_child(shrine1)

	# 3. GROUNDED STARTER STICK lying naturally flat on the dirt path right outside the doorway!
	_spawn_weapon_pickup(
		zone,
		"StarterDriftwoodStick",
		"starter_stick",
		"Weathered Driftwood Stick",
		Vector3(104.5, get_terrain_height(104.5, 121.0), 121.0)
	)

	# 4. NATURAL ONBOARDING OBSTACLES along the winding sandy path (Crouch -> Roll/Jump -> First Hound!)
	# Fallen storm-toppled oak trunk forming a 1.48m crouch arch right across the trail at (90, 104)
	var fy := get_terrain_height(90.0, 104.0)
	var crouch_log := Node3D.new()
	crouch_log.name = "OnboardingCrouchFallenTree"
	crouch_log.position = Vector3(90.0, fy, 104.0)
	crouch_log.rotation.y = deg_to_rad(-40.0)
	zone.add_child(crouch_log)
	_add_static_box(crouch_log, Vector3(-3.0, 1.3, 0.0), Vector3(1.8, 2.8, 2.0), mats["cliff_rock"])
	_add_static_box(crouch_log, Vector3(3.0, 1.3, 0.0), Vector3(1.8, 2.8, 2.0), mats["cliff_rock"])
	_add_static_box(crouch_log, Vector3(0.0, 1.92, 0.0), Vector3(7.6, 0.88, 1.15), mats["wood_bark"]) # 1.48m underside!

	# Low collapsed dry-stone pasture wall for Jump / Roll onboarding at (80, 88)
	var wy := get_terrain_height(80.0, 88.0)
	_add_static_box(zone, Vector3(80.0, wy + 0.36, 88.0), Vector3(6.2, 0.72, 0.75), mats["stone_moss"], Vector3(0.0, deg_to_rad(-32.0), 0.0))

	if not Engine.is_editor_hint():
		# First Feral Wither Hound guarding the approach to Suspension Bridge 1
		_spawn_wither_hound(zone, "StormwakeHound_1", Vector3(74.0, get_terrain_height(74.0, 74.0) + 0.1, 74.0), deg_to_rad(145.0), 58.0, 9.0)
		_spawn_clutter_pickup(zone, "IsletClutter_Herbs", "Dried Meadow Herbs", "dry_herb_bundle", Vector3(97.5, get_terrain_height(97.5, 114.0), 114.0))
		_spawn_clutter_pickup(zone, "IsletClutter_Coins", "Old Coin Pouch", "tarnished_coin_pouch", Vector3(84.5, get_terrain_height(84.5, 98.5), 98.5))


# ---------------------------------------------------------------------------
# BRIDGE 1 — RICKETY WOODEN & ROPE SUSPENSION BRIDGE (62 -> 26, looks half-rotted!)
# ---------------------------------------------------------------------------

func _build_bridge_1_rope_suspension(parent: Node3D, mats: Dictionary) -> void:
	var br := Node3D.new()
	br.name = "Bridge1_RicketyRopeSuspension"
	parent.add_child(br)

	var p_a := Vector3(70.0, 8.5, 62.0)
	var p_b := Vector3(68.0, 9.0, 26.0)
	var delta := p_b - p_a
	var span_len := Vector2(delta.x, delta.z).length()
	var yaw := atan2(delta.x, delta.z)
	var width := 3.4

	# Smooth snag-free invisible ramp collider so player crosses sagging planks cleanly without snagging!
	var col_body := StaticBody3D.new()
	col_body.name = "SuspensionWalkCollider"
	col_body.position = (p_a + p_b) * 0.5 + Vector3(0.0, -0.35, 0.0)
	col_body.rotation.y = yaw
	br.add_child(col_body)
	var deck_col := CollisionShape3D.new()
	var deck_box := BoxShape3D.new()
	deck_box.size = Vector3(width, 0.28, span_len + 2.2)
	deck_col.shape = deck_box
	col_body.add_child(deck_col)
	# Invisible thin rope handrails preventing accidental roll-off while feeling rickety
	for sx: float in [-width * 0.52, width * 0.52]:
		var rc := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(0.18, 1.35, span_len + 1.5)
		rc.shape = rb
		rc.position = Vector3(sx, 0.72, 0.0)
		col_body.add_child(rc)

	# Heavy weathered timber A-frame anchor posts at both cliffs
	for end_p: Vector3 in [p_a, p_b]:
		for side: float in [-width * 0.56, width * 0.56]:
			var off := Vector3(cos(yaw) * side, 0.0, -sin(yaw) * side)
			_add_static_cylinder(br, end_p + off + Vector3(0.0, 1.4, 0.0), 0.20, 0.26, 4.4, 6, mats["wood_bark"])

	# Sagging weathered wooden planks (slightly crooked/worn + nailed iron heads!) + hanging rope cables
	var plank_count := 38
	var prev_left := p_a + Vector3(-cos(yaw) * width * 0.54, 1.6, sin(yaw) * width * 0.54)
	var prev_right := p_a + Vector3(cos(yaw) * width * 0.54, 1.6, -sin(yaw) * width * 0.54)
	for i in range(plank_count):
		var t := (float(i) + 0.5) / float(plank_count)
		var sag := sin(t * PI) * 0.62
		var c := p_a.lerp(p_b, t) + Vector3(0.0, -sag, 0.0)
		# Skip 2 narrow visual gaps (still safely walkable over collider) + crooked angles for dilapidated look!
		if i != 12 and i != 27:
			var crooked_yaw := yaw + sin(float(i) * 2.3) * 0.08
			var tilt_z := cos(float(i) * 3.1) * 0.04
			_add_mesh_box(br, c + Vector3(0.0, -0.06, 0.0), Vector3(width * 0.96, 0.12, 0.68), mats["wood_planks"] if i % 3 != 0 else mats["wood_dark"], Vector3(0.0, crooked_yaw, tilt_z))
			# Iron nail heads on plank edges
			for ns: float in [-width * 0.40, width * 0.40]:
				var noff := Vector3(cos(yaw) * ns, 0.01, -sin(yaw) * ns)
				_add_mesh_box(br, c + noff, Vector3(0.08, 0.05, 0.08), mats["iron"])

		# Catenary sagging handrail ropes & vertical rope suspenders
		var rope_h := 1.18 + (1.0 - sin(t * PI)) * 0.42
		var cur_left := c + Vector3(-cos(yaw) * width * 0.54, rope_h, sin(yaw) * width * 0.54)
		var cur_right := c + Vector3(cos(yaw) * width * 0.54, rope_h, -sin(yaw) * width * 0.54)
		_add_rope_segment(br, prev_left, cur_left, 0.07, mats["rope"])
		_add_rope_segment(br, prev_right, cur_right, 0.07, mats["rope"])
		if i % 4 == 0:
			_add_rope_segment(br, c + Vector3(-cos(yaw) * width * 0.52, 0.0, sin(yaw) * width * 0.52), cur_left, 0.05, mats["rope"])
			_add_rope_segment(br, c + Vector3(cos(yaw) * width * 0.52, 0.0, -sin(yaw) * width * 0.52), cur_right, 0.05, mats["rope"])
		prev_left = cur_left
		prev_right = cur_right


func _add_rope_segment(parent: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 0.02:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(thick, thick, length)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if absf(delta.normalized().dot(Vector3.UP)) < 0.99:
		mi.look_at(b, Vector3.UP)


# ---------------------------------------------------------------------------
# ZONE B PART 1 — EAST ARM UNTAMED FOREST & WEATHERED STONE GATEWAY (44, -70)
# ---------------------------------------------------------------------------

func _build_zone_b_east_arm_and_gateway(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneB_EastArmForestAndGateway"
	parent.add_child(zone)

	# Weathered Stone Gateway cutting across the NE saddle at (44, 15.0, -70) (ref_00_wakeshore_macro_map.jpg!)
	var gw := Node3D.new()
	gw.name = "EastSaddleStoneGateway"
	gw.position = Vector3(44.0, get_terrain_height(44.0, -70.0), -70.0)
	gw.rotation.y = deg_to_rad(-34.0)
	zone.add_child(gw)
	_add_static_box(gw, Vector3(-4.2, 3.8, 0.0), Vector3(3.0, 9.6, 3.2), mats["stone_dark"])
	_add_static_box(gw, Vector3(4.2, 3.8, 0.0), Vector3(3.0, 9.6, 3.2), mats["stone_dark"])
	_add_static_box(gw, Vector3(0.0, 6.2, 0.0), Vector3(6.4, 2.2, 3.0), mats["stone_light"])
	# Flanking crumbling curtain walls extending into the surrounding cliff & forest
	_add_static_box(gw, Vector3(-11.0, 2.4, 0.0), Vector3(11.0, 5.4, 1.8), mats["stone_moss"])
	_add_static_box(gw, Vector3(11.0, 2.4, 0.0), Vector3(11.0, 5.4, 1.8), mats["stone_moss"])
	# Extinguished dead iron lanterns & abandoned cart beside the gateway
	_add_crates_and_barrels(gw, Vector3(-3.0, 0.0, 2.6), mats, rng)
	_add_broken_cart(zone, Vector3(71.0, get_terrain_height(71.0, 4.0), 4.0), 0.42, mats)
	_add_extinguished_lantern_post(zone, Vector3(64.0, get_terrain_height(64.0, -34.0), -34.0), mats)

	if not Engine.is_editor_hint():
		_spawn_wither_hound(zone, "ForestHound_1", Vector3(74.0, get_terrain_height(74.0, -14.0) + 0.1, -14.0), deg_to_rad(170.0), 65.0, 10.0)
		_spawn_wraith(zone, "GatewayWraith_1", Vector3(48.0, get_terrain_height(48.0, -64.0) + 0.1, -64.0), deg_to_rad(140.0), 82.0, 14.0)
		_spawn_wither_hound(zone, "TriangleHound_1", Vector3(-12.0, get_terrain_height(-12.0, -104.0) + 0.1, -104.0), deg_to_rad(65.0), 68.0, 11.0)
		_spawn_clutter_pickup(zone, "EastForest_Leather", "Withered Leather", "wither_leather", Vector3(72.5, get_terrain_height(72.5, 5.5), 5.5))
		_spawn_clutter_pickup(zone, "EastForest_Urn", "Cracked Clay Urn", "cracked_urn_shard", Vector3(40.5, get_terrain_height(40.5, -67.0), -67.0))


# ---------------------------------------------------------------------------
# ZONE B PART 2 — ABANDONED PASTORAL VILLAGE, BARN & OLD SHEPHERD + BASEMENT
#   - 100% enterable buildings, humble medieval interiors (ZERO bookshelves!)
#   - Old Shepherd on LEFT (West) of main road with wide garden + Secret Basement (Wither Lantern!)
# ---------------------------------------------------------------------------

func _build_zone_b_pastoral_village_and_shepherd(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneB_PastoralVillageAndShepherd"
	parent.add_child(zone)

	# 1. 3 ENTERABLE COLLAPSED THATCHED-ROOF HOUSES (open non-interactable doors, leaky roofs, ZERO bookshelves!)
	_build_enterable_thatched_house(zone, "AbandonedHut_1", Vector3(-50.0, get_terrain_height(-50.0, -6.0), -6.0), deg_to_rad(-115.0), true, mats, rng)
	_build_enterable_thatched_house(zone, "AbandonedHut_2", Vector3(-54.0, get_terrain_height(-54.0, -36.0), -36.0), deg_to_rad(-155.0), true, mats, rng)
	_build_enterable_thatched_house(zone, "AbandonedHut_3", Vector3(-74.0, get_terrain_height(-74.0, -32.0), -32.0), deg_to_rad(42.0), true, mats, rng)

	# 2. 1 LARGE ENTERABLE WOODEN BARN + FENCED ANIMAL PEN at (-48, 11.5, -22)
	_build_enterable_barn(zone, Vector3(-48.0, get_terrain_height(-48.0, -22.0), -22.0), deg_to_rad(-90.0), mats, rng)

	# 3. STONE VILLAGE WELL, BROKEN CARTS, GARDENS, BARRELS & EXTINGUISHED LANTERNS
	var wy := get_terrain_height(-62.0, -14.0)
	_add_static_cylinder(zone, Vector3(-62.0, wy + 0.55, -14.0), 1.05, 1.15, 1.15, 8, mats["stone_light"])
	_add_mesh_box(zone, Vector3(-62.0, wy + 1.55, -15.0), Vector3(0.18, 1.8, 0.18), mats["wood_dark"])
	_add_mesh_box(zone, Vector3(-62.0, wy + 1.55, -13.0), Vector3(0.18, 1.8, 0.18), mats["wood_dark"])
	_add_mesh_box(zone, Vector3(-62.0, wy + 2.55, -14.0), Vector3(1.8, 0.24, 2.5), mats["thatch"], Vector3(0.0, 0.0, 0.16))
	_add_broken_cart(zone, Vector3(-60.0, get_terrain_height(-60.0, -26.0), -26.0), 0.78, mats)
	_add_broken_cart(zone, Vector3(-69.0, get_terrain_height(-69.0, -2.0), -2.0), -0.52, mats)
	_add_extinguished_lantern_post(zone, Vector3(-58.0, get_terrain_height(-58.0, -11.0), -11.0), mats)
	_add_crates_and_barrels(zone, Vector3(-55.0, get_terrain_height(-55.0, -14.0), -14.0), mats, rng)
	# 2 Abandoned Fenced Garden & Livestock Plots
	_build_fenced_garden_plot(zone, Vector3(-56.0, get_terrain_height(-56.0, -45.0), -45.0), Vector2(10.0, 7.0), mats, rng)
	_build_fenced_garden_plot(zone, Vector3(-72.0, get_terrain_height(-72.0, -44.0), -44.0), Vector2(9.0, 6.5), mats, rng)

	# Baseline Weapon along main village road: RUSTED BROADSWORD
	_spawn_weapon_pickup(
		zone,
		"WakeshoreRustedBroadsword",
		"rusted_broadsword",
		"Rusted Broadsword",
		Vector3(-57.0, get_terrain_height(-57.0, -16.0), -16.0)
	)

	# Lore Note #1 inside the Barn (Placeholder!)
	var note1 := LoreNotePickup.new()
	note1.name = "LoreNote_ShepherdBarnNote"
	note1.note_id = "barn_prophecy_note"
	note1.note_title = "Barn Wall Scrap (Placeholder)"
	note1.note_body = "We stopped tending the goats after the green rain fell. Jonas swallowed a shard the size of a pebble and screamed for two days about a black storm swallowing every island around us. He is already up at the ridge digging."
	note1.position = Vector3(-48.0, get_terrain_height(-48.0, -22.0) + 0.90, -20.0)
	note1.build_visuals()
	zone.add_child(note1)

	# SHRINE #2 — Village & Old Shepherd Crossroads Soul Shrine!
	var shrine2 := SOUL_SHRINE_SCENE.instantiate()
	shrine2.name = "Shrine2_VillageCrossroads"
	shrine2.position = Vector3(-66.0, get_terrain_height(-66.0, 4.0), 4.0)
	shrine2.rotation.y = deg_to_rad(15.0)
	zone.add_child(shrine2)

	# 4. OLD SHEPHERD'S LONE INTACT HOUSE ON LEFT (WEST) OF MAIN ROAD (-88, 13.0, -12)
	#    Includes generous natural garden plot + SECRET UNDERGROUND BASEMENT (Wither Lantern!)
	_build_old_shepherd_house_and_basement(zone, Vector3(-88.0, 13.0, -12.0), mats, rng)

	# SOLE NPC ON ALL OF WAKESHORE: THE OLD SHEPHERD (Unaware Withershard projection!)
	if not Engine.is_editor_hint():
		var keeper := NPC_STORY_SCENE.instantiate()
		keeper.name = "TheIslandKeeper"
		keeper.position = Vector3(-78.0, get_terrain_height(-78.0, -10.0) + 0.08, -10.0)
		keeper.set("npc_name", "Old Man")
		keeper.set("is_dedicated_npc", true)
		keeper.set("npc_role", "story")
		keeper.set("loot_pool_id", "npc_island_keeper")
		keeper.set("tunic_color", Color(0.28, 0.34, 0.28))
		keeper.set("initial_facing_yaw", deg_to_rad(85.0))
		keeper.set("dialogue_tree", _build_keeper_dialogue_stage1())
		zone.add_child(keeper)
		_keeper_npc = keeper

		# Village enemies + scattered RPG world clutter
		_spawn_wither_hound(zone, "VillageHound_1", Vector3(-60.0, get_terrain_height(-60.0, -24.0) + 0.1, -24.0), 0.4, 65.0, 10.0)
		_spawn_wither_hound(zone, "VillageHound_2", Vector3(-68.0, get_terrain_height(-68.0, -34.0) + 0.1, -34.0), 1.9, 68.0, 11.0)
		_spawn_wraith(zone, "VillageWraith_1", Vector3(-56.0, get_terrain_height(-56.0, -30.0) + 0.1, -30.0), -0.6, 86.0, 14.0)

		_spawn_clutter_pickup(zone, "VillageClutter_Skull", "Weathered Skull", "weathered_skull", Vector3(-50.5, get_terrain_height(-50.5, -6.5) + 0.45, -6.5))
		_spawn_clutter_pickup(zone, "VillageClutter_Coins", "Old Coin Pouch", "tarnished_coin_pouch", Vector3(-54.2, get_terrain_height(-54.2, -36.2) + 0.45, -36.2))
		_spawn_clutter_pickup(zone, "VillageClutter_Leather", "Withered Leather", "wither_leather", Vector3(-47.5, get_terrain_height(-47.5, -24.5) + 0.25, -24.5))
		_spawn_clutter_pickup(zone, "VillageClutter_Herbs", "Dried Meadow Herbs", "dry_herb_bundle", Vector3(-84.0, get_terrain_height(-84.0, -4.5), -4.5))


func _build_enterable_thatched_house(parent: Node3D, node_name: String, pos: Vector3, yaw: float, collapsed: bool, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var h := Node3D.new()
	h.name = node_name
	h.position = pos
	h.rotation.y = yaw
	parent.add_child(h)

	# Grounded stone base & wood interior floor (6.8m x 5.4m, open doorway facing +Z!)
	_add_static_box(h, Vector3(0.0, -0.55, 0.0), Vector3(7.4, 1.6, 6.0), mats["stone_moss"])
	_add_mesh_box(h, Vector3(0.0, 0.28, 0.0), Vector3(6.6, 0.08, 5.2), mats["wood_planks"])
	# Back, Left, Right walls
	_add_static_box(h, Vector3(0.0, 1.85, -2.6), Vector3(6.8, 3.2, 0.28), mats["plaster_weathered"])
	_add_static_box(h, Vector3(-3.3, 1.85, 0.0), Vector3(0.28, 3.2, 5.4), mats["plaster_weathered"])
	_add_static_box(h, Vector3(3.3, 1.85, 0.0), Vector3(0.28, 3.2, 5.4), mats["plaster_weathered"])
	# Front wall (+Z = +2.6) with wide ALREADY-OPEN non-interactable doorway (X in [-0.9..+0.9])!
	_add_static_box(h, Vector3(-2.1, 1.85, 2.6), Vector3(2.4, 3.2, 0.28), mats["plaster_weathered"])
	_add_static_box(h, Vector3(2.1, 1.85, 2.6), Vector3(2.4, 3.2, 0.28), mats["plaster_weathered"])
	_add_static_box(h, Vector3(0.0, 3.0, 2.6), Vector3(2.0, 0.9, 0.28), mats["wood_dark"])
	# Broken door leaning open inside jamb (non-interactable!)
	_add_mesh_box(h, Vector3(-1.2, 1.35, 2.0), Vector3(1.3, 2.1, 0.12), mats["wood_dark"], Vector3(0.08, 0.95, 0.05))

	# Thatched Straw Roof (partly caved-in/leaky if abandoned!)
	if collapsed:
		_add_static_box(h, Vector3(-1.4, 4.1, -1.2), Vector3(4.2, 0.34, 3.6), mats["thatch"], Vector3(0.44, 0.05, -0.08))
		_add_static_box(h, Vector3(1.6, 3.8, 1.1), Vector3(3.6, 0.34, 3.4), mats["thatch"], Vector3(-0.42, -0.06, 0.12))
		_add_mesh_box(h, Vector3(0.2, 3.55, 0.0), Vector3(6.8, 0.24, 0.26), mats["wood_dark"], Vector3(0.0, 0.0, 0.08))
	else:
		_add_static_box(h, Vector3(0.0, 4.25, -1.35), Vector3(7.6, 0.38, 3.6), mats["thatch"], Vector3(0.46, 0.0, 0.0))
		_add_static_box(h, Vector3(0.0, 4.25, 1.35), Vector3(7.6, 0.38, 3.6), mats["thatch"], Vector3(-0.46, 0.0, 0.0))

	# Humble Grounded Medieval Interior (Table, knocked-over stools, simple bed, wardrobe — ZERO bookshelves!)
	var fy := 0.32
	# Simple wooden bed against back-left wall
	_add_static_box(h, Vector3(-2.1, fy + 0.28, -1.4), Vector3(1.35, 0.45, 2.0), mats["wood_dark"])
	_add_mesh_box(h, Vector3(-2.1, fy + 0.56, -1.4), Vector3(1.22, 0.16, 1.85), mats["plaster_weathered"])
	# Wooden table + overturned stool
	_add_static_box(h, Vector3(1.4, fy + 0.40, -0.6), Vector3(1.5, 0.78, 0.95), mats["wood_planks"], Vector3(0.0, rng.randf_range(-0.2, 0.2), 0.0))
	_add_mesh_box(h, Vector3(0.6, fy + 0.24, 0.5), Vector3(0.48, 0.44, 0.48), mats["wood_dark"], Vector3(0.0, 0.4, 1.42 if collapsed else 0.0))
	# Humble wooden wardrobe on right wall (NO bookshelves!)
	_add_static_box(h, Vector3(2.65, fy + 0.95, -1.8), Vector3(0.72, 1.9, 1.15), mats["wood_dark"])


func _build_enterable_barn(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Node3D.new()
	b.name = "WakeshorePastoralBarn"
	b.position = pos
	b.rotation.y = yaw
	parent.add_child(b)

	# Large rustic timber Barn (10.4m x 8.0m, wide open double-doorway on +Z)
	_add_static_box(b, Vector3(0.0, -0.60, 0.0), Vector3(11.0, 1.6, 8.6), mats["stone_moss"])
	_add_mesh_box(b, Vector3(0.0, 0.24, 0.0), Vector3(10.2, 0.08, 7.8), mats["garden_soil"])
	_add_static_box(b, Vector3(0.0, 2.3, -3.9), Vector3(10.4, 4.4, 0.32), mats["wood_planks"])
	_add_static_box(b, Vector3(-5.1, 2.3, 0.0), Vector3(0.32, 4.4, 8.0), mats["wood_planks"])
	_add_static_box(b, Vector3(5.1, 2.3, 0.0), Vector3(0.32, 4.4, 8.0), mats["wood_planks"])
	# Front wall with wide 3.4m open barn entrance
	_add_static_box(b, Vector3(-3.4, 2.3, 3.9), Vector3(3.4, 4.4, 0.32), mats["wood_planks"])
	_add_static_box(b, Vector3(3.4, 2.3, 3.9), Vector3(3.4, 4.4, 0.32), mats["wood_planks"])
	_add_static_box(b, Vector3(0.0, 3.9, 3.9), Vector3(3.8, 1.2, 0.32), mats["wood_dark"])
	# Steep pitched thatch/wood barn roof
	_add_static_box(b, Vector3(0.0, 5.6, -2.0), Vector3(11.2, 0.38, 4.9), mats["thatch"], Vector3(0.52, 0.0, 0.0))
	_add_static_box(b, Vector3(0.0, 5.6, 2.0), Vector3(11.2, 0.38, 4.9), mats["thatch"], Vector3(-0.52, 0.0, 0.0))
	# Interior livestock stalls, hay bales & crates
	for sx: float in [-3.4, 3.4]:
		_add_static_box(b, Vector3(sx, 0.72, -1.6), Vector3(2.8, 1.0, 0.16), mats["wood_dark"])
		_add_static_box(b, Vector3(sx, 0.65, -2.8), Vector3(1.5, 0.95, 1.2), mats["thatch"]) # Hay bale
	_add_crates_and_barrels(b, Vector3(-3.2, 0.28, 1.6), mats, rng)
	_add_crates_and_barrels(b, Vector3(3.1, 0.28, 1.8), mats, rng)


func _build_old_shepherd_house_and_basement(parent: Node3D, pos: Vector3, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var h := Node3D.new()
	h.name = "OldShepherdHouseAndBasement"
	h.position = pos
	h.rotation.y = deg_to_rad(90.0) # Front door (+Z) faces East toward the main village road!
	parent.add_child(h)

	# Intact weathered pastoral house (8.4m x 6.8m) with warm hearth & generous garden plot!
	# Floor leaves a 2.2m x 2.6m rear-left stair hatch (X in [-3.6..-1.4], Z in [-2.8..-0.2]) down to SECRET BASEMENT!
	_add_static_box(h, Vector3(1.2, 0.16, 0.0), Vector3(6.2, 0.32, 6.8), mats["wood_planks"])
	_add_static_box(h, Vector3(-2.6, 0.16, 1.7), Vector3(3.2, 0.32, 3.4), mats["wood_planks"])
	# Back, Left, Right walls
	_add_static_box(h, Vector3(0.0, 2.05, -3.3), Vector3(8.4, 3.8, 0.30), mats["plaster"])
	_add_static_box(h, Vector3(-4.1, 2.05, 0.0), Vector3(0.30, 3.8, 6.8), mats["plaster"])
	_add_static_box(h, Vector3(4.1, 2.05, 0.0), Vector3(0.30, 3.8, 6.8), mats["plaster"])
	# Front wall (+Z = +3.3) with welcoming doorway (X in [-0.9..+0.9]) + warm candlelit lantern
	_add_static_box(h, Vector3(-2.5, 2.05, 3.3), Vector3(3.2, 3.8, 0.30), mats["plaster"])
	_add_static_box(h, Vector3(2.5, 2.05, 3.3), Vector3(3.2, 3.8, 0.30), mats["plaster"])
	_add_static_box(h, Vector3(0.0, 3.35, 3.3), Vector3(2.0, 1.2, 0.30), mats["wood_dark"])
	# Intact pitched thatch roof
	_add_static_box(h, Vector3(0.0, 5.1, -1.75), Vector3(9.2, 0.38, 4.4), mats["thatch"], Vector3(0.48, 0.0, 0.0))
	_add_static_box(h, Vector3(0.0, 5.1, 1.75), Vector3(9.2, 0.38, 4.4), mats["thatch"], Vector3(-0.48, 0.0, 0.0))

	# Warm lantern glow on front porch (the ONLY warm inhabited light on the entire island!)
	_add_mesh_box(h, Vector3(1.3, 2.4, 3.55), Vector3(0.24, 0.32, 0.24), mats["ember"])
	var porch_l := OmniLight3D.new()
	porch_l.position = Vector3(1.3, 2.5, 4.3)
	porch_l.light_color = Color(1.0, 0.76, 0.40)
	porch_l.light_energy = 2.6
	porch_l.omni_range = 12.0
	porch_l.shadow_enabled = false
	h.add_child(porch_l)

	# Grounded Humble Medieval Interior (Bed, Table, Stools, Wardrobe, Cracked Mirror — ZERO bookshelves!)
	var fy := 0.34
	_add_static_box(h, Vector3(2.6, fy + 0.28, -2.0), Vector3(1.4, 0.45, 2.1), mats["wood_dark"]) # Bed
	_add_mesh_box(h, Vector3(2.6, fy + 0.56, -2.0), Vector3(1.26, 0.16, 1.92), mats["plaster"])
	_add_static_box(h, Vector3(1.6, fy + 0.40, 0.8), Vector3(1.6, 0.78, 1.0), mats["wood_planks"]) # Table
	_add_mesh_box(h, Vector3(1.6, fy + 0.88, 0.8), Vector3(0.10, 0.20, 0.10), mats["ember"]) # Candle
	_add_static_box(h, Vector3(0.4, fy + 0.25, 0.8), Vector3(0.48, 0.48, 0.48), mats["wood_dark"]) # Stool
	_add_static_box(h, Vector3(3.45, fy + 0.95, 1.6), Vector3(0.70, 1.9, 1.2), mats["wood_dark"]) # Wardrobe
	# Small wall mirror framed in timber
	_add_mesh_box(h, Vector3(3.92, fy + 1.55, -0.3), Vector3(0.08, 0.95, 0.65), mats["wood_dark"])
	_add_mesh_box(h, Vector3(3.88, fy + 1.55, -0.3), Vector3(0.05, 0.78, 0.50), mats["mirror"])

	var room_l := OmniLight3D.new()
	room_l.position = Vector3(1.2, 2.8, 0.0)
	room_l.light_color = Color(1.0, 0.76, 0.44)
	room_l.light_energy = 1.8
	room_l.omni_range = 9.0
	room_l.shadow_enabled = false
	h.add_child(room_l)

	# Generous Fenced Natural Garden Plot beside & in front of Old Shepherd's cottage
	_build_fenced_garden_plot(h, Vector3(-1.5, 0.0, 8.8), Vector2(11.0, 7.6), mats, rng)
	_build_fenced_garden_plot(h, Vector3(7.6, 0.0, 0.0), Vector2(5.6, 7.2), mats, rng)

	# === SECRET UNDERGROUND BASEMENT EASTER EGG (Y = -4.0m local = 9.0m world!) ===
	var cellar := Node3D.new()
	cellar.name = "OldShepherdSecretBasement"
	h.add_child(cellar)
	# Smooth sloped stair descending from back-left hatch (-2.4, 0.3, -0.2) down to (-2.4, -3.8, -3.8)
	ModularStairs.build_sloped_stair_between(
		cellar,
		Vector3(-2.4, 0.32, -0.2),
		Vector3(-2.4, -3.80, -3.8),
		2.0,
		14,
		mats["stair_stone"],
		mats["wood_dark"],
		0.75,
		8.0,
		1.0,
		"BasementStairSlope"
	)
	# Underground Stone Cellar Room (X[-4.4..+3.2], Z[-6.2..-1.0], Y=-3.8)
	_add_static_box(cellar, Vector3(-0.6, -4.15, -3.6), Vector3(8.2, 0.70, 5.8), mats["dungeon_floor"])
	_add_static_box(cellar, Vector3(-0.6, -0.35, -5.0), Vector3(8.2, 0.65, 3.0), mats["stone_dark"])
	_add_static_box(cellar, Vector3(-0.6, -2.0, -6.4), Vector3(8.2, 4.0, 0.6), mats["dungeon_wall"])
	_add_static_box(cellar, Vector3(-4.5, -2.0, -3.6), Vector3(0.6, 4.0, 5.8), mats["dungeon_wall"])
	_add_static_box(cellar, Vector3(3.3, -2.0, -3.6), Vector3(0.6, 4.0, 5.8), mats["dungeon_wall"])
	_add_static_box(cellar, Vector3(0.6, -2.0, -0.8), Vector3(5.6, 4.0, 0.6), mats["dungeon_wall"])

	var b_light := OmniLight3D.new()
	b_light.position = Vector3(1.2, -2.0, -4.2)
	b_light.light_color = Color(0.32, 0.98, 0.60)
	b_light.light_energy = 2.0
	b_light.omni_range = 7.5
	b_light.shadow_enabled = false
	cellar.add_child(b_light)

	# Lore Note #2 in Secret Basement
	var note2 := LoreNotePickup.new()
	note2.name = "LoreNote_ShepherdCellarDiary"
	note2.note_id = "shepherd_cellar_diary"
	note2.note_title = "Hidden Cellar Prayer (Placeholder)"
	note2.note_body = "I locked this lantern away below the planks. It feeds on the same wither-rot that took my neighbors, burning anything that draws too close. Forgive me, Theron — I could not bring myself to smash it."
	note2.position = Vector3(-0.2, -3.80, -5.2)
	note2.build_visuals()
	cellar.add_child(note2)

	if not Engine.is_editor_hint():
		# EASTER EGG SPELL: WITHER LANTERN (AoE Decay DPS Aura!)
		var wl := PICKUP_PEDESTAL_SCENE.instantiate()
		wl.name = "SecretBasement_WitherLanternTome"
		wl.position = Vector3(1.4, -3.80, -4.4)
		wl.set("item_name", "Grimoire of the Wither Lantern")
		wl.set("item_id", "tome_wither_lantern")
		wl.set("grant_withershards", 45)
		wl.set("respawn_ticks", 0)
		wl.set("glow_color", Color(0.32, 0.98, 0.58, 1.0))
		cellar.add_child(wl)


func _build_fenced_garden_plot(parent: Node3D, center: Vector3, size: Vector2, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.position = center
	parent.add_child(g)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	_add_mesh_box(g, Vector3(0.0, 0.04, 0.0), Vector3(size.x - 0.8, 0.08, size.y - 0.8), mats["garden_soil"])
	# Low rustic wooden fence rails leaving front gap open to walk in
	_add_static_box(g, Vector3(0.0, 0.52, -hz), Vector3(size.x, 0.95, 0.16), mats["wood_dark"])
	_add_static_box(g, Vector3(-hx, 0.52, 0.0), Vector3(0.16, 0.95, size.y), mats["wood_dark"])
	_add_static_box(g, Vector3(hx, 0.52, 0.0), Vector3(0.16, 0.95, size.y), mats["wood_dark"])
	_add_static_box(g, Vector3(-hx * 0.62, 0.52, hz), Vector3(size.x * 0.38, 0.95, 0.16), mats["wood_dark"])
	_add_static_box(g, Vector3(hx * 0.62, 0.52, hz), Vector3(size.x * 0.38, 0.95, 0.16), mats["wood_dark"])
	# Raised garden crop rows
	for r in range(3):
		var rz := lerpf(-hz + 1.4, hz - 1.4, float(r) / 2.0)
		_add_mesh_box(g, Vector3(0.0, 0.14, rz), Vector3(size.x - 2.2, 0.18, 0.72), mats["garden_soil"])
		if rng.randf() < 0.8:
			_add_mesh_box(g, Vector3(rng.randf_range(-hx * 0.4, hx * 0.4), 0.36, rz), Vector3(0.45, 0.42, 0.45), mats["thatch"])


# ---------------------------------------------------------------------------
# ZONE B PART 3 — HIDDEN OFF-PATH CHURCH (Ancient Steel Sword + Wraith Ambush!)
# ---------------------------------------------------------------------------

func _build_zone_b_hidden_church(parent: Node3D, _rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneB_HiddenAbandonedChurch"
	var cy := get_terrain_height(-36.0, 12.0)
	zone.position = Vector3(-36.0, cy, 12.0)
	zone.rotation.y = deg_to_rad(-72.0)
	parent.add_child(zone)
	_church_ambush_parent = zone

	# Enterable Ruined Stone Chapel (10.5m x 14.5m, open arched front entrance on +Z)
	_add_static_box(zone, Vector3(0.0, -0.55, 0.0), Vector3(11.2, 1.6, 15.2), mats["stone_dark"])
	_add_mesh_box(zone, Vector3(0.0, 0.28, 0.0), Vector3(10.2, 0.08, 14.2), mats["flagstone"])
	_add_static_box(zone, Vector3(0.0, 3.0, -7.1), Vector3(10.6, 6.2, 0.55), mats["stone_dark"]) # Altar apse wall
	_add_static_box(zone, Vector3(-5.1, 2.8, 0.0), Vector3(0.55, 5.8, 14.4), mats["stone_moss"])
	_add_static_box(zone, Vector3(5.1, 2.8, 0.0), Vector3(0.55, 5.8, 14.4), mats["stone_moss"])
	_add_static_box(zone, Vector3(-3.3, 2.8, 7.1), Vector3(3.8, 5.8, 0.55), mats["stone_dark"])
	_add_static_box(zone, Vector3(3.3, 2.8, 7.1), Vector3(3.8, 5.8, 0.55), mats["stone_dark"])
	_add_static_box(zone, Vector3(0.0, 4.9, 7.1), Vector3(3.2, 1.6, 0.55), mats["stone_light"])
	# Broken chapel roof timbers + tilted pews + cracked stone altar
	for pz: float in [-3.2, -0.8, 1.6, 4.0]:
		_add_static_box(zone, Vector3(-2.6, 0.68, pz), Vector3(2.8, 0.80, 0.60), mats["wood_dark"], Vector3(0.0, 0.06 if pz > 0.0 else -0.08, 0.0))
		_add_static_box(zone, Vector3(2.6, 0.68, pz), Vector3(2.8, 0.80, 0.60), mats["wood_dark"])
	_add_static_box(zone, Vector3(0.0, 0.82, -5.2), Vector3(3.0, 1.15, 1.3), mats["stone_light"])

	# Lore Note #3 inside Hidden Church
	var note3 := LoreNotePickup.new()
	note3.name = "LoreNote_ChurchPlea"
	note3.note_id = "church_plea"
	note3.note_title = "Torn Prayer Slip (Placeholder)"
	note3.note_body = "Nobody comes to pray anymore. The shards answer faster than heaven ever did. The old shepherd still lights a candle at dusk, refusing to touch the green stones — the rest of us left our offerings at the altar and marched up the cliff."
	note3.position = Vector3(-1.1, 1.42, -5.2)
	note3.build_visuals()
	zone.add_child(note3)

	# Optional Explorer Reward: ANCIENT STEEL SWORD -> triggers 2-Wraith Ambush when lifted!
	var ancient_wp := Node3D.new()
	ancient_wp.name = "ExplorerAncientSteelSword"
	ancient_wp.set_script(WEAPON_PICKUP_SCRIPT)
	ancient_wp.set("weapon_id", "ancient_steel_sword")
	ancient_wp.set("weapon_display_name", "Ancient Steel Sword")
	ancient_wp.position = Vector3(0.4, 1.40, -5.2)
	if ancient_wp.has_signal("weapon_picked_up"):
		ancient_wp.weapon_picked_up.connect(_on_ancient_sword_picked_up)
	zone.add_child(ancient_wp)


func _on_ancient_sword_picked_up(_weapon_id: String, actor: Node3D) -> void:
	if _church_ambush_triggered or _church_ambush_parent == null or not is_instance_valid(_church_ambush_parent):
		return
	_church_ambush_triggered = true
	_spawn_wraith(_church_ambush_parent, "ChurchAmbushWraith_1", Vector3(-2.6, 0.4, 2.2), PI, 88.0, 15.0)
	_spawn_wraith(_church_ambush_parent, "ChurchAmbushWraith_2", Vector3(2.6, 0.4, 2.2), PI, 88.0, 15.0)
	if actor and actor.has_signal("banner_requested"):
		actor.banner_requested.emit("THE CHAPEL GROWS ICE COLD  ·  WRAITHS RISE TO RECLAIM THE BLADE!", Color(0.56, 0.98, 0.80), 120)


# ---------------------------------------------------------------------------
# ZONE C — SW HILLTOP ABBEY SILHOUETTE & TOP-DOWN CATACOMBS / QUARRY DUNGEON
# ---------------------------------------------------------------------------

func _build_zone_c_hilltop_abbey_and_catacombs(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneC_HilltopAbbeyAndCatacombs"
	parent.add_child(zone)

	# 1. STORMVEIL / BOLETARIA STONE APPROACH & TWIN-TOWER ABBEY GATEHOUSE at (-104, 27.0, 96)
	var gh := Node3D.new()
	gh.name = "HilltopAbbeyGatehouse"
	gh.position = Vector3(-104.0, 27.0, 96.0)
	zone.add_child(gh)

	for sz: float in [-5.2, 5.2]:
		_add_static_box(gh, Vector3(0.0, 8.0, sz), Vector3(5.6, 20.0, 4.8), mats["stone_dark"])
		_add_static_box(gh, Vector3(0.0, 18.2, sz), Vector3(6.2, 0.9, 5.4), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 9.2, 0.0), Vector3(5.2, 5.4, 6.2), mats["stone_light"])
	_add_brazier(gh, Vector3(4.2, 0.0, -3.6), mats, 2.6)
	_add_brazier(gh, Vector3(4.2, 0.0, 3.6), mats, 2.6)

	# Monumental St-Michael's-Mount-style Abbey / Spire Silhouette crowning the SW cliff (Y=35..66m, visible from Detik 0!)
	var cap := Node3D.new()
	cap.name = "HilltopAbbeySilhouette"
	zone.add_child(cap)
	for sp in [
		{"p": Vector3(-124.0, 32.0, 92.0), "r": 5.4, "h": 28.0, "cone": 11.0},
		{"p": Vector3(-136.0, 30.0, 74.0), "r": 4.5, "h": 24.0, "cone": 9.0},
		{"p": Vector3(-114.0, 33.0, 78.0), "r": 4.2, "h": 22.0, "cone": 0.0},
		{"p": Vector3(-132.0, 28.0, 52.0), "r": 4.8, "h": 24.0, "cone": 8.5},
	]:
		var tp: Vector3 = sp["p"]
		var tr: float = float(sp["r"])
		var th: float = float(sp["h"])
		var ch: float = float(sp["cone"])
		_add_static_cylinder(cap, tp + Vector3(0.0, th * 0.5, 0.0), tr * 0.88, tr, th, 8, mats["stone_dark"])
		if ch > 0.5:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.16; cm.bottom_radius = tr * 1.06; cm.height = ch; cm.radial_segments = 6
			cone.mesh = cm
			cone.material_override = mats["stone_dark"]
			cone.position = tp + Vector3(0.0, th + ch * 0.5, 0.0)
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cap.add_child(cone)
	_add_mesh_box(cap, Vector3(-126.0, 42.0, 82.0), Vector3(24.0, 12.0, 7.5), mats["stone_dark"], Vector3(0.0, 0.35, 0.0))

	# 2. BUILD FULL TOP-DOWN CATACOMBS / QUARRY / 4-GOD LOCK / SHRINE #3 / EMERALD FOG GATE / SHARD GOLEM!
	var res: Dictionary = BARROW_BUILDER_SCRIPT.build_catacombs(zone, mats, rng, Callable(self, "_on_dungeon_boss_defeated"))
	_dungeon_atmosphere = res.get("atmosphere") as DungeonAtmosphereZone
	_boss_fog_gate = res.get("fog_gate") as DungeonBossFogGate
	_boss_shortcut_gate = res.get("shortcut_gate") as StaticBody3D
	if _boss_shortcut_gate != null:
		_boss_shortcut_closed_y = _boss_shortcut_gate.position.y

	if not Engine.is_editor_hint():
		_spawn_wraith(zone, "AbbeyApproachWraith", Vector3(-62.0, get_terrain_height(-62.0, 86.0) + 0.1, 86.0), deg_to_rad(80.0), 88.0, 15.0)
		_spawn_wither_hound(zone, "AbbeyApproachHound", Vector3(-50.0, get_terrain_height(-50.0, 62.0) + 0.1, 62.0), deg_to_rad(-25.0), 70.0, 11.0)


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
		elif "inventory" in player and player.inventory != null:
			player.inventory.add_world_item(BRIDGE_KEY_ID, 1)
		if player.has_signal("banner_requested"):
			player.banner_requested.emit(
				"SHARD GOLEM VANQUISHED  ·  SHARD GOLEM HEART CLAIMED  ·  SHORTCUT GATE OPENED",
				Color(0.46, 1.0, 0.72),
				150
			)
	_refresh_keeper_dialogue()


# ---------------------------------------------------------------------------
# ZONE D — NORTHERN TRIANGLE APEX: BRITISH STONE GREAT BRIDGE & DOCTOR-DOOM CHAINS
#   (ZERO Mainland Landmass — ends cleanly inside roaring Wither Storm fog!)
# ---------------------------------------------------------------------------

func _build_zone_d_northern_great_bridge(parent: Node3D, mats: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZoneD_NorthernGreatBridge"
	parent.add_child(zone)

	# Monumental British-Style Stone Gatehouse at North Apex (4.0, 16.0, -132.0), facing South (+Z) / Bridge goes North (-Z)!
	var gh := Node3D.new()
	gh.name = "MainlandBridgeGatehouse"
	gh.position = Vector3(4.0, 16.0, -132.0)
	zone.add_child(gh)

	for sx: float in [-4.5, 4.5]:
		_add_static_box(gh, Vector3(sx, 6.2, 0.0), Vector3(4.2, 16.4, 4.6), mats["stone_dark"])
		_add_static_box(gh, Vector3(sx, 14.6, 0.0), Vector3(4.8, 0.8, 5.2), mats["stone_light"])
	_add_static_box(gh, Vector3(0.0, 7.2, 0.0), Vector3(5.6, 4.0, 4.4), mats["stone_light"])
	_add_brazier(gh, Vector3(-3.4, 0.0, 3.4), mats, 2.8)
	_add_brazier(gh, Vector3(3.4, 0.0, 3.4), mats, 2.8)

	# Heavy Iron Portcullis Gate
	var portcullis := StaticBody3D.new()
	portcullis.name = "MainlandPortcullisGate"
	portcullis.position = Vector3(0.0, 2.6, 0.0)
	gh.add_child(portcullis)
	_add_mesh_box(portcullis, Vector3.ZERO, Vector3(5.6, 5.2, 0.50), mats["iron_door"])
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(5.6, 5.2, 0.54)
	gcol.shape = gbox
	portcullis.add_child(gcol)

	# DOCTOR-DOOM-STYLE GHOSTLY TRANSLUCENT EMERALD ENERGY CHAINS!
	var chains := EmeraldChainBarrier.new()
	chains.name = "MainlandEmeraldChains"
	chains.position = Vector3(0.0, 0.0, 0.45)
	chains.span_width = 5.6
	chains.span_height = 5.0
	chains.build_visuals()
	gh.add_child(chains)
	_bridge_chains = chains

	# Seal Unlock Pedestal (requires golem_heart)
	var lock_ped := StaticBody3D.new()
	lock_ped.name = "MainlandBridgeSealPedestal"
	lock_ped.position = Vector3(-2.1, 0.0, 2.8)
	lock_ped.set_script(LOCKED_GATE_SCRIPT)
	lock_ped.set("gate_title", "Great Bridge Seal")
	lock_ped.set("required_key_id", BRIDGE_KEY_ID)
	lock_ped.set("required_key_name", "Shard Golem Heart")
	lock_ped.set("locked_hint_banner", "SEALED BY GHOSTLY EMERALD CHAINS  ·  SEEK THE OLD SHEPHERD & SOUTHWEST CATACOMBS")
	lock_ped.set("unlocked_banner", "EMERALD CHAINS SHATTERED  ·  PUSH THROUGH THE WITHER STORM ACROSS THE GREAT BRIDGE")
	lock_ped.set("interact_range", 3.8)
	lock_ped.set("gate_lift_height", 5.2)
	lock_ped.set("linked_gate_path", NodePath("../MainlandPortcullisGate"))
	lock_ped.set("seal_visual_path", NodePath("../MainlandEmeraldChains"))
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
	beacon.light_color = Color(0.42, 1.0, 0.68, 1.0)
	beacon.beam_alpha = 0.24
	beacon.length = 52.0
	beacon.top_size = Vector2(2.0, 2.0)
	beacon.bottom_size = Vector2(7.5, 7.5)
	beacon.spawn_dust_motes = false
	beacon.position = Vector3(0.0, 56.0, 0.0)
	beacon.visible = false
	gh.add_child(beacon)
	_bridge_key_beacon = beacon

	# STURDY BRITISH-STYLE MULTI-ARCH STONE GREAT BRIDGE extending straight North (-Z) into blinding storm fog!
	_build_british_stone_bridge(zone, Vector3(4.0, 16.0, -135.0), Vector3(4.0, 16.0, -206.0), 6.4, 5, mats)

	# Dense Blinding Wither Storm Wall shrouding the far end of the Great Bridge (NO mainland landmass!)
	var storm_wall := Node3D.new()
	storm_wall.name = "GreatBridgeStormWall"
	storm_wall.position = Vector3(4.0, 16.0, -186.0)
	zone.add_child(storm_wall)
	for sz: float in [24.0, 8.0, -6.0, -18.0]:
		var sm := PsxMistCard.new()
		sm.mist_color = Color(0.20, 0.34, 0.28, 1.0)
		sm.mist_alpha = 0.48
		sm.card_size = Vector2(36.0, 18.0)
		sm.layer_count = 3
		sm.drift_speed = 0.025
		sm.position = Vector3(0.0, 6.0, sz)
		storm_wall.add_child(sm)
	_bridge_storm_wall = storm_wall


func _build_british_stone_bridge(parent: Node3D, a: Vector3, b: Vector3, width: float, arches: int, mats: Dictionary) -> void:
	var br := Node3D.new()
	br.name = "GreatBridge_BritishStone"
	parent.add_child(br)
	var span_len := a.distance_to(b)
	var mid := (a + b) * 0.5
	var yaw := atan2(b.x - a.x, b.z - a.z)
	var deck := Node3D.new()
	deck.position = mid
	deck.rotation.y = yaw
	br.add_child(deck)

	# Heavy solid cobble roadway + sturdy British crenellated stone parapets + deep cutwater piers
	_add_static_box(deck, Vector3(0.0, -0.45, 0.0), Vector3(width, 0.90, span_len + 2.0), mats["cobble"])
	for sx: float in [-width * 0.5 + 0.36, width * 0.5 - 0.36]:
		_add_static_box(deck, Vector3(sx, 0.72, 0.0), Vector3(0.72, 1.44, span_len + 1.0), mats["stone_light"])
	for i in range(arches + 1):
		var t := float(i) / float(arches)
		var pz := lerpf(-span_len * 0.5, span_len * 0.5, t)
		_add_static_box(deck, Vector3(0.0, -15.5, pz), Vector3(width + 0.9, 30.0, 2.4), mats["stone_dark"])
		for sx: float in [-width * 0.5 + 0.36, width * 0.5 - 0.36]:
			_add_mesh_box(deck, Vector3(sx, 1.62, pz), Vector3(0.95, 0.50, 1.15), mats["stone_light"])


func _on_mainland_bridge_unlocked(_actor: Node3D) -> void:
	_bridge_unsealed = true
	# When the player unseals the bridge and turns back to thank the Old Shepherd, he has ALREADY vanished,
	# leaving his full Armor Set & Ashwood Crook behind!
	_vanish_island_keeper_with_gear()


# ---------------------------------------------------------------------------
# OLD SHEPHERD (THE ISLAND KEEPER) DYNAMIC DIALOGUE STAGES
# ---------------------------------------------------------------------------

func _refresh_keeper_dialogue() -> void:
	if _keeper_npc == null or not is_instance_valid(_keeper_npc):
		return
	if _boss_defeated_handled:
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_post_boss())
	elif _conjure_light_practiced:
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_ready_for_dungeon())
	elif _conjure_light_learned:
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_practice_light())
	elif _conjure_book_given:
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_read_book())
	else:
		_keeper_npc.set("dialogue_tree", _build_keeper_dialogue_stage1())


func _build_keeper_dialogue_stage1() -> Dictionary:
	return {
		"start": {
			"text": "Halt—easy there, child. Forty-five years I have kept watch over these ruined pastures, and not a living soul has stepped out of the Wither Storm since the sky broke... yet here you stand, clutching a glowing Withershard as if it were a pebble.",
			"choices": [
				{"label": "Where am I? What happened to this island?", "next": "island_lore"},
				{"label": "I saw a sealed stone bridge to the north.", "next": "bridge_seal"},
				{"label": "Leave.", "next": ""},
			],
		},
		"island_lore": {
			"text": "Wakeshore. One of the last outer islands the Wither Storm hasn't swallowed whole. We were only shepherds and gardeners—honest folk who revered Theron's ways and wanted nothing to do with kings. Then the Crater fell, green shards rained down, and my neighbors began swallowing them... claiming they saw a storm that would erase the world. They dug catacombs beneath the southwest abbey, pushed without safeguards, and dropped one by one.",
			"choices": [
				{"label": "And you never touched the shards?", "next": "anti_shard"},
				{"label": "How do I cross the sealed northern bridge?", "next": "bridge_seal"},
			],
		},
		"anti_shard": {
			"text": "Never. Faith takes patience; those stones sell madness wrapped in foresight. I stayed with my sheep and my garden while the others marched up the ridge. Now I am the last old fool left breathing here.",
			"choices": [
				{"label": "Tell me how to open the bridge.", "next": "bridge_seal"},
			],
		},
		"bridge_seal": {
			"text": "The northern Great Bridge is bound in emerald chains tied to the largest green stone my neighbors dragged into the deepest chamber of the southwest abbey catacombs. I won't set foot in that cursed pit—but you walked out of the storm unharmed. Still, you won't last a minute in that pitch-black dark without light. Take this old book—read it, learn the prayer of light, and show me you can cast it.",
			"action": "give_conjure_book",
			"choices": [
				{"label": "I will read the book and practice Conjure Light.", "next": ""},
			],
		},
	}


func _build_keeper_dialogue_read_book() -> Dictionary:
	return {
		"start": {
			"text": "Open your pack and read that Book of Conjure Light I handed you. Don't worry—that's honest old magic, nothing to do with Withershards. Once you've studied it, cast it here so I know it works.",
			"choices": [
				{"label": "I'll read it right away.", "next": ""},
			],
		},
	}


func _build_keeper_dialogue_practice_light() -> Dictionary:
	return {
		"start": {
			"text": "Good—you've learned the words. Now cast Conjure Light right here before me. Let me see the flame hold before you walk into those pitch-black catacombs.",
			"choices": [
				{"label": "Watch this.", "next": ""},
			],
		},
	}


func _build_keeper_dialogue_ready_for_dungeon() -> Dictionary:
	return {
		"start": {
			"text": "Hah—steady and bright! Take the sandy road south and climb up to the ruined Abbey gatehouse on the southwest cliff. Descend through the catacombs, claim that glowing green stone from their deepest vault, and bring it back. Mind the dart traps they rigged in the dark.",
			"choices": [
				{"label": "I'm heading to the Abbey now.", "next": ""},
			],
		},
	}


func _build_keeper_dialogue_post_boss() -> Dictionary:
	return {
		"start": {
			"text": "By Theron's mercy—the stone had wrapped itself in living rock? And you tore its heart free... Take that Shard Golem Heart north to the Great Bridge and shatter the chains. When you reach Hearthshore's great city, seek out Person X—and watch your back. Since Theron vanished, Lucian's white-robed government hunts anyone who still kneels at a Soul Shrine. Go now... my knees are too old for the gale.",
			"choices": [
				{"label": "Thank you, old man. I will break the seal.", "next": ""},
			],
		},
	}


# ---------------------------------------------------------------------------
# UNTAMED WILDERNESS FLORA, ROCKS & SWAYING GRASS (70% WILDERNESS CONTAINMENT!)
# ---------------------------------------------------------------------------

func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "UntamedForestTrees"
	parent.add_child(root)

	var bark_mat := PsxTexturePalette.make_psx_uv_material(Color(0.56, 0.48, 0.40), "wood", Vector2(1.2, 1.8))
	var pine_dark := PsxTexturePalette.make_psx_uv_material(Color(0.24, 0.36, 0.28), "leaves", Vector2(1.4, 1.2))
	var pine_mid := PsxTexturePalette.make_psx_uv_material(Color(0.36, 0.48, 0.34), "leaves", Vector2(1.4, 1.2))
	var oak_dusk := PsxTexturePalette.make_psx_uv_material(Color(0.54, 0.48, 0.28), "leaves", Vector2(1.3, 1.2))

	var placed := 0
	var attempts := 0
	while placed < tree_count and attempts < tree_count * 12:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 14.0, terrain_max_x - 14.0)
		var z := rng.randf_range(terrain_min_z + 14.0, terrain_max_z - 14.0)
		if is_in_cleared_playzone(x, z, 0.6) or get_road_distance(x, z) < 4.4:
			continue
		if get_terrain_slope_y(x, z) < 0.72:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.8 or y > 31.0:
			continue

		var tree := StaticBody3D.new()
		tree.position = Vector3(x, y - 0.15, z)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.88, 1.48)
		tree.scale = Vector3(sc, sc * rng.randf_range(0.95, 1.25), sc)
		root.add_child(tree)

		var tcol := CollisionShape3D.new()
		var tcs := CylinderShape3D.new()
		tcs.radius = 0.45; tcs.height = 4.2
		tcol.shape = tcs; tcol.position.y = 2.1
		tree.add_child(tcol)

		var trunk := MeshInstance3D.new()
		trunk.name = "Bark_PineTrunk"
		var tm := CylinderMesh.new()
		tm.top_radius = 0.16; tm.bottom_radius = 0.38; tm.height = 5.4; tm.radial_segments = 6
		trunk.mesh = tm; trunk.material_override = bark_mat; trunk.position.y = 2.65
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree.add_child(trunk)

		var crown_m := oak_dusk if rng.randf() < 0.22 else (pine_dark if rng.randf() < 0.58 else pine_mid)
		for ti in range(3):
			var bough := MeshInstance3D.new()
			bough.name = "Foliage_Tier_%d" % ti
			var cm := CylinderMesh.new()
			cm.top_radius = 0.08
			cm.bottom_radius = 2.4 - float(ti) * 0.55
			cm.height = 2.5 - float(ti) * 0.25
			cm.radial_segments = 6
			bough.mesh = cm
			bough.material_override = crown_m
			bough.position.y = 3.2 + float(ti) * 1.45
			bough.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tree.add_child(bough)
		placed += 1


func _build_bushes(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "OvergrownBushes"
	parent.add_child(root)
	var b_dark := PsxTexturePalette.make_psx_uv_material(Color(0.28, 0.40, 0.30), "leaves", Vector2(1.2, 1.0))
	var b_mid := PsxTexturePalette.make_psx_uv_material(Color(0.42, 0.52, 0.34), "leaves", Vector2(1.2, 1.0))
	var mound := CylinderMesh.new()
	mound.top_radius = 0.22; mound.bottom_radius = 0.80; mound.height = 0.85; mound.radial_segments = 6

	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 12.0, terrain_max_x - 12.0)
		var z := rng.randf_range(terrain_min_z + 12.0, terrain_max_z - 12.0)
		if is_in_cleared_playzone(x, z, 0.6) or get_road_distance(x, z) < 3.6:
			continue
		if get_terrain_slope_y(x, z) < 0.72:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.2 or y > 32.0:
			continue
		var m := MeshInstance3D.new()
		m.name = "Foliage_Bush"
		m.mesh = mound
		m.material_override = b_dark if rng.randf() < 0.55 else b_mid
		m.position = Vector3(x, y + 0.26, z)
		var s := rng.randf_range(0.8, 1.65)
		m.scale = Vector3(s, s * 0.9, s)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		placed += 1


func _build_rocks_and_outcrops(parent: Node3D, rng: RandomNumberGenerator, mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "RocksAndOutcrops"
	parent.add_child(root)
	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0; boulder_mesh.height = 1.32; boulder_mesh.radial_segments = 5; boulder_mesh.rings = 2

	var placed := 0
	var attempts := 0
	while placed < rock_count and attempts < rock_count * 10:
		attempts += 1
		var x := rng.randf_range(terrain_min_x + 12.0, terrain_max_x - 12.0)
		var z := rng.randf_range(terrain_min_z + 12.0, terrain_max_z - 12.0)
		if is_in_cleared_playzone(x, z, 1.5) or get_road_distance(x, z) < 4.5:
			continue
		var y := get_terrain_height(x, z)
		if y < 0.5:
			continue
		if get_terrain_slope_y(x, z) < 0.68:
			continue
		var sx := rng.randf_range(1.4, 4.6)
		var sy := rng.randf_range(0.7, 2.4)
		var sz := rng.randf_range(1.4, 4.4)
		var body := StaticBody3D.new()
		body.position = Vector3(x, y - sy * 0.22, z)
		body.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		root.add_child(body)
		var mi := MeshInstance3D.new()
		mi.mesh = boulder_mesh
		mi.material_override = mats["granite_pale"] if rng.randf() < 0.4 else mats["cliff_rock"]
		mi.scale = Vector3(sx, sy, sz)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(sx * 1.3, sy, sz * 1.3)
		col.shape = box
		body.add_child(col)
		placed += 1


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
	var clump_center := Vector2.ZERO
	var clump_left := 0
	while placed < grass_count and attempts < grass_count * 5:
		attempts += 1
		var x := 0.0
		var z := 0.0
		if clump_left > 0:
			var ang := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(0.06, 0.52)
			x = clump_center.x + cos(ang) * r
			z = clump_center.y + sin(ang) * r
			clump_left -= 1
		else:
			x = rng.randf_range(-165.0, 145.0)
			z = rng.randf_range(-140.0, 160.0)
			if rng.randf() < 0.72:
				clump_center = Vector2(x, z)
				clump_left = rng.randi_range(3, 5)
		if is_in_cleared_playzone(x, z, 0.0) or get_road_distance(x, z) < 3.4:
			continue
		if get_terrain_slope_y(x, z) < 0.78:
			continue
		var y := get_terrain_height(x, z)
		if y < 2.2 or y > 28.0:
			continue
		var yaw := rng.randf_range(0.0, TAU)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.24))
		var h_m := rng.randf_range(PsxTexturePalette.MIN_GRASS_HEIGHT, PsxTexturePalette.MAX_GRASS_HEIGHT)
		var w_m := rng.randf_range(0.56, 1.18)
		mm.set_instance_transform(placed, Transform3D(rot.scaled_local(Vector3(w_m, h_m, 1.0)), Vector3(x, y - 0.03, z)))
		mm.set_instance_color(placed, PsxTexturePalette.sample_natural_grass_tone(rng) * Color(0.84, 0.90, 0.84))
		placed += 1

	mm.visible_instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


# ---------------------------------------------------------------------------
# SHARED PROP & ENTITY HELPERS
# ---------------------------------------------------------------------------

func _add_broken_cart(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	_add_static_box(c, Vector3(0.0, 0.65, 0.0), Vector3(1.5, 0.55, 2.4), mats["wood_dark"], Vector3(0.14, 0.0, -0.10))
	_add_static_cylinder(c, Vector3(-0.88, 0.50, 0.0), 0.52, 0.52, 0.14, 8, mats["wood_planks"], Vector3(0.0, 0.0, PI * 0.5))
	_add_mesh_box(c, Vector3(1.1, 0.14, 0.6), Vector3(0.95, 0.12, 0.95), mats["wood_planks"], Vector3(0.12, 0.5, 0.08))


func _add_extinguished_lantern_post(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	_add_static_cylinder(p, Vector3(0.0, 1.5, 0.0), 0.10, 0.14, 3.2, 6, mats["wood_dark"])
	_add_mesh_box(p, Vector3(0.35, 2.9, 0.0), Vector3(0.75, 0.12, 0.12), mats["wood_dark"])
	_add_mesh_box(p, Vector3(0.65, 2.65, 0.0), Vector3(0.24, 0.34, 0.24), mats["iron"]) # Unlit dead lantern


func _spawn_clutter_pickup(parent: Node3D, node_name: String, item_label: String, item_id: String, pos: Vector3) -> void:
	var pk := PICKUP_PEDESTAL_SCENE.instantiate()
	pk.name = node_name
	pk.position = pos
	pk.set("item_name", item_label)
	pk.set("item_id", item_id)
	pk.set("grant_withershards", 0)
	pk.set("respawn_ticks", 0)
	pk.set("glow_color", Color(0.84, 0.78, 0.56, 1.0))
	parent.add_child(pk)


func _spawn_weapon_pickup(parent: Node3D, node_name: String, weapon_id: String, display_name: String, pos: Vector3) -> void:
	var wp := Node3D.new()
	wp.name = node_name
	wp.set_script(WEAPON_PICKUP_SCRIPT)
	wp.set("weapon_id", weapon_id)
	wp.set("weapon_display_name", display_name)
	wp.position = pos
	parent.add_child(wp)


func _spawn_wither_hound(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var e := WITHER_HOUND_SCENE.instantiate()
	e.name = node_name
	e.position = pos
	e.set("initial_facing_yaw", yaw)
	e.set("max_hp", hp_val)
	e.set("attack_damage", dmg_val)
	parent.add_child(e)


func _spawn_wraith(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var e := WRAITH_ENEMY_SCENE.instantiate()
	e.name = node_name
	e.position = pos
	e.set("initial_facing_yaw", yaw)
	e.set("max_hp", hp_val)
	e.set("attack_damage", dmg_val)
	parent.add_child(e)


func _add_brazier(parent: Node3D, pos: Vector3, mats: Dictionary, energy: float = 2.0) -> void:
	_add_static_box(parent, pos + Vector3(0.0, 0.58, 0.0), Vector3(0.68, 1.16, 0.68), mats["stone_dark"])
	_add_mesh_box(parent, pos + Vector3(0.0, 1.24, 0.0), Vector3(0.50, 0.24, 0.50), mats["ember"])
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0.0, 1.62, 0.0)
	l.light_color = Color(1.0, 0.68, 0.30)
	l.light_energy = energy
	l.omni_range = 10.5
	l.shadow_enabled = false
	parent.add_child(l)


func _add_crates_and_barrels(parent: Node3D, pos: Vector3, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	_add_static_box(parent, pos + Vector3(0.0, 0.42, 0.0), Vector3(0.86, 0.84, 0.86), mats["crate"], Vector3(0.0, rng.randf_range(0.0, 1.1), 0.0))
	_add_static_cylinder(parent, pos + Vector3(0.95, 0.48, 0.25), 0.30, 0.32, 0.96, 7, mats["barrel"])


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
	_mesh_box_direct(sb, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)


func _mesh_box_direct(sb: Node3D, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)


func _add_static_cylinder(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, segs: int, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r; cm.bottom_radius = bot_r; cm.height = height; cm.radial_segments = segs; cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = maxf(top_r, bot_r); cs.height = height
	col.shape = cs
	sb.add_child(col)
