extends SceneTree
# Headless functional & topography verification for Chapter 1: WAKESHORE (Crescent-Bay Overhaul)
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

	# --- PHASE 1: Default Pure Landscape Mode (all man-made buildings stripped for landscape sculpting) ---
	var land_world := packed.instantiate()
	root.add_child(land_world)
	current_scene = land_world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(bool(land_world.get("landscape_only")), "Wakeshore must default to landscape_only=true while sculpting landscape")
	_assert_true(land_world.find_child("TerrainMesh", true, false) != null, "Pure landscape mode must build TerrainMesh")
	_assert_true(land_world.find_child("SeaSurface", true, false) != null, "Pure landscape mode must build SeaSurface")
	_assert_true(land_world.find_child("UntamedForestTrees", true, false) != null, "Pure landscape mode must build trees")
	_assert_true(land_world.find_child("GrassField", true, false) != null, "Pure landscape mode must build grass")
	_assert_true(land_world.find_child("CentralBayRockyIslet", true, false) != null, "Pure landscape mode must keep natural Central Bay rock islet")
	for removed_name: String in [
		"CentralBayRuinedTower",
		"ZoneA_AwakeningIslet",
		"Bridge1_RicketyRopeSuspension",
		"ZoneB_EastArmForestAndGateway",
		"ZoneB_PastoralVillageAndShepherd",
		"ZoneB_HiddenAbandonedChurch",
		"ZoneC_HilltopAbbeyAndCatacombs",
		"ZoneD_NorthernGreatBridge",
	]:
		_assert_true(land_world.find_child(removed_name, true, false) == null, "Pure landscape mode must NOT spawn %s" % removed_name)
	_assert_true(get_nodes_in_group("npcs").is_empty(), "Pure landscape mode must have 0 NPCs")
	_assert_true(get_nodes_in_group("enemies").is_empty(), "Pure landscape mode must have 0 enemies")
	_assert_true(get_nodes_in_group("soul_shrines").is_empty(), "Pure landscape mode must have 0 Soul Shrines")

	var lws: Script = land_world.get_script() as Script
	var h_unexcavated_cellar: float = lws.call("get_terrain_height", -93.0, -11.4)
	var h_unexcavated_massif: float = lws.call("get_terrain_height", -124.0, 70.0)
	_assert_true(h_unexcavated_cellar > 11.5, "Pure landscape mode must NOT carve cellar pit (got %.2f)" % h_unexcavated_cellar)
	_assert_true(h_unexcavated_massif > 24.0, "Pure landscape mode must NOT carve SW catacomb pit (got %.2f)" % h_unexcavated_massif)
	var land_player := land_world.get_node_or_null("Player") as Node3D
	_assert_true(land_player != null and land_player.global_position.y > 8.0, "Pure landscape player must spawn dry on Main Crescent Island")

	land_world.queue_free()
	await process_frame

	# --- PHASE 2: Full Chapter 1 Mode (landscape_only = false) regression verification ---
	var world := packed.instantiate()
	world.set("landscape_only", false)
	root.add_child(world)
	current_scene = world
	await process_frame
	await physics_frame
	await physics_frame

	var player := world.get_node_or_null("Player")
	_assert_true(player != null, "Player node must exist in Wakeshore")

	# 1. Cold-Open Loadout + AreaTitleOverlay + Unattributed Death Narrator Check
	var inv: InventorySystem = player.get("inventory")
	_assert_true(inv != null, "Player must have InventorySystem")
	_assert_true(str(inv.equipped.get("main_hand", "")) == "", "Wakeshore cold open must start unarmed")
	_assert_true(inv.get_active_spell().is_empty(), "Wakeshore cold open must start with 0 learned spells")
	_assert_true(inv.get_item_count("glowing_withershard") == 1, "Player must awaken holding 1 Glowing Withershard")
	var area_overlay := world.get_node_or_null("AreaTitleOverlay") as AreaTitleOverlay
	_assert_true(area_overlay != null, "AreaTitleOverlay must be attached for fade-in & WAKESHORE title card")
	var death_ui := player.get_node_or_null("DeathOverlayUI")
	if death_ui != null:
		death_ui.call("start_death_sequence")
		var spk := death_ui.get("speaker_label") as Label
		_assert_true(spk == null or (not spk.visible and spk.text.is_empty()), "Death narrator must NEVER display speaker name 'ETERNA'")
		death_ui.set("is_active", false)
		var rc := death_ui.get("root_control") as Control
		if rc:
			rc.visible = false

	# 2. Crescent-Bay Elevation Continuity & Zero Mainland Mass Check!
	var ws: Script = world.get_script() as Script
	var h_altar: float = ws.call("get_terrain_height", 110.0, 128.0)
	var h_br1_a: float = ws.call("get_terrain_height", 70.0, 62.0)
	var h_strait1: float = ws.call("get_terrain_height", 69.0, 44.0)
	var h_br1_b: float = ws.call("get_terrain_height", 68.0, 26.0)
	var h_gateway: float = ws.call("get_terrain_height", 44.0, -70.0)
	var h_bridge_n: float = ws.call("get_terrain_height", 4.0, -132.0)
	var h_beyond_bridge: float = ws.call("get_terrain_height", 4.0, -206.0)
	var h_village: float = ws.call("get_terrain_height", -64.0, -14.0)
	var h_shepherd: float = ws.call("get_terrain_height", -88.0, -12.0)
	var h_basement: float = ws.call("get_terrain_height", -93.0, -11.4)
	var h_church: float = ws.call("get_terrain_height", -36.0, 12.0)
	var h_abbey: float = ws.call("get_terrain_height", -104.0, 96.0)

	_assert_true(absf(h_altar - 14.0) < 0.9, "Indoor Awakening Shrine must sit near Y=14.0m (got %.2f)" % h_altar)
	_assert_true(absf(h_br1_a - 8.5) < 0.9, "Suspension Bridge South Abutment must sit near Y=8.5m (got %.2f)" % h_br1_a)
	_assert_true(h_strait1 < -2.0, "Suspension Bridge ocean strait must be deep sea (got %.2f)" % h_strait1)
	_assert_true(absf(h_br1_b - 9.0) < 0.9, "Suspension Bridge North Landing must sit near Y=9.0m (got %.2f)" % h_br1_b)
	_assert_true(absf(h_gateway - 15.0) < 1.0, "East Saddle Stone Gateway must sit near Y=15.0m (got %.2f)" % h_gateway)
	_assert_true(absf(h_bridge_n - 16.0) < 0.9, "Northern Great Bridge Gatehouse must sit near Y=16.0m (got %.2f)" % h_bridge_n)
	_assert_true(h_beyond_bridge < -5.0, "No mainland landmass may exist beyond Great Bridge (got %.2f)" % h_beyond_bridge)
	_assert_true(absf(h_village - 11.5) < 0.9, "Pastoral Village must sit near Y=11.5m (got %.2f)" % h_village)
	_assert_true(absf(h_shepherd - 13.0) < 1.2, "Old Shepherd terrace must sit near Y=13.0m (got %.2f)" % h_shepherd)
	_assert_true(h_basement < 9.2, "Old Shepherd secret basement terrain must be excavated below Y=9.2m (got %.2f)" % h_basement)
	_assert_true(absf(h_church - 9.0) < 1.0, "Hidden Church cove must sit near Y=9.0m (got %.2f)" % h_church)
	_assert_true(absf(h_abbey - 27.0) < 1.2, "Hilltop Abbey Gatehouse must sit near Y=27.0m (got %.2f)" % h_abbey)

	# Verify EVERY road segment stays continuously dry & comfortably walkable!
	var walkways := [
		[Vector2(110.0, 128.0), Vector2(96.0, 112.0)],
		[Vector2(96.0, 112.0), Vector2(84.0, 96.0)],
		[Vector2(84.0, 96.0), Vector2(70.0, 62.0)],
		[Vector2(68.0, 26.0), Vector2(78.0, -4.0)],
		[Vector2(78.0, -4.0), Vector2(66.0, -38.0)],
		[Vector2(66.0, -38.0), Vector2(44.0, -70.0)],
		[Vector2(44.0, -70.0), Vector2(24.0, -102.0)],
		[Vector2(24.0, -102.0), Vector2(4.0, -132.0)],
		[Vector2(4.0, -132.0), Vector2(-18.0, -102.0)],
		[Vector2(-18.0, -102.0), Vector2(-44.0, -74.0)],
		[Vector2(-44.0, -74.0), Vector2(-64.0, -14.0)],
		[Vector2(-64.0, -14.0), Vector2(-66.0, 26.0)],
		[Vector2(-66.0, 26.0), Vector2(-44.0, 52.0)],
		[Vector2(-44.0, 52.0), Vector2(-56.0, 86.0)],
		[Vector2(-56.0, 86.0), Vector2(-104.0, 96.0)],
	]
	for seg in walkways:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var prev_h: float = ws.call("get_terrain_height", a.x, a.y)
		for s in range(1, 21):
			var p2 := a.lerp(b, float(s) / 20.0)
			var ch: float = ws.call("get_terrain_height", p2.x, p2.y)
			_assert_true(ch > 2.0, "Walkway dipped into sea at %s (y=%.2f)" % [p2, ch])
			var grade := absf(ch - prev_h) / maxf(0.1, a.distance_to(b) / 20.0)
			_assert_true(grade < 0.55, "Walkway too steep (grade=%.2f) near %s" % [grade, p2])
			prev_h = ch

	# 3. Sole NPC Invariant + 3 Intentional Soul Shrines
	var npcs := get_nodes_in_group("npcs")
	_assert_true(npcs.size() == 1, "Wakeshore must contain strictly 1 NPC (Old Man), found %d" % npcs.size())
	var shrines := get_nodes_in_group("soul_shrines")
	_assert_true(shrines.size() == 3, "Wakeshore must contain strictly 3 intentional POI Soul Shrines (found %d)" % shrines.size())

	# 4. All 3 Wakeshore Weapons + Hidden Church 2-Wraith Ambush!
	var stick := world.find_child("StarterDriftwoodStick", true, false)
	var rusted := world.find_child("WakeshoreRustedBroadsword", true, false)
	var ancient := world.find_child("ExplorerAncientSteelSword", true, false)
	_assert_true(stick != null and rusted != null and ancient != null, "All 3 Wakeshore weapon pickups must exist")
	if stick:
		stick.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "starter_stick", "Picking up stick must equip starter_stick")
	if rusted:
		rusted.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "rusted_broadsword", "Picking up rusted broadsword must equip rusted_broadsword")
	var wraiths_before := 0
	for en in get_nodes_in_group("enemies"):
		if "enemy_archetype" in en and str(en.get("enemy_archetype")) == "wraith":
			wraiths_before += 1
	if ancient:
		ancient.call("interact", player)
		_assert_true(str(inv.equipped.get("main_hand", "")) == "ancient_steel_sword", "Picking up ancient steel sword must equip ancient_steel_sword")
		_assert_true(bool(world.get("_church_ambush_triggered")), "Picking up Ancient Steel Sword in Hidden Church must trigger Wraith ambush")
	var wraiths_after := 0
	for en in get_nodes_in_group("enemies"):
		if "enemy_archetype" in en and str(en.get("enemy_archetype")) == "wraith":
			wraiths_after += 1
	_assert_true(wraiths_after == wraiths_before + 2, "Hidden Church ambush must spawn 2 Wraiths (before=%d after=%d)" % [wraiths_before, wraiths_after])

	# 5. Old Shepherd Book of Conjure Light -> Read Book -> Cast Practice!
	world.call("_on_dialogue_action_requested", "give_conjure_book", npcs[0])
	_assert_true(inv.get_item_count("tome_conjure_light") == 1, "Old Shepherd must hand over Book of Conjure Light into inventory")
	_assert_true(not inv.has_spell("conjure_light"), "Player must read the book to learn Conjure Light (not auto-learned)")
	player.call("_apply_consumable_by_id", "tome_conjure_light", false)
	_assert_true(inv.has_spell("conjure_light"), "Reading Book of Conjure Light must teach conjure_light")
	player.global_position = npcs[0].global_position + Vector3(2.0, 0.0, 0.0)
	player.call("_spawn_arcane_bolt")
	_assert_true(bool(world.get("_conjure_light_practiced")), "Casting Conjure Light in front of Old Shepherd must complete practice beat")

	# 6. Secret Underground Basement Easter Egg -> WITHER LANTERN Spell!
	var wl_tome := world.find_child("SecretBasement_WitherLanternTome", true, false)
	_assert_true(wl_tome != null, "Old Shepherd's secret basement must contain SecretBasement_WitherLanternTome")
	if wl_tome:
		var wl_inter := wl_tome.find_child("PickupInteractable", true, false)
		_assert_true(wl_inter != null, "SecretBasement_WitherLanternTome must have PickupInteractable")
		if wl_inter:
			wl_inter.call("interact", player)
		_assert_true(inv.has_spell("wither_lantern"), "Picking up Basement Grimoire must teach wither_lantern")
		var wl_res: Dictionary = SpellSystem.execute_spell(player, inv.get_active_spell(), 1.0, 1.0, 0.0)
		_assert_true(str(wl_res.get("type", "")) == "lantern" and wl_res.get("node") != null, "Casting wither_lantern must spawn WitherLanternAura")

	# 7. Top-Down Catacombs: Pitch-Dark Atmosphere, Wall Dart Traps, Fireball, Sanctum Key, 4-God Lock & Emerald Boss Fog Gate!
	var atmo := world.find_child("WakeshoreCatacombsAtmosphere", true, false) as DungeonAtmosphereZone
	_assert_true(atmo != null, "WakeshoreCatacombsAtmosphere must exist")
	if atmo != null:
		player.global_position = Vector3(-124.0, 22.2, 96.0)
		for _t in range(20):
			await physics_frame
		_assert_true(atmo.is_player_inside and atmo.blend_t > 0.85, "Atmosphere zone must activate inside Catacombs")
		var env_node := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if env_node and env_node.environment:
			_assert_true(env_node.environment.ambient_light_energy < 0.14, "Catacombs must be pitch-dark without Conjure Light (got %.2f)" % env_node.environment.ambient_light_energy)

	var dart1 := world.find_child("CatacombDartTrap_1", true, false) as DungeonDartTrap
	var dart2 := world.find_child("CatacombDartTrap_2", true, false) as DungeonDartTrap
	_assert_true(dart1 != null and dart2 != null, "Catacombs must use grounded Wall Shooting Dart Traps")

	var fb_tome := world.find_child("DungeonFireballSpellTome", true, false)
	_assert_true(fb_tome != null, "Dungeon must contain hidden Fireball Spell Tome")
	if fb_tome:
		var fb_inter := fb_tome.find_child("PickupInteractable", true, false)
		if fb_inter:
			fb_inter.call("interact", player)
		_assert_true(inv.has_spell("fireball"), "Picking up Fireball Tome must teach fireball")

	var skey := world.find_child("CatacombSanctumKeyPickup", true, false)
	_assert_true(skey != null, "Quarry must hold CatacombSanctumKeyPickup")
	if skey:
		var sk_inter := skey.find_child("PickupInteractable", true, false)
		if sk_inter:
			sk_inter.call("interact", player)
		_assert_true(inv.get_item_count("sanctum_key") == 1, "Picking up key must grant sanctum_key")

	# 4-God Pantheon Symbol Lock [0=LUCIAN, 1=DRAEL, 2=ORION, 3=ETERNA]
	var sym_lock := world.find_child("PuzzleB_SanctumSymbolLock", true, false) as DungeonSymbolLock
	_assert_true(sym_lock != null and sym_lock.pillars.size() == 4, "4-God Pantheon Symbol Lock must have 4 rotating pillars")
	if sym_lock != null:
		sym_lock.interact(player)
		_assert_true(not sym_lock.is_solved, "4-God Lock must reject initial scrambled pillars")
		for pi in range(4):
			var p_node: DungeonRunePillar = sym_lock.pillars[pi]
			var guard := 0
			while p_node.current_symbol != sym_lock.solution[pi] and guard < 5:
				p_node.interact(player)
				guard += 1
		sym_lock.interact(player)
		_assert_true(sym_lock.is_solved, "Aligned 4-God Pantheon pillars (LUCIAN/DRAEL/ORION/ETERNA) must solve Puzzle B")

	# Sanctum Key Door -> Activates Emerald Boss Fog Gate!
	var key_ped := world.find_child("SanctumKeyDoorPedestal", true, false)
	var fog_gate := world.find_child("BossEmeraldFogGate", true, false) as DungeonBossFogGate
	_assert_true(key_ped != null and fog_gate != null, "SanctumKeyDoorPedestal and BossEmeraldFogGate must exist")
	if key_ped != null and fog_gate != null:
		key_ped.call("interact", player)
		_assert_true(bool(key_ped.get("is_unlocked")), "Sanctum Boss Door must unlock with sanctum_key")
		_assert_true(fog_gate.is_door_unlocked and fog_gate.is_fog_active, "Unlocking Sanctum Door must arm BossEmeraldFogGate")
		player.global_position = fog_gate.global_position - Vector3(2.0, 0.0, 0.0)
		fog_gate.interact(player)
		_assert_true(fog_gate.is_player_trapped_inside, "Traversing Emerald Fog must seal player inside Boss Arena until victory or death")

	# Verify Sloped Stairs (ZERO literal step boxes!)
	var b_stair := world.find_child("BasementStairSlope", true, false) as StaticBody3D
	var c_stair := world.find_child("CatacombStairSlope", true, false) as StaticBody3D
	_assert_true(b_stair != null and c_stair != null, "Basement & Catacomb stairs must use ModularStairs smooth sloped ramps")

	# 8. Boss Victory -> Golem Heart -> Shortcut Open -> Bridge Emerald Chains Shatter -> Old Man Vanishes w/ Full Gear -> Storm Complete!
	world.call("_on_dungeon_boss_defeated", null)
	if fog_gate != null:
		fog_gate.on_boss_defeated()
		_assert_true(not fog_gate.is_fog_active and not fog_gate.is_player_trapped_inside, "Defeating Shard Golem must dissolve BossEmeraldFogGate")
	_assert_true(inv.get_item_count("golem_heart") == 1, "Defeating Shard Golem must grant golem_heart")
	_assert_true(bool(world.get("_boss_shortcut_open")), "Defeating Shard Golem must open One-Way Shortcut Door")

	var bridge_ped := world.find_child("MainlandBridgeSealPedestal", true, false)
	var chains := world.find_child("MainlandEmeraldChains", true, false) as EmeraldChainBarrier
	_assert_true(bridge_ped != null and chains != null, "Great Bridge must have seal pedestal and Doctor-Doom EmeraldChainBarrier")
	if bridge_ped != null:
		bridge_ped.call("interact", player)
		_assert_true(bool(bridge_ped.get("is_unlocked")), "Great Bridge Seal must unlock with golem_heart")
		_assert_true(chains.is_broken, "Unlocking Great Bridge must shatter MainlandEmeraldChains")
	_assert_true(bool(world.get("_keeper_vanished")), "Old Shepherd must vanish when Great Bridge is unsealed")
	var bundle := world.find_child("OldShepherdBelongings", true, false)
	_assert_true(bundle != null, "Vanished Old Shepherd must leave behind OldShepherdBelongings")
	if bundle:
		bundle.call("interact", player)
		_assert_true(inv.gear_items.has("shepherd_hood") and inv.gear_items.has("shepherd_cloak") and inv.gear_items.has("shepherd_boots") and inv.gear_items.has("shepherd_crook"), "Looting OldShepherdBelongings must grant his full Armor Set & Crook")

	# Fight forward across Great Bridge into Wither Storm -> triggers Chapter I Complete!
	player.global_position = Vector3(4.0, 16.2, -186.0)
	await physics_frame
	_assert_true(bool(world.get("_chapter_complete_triggered")), "Pushing through the Great Bridge storm must trigger Chapter I Complete")

	world.queue_free()
	await process_frame

	print("Wakeshore Crescent-Bay Overhaul Verification Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
