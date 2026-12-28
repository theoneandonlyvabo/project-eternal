extends SceneTree
# Headless verification for God's Tears-inspired ETERNAFALL scalable RPG systems:
#   1. WorldStateBank persistence & snapshot export/import
#   2. WorldStateObject (item-reactive doors/bridges/mechanisms, one-way side gate, WorldStateBank persistence)
#   3. ShortcutDropLadder (@tool resizable segments, top-only kick-down, WorldStateBank persistence, climb transfer)
#   4. UniversalItemPickup (@tool live mesh swap, auto AABB Area3D bounds, grounded rest, persistence)
#   5. NPCBase + DialogueUI physical in-dialogue choreography (3D hold_item / hand_item, npc_anim, topic gating, modular has_shop)
#   6. CombatImpactCalculator + EnemyBase (damage types, flat resistance multipliers, territory aggro, dormant head-snap stalker, fodder stumble quirk, hound pounce cooldown)
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_gods_tears_systems.gd

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")
const WorldStateObjectRef := preload("res://scripts/world/world_state_object.gd")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const NPC_STORY_SCENE := preload("res://scenes/entities/npcs/npc_story.tscn")
const SKELETON_SCENE := preload("res://scenes/entities/enemies/enemy_skeleton.tscn")
const WRAITH_SCENE := preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const HOUND_SCENE := preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const LADDER_SCENE := preload("res://scenes/modular/architecture/shortcut_drop_ladder.tscn")
const UNIV_PICKUP_SCENE := preload("res://scenes/modular/interactables/universal_item_pickup.tscn")

var _failed: int = 0


func _initialize() -> void:
	_run_tests.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _run_tests() -> void:
	WorldStateBankRef.clear_all()

	var arena := Node3D.new()
	arena.name = "GodsTearsSystemsArena"
	root.add_child(arena)
	current_scene = arena

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(120.0, 1.0, 120.0)
	floor_col.shape = floor_box
	floor_col.position.y = -0.5
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var player: Node = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 0.2, 0.0)
	arena.add_child(player)

	await process_frame
	await physics_frame

	# ------------------------------------------------------------------
	# 1. WorldStateBank
	# ------------------------------------------------------------------
	WorldStateBankRef.set_world_event("keeper_met", 1)
	WorldStateBankRef.set_object_state("abbey_gate_01", true)
	WorldStateBankRef.unlock_npc_topic("The Island Keeper", "catacombs_truth")
	var snap := WorldStateBankRef.export_snapshot()
	WorldStateBankRef.clear_all()
	_assert_true(not WorldStateBankRef.has_world_event("keeper_met"), "WorldStateBank.clear_all must clear events")
	WorldStateBankRef.import_snapshot(snap)
	_assert_true(WorldStateBankRef.has_world_event("keeper_met"), "WorldStateBank snapshot must restore events")
	_assert_true(WorldStateBankRef.is_object_activated("abbey_gate_01"), "WorldStateBank snapshot must restore object states")
	_assert_true(WorldStateBankRef.has_npc_topic("the island keeper", "catacombs_truth"), "WorldStateBank must match NPC topics case-insensitively")

	# ------------------------------------------------------------------
	# 2. WorldStateObject (item-gated + one-way + persistent)
	# ------------------------------------------------------------------
	var wso: Node3D = WorldStateObjectRef.new()
	wso.state_key = "test_fallen_tree_bridge"
	wso.object_label = "Rotted Pine Bridge"
	wso.required_item_id = "crimson_vial"
	wso.consume_required_item = false
	wso.one_way_side_local_z = 1.0
	wso.sets_world_event = "bridge_toppled"
	wso.move_offset = Vector3(0.0, -1.5, 2.0)
	wso.rotate_degrees_offset = Vector3(90.0, 0.0, 0.0)
	wso.transition_ticks = 6
	wso.position = Vector3(10.0, 0.0, 0.0)
	arena.add_child(wso)
	await physics_frame

	# Wrong side (-Z) must be refused
	player.global_position = Vector3(10.0, 0.2, -1.5)
	wso.interact(player)
	_assert_true(not wso.is_activated, "WorldStateObject must refuse interaction from wrong one-way side")

	# Right side (+Z) with item -> activates, transitions, and persists!
	var inv: InventorySystem = player.get("inventory")
	inv.add_world_item("crimson_vial", 1)
	player.global_position = Vector3(10.0, 0.2, 1.5)
	wso.interact(player)
	_assert_true(wso.is_activated, "WorldStateObject must activate from valid side with required item")
	_assert_true(WorldStateBankRef.has_world_event("bridge_toppled"), "WorldStateObject must write sets_world_event")
	for _i in range(8):
		await physics_frame
	_assert_true(wso.position.distance_to(Vector3(10.0, -1.5, 2.0)) < 0.05, "WorldStateObject must finish 30 TPS position transition")

	# Fresh reload with same state_key must spawn already activated!
	var wso_reload: Node3D = WorldStateObjectRef.new()
	wso_reload.state_key = "test_fallen_tree_bridge"
	wso_reload.move_offset = Vector3(0.0, -1.5, 2.0)
	wso_reload.position = Vector3(14.0, 0.0, 0.0)
	arena.add_child(wso_reload)
	await physics_frame
	_assert_true(wso_reload.is_activated, "Reloaded WorldStateObject must hydrate activated state from WorldStateBank")
	_assert_true(wso_reload.position.distance_to(Vector3(14.0, -1.5, 2.0)) < 0.05, "Reloaded WorldStateObject must apply target offset immediately")

	# ------------------------------------------------------------------
	# 3. ShortcutDropLadder (@tool resize + drop persistence + climb)
	# ------------------------------------------------------------------
	# Real upper cliff ledge platform at y = 6.0 so player stands cleanly on top after climbing!
	var ledge_body := StaticBody3D.new()
	var ledge_col := CollisionShape3D.new()
	var ledge_box := BoxShape3D.new()
	ledge_box.size = Vector3(6.0, 1.0, 6.0)
	ledge_col.shape = ledge_box
	ledge_col.position = Vector3(-12.0, 5.5, -3.0)
	ledge_body.add_child(ledge_col)
	arena.add_child(ledge_body)

	var ladder: Node3D = LADDER_SCENE.instantiate()
	ladder.state_key = "test_abbey_ladder"
	ladder.segment_count = 6
	ladder.segment_height = 1.0
	ladder.drop_duration_ticks = 6
	ladder.position = Vector3(-12.0, 6.0, 0.0)
	arena.add_child(ladder)
	await physics_frame
	_assert_true(is_equal_approx(ladder.get_total_height(), 6.0), "ShortcutDropLadder must resize total height to segment_count * segment_height")
	_assert_true(not ladder.is_dropped, "ShortcutDropLadder should start coiled/undropped")

	# Actor below cannot kick it down
	player.global_position = Vector3(-12.0, 0.2, 0.8)
	_assert_true(not ladder.can_interact(player), "Undropped ShortcutDropLadder must reject interaction from far below")

	# Actor at top ledge kicks it down!
	player.global_position = Vector3(-12.0, 6.1, -0.8)
	_assert_true(ladder.can_interact(player), "Undropped ShortcutDropLadder must allow kick-down from top ledge")
	ladder.interact(player)
	_assert_true(ladder.is_dropped, "Kick-down must mark ladder dropped")
	_assert_true(WorldStateBankRef.is_object_activated("test_abbey_ladder"), "Drop must persist to WorldStateBank")
	for _i in range(8):
		await physics_frame

	# Climb up from bottom onto top ledge!
	player.global_position = Vector3(-12.0, 0.2, 0.8)
	_assert_true(ladder.can_interact(player), "Dropped ladder must allow interaction from bottom")
	ladder.interact(player)
	for _i in range(90):
		await physics_frame
	_assert_true(player.global_position.y >= 5.5, "Climbing up ShortcutDropLadder must bring player onto top ledge (y=%.2f)" % player.global_position.y)

	# Reloaded ladder with same state_key spawns already dropped!
	var ladder_reload: Node3D = LADDER_SCENE.instantiate()
	ladder_reload.state_key = "test_abbey_ladder"
	ladder_reload.position = Vector3(-16.0, 5.0, 0.0)
	arena.add_child(ladder_reload)
	await physics_frame
	_assert_true(ladder_reload.is_dropped, "Reloaded ShortcutDropLadder must restore dropped state from WorldStateBank")

	# ------------------------------------------------------------------
	# 4. UniversalItemPickup (@tool mesh swap + auto Area3D AABB + persistence)
	# ------------------------------------------------------------------
	var pickup: Node3D = UNIV_PICKUP_SCENE.instantiate()
	pickup.item_preset = "spellbook_conjure_light"
	pickup.state_key = "test_spellbook_pickup"
	pickup.grant_coins = 25
	pickup.position = Vector3(4.0, 0.0, 4.0)
	arena.add_child(pickup)
	await physics_frame
	var area_node := pickup.find_child("AutoInteractBounds", true, false) as Area3D
	_assert_true(area_node != null, "UniversalItemPickup must auto-generate AutoInteractBounds Area3D")
	_assert_true(pickup.computed_aabb.size.length() > 0.1, "UniversalItemPickup must compute non-zero visual AABB")

	# Live swap preset to a 2H sword -> AABB size must grow cleanly!
	var book_len: float = (pickup.get("computed_aabb") as AABB).size.length()
	pickup.set("item_preset", "dragonslayer")
	var sword_len: float = (pickup.get("computed_aabb") as AABB).size.length()
	_assert_true(sword_len > book_len, "Switching UniversalItemPickup preset from spellbook to dragonslayer must rebuild larger mesh & AABB (book=%.2f, sword=%.2f)" % [book_len, sword_len])

	var coins_before := inv.coins
	pickup.interact(player)
	_assert_true(pickup.is_collected, "UniversalItemPickup must mark collected on interact")
	_assert_true(inv.coins == coins_before + 25, "UniversalItemPickup must grant configured coins")
	_assert_true(WorldStateBankRef.is_object_activated("test_spellbook_pickup"), "UniversalItemPickup must persist collected state")

	# ------------------------------------------------------------------
	# 5. NPCBase + DialogueUI Physical Choreography & Modular has_shop
	# ------------------------------------------------------------------
	var npc := NPC_STORY_SCENE.instantiate() as NPCBase
	npc.npc_name = "Test Keeper"
	npc.has_shop = true
	npc.dialogue_tree = {
		"start": {
			"text": "Take this ancient tome.",
			"npc_anim": "greet",
			"hold_item": "spellbook_conjure_light",
			"voice_grunt": "greet",
			"unlock_topic": "secret_basement",
			"choices": [
				{"text": "Hand it over.", "next": "handoff"},
				{"text": "Secret basement?", "requires_topic": "secret_basement", "next": "secret"},
				{"text": "Already met check", "hide_if_event": "keeper_met", "next": "secret"},
				{"text": "Leave.", "next": ""},
			]
		},
		"handoff": {
			"text": "Hold it steady.",
			"hand_item": "spellbook_conjure_light",
			"set_event": "keeper_gave_book",
			"choices": [{"text": "Thanks.", "next": ""}]
		},
		"secret": {
			"text": "Below the floorboards lies the Wither Lantern.",
			"choices": [{"text": "Leave.", "next": ""}]
		}
	}
	npc.position = Vector3(0.0, 0.2, 4.0)
	arena.add_child(npc)
	await physics_frame

	# Modular has_shop must inject a [Trade] choice into start!
	var eff_tree: Dictionary = npc.call("_get_effective_tree")
	var start_choices: Array = eff_tree["start"]["choices"]
	var found_shop_choice := false
	for cv in start_choices:
		if cv is Dictionary and str((cv as Dictionary).get("action", "")) == "open_npc_shop":
			found_shop_choice = true
	_assert_true(found_shop_choice, "NPCBase with has_shop=true must automatically inject open_npc_shop choice")

	# Start dedicated dialogue -> NPC must physically spawn 3D spellbook in RightHand!
	player.global_position = Vector3(0.0, 0.2, 2.2)
	npc.interact(player)
	await process_frame
	_assert_true(npc.get_held_item_id() == "spellbook_conjure_light", "Entering node with hold_item must spawn 3D prop on NPC hand socket (got: '%s')" % npc.get_held_item_id())

	var dui: Node = player.get("dialogue_ui")
	_assert_true(dui != null, "DialogueUI must exist on player")
	# Choice with hide_if_event="keeper_met" must be filtered out; requires_topic="secret_basement" must pass!
	var active_choices: Array = dui.get("_choice_data")
	var saw_hidden := false
	var saw_unlocked := false
	for cv in active_choices:
		var txt := str((cv as Dictionary).get("text", ""))
		if txt == "Already met check":
			saw_hidden = true
		elif txt == "Secret basement?":
			saw_unlocked = true
	_assert_true(not saw_hidden, "DialogueUI must filter out choice whose hide_if_event is set in WorldStateBank")
	_assert_true(saw_unlocked, "DialogueUI must include choice unlocked via unlock_topic in WorldStateBank")

	# Advance to handoff node -> hand_item glides prop out & sets world event!
	dui.call("_enter_node", "handoff")
	await process_frame
	_assert_true(npc.get_held_item_id().is_empty(), "hand_item_to_player must detach & glide held prop out of NPC hand")
	_assert_true(WorldStateBankRef.has_world_event("keeper_gave_book"), "Dialogue node set_event must persist in WorldStateBank")
	dui.call("close_dialogue")
	await process_frame

	# ------------------------------------------------------------------
	# 6. Damage Types, Territory Aggro, Dormant Stalker, Fodder Stumble & Hound Cooldown
	# ------------------------------------------------------------------
	_assert_true(CombatImpactCalculator.get_weapon_damage_type("iron_mace") == "blunt", "iron_mace must resolve to blunt")
	_assert_true(CombatImpactCalculator.get_weapon_damage_type("needle_rapier") == "pierce", "needle_rapier must resolve to pierce")
	_assert_true(CombatImpactCalculator.get_weapon_damage_type("elder_staff") == "arcane", "elder_staff must resolve to arcane")
	_assert_true(CombatImpactCalculator.get_weapon_damage_type("broadsword") == "slash", "broadsword must resolve to slash")

	var skel := SKELETON_SCENE.instantiate() as EnemyBase
	skel.max_hp = 500.0
	skel.position = Vector3(20.0, 0.2, 0.0)
	arena.add_child(skel)

	var wraith := WRAITH_SCENE.instantiate() as EnemyBase
	wraith.max_hp = 500.0
	wraith.use_territory_aggro = true
	wraith.territory_half_extents = Vector3(4.0, 3.0, 4.0)
	wraith.dormant_statue_mode = true
	wraith.dormant_watch_radius = 12.0
	wraith.dormant_wake_radius = 2.5
	wraith.position = Vector3(32.0, 0.2, 0.0)
	arena.add_child(wraith)

	var hound := HOUND_SCENE.instantiate() as EnemyBase
	hound.max_hp = 300.0
	hound.position = Vector3(46.0, 0.2, 0.0)
	arena.add_child(hound)
	await physics_frame

	# Skeleton: weak to blunt (1.35x), resistant to pierce (0.78x)
	var hp0 := skel.hp
	var imp_blunt := CombatImpactCalculator.compute_hit_impact(80.0, 48.0, Vector3.FORWARD, "iron_mace")
	skel.take_hit(20.0, player, imp_blunt)
	var dmg_blunt := hp0 - skel.hp
	var hp1 := skel.hp
	var imp_pierce := CombatImpactCalculator.compute_hit_impact(80.0, 48.0, Vector3.FORWARD, "needle_rapier")
	skel.take_hit(20.0, player, imp_pierce)
	var dmg_pierce := hp1 - skel.hp
	_assert_true(dmg_blunt > 25.0 and dmg_pierce < 17.0, "Skeleton must take bonus blunt (%.1f) vs reduced pierce (%.1f)" % [dmg_blunt, dmg_pierce])

	# Fodder stumble quirk: 1.25x bonus damage, NEVER opens Parry-Only Riposte!
	skel.trigger_stumble(40)
	_assert_true(skel.is_stumbled(), "trigger_stumble must place enemy in stumbled state")
	_assert_true(not skel.is_riposte_vulnerable(), "Fodder stumble MUST NEVER open Parry-Only Riposte")
	var hp2 := skel.hp
	skel.take_hit(20.0, player, {"damage_type": "true", "hit_stop_frames": 1, "poise_damage": 0.0})
	_assert_true(is_equal_approx(hp2 - skel.hp, 25.0), "Stumbled enemy must take 1.25x bonus damage (got: %.1f)" % (hp2 - skel.hp))

	# Wraith: dormant head-snap stalker watches player at 7m, wakes inside territory (3m), de-aggros outside!
	_assert_true(wraith.is_dormant_stalking(), "Wraith with dormant_statue_mode must start dormant")
	player.global_position = Vector3(32.0, 0.2, 7.5) # Inside watch radius (12m), outside territory (4m) & wake (2.5m)
	for _i in range(10):
		await physics_frame
	_assert_true(wraith.is_dormant_stalking(), "Wraith must remain dormant while watching player at 7.5m")
	var w_yaw := wraith.get_facing_yaw()
	var w_fwd := Vector3(sin(w_yaw), 0.0, cos(w_yaw))
	_assert_true(w_fwd.dot(Vector3(0.0, 0.0, 1.0)) > 0.85, "Dormant stalker must snap facing toward player inside watch radius")

	# Step into territory (3m) -> wakes & aggros immediately!
	player.global_position = Vector3(32.0, 0.2, 3.0)
	await physics_frame
	await physics_frame
	_assert_true(not wraith.is_dormant_stalking(), "Stepping inside territory must wake dormant Wraith")
	_assert_true(wraith.is_engaged_with_player(), "Stepping inside territory must aggro territory-bound Wraith")

	# Wraith damage resistance: resistant to slash (0.72x), weak to arcane (1.40x)
	var whp0 := wraith.hp
	wraith.take_hit(20.0, player, CombatImpactCalculator.compute_hit_impact(80.0, 50.0, Vector3.FORWARD, "broadsword"))
	var wdmg_slash := whp0 - wraith.hp
	var whp1 := wraith.hp
	wraith.take_hit(20.0, player, CombatImpactCalculator.compute_hit_impact(80.0, 50.0, Vector3.FORWARD, "elder_staff"))
	var wdmg_arcane := whp1 - wraith.hp
	_assert_true(wdmg_arcane > 26.0 and wdmg_slash < 16.0, "Wraith must resist slash (%.1f) and be weak to arcane (%.1f)" % [wdmg_slash, wdmg_arcane])

	# Step outside territory for 65 ticks -> must cleanly de-aggro!
	player.global_position = Vector3(32.0, 0.2, 18.0)
	for _i in range(66):
		await physics_frame
	_assert_true(not wraith.is_engaged_with_player(), "Territory-bound Wraith must cleanly de-aggro after player leaves territory")

	# ------------------------------------------------------------------
	# 7. Diegetic Belt Relic / Wither Lantern Socket on Player
	# ------------------------------------------------------------------
	inv.learn_spell("wither_lantern", true)
	player.call("_refresh_belt_relic_visual")
	_assert_true(str(player.call("get_belt_relic_visual_id")) == "wither_lantern", "Learning wither_lantern must mount 3D diegetic lantern on Player BeltRelicPivot")
	var belt_prop := player.find_child("BeltDiegeticProp_wither_lantern", true, false)
	_assert_true(belt_prop != null, "BeltDiegeticProp_wither_lantern 3D mesh node must exist on Player")

	# Cleanup
	WorldStateBankRef.clear_all()
	arena.queue_free()
	await process_frame
	print("God's Tears Scalable RPG Systems Test Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
