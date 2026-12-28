extends SceneTree
# Headless verification for Chapter 1: WAKESHORE (Full-Scale 1440m x 928m Map v2 + Reusable Bridges & Nature)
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

	# 1. Instantiate default Wakeshore (Pure Landscape + Reusable Bridges, Fog Off for Editor Sculpting)
	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(bool(world.get("landscape_only")), "Wakeshore must default to landscape_only=true")
	_assert_true(not bool(world.get("show_fog_and_mist")), "Fog & mist must default to off for clear full-map editor view")
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_assert_true(we != null and we.environment != null and not we.environment.fog_enabled, "WorldEnvironment fog_enabled must be false")

	# 2. Verify 24 Frustum-Culled Chunked Terrain Bodies + Shallow Rivers + Ocean + MultiMesh Nature
	var chunks_root := world.find_child("TerrainChunks", true, false)
	_assert_true(chunks_root != null and chunks_root.get_child_count() == 24, "Expected 24 (6x4) chunked terrain nodes (got %d)" % (chunks_root.get_child_count() if chunks_root else 0))
	_assert_true(world.find_child("SeaSurface", true, false) != null, "SeaSurface must exist")
	var rivers := world.find_child("ShallowMountainRivers", true, false) as MeshInstance3D
	_assert_true(rivers != null and rivers.mesh != null and rivers.mesh.get_surface_count() > 0, "ShallowMountainRivers batched mesh must be generated")
	_assert_true(world.find_child("UntamedForestTrees", true, false) is MultiMeshInstance3D, "UntamedForestTrees must use batched MultiMeshInstance3D")
	_assert_true(world.find_child("OvergrownBushes", true, false) is MultiMeshInstance3D, "OvergrownBushes must use batched MultiMeshInstance3D")
	_assert_true(world.find_child("RocksAndOutcrops", true, false) is MultiMeshInstance3D, "RocksAndOutcrops must use batched MultiMeshInstance3D")
	_assert_true(world.find_child("GrassField", true, false) is MultiMeshInstance3D, "GrassField must use batched MultiMeshInstance3D")

	# 3. Verify Zero Buildings/NPCs/Enemies in Landscape-Only Mode
	_assert_true(get_nodes_in_group("npcs").is_empty(), "Pure landscape mode must have 0 NPCs")
	_assert_true(get_nodes_in_group("enemies").is_empty(), "Pure landscape mode must have 0 enemies")
	_assert_true(get_nodes_in_group("soul_shrines").is_empty(), "Pure landscape mode must have 0 shrines")

	# 4. Verify Reusable Bridges (3 ModularRopeBridges to Offshore Islets A, B, D + ModularStoneBridge Mainland Bridge at B!)
	for r_name: String in ["Bridge_NW_LookoutA", "Bridge_NE_LookoutB", "Bridge_South_LookoutD"]:
		var rb := world.find_child(r_name, true, false) as ModularRopeBridge
		_assert_true(rb != null, "Reusable ModularRopeBridge '%s' must exist" % r_name)
		if rb != null:
			_assert_true(rb.find_child("PlanksMesh", true, false) != null, "%s must build PlanksMesh" % r_name)
			_assert_true(rb.find_child("RopesAndKnotsMesh", true, false) != null, "%s must build RopesAndKnotsMesh" % r_name)
			_assert_true(rb.find_child("BridgeCollision", true, false) != null, "%s must build smooth BridgeCollision" % r_name)

	var sb := world.find_child("MainlandGreatBridge_B", true, false) as ModularStoneBridge
	_assert_true(sb != null, "Reusable ModularStoneBridge 'MainlandGreatBridge_B' must exist at B")
	if sb != null:
		_assert_true(sb.find_child("StoneBridgeBody", true, false) != null, "MainlandGreatBridge_B must build StoneBridgeBody")

	# 5. Verify 1:1 Heightmap Fidelity Across All Map Landmarks, Fjord, Sea Cave Bay, and Alpine Peaks!
	var ws: Script = world.get_script() as Script
	var landmarks: Dictionary = ws.get("LANDMARKS")
	for key in landmarks.keys():
		if key == "sea_cave_cliff_cove":
			continue
		var p2: Vector2 = landmarks[key]
		var hy: float = float(ws.call("get_terrain_height", p2.x, p2.y))
		_assert_true(hy > 4.0, "Landmark '%s' at %s must sit cleanly on dry land (got y=%.2f)" % [key, p2, hy])

	var h_fjord: float = float(ws.call("get_terrain_height", -172.0, -46.0))
	var h_sea_cave: float = float(ws.call("get_terrain_height", 38.0, -210.0))
	var h_north_sea: float = float(ws.call("get_terrain_height", 196.0, -458.0))
	_assert_true(h_fjord < -2.0, "Western Inland Fjord must be deep sea water (got %.2f)" % h_fjord)
	_assert_true(h_sea_cave < -2.0, "Northern Sea Cave bay must be open sea water (got %.2f)" % h_sea_cave)
	_assert_true(h_north_sea < -8.0, "Open northern ocean beyond Mainland Bridge B must be deep sea (got %.2f)" % h_north_sea)

	# Verify high alpine mountain ridges exceed 65m
	var max_sampled := -99.0
	for gx in range(-500, 501, 40):
		for gz in range(-300, 301, 40):
			max_sampled = maxf(max_sampled, float(ws.call("get_terrain_height", float(gx), float(gz))))
	_assert_true(max_sampled > 65.0, "Alpine mountain peaks must rise above 65m (max sampled=%.1f)" % max_sampled)

	# 6. Verify Player Spawns Dry on Village D Central Hub + Unattributed Death Narrator Preserved
	var player := world.get_node_or_null("Player") as Node3D
	_assert_true(player != null and player.global_position.y > 25.0, "Player must spawn dry on Village D central hub")
	var death_ui := player.get_node_or_null("DeathOverlayUI")
	if death_ui != null:
		death_ui.call("start_death_sequence")
		var spk := death_ui.get("speaker_label") as Label
		_assert_true(spk == null or (not spk.visible and spk.text.is_empty()), "Death narrator must NEVER show speaker label")
		death_ui.set("is_active", false)
		var rc := death_ui.get("root_control") as Control
		if rc:
			rc.visible = false

	# 7. Verify Standalone Reusable Prefab Scenes Instantiate Cleanly
	for prefab_path: String in [
		"res://scenes/modular/architecture/modular_rope_bridge.tscn",
		"res://scenes/modular/architecture/modular_stone_bridge.tscn",
		"res://scenes/modular/nature/psx_pine_tree.tscn",
		"res://scenes/modular/nature/psx_coastal_boulder.tscn",
	]:
		var ps := load(prefab_path) as PackedScene
		_assert_true(ps != null, "Reusable prefab '%s' must load" % prefab_path)
		if ps != null:
			var inst := ps.instantiate()
			root.add_child(inst)
			await process_frame
			inst.queue_free()

	world.queue_free()
	await process_frame

	print("Wakeshore v2 Full-Scale Landscape & Reusable Bridges Verification Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
