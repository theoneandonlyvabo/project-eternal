@tool
extends Node3D

# Test Gym assembled cleanly from standalone modular prefabs in res://scenes/modular/
const GENERATED_NAME := "_GeneratedTestGym"

const BLOCK_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_block.tscn")
const WALL_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_wall.tscn")
const RAMP_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_ramp.tscn")
const STAIRS_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_stairs.tscn")
const TUNNEL_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_crouch_tunnel.tscn")

const HINGED_DOOR_SCENE: PackedScene = preload("res://scenes/modular/doors/door_hinged_wooden.tscn")
const SLIDING_GATE_SCENE: PackedScene = preload("res://scenes/modular/doors/door_sliding_gate.tscn")

const CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const DRAGONSLAYER_SCENE: PackedScene = preload("res://scenes/modular/interactables/weapon_dragonslayer_pickup.tscn")
const BROADSWORD_SCENE: PackedScene = preload("res://scenes/modular/interactables/weapon_broadsword_pickup.tscn")

const GUARD_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_sparring_guard.tscn")
const ACOLYTE_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_arcane_acolyte.tscn")
const SHIELD_KNIGHT_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_shield_knight.tscn")
const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_wither_hound.tscn")
const DUMMY_SCENE: PackedScene = preload("res://scenes/modular/entities/enemy_training_dummy.tscn")
const BOSS_SHARD_GOLEM_SCENE: PackedScene = preload("res://scenes/modular/entities/boss_shard_golem.tscn")
const NPC_STORY_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_story.tscn")
const NPC_AMBIENT_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_ambient.tscn")
const NPC_BLACKSMITH_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_blacksmith.tscn")
const NPC_MERCHANT_SCENE: PackedScene = preload("res://scenes/modular/entities/npc_merchant.tscn")

@export var arena_size: float = 96.0

const COL_WALL := Color(0.60, 0.63, 0.68)
const COL_WALL_DARK := Color(0.42, 0.45, 0.50)
const COL_RAMP_GENTLE := Color(0.32, 0.62, 0.48)
const COL_RAMP_MED := Color(0.74, 0.64, 0.28)
const COL_RAMP_STEEP := Color(0.74, 0.34, 0.30)
const COL_ORANGE := Color(0.84, 0.48, 0.22)
const COL_TEAL := Color(0.24, 0.62, 0.58)


func _ready() -> void:
	_rebuild_gym()


func _rebuild_gym() -> void:
	var old := get_node_or_null(GENERATED_NAME)
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)

	_build_floor_and_perimeter(root)
	_build_distance_ruler(root)
	_build_ramp_and_elevation_zone(root)
	_build_wall_and_crouch_zone(root)
	_build_jump_and_step_zone(root)
	_build_interactables_zone(root)
	_build_entities_zone(root)
	_build_boss_arena_zone(root)
	_build_nature_texture_and_grass_showcase(root)


func _build_floor_and_perimeter(parent: Node3D) -> void:
	var half := arena_size * 0.5
	_place_block(parent, Vector3(0.0, -1.0, 0.0), Vector3(arena_size, 1.0, arena_size), Color(0.42, 0.45, 0.48))

	# Visual 6m checkerboard grid overlay
	var tile := 6.0
	var count := int(arena_size / tile)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for gz in range(count):
		for gx in range(count):
			if (gx + gz) % 2 == 0:
				continue
			var x0 := -half + gx * tile
			var z0 := -half + gz * tile
			var x1 := x0 + tile
			var z1 := z0 + tile
			var y := 0.008
			for v in [
				Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1),
				Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1),
			]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var grid_mi := MeshInstance3D.new()
	grid_mi.name = "FloorGrid"
	grid_mi.mesh = st.commit()
	grid_mi.material_override = PsxTexturePalette.make_psx_material(Color(0.52, 0.55, 0.60), "flagstone_floor", 0.42)
	grid_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(grid_mi)

	var wall_h := 5.0
	_place_wall(parent, Vector3(0.0, 0.0, -half - 0.5), Vector3(arena_size + 2.0, wall_h, 1.0), COL_WALL_DARK)
	_place_wall(parent, Vector3(0.0, 0.0, half + 0.5), Vector3(arena_size + 2.0, wall_h, 1.0), COL_WALL_DARK)
	_place_wall(parent, Vector3(-half - 0.5, 0.0, 0.0), Vector3(1.0, wall_h, arena_size), COL_WALL_DARK)
	_place_wall(parent, Vector3(half + 0.5, 0.0, 0.0), Vector3(1.0, wall_h, arena_size), COL_WALL_DARK)


func _build_distance_ruler(parent: Node3D) -> void:
	var lane := Node3D.new()
	lane.name = "DistanceRuler"
	parent.add_child(lane)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.88, 0.90, 0.86)
	rmat.roughness = 0.80

	for meters in range(0, 13, 2):
		var z := 4.0 - float(meters)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.2, 0.012, 0.08)
		mi.mesh = bm
		mi.material_override = rmat
		mi.position = Vector3(0.0, 0.015, z)
		lane.add_child(mi)
		_add_zone_sign(lane, "%dm" % meters, Vector3(-2.1, 0.12, z), 24)


func _build_ramp_and_elevation_zone(parent: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "RampAndElevationZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "RAMPS, STAIRS & DROP TEST", Vector3(-16.0, 4.4, -14.0), 42)

	_place_ramp(zone, Vector3(-22.0, 0.0, -14.0), 3.6, 2.4, 9.0, COL_RAMP_GENTLE)
	_place_block(zone, Vector3(-22.0, 0.0, -22.5), Vector3(6.6, 2.4, 8.0), COL_WALL)
	_add_zone_sign(zone, "15 deg", Vector3(-22.0, 1.4, -9.2), 28)

	_place_block(zone, Vector3(-11.0, 0.0, -22.5), Vector3(15.4, 3.6, 8.0), COL_WALL)

	_place_ramp(zone, Vector3(-16.0, 0.0, -15.1), 3.6, 3.6, 6.8, COL_RAMP_MED)
	_add_zone_sign(zone, "28 deg", Vector3(-16.0, 1.6, -11.3), 28)

	_place_ramp(zone, Vector3(-10.5, 0.0, -16.7), 3.2, 3.6, 3.6, COL_RAMP_STEEP)
	_add_zone_sign(zone, "45 deg", Vector3(-10.5, 1.6, -14.5), 26)
	_place_ramp(zone, Vector3(-6.0, 0.0, -17.25), 3.2, 3.6, 2.5, COL_RAMP_STEEP)
	_add_zone_sign(zone, "55 deg (slip)", Vector3(-6.0, 1.6, -15.5), 24)

	var stairs := STAIRS_SCENE.instantiate()
	stairs.position = Vector3(-13.0, 0.0, -28.0)
	stairs.set("step_count", 8)
	stairs.set("stair_width", 3.2)
	stairs.set("step_height", 0.30)
	stairs.set("step_depth", 0.55)
	stairs.set("base_height", 3.6)
	stairs.set("albedo_color", COL_TEAL)
	zone.add_child(stairs)

	_place_block(zone, Vector3(-20.0, 0.0, -29.5), Vector3(7.0, 6.0, 5.5), COL_WALL_DARK)
	_add_zone_sign(zone, "6m HARD LANDING DROP", Vector3(-20.0, 6.9, -26.8), 32)


func _build_wall_and_crouch_zone(parent: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "WallAndCrouchZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "WALLS & CROUCH TUNNEL", Vector3(-22.0, 4.2, 8.0), 40)

	_place_wall(zone, Vector3(-26.0, 0.0, 8.0), Vector3(0.9, 4.0, 12.0), COL_WALL)
	_place_wall(zone, Vector3(-22.1, 0.0, 8.0), Vector3(0.9, 4.0, 10.0), COL_WALL)
	_place_wall(zone, Vector3(-16.0, 0.0, 4.0), Vector3(7.0, 3.5, 0.8), COL_WALL)
	_place_wall(zone, Vector3(-12.5, 0.0, 8.0), Vector3(0.8, 3.5, 8.0), COL_WALL)

	var tunnel := TUNNEL_SCENE.instantiate()
	tunnel.position = Vector3(-17.5, 0.0, 11.5)
	zone.add_child(tunnel)
	_add_zone_sign(zone, "CROUCH ONLY (1.44m)", Vector3(-17.5, 3.25, 14.3), 28)


func _build_jump_and_step_zone(parent: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "JumpZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "JUMP & LEDGE GYM", Vector3(-6.0, 3.8, 18.0), 36)

	_place_block(zone, Vector3(-10.0, 0.0, 18.0), Vector3(2.4, 0.80, 2.4), COL_ORANGE)
	_place_block(zone, Vector3(-6.8, 0.0, 18.0), Vector3(2.4, 1.50, 2.4), COL_ORANGE)
	_place_block(zone, Vector3(-3.2, 0.0, 18.0), Vector3(2.8, 2.20, 2.8), COL_TEAL)
	_place_block(zone, Vector3(2.4, 0.0, 18.0), Vector3(3.2, 2.20, 3.2), COL_TEAL)
	_add_zone_sign(zone, "2.8m GAP", Vector3(-0.4, 2.55, 18.0), 26)

	_add_zone_sign(zone, "VAULT RULE TEST (3/4 HEIGHT ~1.34m + MID-AIR CLIMB)", Vector3(13.5, 3.6, 15.0), 34)
	_place_block(zone, Vector3(7.0, 0.0, 14.5), Vector3(3.4, 0.85, 0.45), COL_WALL_DARK)
	_add_zone_sign(zone, "0.85m (JUMP ONLY)", Vector3(7.0, 1.30, 14.5), 22)
	_place_block(zone, Vector3(11.4, 0.0, 14.5), Vector3(3.6, 1.34, 0.48), COL_ORANGE)
	_add_zone_sign(zone, "1.34m VAULT (3/4)", Vector3(11.4, 1.78, 14.5), 24)
	_place_block(zone, Vector3(15.8, 0.0, 14.5), Vector3(3.2, 1.34, 2.8), COL_TEAL)
	_add_zone_sign(zone, "1.34m CLIMB (3/4)", Vector3(15.8, 1.82, 14.5), 24)
	_place_block(zone, Vector3(20.2, 0.0, 14.5), Vector3(3.4, 2.15, 3.0), COL_WALL_DARK)
	_add_zone_sign(zone, "2.15m (MID-AIR CLIMB)", Vector3(20.2, 2.65, 14.5), 22)


func _build_interactables_zone(parent: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "InteractablesZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "INTERACTABLES (E / Y)", Vector3(5.0, 4.2, -16.0), 40)

	var hinged := HINGED_DOOR_SCENE.instantiate()
	hinged.position = Vector3(-1.5, 0.0, -16.0)
	zone.add_child(hinged)

	var gate := SLIDING_GATE_SCENE.instantiate()
	gate.position = Vector3(6.5, 0.0, -16.0)
	zone.add_child(gate)

	var chest := CHEST_SCENE.instantiate()
	chest.position = Vector3(12.2, 0.0, -14.5)
	zone.add_child(chest)

	_place_pickup(zone, Vector3(1.8, 0.0, -9.5), "Wither Shard (+50)", "", 1, 50, 0, Color(0.35, 0.95, 0.82), 180)
	_place_pickup(zone, Vector3(4.5, 0.0, -9.5), "Crimson Vial", "crimson_vial", 1, 0, 0, Color(0.95, 0.28, 0.28), 180)
	_place_pickup(zone, Vector3(7.2, 0.0, -9.5), "Iron Shrine Relic", "iron_relic", 1, 0, 0, Color(0.78, 0.86, 0.96), 0)
	_place_pickup(zone, Vector3(9.9, 0.0, -9.5), "Coin Pouch (+75)", "", 1, 0, 75, Color(0.98, 0.82, 0.30), 180)
	_place_pickup(zone, Vector3(12.6, 0.0, -9.5), "Ashen Iron Greaves", "iron_greaves", 1, 0, 0, Color(0.76, 0.78, 0.84), 0)
	_place_pickup(zone, Vector3(7.6, 0.0, -3.5), "Cavalry Saber (1H)", "duelist_saber", 1, 0, 0, Color(0.86, 0.84, 0.74), 0)
	_place_pickup(zone, Vector3(9.8, 0.0, -3.5), "Iron Dagger (1H)", "iron_dagger", 1, 0, 0, Color(0.76, 0.80, 0.84), 0)

	var broadsword := BROADSWORD_SCENE.instantiate()
	broadsword.position = Vector3(3.0, 0.0, -3.5)
	zone.add_child(broadsword)

	var greatsword := DRAGONSLAYER_SCENE.instantiate()
	greatsword.position = Vector3(5.4, 0.0, -3.5)
	zone.add_child(greatsword)


func _build_entities_zone(parent: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "EntitiesZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "COMBAT & ENTITIES (VISION CONE 2s / R3 LOCK-ON)", Vector3(19.0, 4.4, 2.0), 38)

	_place_block(zone, Vector3(19.0, 0.0, -8.5), Vector3(18.0, 0.24, 0.35), COL_WALL_DARK)
	_place_block(zone, Vector3(19.0, 0.0, 12.5), Vector3(18.0, 0.24, 0.35), COL_WALL_DARK)

	if Engine.is_editor_hint():
		return

	var dummy := DUMMY_SCENE.instantiate()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(13.5, 0.1, -2.5)
	dummy.set("initial_facing_yaw", -PI * 0.5)
	zone.add_child(dummy)

	# Spawn a pack of PSX Skeleton enemies patrolling the combat gym with staggered timings
	var skeleton_spawns := [
		{"name": "Skeleton_1", "pos": Vector3(19.0, 0.1,  2.5), "patrol": 3.0, "dir":  1.0, "yaw": -PI * 0.50},
		{"name": "Skeleton_2", "pos": Vector3(24.5, 0.1, -3.5), "patrol": 3.2, "dir": -1.0, "yaw": -PI * 0.65},
		{"name": "Skeleton_3", "pos": Vector3(24.5, 0.1,  7.5), "patrol": 3.2, "dir":  1.0, "yaw": -PI * 0.35},
		{"name": "Skeleton_4", "pos": Vector3(32.5, 0.1, -1.0), "patrol": 3.8, "dir": -1.0, "yaw": -PI * 0.50},
		{"name": "Skeleton_5", "pos": Vector3(32.5, 0.1,  5.5), "patrol": 3.8, "dir":  1.0, "yaw": -PI * 0.50},
	]
	for sp in skeleton_spawns:
		var skel_enemy := GUARD_SCENE.instantiate()
		skel_enemy.name = sp["name"]
		skel_enemy.position = sp["pos"]
		skel_enemy.set("patrol_radius", sp["patrol"])
		skel_enemy.set("initial_patrol_dir", sp["dir"])
		skel_enemy.set("initial_facing_yaw", sp["yaw"])
		zone.add_child(skel_enemy)

	# 3 Distinct Enemy Archetypes right in the Eastern Combat Yard:
	var hound := WITHER_HOUND_SCENE.instantiate()
	hound.name = "WitherHound_1"
	hound.position = Vector3(20.5, 0.1, -6.2)
	hound.set("patrol_radius", 3.4)
	hound.set("initial_patrol_dir", 1.0)
	hound.set("initial_facing_yaw", -PI * 0.55)
	zone.add_child(hound)

	var shield_knight := SHIELD_KNIGHT_SCENE.instantiate()
	shield_knight.name = "ShieldKnight_1"
	shield_knight.position = Vector3(28.5, 0.1, 2.2)
	shield_knight.set("patrol_radius", 2.4)
	shield_knight.set("initial_patrol_dir", -1.0)
	shield_knight.set("initial_facing_yaw", -PI * 0.50)
	zone.add_child(shield_knight)

	var acolyte := ACOLYTE_SCENE.instantiate()
	acolyte.name = "ArcaneAcolyte_1"
	acolyte.position = Vector3(36.0, 0.1, 2.2)
	acolyte.set("patrol_radius", 2.8)
	acolyte.set("initial_patrol_dir", 1.0)
	acolyte.set("initial_facing_yaw", -PI * 0.50)
	zone.add_child(acolyte)

	var npc := NPC_STORY_SCENE.instantiate()
	npc.name = "TestNPC_Claude"
	npc.position = Vector3(-4.2, 0.1, 1.8)
	zone.add_child(npc)

	var ambient_npc := NPC_AMBIENT_SCENE.instantiate()
	ambient_npc.name = "AmbientNPC_Scout"
	ambient_npc.position = Vector3(-7.6, 0.1, 2.4)
	zone.add_child(ambient_npc)

	var blacksmith := NPC_BLACKSMITH_SCENE.instantiate()
	blacksmith.name = "NPC_Blacksmith"
	blacksmith.position = Vector3(-4.8, 0.1, -3.2)
	zone.add_child(blacksmith)

	var merchant := NPC_MERCHANT_SCENE.instantiate()
	merchant.name = "NPC_Merchant"
	merchant.position = Vector3(-8.2, 0.1, -3.2)
	zone.add_child(merchant)


func _build_boss_arena_zone(parent: Node3D) -> void:
	# Dedicated open Boss Arena in North-East quadrant (far enough from spawn so player gears up first!)
	var zone := Node3D.new()
	zone.name = "BossArenaZone"
	parent.add_child(zone)
	var arena_center := Vector3(24.0, 0.0, -32.0)
	_add_zone_sign(zone, "BOSS ARENA  ·  SHARD GOLEM (1000 HP)", arena_center + Vector3(0.0, 7.6, 8.0), 42)

	# Ancient stone perimeter pillars framing the encounter circle
	for i in range(8):
		var a := (float(i) / 8.0) * TAU
		if absf(sin(a)) < 0.35 and cos(a) > 0.0:
			continue # Leave wide entrance on South side!
		var ppos := arena_center + Vector3(sin(a) * 15.5, 0.0, cos(a) * 15.5)
		_place_block(zone, ppos, Vector3(1.8, 5.2, 1.8), COL_WALL_DARK)

	if Engine.is_editor_hint():
		return

	var boss := BOSS_SHARD_GOLEM_SCENE.instantiate()
	boss.name = "BossShardGolem"
	boss.position = arena_center + Vector3(0.0, 0.1, -2.5)
	zone.add_child(boss)


# ---------------------------------------------------------------------------
# MODULAR INSTANCING HELPERS
# ---------------------------------------------------------------------------

func _place_block(parent: Node3D, pos: Vector3, sz: Vector3, col: Color) -> void:
	var b := BLOCK_SCENE.instantiate()
	b.position = pos
	b.set("block_size", sz)
	b.set("albedo_color", col)
	parent.add_child(b)


func _place_wall(parent: Node3D, pos: Vector3, sz: Vector3, col: Color) -> void:
	var w := WALL_SCENE.instantiate()
	w.position = pos
	w.set("block_size", sz)
	w.set("albedo_color", col)
	parent.add_child(w)


func _place_ramp(parent: Node3D, pos: Vector3, w: float, h: float, l: float, col: Color) -> void:
	var r := RAMP_SCENE.instantiate()
	r.position = pos
	r.set("width", w)
	r.set("height", h)
	r.set("length", l)
	r.set("albedo_color", col)
	parent.add_child(r)


func _place_pickup(parent: Node3D, pos: Vector3, label: String, iid: String, amt: int, shards: int, coins: int, glow: Color, respawn: int) -> void:
	var p := PICKUP_SCENE.instantiate()
	p.position = pos
	p.set("item_name", label)
	p.set("item_id", iid)
	p.set("grant_amount", amt)
	p.set("grant_withershards", shards)
	p.set("grant_coins", coins)
	p.set("glow_color", glow)
	p.set("respawn_ticks", respawn)
	parent.add_child(p)


func _add_zone_sign(parent: Node3D, text: String, pos: Vector3, font_sz: int) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.font_size = font_sz
	lbl.outline_size = 8
	lbl.modulate = Color(0.88, 0.94, 0.92)
	parent.add_child(lbl)


func _build_nature_texture_and_grass_showcase(parent: Node3D) -> void:
	var nature := Node3D.new()
	nature.name = "NatureShowcase"
	parent.add_child(nature)

	# 1. Lush swaying knee-high (<= 0.48m) 1-triangle PSX grass meadow hugging the Soul Shrine!
	var shrine_mat := MeshInstance3D.new()
	shrine_mat.name = "ShrineMeadowBase"
	var qm := BoxMesh.new()
	qm.size = Vector3(7.4, 0.02, 7.4)
	shrine_mat.mesh = qm
	shrine_mat.material_override = PsxTexturePalette.make_psx_material(Color.WHITE, "grass", 0.45)
	shrine_mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shrine_mat.position = Vector3(4.2, 0.012, 1.5)
	nature.add_child(shrine_mat)

	var grass_patch := PsxGrassPatch.new()
	grass_patch.name = "ShrineKneeHighGrass"
	grass_patch.position = Vector3(4.2, 0.02, 1.5)
	grass_patch.patch_size = Vector2(7.2, 7.2)
	grass_patch.blade_count = 3200
	grass_patch.max_height = 0.76
	grass_patch.min_height = 0.34
	grass_patch.clear_center_radius = 1.55
	grass_patch.patch_seed = 777
	nature.add_child(grass_patch)

	# 2. Walkable 10-Texture 32x32 PSX World Swatch Gallery (grass, cobblestone, dirt, sand, clay, wood, wood_planks, leaves, bedrock, roof)
	var swatches := ["grass", "cobblestone", "dirt", "sand", "clay", "wood", "wood_planks", "leaves", "bedrock", "roof"]
	var start_x := -11.25
	for i in range(swatches.size()):
		var pat: String = swatches[i]
		var sx := start_x + float(i) * 2.5
		var slab := MeshInstance3D.new()
		slab.name = "Swatch_" + pat
		var bm := BoxMesh.new()
		bm.size = Vector3(2.15, 0.04, 2.15)
		slab.mesh = bm
		slab.material_override = PsxTexturePalette.make_psx_material(Color.WHITE, pat, 0.50)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.position = Vector3(sx, 0.02, 11.8)
		nature.add_child(slab)
		_add_zone_sign(nature, pat.replace("_", " ").to_upper(), Vector3(sx, 0.65, 13.1), 21)
