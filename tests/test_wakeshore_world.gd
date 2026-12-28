extends SceneTree
# Headless verification for Chapter 1: WAKESHORE (Full-Scale 1440m x 928m Open World + Coding Quests Architecture)
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_wakeshore_world.gd

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _run() -> void:
	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	_assert_true(packed != null, "wakeshore.tscn must load cleanly")
	if packed == null:
		quit(1)
		return

	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(bool(world.get("landscape_only")), "Wakeshore must default to landscape_only=true")
	_assert_true(not bool(world.get("show_fog_and_mist")), "Fog & mist must default to off for clear full-map editor view")

	# 1. Lighting & PSX Ground-Bounce Check
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_assert_true(we != null and we.environment != null and not we.environment.fog_enabled, "WorldEnvironment fog_enabled must be false")
	if we and we.environment:
		_assert_true(we.environment.fog_depth_end >= 600.0, "Balanced open-world fog_depth_end must keep distant landmarks readable (>=600m)")
	var bounce := world.get_node_or_null("GroundBounceLight") as DirectionalLight3D
	_assert_true(bounce != null and not bounce.shadow_enabled and (-bounce.global_transform.basis.z).y > 0.85, "Upward PSX GroundBounceLight must illuminate tree undersides & shadows cleanly")

	# 2. 24 Chunked Terrain + Player-Centered Terrain Collision Bubble (distant chunks disabled!)
	var chunks_root := world.find_child("TerrainChunks", true, false)
	_assert_true(chunks_root != null and chunks_root.get_child_count() == 24, "Expected 24 (6x4) chunked terrain nodes")
	var active_cols: int = int(world.call("get_active_terrain_collider_count"))
	_assert_true(active_cols >= 2 and active_cols < 24, "Terrain collision bubble must keep nearby chunks active & disable distant chunks (active=%d/24)" % active_cols)

	# 3. Rule-Based Multi-Species Chunked Forest + 3-Tier LODs (Pine/Oak/Birch -> LOD1 -> LOD2 2D Billboard!)
	var forest := world.find_child("ChunkedForestLOD", true, false) as ChunkedForestLOD
	_assert_true(forest != null and forest.total_tree_count >= 1500, "Grid-spaced rule-based forest must populate >=1500 trees across 1.44km island (got %d)" % (forest.total_tree_count if forest else 0))
	_assert_true(forest != null and forest.find_child("LOD0_PineCrowns", true, false) != null, "Forest must include Tall Coastal Pine species")
	_assert_true(forest != null and forest.find_child("LOD0_OakCrowns", true, false) != null, "Forest must include Broadleaf Valley Oak species")
	_assert_true(forest != null and forest.find_child("LOD0_BirchCrowns", true, false) != null, "Forest must include Pale Wind Birch species")
	_assert_true(forest != null and forest.find_child("LOD1_SimpleTrees", true, false) != null, "Forest must include LOD1 simplified 3D tier")
	_assert_true(forest != null and forest.find_child("LOD2_BillboardTrees", true, false) != null, "Forest must include LOD2 2D billboard impostor tier")
	_assert_true(forest != null and forest.find_child("DynamicTreeColliderPool", true, false) != null, "Forest must include dynamic player-centered trunk collider pool")

	# 4. Player-Centered Dynamic Moving 68m Grass Bubble + Shallow Rivers + Natural Sightlines
	var gbubble := world.find_child("DynamicGrassBubble", true, false) as DynamicGrassBubble
	_assert_true(gbubble != null and gbubble.get_active_blade_count() >= 2000, "DynamicGrassBubble must populate dense lush grass around player (got %d)" % (gbubble.get_active_blade_count() if gbubble else 0))
	var rivers := world.find_child("ShallowMountainRivers", true, false) as MeshInstance3D
	_assert_true(rivers != null and rivers.mesh != null and rivers.mesh.get_surface_count() > 0, "ShallowMountainRivers batched mesh must exist")
	_assert_true(world.find_child("GiantHeroTree_WestOverlook", true, false) != null, "Natural sightline Giant Hero Tree must exist")
	_assert_true(world.find_child("RockCrown_EastRidge", true, false) != null, "Natural sightline Standing Rock Crown must exist")
	_assert_true(world.find_child("ForestFerns", true, false) is MultiMeshInstance3D, "Understory ForestFerns MultiMesh must exist")

	# 5. Pure Landscape Mode Zero Buildings/NPCs/Enemies + All 4 Reusable Bridges Present!
	_assert_true(get_nodes_in_group("npcs").is_empty(), "Pure landscape mode must have 0 NPCs")
	_assert_true(get_nodes_in_group("enemies").is_empty(), "Pure landscape mode must have 0 enemies")
	for r_name: String in ["Bridge_NW_LookoutA", "Bridge_NE_LookoutB", "Bridge_South_LookoutD"]:
		var rb := world.find_child(r_name, true, false) as ModularRopeBridge
		_assert_true(rb != null and rb.find_child("BridgeCollision", true, false) != null, "Reusable ModularRopeBridge '%s' must exist with smooth collision" % r_name)
	var sb := world.find_child("MainlandGreatBridge_B", true, false) as ModularStoneBridge
	_assert_true(sb != null and sb.find_child("StoneBridgeBody", true, false) != null, "Reusable ModularStoneBridge 'MainlandGreatBridge_B' must exist")

	# 6. 1:1 Heightmap Fidelity Check (All Landmarks Dry, Fjord & Sea Cave Bay Wet, Alpine Peaks > 70m)
	var ws: Script = world.get_script() as Script
	var landmarks: Dictionary = ws.get("LANDMARKS")
	for key in landmarks.keys():
		if key == "sea_cave_cliff_cove":
			continue
		var p2: Vector2 = landmarks[key]
		var hy: float = float(ws.call("get_terrain_height", p2.x, p2.y))
		_assert_true(hy > 2.5, "Landmark '%s' at %s must sit cleanly on dry land (got y=%.2f)" % [key, p2, hy])

	_assert_true(float(ws.call("get_terrain_height", -172.0, -46.0)) < -2.0, "Western Inland Fjord must be deep sea water")
	_assert_true(float(ws.call("get_terrain_height", 38.0, -210.0)) < -2.0, "Sea Cave bay must be open sea water")
	_assert_true(float(ws.call("get_terrain_height", 196.0, -458.0)) < -8.0, "Northern sea beyond Bridge B must be deep sea")

	var max_sampled := -99.0
	var flat_land := 0
	var total_land := 0
	for gx in range(-520, 521, 32):
		for gz in range(-320, 321, 32):
			var hh: float = float(ws.call("get_terrain_height", float(gx), float(gz)))
			max_sampled = maxf(max_sampled, hh)
			if hh > 2.5:
				total_land += 1
				if float(ws.call("get_terrain_slope_y", float(gx), float(gz))) >= 0.88:
					flat_land += 1
	_assert_true(max_sampled > 55.0, "Plateau cliff bluffs must rise above 55m (max sampled=%.1f)" % max_sampled)
	_assert_true(total_land > 0 and float(flat_land) / float(total_land) >= 0.50, "Limgrave plateau terrain must keep >=50%% walkable flat plateaus (got %.0f%%)" % (100.0 * float(flat_land) / maxf(1.0, float(total_land))))

	# 7. Player Spawn & Unattributed Death Narrator Preserved
	var player := world.get_node_or_null("Player") as Node3D
	_assert_true(player != null and player.global_position.y > 30.0, "Player must spawn dry on Village D central hub")
	var death_ui := player.get_node_or_null("DeathOverlayUI")
	if death_ui != null:
		death_ui.call("start_death_sequence")
		var spk := death_ui.get("speaker_label") as Label
		_assert_true(spk == null or (not spk.visible and spk.text.is_empty()), "Death narrator must NEVER show speaker label")
		death_ui.set("is_active", false)
		var rc := death_ui.get("root_control") as Control
		if rc:
			rc.visible = false

	world.queue_free()
	await process_frame

	print("Wakeshore v3 Open-World Natural Rules & LOD Bubbles Verification Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
