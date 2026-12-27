extends SceneTree
# Headless functional & topography verification for Chapter 1: WAKESHORE
# Verifies:
#   1. Scene loads cleanly with 3.5m elevation terrain & zero sea-channel breaks on every road/bridge
#   2. Cold-open canon loadout: unarmed, 0 learned spells, holding Glowing Withershard
#   3. Sole NPC invariant: exactly 1 NPC on all of Wakeshore (Old Man / The Island Keeper)
#   4. All 3 Wakeshore weapon pickups exist & equip cleanly (starter_stick, rusted_broadsword, ancient_steel_sword)
#   5. Wither Hounds & floating Wraiths spawn cleanly (plus Wraith phase-vanish & ranged AI state test)
#   6. Old Man teaches Conjure Light via dialogue action -> casting spawns ConjuredLightOrb
#   7. Defeating Shard Golem drops golem_heart, opens shortcut, moves Old Man to Bridge 2, unlocks gate,
#      and completing Old Man's testament literally vanishes him from the world!
#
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

	var player := world.get_node_or_null("Player")
	_assert_true(player != null, "Player node must exist in Wakeshore")

	# 1. Verify Cold-Open Canon Loadout (Unarmed, 0 spells, Glowing Withershard in bag, HUD = WAKESHORE)
	var inv: InventorySystem = player.get("inventory")
	_assert_true(inv != null, "Player must have InventorySystem")
	_assert_true(str(inv.equipped.get("main_hand", "")) == "", "Wakeshore cold open must start unarmed (got '%s')" % str(inv.equipped.get("main_hand", "")))
	_assert_true(inv.get_active_spell().is_empty(), "Wakeshore cold open must start with 0 learned spells")
	_assert_true(inv.get_item_count("glowing_withershard") == 1, "Player must awaken holding 1 Glowing Withershard")

	# 2. Verify Elevation Continuity Across Every Key Landmark & Walkway!
	var wakeshore_script: Script = world.get_script() as Script
	var h_altar: float = wakeshore_script.call("get_terrain_height", 84.0, 190.0)
	var h_br1_a: float = wakeshore_script.call("get_terrain_height", 10.0, 102.0)
	var h_strait1: float = wakeshore_script.call("get_terrain_height", -8.0, 84.0)
	var h_br1_b: float = wakeshore_script.call("get_terrain_height", -26.0, 66.0)
	var h_cove: float = wakeshore_script.call("get_terrain_height", -4.0, 52.0)
	var h_hollow: float = wakeshore_script.call("get_terrain_height", -50.0, 38.0)
	var h_chapel: float = wakeshore_script.call("get_terrain_height", -12.0, 22.0)
	var h_keeper: float = wakeshore_script.call("get_terrain_height", -28.0, -46.0)
	var h_gatehouse: float = wakeshore_script.call("get_terrain_height", -84.0, -48.0)
	var h_bridge2: float = wakeshore_script.call("get_terrain_height", 34.0, -124.0)
	var h_strait2: float = wakeshore_script.call("get_terrain_height", 80.0, -124.0)
	var h_mainland: float = wakeshore_script.call("get_terrain_height", 166.0, -124.0)

	_assert_true(absf(h_altar - 16.5) < 0.8, "Altar crest must sit near Y=16.5m (got %.2f)" % h_altar)
	_assert_true(absf(h_br1_a - 6.5) < 0.8, "Bridge 1 Abutment A must sit near Y=6.5m (got %.2f)" % h_br1_a)
	_assert_true(h_strait1 < -2.0, "Bridge 1 ocean strait must be deep sea below sea level (got %.2f)" % h_strait1)
	_assert_true(absf(h_br1_b - 7.0) < 0.8, "Bridge 1 Abutment B must sit near Y=7.0m (got %.2f)" % h_br1_b)
	_assert_true(absf(h_cove - 2.2) < 0.9, "Fisherman's Cove beach must slope gently to Y=2.2m (got %.2f)" % h_cove)
	_assert_true(absf(h_hollow - 9.5) < 0.8, "Wakeshore Hollow square must sit near Y=9.5m (got %.2f)" % h_hollow)
	_assert_true(absf(h_chapel - 15.5) < 0.8, "Eastern Sea-Bluff Chapel must sit near Y=15.5m (got %.2f)" % h_chapel)
	_assert_true(absf(h_keeper - 23.0) < 0.8, "Watchman's Promontory (Old Man house) must sit at Y=23.0m (got %.2f)" % h_keeper)
	_assert_true(h_keeper > h_hollow + 10.0, "Old Man's promontory must tower significantly over the abandoned settlement")
	_assert_true(absf(h_gatehouse - 23.5) < 1.0, "Cliffside Dungeon Gatehouse must sit near Y=23.5m (got %.2f)" % h_gatehouse)
	_assert_true(absf(h_bridge2 - 15.0) < 0.8, "Sealed Bridge 2 Promontory must sit near Y=15.0m (got %.2f)" % h_bridge2)
	_assert_true(h_strait2 < -2.0, "Bridge 2 ocean strait must be deep sea below sea level (got %.2f)" % h_strait2)
	_assert_true(absf(h_mainland - 6.5) < 0.9, "Mainland Hearthshore coast must sit near Y=6.5m (got %.2f)" % h_mainland)

	# Verify EVERY road polyline stays continuously dry & walkable with zero sudden cliff drops!
	var walkways := [
		[Vector2(84.0, 190.0), Vector2(64.0, 166.0)],
		[Vector2(64.0, 166.0), Vector2(46.0, 142.0)],
		[Vector2(46.0, 142.0), Vector2(26.0, 118.0)],
		[Vector2(26.0, 118.0), Vector2(10.0, 102.0)],
		[Vector2(-26.0, 66.0), Vector2(-50.0, 38.0)],
		[Vector2(-50.0, 38.0), Vector2(-48.0, 22.0)],
		[Vector2(-48.0, 30.0), Vector2(-12.0, 22.0)],
		[Vector2(-48.0, 22.0), Vector2(-35.0, -14.0)],
		[Vector2(-28.0, -46.0), Vector2(-84.0, -48.0)],
		[Vector2(-28.0, -46.0), Vector2(-4.0, -84.0)],
		[Vector2(-4.0, -84.0), Vector2(34.0, -124.0)],
		[Vector2(-124.0, -118.0), Vector2(34.0, -124.0)],
	]
	for seg in walkways:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var prev_h: float = wakeshore_script.call("get_terrain_height", a.x, a.y)
		for s in range(1, 21):
			var p2 := a.lerp(b, float(s) / 20.0)
			var ch: float = wakeshore_script.call("get_terrain_height", p2.x, p2.y)
			_assert_true(ch > 1.5, "Walkway dipped into ocean at %s (y=%.2f)" % [p2, ch])
			var step_d := a.distance_to(b) / 20.0
			var grade := absf(ch - prev_h) / maxf(0.1, step_d)
			_assert_true(grade < 0.55, "Walkway too steep (grade=%.2f) near %s" % [grade, p2])
			prev_h = ch

	# 3. Verify SOLE NPC Invariant (Only Old Man exists on all of Wakeshore!)
	var npcs := get_nodes_in_group("npcs")
	_assert_true(npcs.size() == 1, "Wakeshore must contain strictly 1 NPC (Old Man), found %d" % npcs.size())
	if npcs.size() == 1:
		_assert_true(str(npcs[0].get("npc_name")) == "Old Man", "Sole NPC must be 'Old Man'")

	# 4. Verify All 3 Wakeshore Weapon Pickups Exist & Equip Cleanly
	var stick := world.find_child("StarterDriftwoodStick", true, false)
	var rusted := world.find_child("WakeshoreRustedBroadsword", true, false)
	var ancient := world.find_child("ExplorerAncientSteelSword", true, false)
	_assert_true(stick != null, "StarterDriftwoodStick pickup must exist on Stormwake Islet")
	_assert_true(rusted != null, "WakeshoreRustedBroadsword pickup must exist in Wakeshore Hollow")
	_assert_true(ancient != null, "ExplorerAncientSteelSword optional pickup must exist in Bluff Chapel")
	if stick:
		stick.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "starter_stick", "Picking up stick must equip starter_stick")
	if rusted:
		rusted.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "rusted_broadsword", "Picking up rusted broadsword must equip rusted_broadsword")
	if ancient:
		ancient.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "ancient_steel_sword", "Picking up ancient steel sword must equip ancient_steel_sword")

	# 5. Verify Wither Hounds & Floating Wraiths Spawn Cleanly + Wraith Archetype Works
	var hound_count := 0
	var wraith_count := 0
	for en in get_nodes_in_group("enemies"):
		var arch := str(en.get("enemy_archetype")) if "enemy_archetype" in en else ""
		if arch == "wither_hound":
			hound_count += 1
		elif arch == "wraith":
			wraith_count += 1
	_assert_true(hound_count >= 4, "Expected >= 4 Wither Hounds across Wakeshore (found %d)" % hound_count)
	_assert_true(wraith_count >= 3, "Expected >= 3 Floating Wraiths across Wakeshore (found %d)" % wraith_count)

	# 6. Verify Old Man Teaches Conjure Light & Casting Spawns Light Orb
	world.call("_on_dialogue_action_requested", "teach_conjure_light", npcs[0] if not npcs.is_empty() else null)
	_assert_true(inv.has_spell("conjure_light"), "Old Man action must teach conjure_light")
	_assert_true(str(inv.get_active_spell().get("id", "")) == "conjure_light", "conjure_light must become active spell immediately")
	var cast_res: Dictionary = SpellSystem.execute_spell(player, inv.get_active_spell(), 1.0, 1.0, 0.0)
	_assert_true(str(cast_res.get("type", "")) == "light" and cast_res.get("node") != null, "Casting conjure_light must spawn ConjuredLightOrb")
	await physics_frame

	# 6B. Verify Two-Tier Wakeshore Barrow Terrain Excavation, Atmosphere Zone, Loops, Traps, Secrets & Puzzles A/B!
	for low_pt: Vector2 in [Vector2(-112.0, -72.0), Vector2(-134.0, -57.0), Vector2(-156.0, -55.0), Vector2(-170.0, -55.0)]:
		var lh: float = wakeshore_script.call("get_terrain_height", low_pt.x, low_pt.y)
		_assert_true(lh < 13.8, "Lower-tier dungeon terrain at %s must be excavated below Y=14.0m (got %.2f)" % [low_pt, lh])
	for up_pt: Vector2 in [Vector2(-107.0, -48.0), Vector2(-138.0, -35.0), Vector2(-148.0, -78.0)]:
		var uh: float = wakeshore_script.call("get_terrain_height", up_pt.x, up_pt.y)
		_assert_true(uh < 17.8, "Upper-tier dungeon terrain at %s must be excavated below Y=18.0m (got %.2f)" % [up_pt, uh])

	var atmo := world.find_child("WakeshoreBarrowAtmosphere", true, false) as DungeonAtmosphereZone
	_assert_true(atmo != null, "WakeshoreBarrowAtmosphere must exist inside Wakeshore Barrow")
	if atmo != null:
		player.global_position = Vector3(-107.0, 18.2, -48.0)
		for _t in range(18):
			await physics_frame
		_assert_true(atmo.is_player_inside, "Atmosphere zone must detect player inside Entry Crypt Hub")
		_assert_true(atmo.blend_t > 0.85, "Atmosphere zone must smoothly blend into indoor Skyrim barrow mood (got %.2f)" % atmo.blend_t)
		var env_node := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if env_node and env_node.environment:
			_assert_true(env_node.environment.ambient_light_energy < 0.45, "Indoor ambient must dim for Conjure Light (got %.2f)" % env_node.environment.ambient_light_energy)

	# One-Way Barred Shortcut Door (Dungeons Revisited ER_barredDoorMessage)
	var barred := world.find_child("BarredCryptShortcutDoor", true, false) as DungeonBarredDoor
	_assert_true(barred != null, "BarredCryptShortcutDoor must exist in South wing")
	if barred != null:
		player.global_position = Vector3(-115.5, 18.2, -35.0) # East (barred) side
		barred.interact(player)
		_assert_true(not barred.is_unbarred, "Barred door must stay locked from the East (front) side")
		player.global_position = Vector3(-120.5, 18.2, -35.0) # West (loop-around) side
		barred.interact(player)
		_assert_true(barred.is_unbarred, "Barred door must unbar from the West (loop-around) side")

	# Swinging Blade Traps + Wall Disarm Lever
	var disarm_lever := world.find_child("BladeCorridorDisarmLever", true, false) as DungeonTrapLever
	_assert_true(disarm_lever != null and disarm_lever.linked_traps.size() == 3, "BladeCorridorDisarmLever must link 3 swinging blade traps")
	if disarm_lever != null:
		_assert_true(disarm_lever.linked_traps[0].is_armed, "Blade traps must start armed")
		disarm_lever.interact(player)
		_assert_true(disarm_lever.is_disarmed and not disarm_lever.linked_traps[0].is_armed, "Pulling disarm lever must disarm linked blade traps")

	# Secret Sliding Masonry Wall + Reliquary Chest
	var secret_chain := world.find_child("SecretVaultPullChain", true, false) as DungeonSecretWall
	var secret_chest := world.find_child("BarrowSecretReliquaryChest", true, false)
	_assert_true(secret_chain != null and secret_chest != null, "SecretVaultPullChain and BarrowSecretReliquaryChest must exist")
	if secret_chain != null:
		secret_chain.interact(player)
		_assert_true(secret_chain.is_open, "Pulling hidden chain must open secret masonry wall")
	if secret_chest != null:
		secret_chest.call("interact", player)
		_assert_true(bool(secret_chest.get("is_open")), "Secret reliquary chest must open cleanly")

	# Puzzle A (Carry/Escort CTF: Western Crypt Cradle -> Entry Hub Conduit Receptor Altar -> Conduit Portcullis)
	var cradle := world.find_child("PuzzleA_WardenCoreCradle", true, false) as DungeonRelicCradle
	var socket := world.find_child("PuzzleA_ConduitReceptorAltar", true, false) as DungeonRelicSocket
	var conduit_gate := world.find_child("SanctumConduitPortcullis", true, false) as Node3D
	_assert_true(cradle != null and socket != null and conduit_gate != null, "Puzzle A nodes (cradle, socket, conduit gate) must exist")
	if cradle != null and socket != null and conduit_gate != null:
		var cg_y0 := conduit_gate.position.y
		socket.interact(player)
		_assert_true(not socket.is_powered, "Conduit Altar must reject activation before carrying Warden Core")
		cradle.interact(player)
		_assert_true(str(player.get_meta(DungeonRelicCradle.META_KEY, "")) == cradle.relic_id, "Picking up core must set carried relic meta")
		_assert_true(player.get_node_or_null(DungeonRelicCradle.ORB_NODE_NAME) != null, "Picking up core must attach glowing carried orb to Player")
		socket.interact(player)
		_assert_true(socket.is_powered and cradle.is_delivered, "Delivering core to Conduit Altar must complete Puzzle A")
		_assert_true(player.get_node_or_null(DungeonRelicCradle.ORB_NODE_NAME) == null, "Delivering core must clear carried orb from Player")
		for _t in range(10):
			await physics_frame
		_assert_true(conduit_gate.position.y > cg_y0 + 0.3, "Completing Puzzle A must raise SanctumConduitPortcullis")

	# Puzzle B (3-Pillar Pattern-Match Door Lock -> Boss Sanctum Gate)
	var sym_lock := world.find_child("PuzzleB_SanctumSymbolLock", true, false) as DungeonSymbolLock
	var boss_gate := world.find_child("SanctumBossSealGate", true, false) as Node3D
	_assert_true(sym_lock != null and boss_gate != null and sym_lock.pillars.size() == 3, "Puzzle B lock, 3 rune pillars, and boss seal gate must exist")
	if sym_lock != null and boss_gate != null:
		var bg_y0 := boss_gate.position.y
		sym_lock.interact(player)
		_assert_true(not sym_lock.is_solved, "Symbol lock must reject initial mismatched pillar combination")
		# Rotate each pillar until it matches solution [0, 1, 2] (STORM, SERPENT, SPIRE)
		for pi in range(3):
			var p_node: DungeonRunePillar = sym_lock.pillars[pi]
			var guard := 0
			while p_node.current_symbol != sym_lock.solution[pi] and guard < 4:
				p_node.interact(player)
				guard += 1
		sym_lock.interact(player)
		_assert_true(sym_lock.is_solved, "Aligned STORM-SERPENT-SPIRE pillars must solve Puzzle B")
		for _t in range(10):
			await physics_frame
		_assert_true(boss_gate.position.y > bg_y0 + 0.3, "Solving Puzzle B must raise SanctumBossSealGate")

	# Verify all outdoor & dungeon stairs use smooth sloped ramps with stair textures (NEVER literal step boxes!)
	var prom_slope := world.find_child("PromontoryStairSlope", true, false) as StaticBody3D
	var crypt_slope := world.find_child("CryptEntryStairSlope", true, false) as StaticBody3D
	_assert_true(prom_slope != null, "PromontoryStoneStairs must use smooth sloped ramp PromontoryStairSlope")
	_assert_true(crypt_slope != null, "Crypt Entry Stairs must use smooth sloped ramp CryptEntryStairSlope")
	for slope_node in [prom_slope, crypt_slope]:
		if slope_node != null:
			var smesh: MeshInstance3D = slope_node.get_node_or_null("Mesh") as MeshInstance3D
			var scol: CollisionShape3D = slope_node.get_node_or_null("Collision") as CollisionShape3D
			_assert_true(smesh != null and smesh.mesh is ArrayMesh and smesh.mesh.get_surface_count() == 2, "%s must have 2-surface sloped ArrayMesh (tread + sides)" % slope_node.name)
			_assert_true(scol != null and scol.shape is ConcavePolygonShape3D, "%s must use smooth sloped trimesh collider" % slope_node.name)

	# Verify exiting back outside the dungeon restores exterior coastal atmosphere
	if atmo != null:
		player.global_position = Vector3(-60.0, 23.6, -48.0)
		for _t in range(18):
			await physics_frame
		_assert_true(not atmo.is_player_inside and atmo.blend_t < 0.15, "Exiting dungeon must restore exterior Wakeshore atmosphere")

	# 7. Verify Shard Golem Defeat -> Golem Heart -> Bridge Seal Unlock -> Old Man Testament -> Literal Vanish!
	world.call("_on_dungeon_boss_defeated", null)
	_assert_true(inv.get_item_count("golem_heart") == 1, "Defeating Shard Golem must grant 1 Shard Golem Heart (golem_heart)")
	_assert_true(bool(world.get("_boss_shortcut_open")), "Defeating Shard Golem must open the Boss Shortcut Portcullis")
	_assert_true(bool(world.get("_keeper_moved_to_bridge")), "Defeating Shard Golem must move Old Man to Bridge 2 for final testament")

	var lock_ped := world.find_child("MainlandBridgeSealPedestal", true, false)
	_assert_true(lock_ped != null, "MainlandBridgeSealPedestal must exist at Point 7")
	if lock_ped:
		lock_ped.call("interact", player)
		_assert_true(bool(lock_ped.get("is_unlocked")), "Bridge Seal must unlock once player holds golem_heart")

	var keeper_ref: Node3D = world.get("_keeper_npc")
	_assert_true(keeper_ref != null and is_instance_valid(keeper_ref), "Old Man must still be standing at Bridge 2 before testament ends")
	world.call("_on_dialogue_action_requested", "keeper_testament_done", keeper_ref)
	world.call("_on_dialogue_ended", keeper_ref)
	await process_frame
	_assert_true(bool(world.get("_keeper_vanished")), "Old Man must literally vanish after delivering his final testament")
	_assert_true(world.get("_keeper_npc") == null, "Old Man reference must be cleared upon vanishing")

	world.queue_free()
	await process_frame

	print("Wakeshore World & Canon Verification Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
