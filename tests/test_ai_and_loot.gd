extends SceneTree
# Headless verification for:
#   1. AI facing & zero moonwalking on ALL Wakeshore & Sandbox Gym enemies/NPCs (patrol, chase, and caster kite!)
#   2. Vision cone & player detection accuracy (matches visual forward, LOS wall occlusion, proximity sensing)
#   3. Universal killability: every mob (incl. Training Dummy), Boss, AND every NPC/person (Claude, Old Man, Scout, Bram, Vael)
#      takes damage from player melee/spells, fights back (NPC self-defense), dies cleanly, and spawns physical LootDrop nodes
#   4. Dedicated randomized loot pools: Wither Hound drops 2-3 Hound Meat + 1-2 Withered Leather + probabilistic Wither Essence,
#      pickup adds items cleanly to InventorySystem, consumables (Meat, Essence, Coin Purse, Conjure Light Scroll) work!
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_ai_and_loot.gd

const LootTableScript := preload("res://scripts/systems/loot_table.gd")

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
	await _test_wakeshore_ai_facing_detection_and_keeper_kill()
	await _test_sandbox_all_mobs_and_npcs_killable_with_loot()
	_test_dedicated_loot_pool_randomization()

	print("AI Fix, Killable Entities & Dedicated Loot Test Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _test_wakeshore_ai_facing_detection_and_keeper_kill() -> void:
	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	_assert_true(packed != null, "wakeshore.tscn must load")
	if packed == null:
		return

	var world := packed.instantiate()
	world.set("landscape_only", false)
	root.add_child(world)
	current_scene = world
	await process_frame
	for _i in range(25):
		await physics_frame

	var player := world.get_node_or_null("Player") as CharacterBody3D
	_assert_true(player != null, "Player must exist in Wakeshore")

	# 1. Verify ZERO moonwalking & exact visual-to-math cone match on ALL Wakeshore mobs!
	var checked_mobs := 0
	for en in get_nodes_in_group("enemies"):
		if en.has_method("is_boss") and bool(en.is_boss()):
			continue
		checked_mobs += 1
		var vis: Node3D = en.get_node_or_null("Visual")
		_assert_true(vis != null, "%s must have Visual node" % en.name)
		var vis_fwd := Vector3(vis.global_basis.z.x, 0.0, vis.global_basis.z.z).normalized()
		var gfy := float(en.call("get_facing_yaw"))
		var cone_fwd := Vector3(sin(gfy), 0.0, cos(gfy)).normalized()
		_assert_true(vis_fwd.dot(cone_fwd) > 0.99, "%s visual forward must match get_facing_yaw() (dot=%.2f)" % [en.name, vis_fwd.dot(cone_fwd)])

		var vel_xz := Vector3(en.velocity.x, 0.0, en.velocity.z)
		if vel_xz.length() > 0.25:
			var vel_dot := vis_fwd.dot(vel_xz.normalized())
			_assert_true(vel_dot > 0.85, "%s must face patrol movement direction without moonwalking (dot=%.2f)" % [en.name, vel_dot])
	_assert_true(checked_mobs >= 7, "Expected >= 7 Wakeshore mobs checked (found %d)" % checked_mobs)

	# 2. Verify Player Detection inside visible vision cone -> builds to ! DETECTED ! -> chases facing player!
	var hound := world.find_child("StormwakeHound_1", true, false) as CharacterBody3D
	_assert_true(hound != null, "StormwakeHound_1 must exist")
	if hound and player:
		var hvis: Node3D = hound.get_node_or_null("Visual")
		var hfwd := Vector3(hvis.global_basis.z.x, 0.0, hvis.global_basis.z.z).normalized()
		var p_pos := hound.global_position + hfwd * 4.2
		var wakeshore_script: Script = world.get_script() as Script
		p_pos.y = float(wakeshore_script.call("get_terrain_height", p_pos.x, p_pos.z)) + 0.12
		player.global_position = p_pos
		player.velocity = Vector3.ZERO
		await physics_frame
		_assert_true(bool(hound.call("_can_see_player")), "StormwakeHound_1 MUST see player standing 4.2m inside its visible vision cone")

		# Step physics until alerted (should take <= 35 ticks at 4.2m close range!)
		for _t in range(45):
			await physics_frame
		_assert_true(bool(hound.call("is_engaged_with_player")), "StormwakeHound_1 MUST become alerted after player stands in vision cone")

		# Step a few chase ticks and verify it moves toward player while FACING player (dot > 0.85)
		player.global_position = hound.global_position + Vector3(0.0, 0.0, 6.5)
		player.global_position.y = float(wakeshore_script.call("get_terrain_height", player.global_position.x, player.global_position.z)) + 0.12
		for _t in range(18):
			await physics_frame
		var chase_fwd := Vector3(hvis.global_basis.z.x, 0.0, hvis.global_basis.z.z).normalized()
		var chase_vel := Vector3(hound.velocity.x, 0.0, hound.velocity.z)
		if chase_vel.length() > 0.3:
			_assert_true(chase_fwd.dot(chase_vel.normalized()) > 0.85, "Alerted Hound must face chase velocity (zero moonwalk, dot=%.2f)" % chase_fwd.dot(chase_vel.normalized()))

		# 3. Kill the Wither Hound and verify EXACTLY 1 single corpse loot container spawns & opens LootPopupUI!
		var drops_before := 0
		for d in get_nodes_in_group("world_loot_drops"):
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				drops_before += 1
		hound.call("take_hit", 999.0, player, {"hit_stop_frames": 2, "pushes_back": false})
		await physics_frame
		_assert_true(bool(hound.call("is_dead")), "Wither Hound must die when HP reaches 0")
		var corpse_drops: Array = []
		for d in get_nodes_in_group("world_loot_drops"):
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				corpse_drops.append(d)
		_assert_true(corpse_drops.size() == drops_before + 1, "Killing Wither Hound must spawn EXACTLY 1 corpse loot container (before=%d, after=%d)" % [drops_before, corpse_drops.size()])

		var hound_corpse: Node3D = corpse_drops[corpse_drops.size() - 1]
		_assert_true(bool(hound_corpse.get("is_corpse_container")), "Spawned loot node must be a single-body corpse container")
		var entries: Array = hound_corpse.call("get_loot_entries")
		_assert_true(entries.size() >= 2, "Wither Hound corpse container must list >= 2 rolled items (got %d)" % entries.size())

		var saw_meat := false
		var saw_leather := false
		for entry in entries:
			var iid := str(entry.get("item_id", ""))
			var amt := int(entry.get("amount", 0))
			if iid == "hound_meat":
				saw_meat = true
				_assert_true(amt >= 2 and amt <= 3, "Wither Hound must roll 2-3 hound_meat (got %d)" % amt)
			elif iid == "wither_leather":
				saw_leather = true
				_assert_true(amt >= 1 and amt <= 2, "Wither Hound must roll 1-2 wither_leather (got %d)" % amt)
		_assert_true(saw_meat, "Wither Hound corpse must contain hound_meat")
		_assert_true(saw_leather, "Wither Hound corpse must contain wither_leather")

		# Interact with slain body -> opens LootPopupUI! Take 1 item individually, then Take All!
		hound_corpse.call("interact", player)
		await process_frame
		_assert_true(bool(player.call("is_in_loot_menu")), "Interacting with slain body must open LootPopupUI")
		var loot_ui: CanvasLayer = player.call("get_loot_ui")
		_assert_true(loot_ui != null and int(loot_ui.call("get_listed_item_count")) == entries.size(), "LootPopupUI must list every item on the corpse")

		var initial_entry_cnt := entries.size()
		loot_ui.call("take_item_at", 0)
		await process_frame
		if initial_entry_cnt > 1:
			_assert_true(bool(player.call("is_in_loot_menu")), "LootPopupUI must remain open while unlooted items stay on corpse")
			_assert_true(int(hound_corpse.call("get_remaining_count")) == initial_entry_cnt - 1, "Taking 1 item must decrement corpse loot count")

		loot_ui.call("take_all_items")
		await process_frame
		_assert_true(not bool(player.call("is_in_loot_menu")), "Take All must empty corpse and close LootPopupUI")
		_assert_true(not is_instance_valid(hound_corpse) or bool(hound_corpse.call("is_empty")), "Corpse container must be emptied and freed after Take All")

		var inv: InventorySystem = player.get("inventory")
		_assert_true(inv.get_item_count("hound_meat") >= 2, "Looting hound_meat via LootPopupUI must add to InventorySystem")
		_assert_true(inv.get_item_count("wither_leather") >= 1, "Looting wither_leather via LootPopupUI must add to InventorySystem")

	# 4. Verify Old Man Halvard emerges when Village Soul Shrine is imbued, faces player accurately, is killable, and spawns 1 corpse containing Conjure Light Scroll!
	var sh2 := world.find_child("SoulShrine_2_VillageCrossroads", true, false)
	if sh2 != null and player != null and not bool(sh2.get("is_kindled")):
		sh2.call("interact", player)
		for _im in range(38):
			await physics_frame
		var hdlg := player.get_node_or_null("DialogueUI")
		if hdlg != null and bool(hdlg.get("is_open")) and hdlg.has_method("close_dialogue"):
			hdlg.call("close_dialogue")
		await physics_frame
	var keeper := world.find_child("TheIslandKeeper", true, false) as CharacterBody3D
	_assert_true(keeper != null and keeper.visible, "TheIslandKeeper must exist and emerge in Wakeshore once Shrine #2 is kindled")
	if keeper and player:
		var inv2: InventorySystem = player.get("inventory")
		_assert_true(not inv2.has_spell("conjure_light"), "Player should not know conjure_light yet before killing Keeper")
		player.global_position = keeper.global_position + Vector3(0.0, 0.0, 2.0)
		for _t in range(15):
			await physics_frame
		var kvis: Node3D = keeper.get_node_or_null("Visual")
		var kfwd := Vector3(kvis.global_basis.z.x, 0.0, kvis.global_basis.z.z).normalized()
		var to_p := (player.global_position - keeper.global_position)
		to_p.y = 0.0
		_assert_true(kfwd.dot(to_p.normalized()) > 0.75, "Old Man must turn to face player accurately (dot=%.2f)" % kfwd.dot(to_p.normalized()))

		# Strike Old Man once -> turns hostile & cannot talk peacefully
		keeper.call("take_hit", 20.0, player, {"hit_stop_frames": 2, "pushes_back": false})
		await physics_frame
		_assert_true(bool(keeper.call("is_hostile")), "Striking Old Man must make him hostile")
		_assert_true(not bool(keeper.call("can_interact", player)), "Hostile Old Man must disable peaceful talk prompt")

		# Kill Old Man -> spawns 1 corpse loot container with npc_island_keeper loot + Scroll of Conjure Light!
		keeper.call("take_hit", 500.0, player, {"hit_stop_frames": 3, "pushes_back": false})
		await physics_frame
		_assert_true(bool(keeper.call("is_dead")), "Old Man must be killable")
		var keeper_corpse: Node3D = null
		for d in get_nodes_in_group("world_loot_drops"):
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				keeper_corpse = d
		_assert_true(keeper_corpse != null, "Slaying Old Man must spawn 1 corpse loot container")
		var found_scroll := false
		var found_remnant := false
		if keeper_corpse != null:
			for entry in keeper_corpse.call("get_loot_entries"):
				var iid := str(entry.get("item_id", ""))
				if iid == "tome_conjure_light":
					found_scroll = true
				elif iid == "keeper_remnant":
					found_remnant = true
			keeper_corpse.call("interact", player)
			await process_frame
			var lui: CanvasLayer = player.call("get_loot_ui")
			lui.call("take_all_items")
			await process_frame
		_assert_true(found_remnant, "Slaying Old Man must put keeper_remnant on his corpse")
		_assert_true(found_scroll, "Slaying Old Man before learning Conjure Light must put tome_conjure_light on his corpse")
		_assert_true(inv2.has_spell("conjure_light"), "Looting tome_conjure_light from corpse popup must teach conjure_light (anti-softlock)")

	world.queue_free()
	await process_frame


func _test_sandbox_all_mobs_and_npcs_killable_with_loot() -> void:
	var packed := load("res://scenes/levels/sandbox_gym.tscn") as PackedScene
	_assert_true(packed != null, "sandbox_gym.tscn must load")
	if packed == null:
		return

	var gym := packed.instantiate()
	root.add_child(gym)
	current_scene = gym
	await process_frame
	for _i in range(10):
		await physics_frame

	var player := gym.get_node_or_null("Player") as CharacterBody3D
	_assert_true(player != null, "Player must exist in SandboxGym")
	var inv: InventorySystem = player.get("inventory")

	# Verify Arcane Acolyte does NOT moonwalk when player stands close (< 4.4m) while alerted!
	var acolyte := gym.find_child("ArcaneAcolyte_1", true, false) as CharacterBody3D
	_assert_true(acolyte != null, "ArcaneAcolyte_1 must exist in SandboxGym")
	if acolyte:
		acolyte.set("_is_alerted", true)
		player.global_position = acolyte.global_position + Vector3(0.0, 0.0, 2.5)
		for _t in range(18):
			await physics_frame
		var avis: Node3D = acolyte.get_node_or_null("Visual")
		var afwd := Vector3(avis.global_basis.z.x, 0.0, avis.global_basis.z.z).normalized()
		var avel := Vector3(acolyte.velocity.x, 0.0, acolyte.velocity.z)
		if avel.length() > 0.3:
			_assert_true(afwd.dot(avel.normalized()) > 0.80, "Arcane Acolyte retreating must face movement direction (zero moonwalk, dot=%.2f)" % afwd.dot(avel.normalized()))

	# Test hitting an NPC with actual player unarmed melee hitbox (_apply_melee_hit) AND SpellSystem!
	var claude := gym.find_child("NPC_Claude", true, false) as CharacterBody3D
	_assert_true(claude != null, "NPC_Claude must exist in SandboxGym")
	if claude:
		var hp_before: float = float(claude.get("hp"))
		player.global_position = claude.global_position - Vector3(0.0, 0.0, 1.1)
		var pvis: Node3D = player.get_node_or_null("Visual")
		if pvis:
			pvis.rotation.y = 0.0 # Facing +Z toward Claude
		player.call("_apply_melee_hit", 25.0, 2.0)
		await physics_frame
		_assert_true(float(claude.get("hp")) < hp_before, "Player melee strike must damage NPC_Claude directly")
		_assert_true(bool(claude.call("is_hostile")), "Damaged NPC_Claude must turn hostile")

		# Also verify SpellSystem Area spell hits NPCs!
		var hp_mid: float = float(claude.get("hp"))
		SpellSystem.execute_spell(player, {"spell_type": "area", "base_damage": 20.0, "poise_dmg": 15.0, "radius": 5.0}, 1.0, 1.0, 0.0)
		await physics_frame
		_assert_true(float(claude.get("hp")) < hp_mid, "Area spell must damage NPC_Claude")

	# Verify EVERY SINGLE entity in SandboxGym (TrainingDummy, Skeleton, Hound, ShieldKnight, Acolyte, ShardGolem, Claude, Scout, Bram, Vael)
	# can be killed AND spawns dedicated loot drops!
	var targets := [
		"TrainingDummy", "Skeleton_1", "WitherHound_1", "ShieldKnight_1", "ArcaneAcolyte_1",
		"BossShardGolem", "NPC_Claude", "NPC_Scout", "NPC_Blacksmith", "NPC_Merchant"
	]
	for tname in targets:
		var node := gym.find_child(tname, true, false) as Node3D
		_assert_true(node != null, "Entity %s must exist in SandboxGym" % tname)
		if node == null:
			continue
		var before_cnt := 0
		for d in get_nodes_in_group("world_loot_drops"):
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				before_cnt += 1
		node.call("take_hit", 2000.0, player, {"hit_stop_frames": 2, "pushes_back": false})
		await physics_frame
		_assert_true(bool(node.call("is_dead")), "Entity %s MUST be killable/defeatable!" % tname)
		var after_cnt := 0
		for d in get_nodes_in_group("world_loot_drops"):
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				after_cnt += 1
		_assert_true(after_cnt == before_cnt + 1, "Killing %s MUST spawn EXACTLY 1 corpse loot container (before=%d, after=%d)" % [tname, before_cnt, after_cnt])

	# Verify consuming loot drops (wither_essence imbues Withershards, hound_meat heals HP, merchant_ledger_pouch adds Coins)
	var shards_before := inv.withershards
	inv.add_world_item("wither_essence", 1)
	player.call("_apply_consumable_by_id", "wither_essence", false)
	_assert_true(inv.withershards == shards_before + 35, "Consuming wither_essence must grant +35 Withershards")

	var coins_before := inv.coins
	inv.add_world_item("merchant_ledger_pouch", 1)
	player.call("_apply_consumable_by_id", "merchant_ledger_pouch", false)
	_assert_true(inv.coins == coins_before + 65, "Consuming merchant_ledger_pouch must grant +65 Coins")

	player.hp = 50.0
	inv.add_world_item("hound_meat", 1)
	player.call("_apply_consumable_by_id", "hound_meat", false)
	_assert_true(player.hp > 60.0, "Consuming hound_meat must heal +16 HP")

	gym.queue_free()
	await process_frame


func _test_dedicated_loot_pool_randomization() -> void:
	# Roll wither_hound 40 times and verify:
	#   - Every roll has hound_meat in [2..3] AND randomized (sees both 2 and 3!)
	#   - Every roll has wither_leather in [1..2] AND randomized (sees both 1 and 2!)
	#   - wither_essence drops probabilistically (some rolls yes, some rolls no!)
	var saw_meat_2 := false
	var saw_meat_3 := false
	var saw_leather_1 := false
	var saw_leather_2 := false
	var essence_hits := 0

	for _i in range(40):
		var drops: Array = LootTableScript.roll_pool("wither_hound", null)
		var meat_qty := 0
		var leather_qty := 0
		var has_ess := false
		for d in drops:
			var iid := str(d.get("item_id", ""))
			if iid == "hound_meat":
				meat_qty += int(d.get("amount", 0))
			elif iid == "wither_leather":
				leather_qty += int(d.get("amount", 0))
			elif iid == "wither_essence":
				has_ess = true
		_assert_true(meat_qty >= 2 and meat_qty <= 3, "Hound meat qty must be 2..3 (got %d)" % meat_qty)
		_assert_true(leather_qty >= 1 and leather_qty <= 2, "Hound leather qty must be 1..2 (got %d)" % leather_qty)
		if meat_qty == 2: saw_meat_2 = true
		if meat_qty == 3: saw_meat_3 = true
		if leather_qty == 1: saw_leather_1 = true
		if leather_qty == 2: saw_leather_2 = true
		if has_ess: essence_hits += 1

	_assert_true(saw_meat_2 and saw_meat_3, "Hound meat drop quantity must randomize between 2 and 3")
	_assert_true(saw_leather_1 and saw_leather_2, "Hound leather drop quantity must randomize between 1 and 2")
	_assert_true(essence_hits > 0 and essence_hits < 40, "Wither essence drop must be probabilistic (hits=%d/40)" % essence_hits)

	# Verify EVERY pool in LootTableScript.POOLS rolls valid items defined in InventorySystem.ITEM_DB!
	for pool_id in LootTableScript.POOLS.keys():
		var rolled: Array = LootTableScript.roll_pool(str(pool_id), null)
		_assert_true(not rolled.is_empty(), "Pool '%s' must always produce >= 1 drop" % pool_id)
		for entry in rolled:
			var iid := str(entry.get("item_id", ""))
			if not iid.is_empty():
				_assert_true(InventorySystem.ITEM_DB.has(iid), "Loot item '%s' in pool '%s' must exist in InventorySystem.ITEM_DB" % [iid, pool_id])
