@tool
extends Node3D

const GENERATED_NAME := "_GeneratedTestGym"
const DOOR_SCRIPT: Script = preload("res://scripts/world/interactable_door.gd")
const PICKUP_SCRIPT: Script = preload("res://scripts/world/pickup_item.gd")
const CHEST_SCRIPT: Script = preload("res://scripts/world/interactable_chest.gd")
const LEVER_SCRIPT: Script = preload("res://scripts/world/interactable_lever.gd")
const WEAPON_PICKUP_SCRIPT: Script = preload("res://scripts/world/weapon_pickup.gd")
const ENEMY_SCRIPT: Script = preload("res://scripts/entities/test_enemy.gd")
const NPC_SCRIPT: Script = preload("res://scripts/entities/test_npc.gd")

@export var arena_size: float = 96.0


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

	var m := _create_materials()
	_build_floor_and_perimeter(root, m)
	_build_distance_ruler(root, m)
	_build_ramp_and_elevation_zone(root, m)
	_build_wall_and_crouch_zone(root, m)
	_build_jump_and_step_zone(root, m)
	_build_interactables_zone(root, m)
	_build_entities_zone(root, m)


func _create_materials() -> Dictionary:
	return {
		"floor_a": _mat(Color(0.42, 0.45, 0.48), 0.88),
		"floor_b": _mat(Color(0.50, 0.53, 0.57), 0.88),
		"ruler": _mat(Color(0.88, 0.90, 0.86), 0.80),
		"wall": _mat(Color(0.60, 0.63, 0.68), 0.86),
		"wall_dark": _mat(Color(0.42, 0.45, 0.50), 0.88),
		"ramp_gentle": _mat(Color(0.32, 0.62, 0.48), 0.82),
		"ramp_med": _mat(Color(0.74, 0.64, 0.28), 0.82),
		"ramp_steep": _mat(Color(0.74, 0.34, 0.30), 0.82),
		"box_orange": _mat(Color(0.84, 0.48, 0.22), 0.80),
		"box_teal": _mat(Color(0.24, 0.62, 0.58), 0.80),
		"wood": _mat(Color(0.32, 0.22, 0.14), 0.86),
		"iron": _mat(Color(0.14, 0.16, 0.18), 0.55, 0.45),
		"brass": _mat(Color(0.72, 0.58, 0.26), 0.40, 0.60),
		"shard_glow": _emissive_mat(Color(0.35, 0.95, 0.82), Color(0.22, 0.88, 0.72), 2.4),
		"vial_glow": _emissive_mat(Color(0.95, 0.28, 0.28), Color(0.90, 0.18, 0.18), 2.2),
		"blade_glow": _emissive_mat(Color(0.78, 0.86, 0.96), Color(0.45, 0.65, 0.92), 1.8),
		"coin_glow": _emissive_mat(Color(0.98, 0.82, 0.30), Color(0.92, 0.72, 0.18), 2.1),
		"armor_glow": _emissive_mat(Color(0.76, 0.78, 0.84), Color(0.56, 0.64, 0.78), 1.6),
	}


# ---------------------------------------------------------------------------
# 1. SPACIOUS 96x96m CHECKERED GREYBOX FLOOR & PERIMETER WALLS
# ---------------------------------------------------------------------------

func _build_floor_and_perimeter(parent: Node3D, m: Dictionary) -> void:
	var half := arena_size * 0.5
	# Single clean trimesh/box collision floor
	_static_box(parent, Vector3(0.0, -0.5, 0.0), Vector3(arena_size, 1.0, arena_size), m["floor_a"])

	# Visual 6m grid checker overlay strips so speed & distance are always readable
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
	grid_mi.material_override = m["floor_b"]
	parent.add_child(grid_mi)

	# Perimeter walls (height 5m)
	var wall_h := 5.0
	_static_box(parent, Vector3(0.0, wall_h * 0.5, -half - 0.5), Vector3(arena_size + 2.0, wall_h, 1.0), m["wall_dark"])
	_static_box(parent, Vector3(0.0, wall_h * 0.5, half + 0.5), Vector3(arena_size + 2.0, wall_h, 1.0), m["wall_dark"])
	_static_box(parent, Vector3(-half - 0.5, wall_h * 0.5, 0.0), Vector3(1.0, wall_h, arena_size), m["wall_dark"])
	_static_box(parent, Vector3(half + 0.5, wall_h * 0.5, 0.0), Vector3(1.0, wall_h, arena_size), m["wall_dark"])


# ---------------------------------------------------------------------------
# 2. DISTANCE RULER LANE (Roll / Sprint calibration: 0m -> 12m north of spawn)
# ---------------------------------------------------------------------------

func _build_distance_ruler(parent: Node3D, m: Dictionary) -> void:
	var lane := Node3D.new()
	lane.name = "DistanceRuler"
	parent.add_child(lane)

	for meters in range(0, 13, 2):
		var z := 4.0 - float(meters)
		_mesh_box(lane, Vector3(0.0, 0.015, z), Vector3(3.2, 0.012, 0.08), m["ruler"])
		_add_zone_sign(lane, "%dm" % meters, Vector3(-2.1, 0.12, z), 24)


# ---------------------------------------------------------------------------
# 3. NORTH-WEST: RAMPS (15 / 28 / 45 / 55 deg), STAIRS & HIGH DROP LEDGE
# ---------------------------------------------------------------------------

func _build_ramp_and_elevation_zone(parent: Node3D, m: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "RampAndElevationZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "RAMPS, STAIRS & DROP TEST", Vector3(-16.0, 4.4, -14.0), 42)

	# Gentle 15-deg ramp (run 9m, rise 2.4m) -> Platform A (y = 2.4, front edge z = -18.5)
	_static_wedge_ramp(zone, Vector3(-22.0, 0.0, -14.0), 3.6, 2.4, 9.0, m["ramp_gentle"])
	_static_box(zone, Vector3(-22.0, 1.2, -22.5), Vector3(6.6, 2.4, 8.0), m["wall"])
	_add_zone_sign(zone, "15 deg", Vector3(-22.0, 1.4, -9.2), 28)

	# Upper +3.6m deck shared cleanly by 28 / 45 / 55 deg ramps (all top edges flush at z = -18.5)
	_static_box(zone, Vector3(-11.0, 1.8, -22.5), Vector3(15.4, 3.6, 8.0), m["wall"])

	# Medium 28-deg ramp (run 6.8m, rise 3.6m)
	_static_wedge_ramp(zone, Vector3(-16.0, 0.0, -15.1), 3.6, 3.6, 6.8, m["ramp_med"])
	_add_zone_sign(zone, "28 deg", Vector3(-16.0, 1.6, -11.3), 28)

	# Steep 45-deg ramp (walk limit check) & 55-deg unwalkable ramp
	_static_wedge_ramp(zone, Vector3(-10.5, 0.0, -16.7), 3.2, 3.6, 3.6, m["ramp_steep"])
	_add_zone_sign(zone, "45 deg", Vector3(-10.5, 1.6, -14.5), 26)
	_static_wedge_ramp(zone, Vector3(-6.0, 0.0, -17.25), 3.2, 3.6, 2.5, m["ramp_steep"])
	_add_zone_sign(zone, "55 deg (slip)", Vector3(-6.0, 1.6, -15.5), 24)

	# Stepped staircase climbing from Platform B (+3.6m) up to High Drop Deck (+6.0m)
	for i in range(8):
		var sy := 3.6 + (float(i) + 0.5) * 0.30
		var sx := -13.0 - float(i) * 0.55
		_static_box(zone, Vector3(sx, sy * 0.5, -28.0), Vector3(0.65, sy, 3.2), m["box_teal"])
	# High drop deck (+6.0m — triggers LandHard drop animation!)
	_static_box(zone, Vector3(-20.0, 3.0, -29.5), Vector3(7.0, 6.0, 5.5), m["wall_dark"])
	_add_zone_sign(zone, "6m HARD LANDING DROP", Vector3(-20.0, 6.9, -26.8), 32)


# ---------------------------------------------------------------------------
# 4. WEST: WALLS, CORRIDOR CAMERA TEST & CROUCH CLEARANCE TUNNEL
# ---------------------------------------------------------------------------

func _build_wall_and_crouch_zone(parent: Node3D, m: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "WallAndCrouchZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "WALLS & CROUCH TUNNEL", Vector3(-22.0, 4.2, 8.0), 40)

	# L-shaped cover walls & narrow camera-collision corridor (width 3.0m)
	_static_box(zone, Vector3(-26.0, 2.0, 8.0), Vector3(0.9, 4.0, 12.0), m["wall"])
	_static_box(zone, Vector3(-22.1, 2.0, 8.0), Vector3(0.9, 4.0, 10.0), m["wall"])
	_static_box(zone, Vector3(-16.0, 1.75, 4.0), Vector3(7.0, 3.5, 0.8), m["wall"])
	_static_box(zone, Vector3(-12.5, 1.75, 8.0), Vector3(0.8, 3.5, 8.0), m["wall"])

	# Low Crouch Clearance Tunnel (opening height = 1.44m -> blocked standing 1.78m, passable crouched 1.24m!)
	var tx := -17.5
	var tz := 11.5
	_static_box(zone, Vector3(tx - 1.6, 1.4, tz), Vector3(0.7, 2.8, 5.5), m["wall_dark"])
	_static_box(zone, Vector3(tx + 1.6, 1.4, tz), Vector3(0.7, 2.8, 5.5), m["wall_dark"])
	_static_box(zone, Vector3(tx, 2.12, tz), Vector3(3.9, 1.36, 5.5), m["box_orange"])
	_add_zone_sign(zone, "CROUCH ONLY (1.44m)", Vector3(tx, 3.25, tz + 2.8), 28)


# ---------------------------------------------------------------------------
# 5. SOUTH-WEST: JUMP BOXES & GAP PLATFORMS
# ---------------------------------------------------------------------------

func _build_jump_and_step_zone(parent: Node3D, m: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "JumpZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "JUMP & LEDGE GYM", Vector3(-6.0, 3.8, 18.0), 36)

	# Ascending jump crates (0.8m -> 1.5m -> 2.2m)
	_static_box(zone, Vector3(-10.0, 0.40, 18.0), Vector3(2.4, 0.80, 2.4), m["box_orange"])
	_static_box(zone, Vector3(-6.8, 0.75, 18.0), Vector3(2.4, 1.50, 2.4), m["box_orange"])
	_static_box(zone, Vector3(-3.2, 1.10, 18.0), Vector3(2.8, 2.20, 2.8), m["box_teal"])
	# 2.8m sprint-jump gap to landing platform
	_static_box(zone, Vector3(2.4, 1.10, 18.0), Vector3(3.2, 2.20, 3.2), m["box_teal"])
	_add_zone_sign(zone, "2.8m GAP", Vector3(-0.4, 2.55, 18.0), 26)

	# VAULT & LEDGE THRESHOLD GYM (3/4 player height = ~1.34m; Jump + Move toward wall!)
	_add_zone_sign(zone, "VAULT RULE TEST (3/4 HEIGHT ~1.34m + MOVE + JUMP)", Vector3(13.5, 3.6, 15.0), 34)
	# 1. Below threshold (0.85m -> normal Jump only!)
	_static_box(zone, Vector3(7.0, 0.425, 14.5), Vector3(3.4, 0.85, 0.45), m["wall_dark"])
	_add_zone_sign(zone, "0.85m (JUMP ONLY)", Vector3(7.0, 1.30, 14.5), 22)
	# 2. Exact 3/4 player height thin barrier (1.34m -> VaultOver!)
	_static_box(zone, Vector3(11.4, 0.67, 14.5), Vector3(3.6, 1.34, 0.48), m["box_orange"])
	_add_zone_sign(zone, "1.34m VAULT (3/4)", Vector3(11.4, 1.78, 14.5), 24)
	# 3. Exact 3/4 player height solid platform (1.34m -> LedgeMantle!)
	_static_box(zone, Vector3(15.8, 0.67, 14.5), Vector3(3.2, 1.34, 2.8), m["box_teal"])
	_add_zone_sign(zone, "1.34m CLIMB (3/4)", Vector3(15.8, 1.82, 14.5), 24)
	# 4. Above threshold (2.15m -> normal Jump only!)
	_static_box(zone, Vector3(20.2, 1.075, 14.5), Vector3(3.4, 2.15, 3.0), m["wall_dark"])
	_add_zone_sign(zone, "2.15m (JUMP ONLY)", Vector3(20.2, 2.65, 14.5), 22)


# ---------------------------------------------------------------------------
# 6. NORTH: INTERACTABLE OBJECTS (Door, Lever + Gate, Chest, Pickups)
# ---------------------------------------------------------------------------

func _build_interactables_zone(parent: Node3D, m: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "InteractablesZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "INTERACTABLES (E / Y)", Vector3(5.0, 4.2, -16.0), 40)

	# A. Freestanding framed hinged door
	var door_wall := Node3D.new()
	door_wall.name = "TestDoorFrame"
	door_wall.position = Vector3(-1.5, 0.0, -16.0)
	zone.add_child(door_wall)
	_static_box(door_wall, Vector3(-1.9, 1.6, 0.0), Vector3(2.4, 3.2, 0.45), m["wall"])
	_static_box(door_wall, Vector3(1.9, 1.6, 0.0), Vector3(2.4, 3.2, 0.45), m["wall"])
	_static_box(door_wall, Vector3(0.0, 2.82, 0.0), Vector3(1.5, 0.76, 0.45), m["wall"])

	var door_pivot := Node3D.new()
	door_pivot.name = "TestDoorPivot"
	door_pivot.position = Vector3(-0.66, 0.0, 0.0)
	door_pivot.set_script(DOOR_SCRIPT)
	door_wall.add_child(door_pivot)

	var door_body := StaticBody3D.new()
	door_body.position = Vector3(0.66, 1.20, 0.0)
	door_pivot.add_child(door_body)
	_mesh_box(door_body, Vector3.ZERO, Vector3(1.30, 2.38, 0.12), m["wood"])
	_mesh_box(door_body, Vector3(0.48, -0.05, 0.10), Vector3(0.10, 0.10, 0.10), m["brass"])
	_mesh_box(door_body, Vector3(0.48, -0.05, -0.10), Vector3(0.10, 0.10, 0.10), m["brass"])
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.30, 2.38, 0.14)
	dcol.shape = dbox
	door_body.add_child(dcol)

	# B. Lever + Linked Sliding Stone Gate
	var gate_root := Node3D.new()
	gate_root.name = "LeverGateSetup"
	gate_root.position = Vector3(6.5, 0.0, -16.0)
	zone.add_child(gate_root)
	_static_box(gate_root, Vector3(-2.1, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), m["wall_dark"])
	_static_box(gate_root, Vector3(2.1, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), m["wall_dark"])
	_static_box(gate_root, Vector3(0.0, 4.2, 0.0), Vector3(5.0, 0.7, 0.9), m["wall_dark"])

	var gate := StaticBody3D.new()
	gate.name = "SlidingGate"
	gate.position = Vector3(0.0, 1.85, 0.0)
	gate_root.add_child(gate)
	_mesh_box(gate, Vector3.ZERO, Vector3(3.4, 3.7, 0.36), m["iron"])
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(3.4, 3.7, 0.36)
	gcol.shape = gbox
	gate.add_child(gcol)

	var lever := StaticBody3D.new()
	lever.name = "GateLever"
	lever.position = Vector3(-2.6, 0.0, 1.6)
	lever.set_script(LEVER_SCRIPT)
	lever.set("linked_gate_path", NodePath("../SlidingGate"))
	gate_root.add_child(lever)
	_mesh_box(lever, Vector3(0.0, 0.45, 0.0), Vector3(0.50, 0.90, 0.50), m["wall_dark"])
	var lcol := CollisionShape3D.new()
	var lbox := BoxShape3D.new()
	lbox.size = Vector3(0.52, 0.92, 0.52)
	lcol.shape = lbox
	lcol.position.y = 0.46
	lever.add_child(lcol)
	var handle_pivot := Node3D.new()
	handle_pivot.name = "HandlePivot"
	handle_pivot.position = Vector3(0.0, 0.88, 0.0)
	handle_pivot.rotation.x = deg_to_rad(-42.0)
	lever.add_child(handle_pivot)
	_mesh_box(handle_pivot, Vector3(0.0, 0.32, 0.0), Vector3(0.08, 0.64, 0.08), m["iron"])
	_mesh_box(handle_pivot, Vector3(0.0, 0.66, 0.0), Vector3(0.18, 0.12, 0.12), m["brass"])

	# C. Interactable Treasure Chest
	var chest := StaticBody3D.new()
	chest.name = "TestChest"
	chest.position = Vector3(12.2, 0.0, -14.5)
	chest.set_script(CHEST_SCRIPT)
	zone.add_child(chest)
	_mesh_box(chest, Vector3(0.0, 0.32, 0.0), Vector3(1.18, 0.64, 0.72), m["wood"])
	_mesh_box(chest, Vector3(-0.42, 0.32, 0.0), Vector3(0.08, 0.66, 0.75), m["iron"])
	_mesh_box(chest, Vector3(0.42, 0.32, 0.0), Vector3(0.08, 0.66, 0.75), m["iron"])
	_mesh_box(chest, Vector3(0.0, 0.48, 0.38), Vector3(0.16, 0.18, 0.06), m["brass"])
	var ccol := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.20, 0.85, 0.75)
	ccol.shape = cbox
	ccol.position.y = 0.42
	chest.add_child(ccol)
	var lid := Node3D.new()
	lid.name = "LidPivot"
	lid.position = Vector3(0.0, 0.64, -0.36)
	chest.add_child(lid)
	_mesh_box(lid, Vector3(0.0, 0.12, 0.36), Vector3(1.22, 0.24, 0.74), m["wood"])
	_mesh_box(lid, Vector3(-0.42, 0.12, 0.36), Vector3(0.09, 0.26, 0.77), m["iron"])
	_mesh_box(lid, Vector3(0.42, 0.12, 0.36), Vector3(0.09, 0.26, 0.77), m["iron"])
	var glow := OmniLight3D.new()
	glow.name = "LootGlow"
	glow.position = Vector3(0.0, 0.75, 0.0)
	glow.light_color = Color(1.0, 0.82, 0.34)
	glow.light_energy = 2.2
	glow.omni_range = 4.5
	chest.add_child(glow)

	# D. Ground/pedestal Pickups wired directly into InventorySystem & dual currency
	_build_pickup(zone, Vector3(1.8, 0.0, -9.5), "Wither Shard (+50)", m["shard_glow"], 180, "", 1, 50, 0)
	_build_pickup(zone, Vector3(4.5, 0.0, -9.5), "Crimson Vial", m["vial_glow"], 180, "crimson_vial", 1, 0, 0)
	_build_pickup(zone, Vector3(7.2, 0.0, -9.5), "Iron Shrine Relic", m["blade_glow"], 0, "iron_relic", 1, 0, 0)
	_build_pickup(zone, Vector3(9.9, 0.0, -9.5), "Coin Pouch (+75)", m["coin_glow"], 180, "", 1, 0, 75)
	_build_pickup(zone, Vector3(12.6, 0.0, -9.5), "Ashen Iron Greaves", m["armor_glow"], 0, "iron_greaves", 1, 0, 0)

	# E. Dragonslayer Greatsword planted dramatically in the earth near spawn/combat ring!
	var greatsword_pickup := Node3D.new()
	greatsword_pickup.name = "PlantedDragonslayer"
	greatsword_pickup.position = Vector3(5.2, 0.0, -3.5)
	greatsword_pickup.set_script(WEAPON_PICKUP_SCRIPT)
	zone.add_child(greatsword_pickup)


func _build_pickup(parent: Node3D, pos: Vector3, label: String, mat: Material, respawn: int, item_id: String = "", amount: int = 1, shards: int = 0, coins: int = 0) -> void:
	_static_box(parent, pos + Vector3(0.0, 0.14, 0.0), Vector3(0.75, 0.28, 0.75), _mat(Color(0.24, 0.27, 0.29), 0.92))
	var item := Node3D.new()
	item.name = "Pickup_" + label.replace(" ", "").replace("(", "").replace(")", "").replace("+", "")
	item.position = pos + Vector3(0.0, 0.28, 0.0)
	item.set_script(PICKUP_SCRIPT)
	item.set("item_name", label)
	item.set("item_id", item_id)
	item.set("grant_amount", amount)
	item.set("grant_withershards", shards)
	item.set("grant_coins", coins)
	item.set("respawn_ticks", respawn)
	parent.add_child(item)

	var vis := Node3D.new()
	vis.name = "Visual"
	vis.position.y = 0.55
	item.add_child(vis)

	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.26, 0.36, 0.26)
	mi.mesh = pm
	mi.material_override = mat
	vis.add_child(mi)


# ---------------------------------------------------------------------------
# 7. EAST: OTHER ENTITIES (Dummy, Sparring AI Enemy for i-frame/parry/R3, NPC)
# ---------------------------------------------------------------------------

func _build_entities_zone(parent: Node3D, m: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "EntitiesZone"
	parent.add_child(zone)
	_add_zone_sign(zone, "COMBAT & ENTITIES (R3 LOCK-ON / ROLL i-FRAMES)", Vector3(19.0, 4.4, 2.0), 38)

	# Low curb framing the sparring ring
	_static_box(zone, Vector3(19.0, 0.12, -8.5), Vector3(18.0, 0.24, 0.35), m["wall_dark"])
	_static_box(zone, Vector3(19.0, 0.12, 12.5), Vector3(18.0, 0.24, 0.35), m["wall_dark"])

	if Engine.is_editor_hint():
		return

	# 1. Stationary Combat Target Dummy (R1/R2 punch + R3 lock-on test)
	var dummy := CharacterBody3D.new()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(13.5, 0.1, -2.5)
	dummy.set_script(ENEMY_SCRIPT)
	dummy.set("entity_name", "Dummy")
	dummy.set("is_sparring_ai", false)
	dummy.set("armor_visible", false)
	dummy.set("cloak_color", Color(0.26, 0.28, 0.30))
	zone.add_child(dummy)

	# 2. Moving Sparring Guard (telegraphed attacks -> verify 13 roll i-frames, 8 recovery, parry & R3 lock-on!)
	var guard := CharacterBody3D.new()
	guard.name = "SparringGuard"
	guard.position = Vector3(21.5, 0.1, 2.5)
	guard.set_script(ENEMY_SCRIPT)
	guard.set("entity_name", "Sparring Guard")
	guard.set("is_sparring_ai", true)
	guard.set("has_vision_cone", true)
	guard.set("armor_visible", true)
	guard.set("cloak_color", Color(0.42, 0.12, 0.14))
	zone.add_child(guard)

	# 3. Dedicated Story NPC (FNV / Skyrim face-to-face camera & branching dialogue, hides 3rd-person player)
	var npc := CharacterBody3D.new()
	npc.name = "TestNPC_Claude"
	npc.position = Vector3(-4.2, 0.1, 1.8)
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_name", "Claude")
	npc.set("is_dedicated_npc", true)
	zone.add_child(npc)

	# 4. Minor Ambient NPC (keeps lightweight overhead bark without camera hijack)
	var ambient_npc := CharacterBody3D.new()
	ambient_npc.name = "AmbientNPC_Scout"
	ambient_npc.position = Vector3(-7.6, 0.1, 2.4)
	ambient_npc.set_script(NPC_SCRIPT)
	ambient_npc.set("npc_name", "Scout")
	ambient_npc.set("is_dedicated_npc", false)
	ambient_npc.set("tunic_color", Color(0.28, 0.26, 0.20))
	zone.add_child(ambient_npc)


# ---------------------------------------------------------------------------
# GEOMETRY HELPERS
# ---------------------------------------------------------------------------

func _mat(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _emissive_mat(albedo: Color, em: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = em
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	return m


func _mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	_mesh_box(sb, Vector3.ZERO, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)


func _static_wedge_ramp(parent: Node3D, base_center: Vector3, width: float, height: float, length: float, mat: Material) -> void:
	# Wedge climbing along -Z (low edge at +length/2, high edge at -length/2)
	var hw := width * 0.5
	var hl := length * 0.5
	var fl := Vector3(-hw, 0.0, hl)
	var fr := Vector3(hw, 0.0, hl)
	var bl := Vector3(-hw, 0.0, -hl)
	var br := Vector3(hw, 0.0, -hl)
	var tl := Vector3(-hw, height, -hl)
	var tr := Vector3(hw, height, -hl)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := [
		# Sloped top ramp face (outward normal +Y, +Z)
		[fl, tl, tr], [fl, tr, fr],
		# Back vertical wall (outward normal -Z)
		[br, tr, tl], [br, tl, bl],
		# Left triangle (outward normal -X)
		[bl, tl, fl],
		# Right triangle (outward normal +X)
		[fr, tr, br],
		# Bottom (outward normal -Y)
		[bl, fl, fr], [bl, fr, br],
	]
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var n := (c - a).cross(b - a).normalized()
		for v in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	var sb := StaticBody3D.new()
	sb.position = base_center
	parent.add_child(sb)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	sb.add_child(col)


func _add_zone_sign(parent: Node3D, text: String, pos: Vector3, font_sz: int) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.font_size = font_sz
	lbl.outline_size = 8
	lbl.modulate = Color(0.88, 0.94, 0.92)
	parent.add_child(lbl)
