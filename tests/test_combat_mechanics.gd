extends SceneTree
# Automated headless verification for:
#   1. Parry-ONLY Riposte (normal enemies, Shield Knight, and Shard Golem boss — NEVER via poise break or full Rage/Acuity!)
#   2. Peak Acuity (Rage full) = purely mini-stagger + hyper-armor (zero riposte opening)
#   3. Reduced Acuity/Rage buildup rate
#   4. Comfortable, non-scarce Stamina economy (120 base, light costs, partial forgiveness, fast regen, parry refund, free riposte, HUD binding)
#   5. Unique weapon combo chain lengths (Stick=2, Hammer/Greataxe/Heavy Sword=3, Medium Sword=4, Dagger/Rapier=5, Katana=6)
#      + Post-combo loop cooldown after completing 1 full combo chain!
#
# Run:
#   godot --headless --path . -s res://tests/test_combat_mechanics.gd

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const GUARD_SCENE := preload("res://scenes/entities/enemies/enemy_skeleton.tscn")
const KNIGHT_SCENE := preload("res://scenes/entities/enemies/enemy_shield_knight.tscn")
const GOLEM_SCENE := preload("res://scenes/entities/bosses/boss_shard_golem.tscn")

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
	var arena := Node3D.new()
	arena.name = "CombatTestArena"
	root.add_child(arena)

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60.0, 1.0, 60.0)
	floor_col.shape = floor_box
	floor_col.position.y = -0.5
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var player: Node = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 0.2, 0.0)
	arena.add_child(player)

	var guard: Node = GUARD_SCENE.instantiate()
	guard.position = Vector3(0.0, 0.2, 1.8)
	arena.add_child(guard)

	var knight: Node = KNIGHT_SCENE.instantiate()
	knight.position = Vector3(6.0, 0.2, 1.8)
	arena.add_child(knight)

	var boss: Node = GOLEM_SCENE.instantiate()
	boss.position = Vector3(-8.0, 0.2, 4.0)
	arena.add_child(boss)

	await process_frame
	await physics_frame
	await physics_frame

	# ------------------------------------------------------------------
	# 1. NORMAL ENEMY: Rage Full (mini_stagger) + Poise Break NEVER opens Riposte!
	# ------------------------------------------------------------------
	var rage_poise_impact := CombatImpactCalculator.compute_hit_impact(
		80.0, 48.0, Vector3(0.0, 0.0, 1.0), "broadsword", true, true, false, 150.0, false
	)
	guard.take_hit(20.0, player, rage_poise_impact, guard.global_position + Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0))
	_assert_true(guard.was_last_hit_mini_staggered(), "Full Acuity/Rage hit must apply mini-stagger to normal enemy")
	_assert_true(not guard.is_riposte_vulnerable(), "Poise break + full Rage MUST NOT open Riposte on normal enemy")
	_assert_true(not bool(player.call("_try_execute_riposte")), "Player MUST NOT execute Riposte on non-parried normal enemy")

	# Direct guard-bypass call to enter_riposte_vulnerable with from_parry=false must also be refused
	guard.enter_riposte_vulnerable("BLOCKED TEST", 90, false)
	_assert_true(not guard.is_riposte_vulnerable(), "enter_riposte_vulnerable(from_parry=false) must refuse to open Riposte")

	# ------------------------------------------------------------------
	# 2. SHIELD KNIGHT: Guard Crush via Poise Break NEVER opens Riposte!
	# ------------------------------------------------------------------
	var light_front := CombatImpactCalculator.compute_hit_impact(
		80.0, 165.0, Vector3(0.0, 0.0, 1.0), "broadsword", false, false, false, 300.0, false
	)
	knight.take_hit(15.0, player, light_front, knight.global_position + Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0))
	_assert_true(not knight.is_riposte_vulnerable(), "Shield Knight poise guard crush MUST NOT open Riposte")

	# ------------------------------------------------------------------
	# 3. NORMAL ENEMY: Clean Parry DOES open Riposte & refunds Stamina; Riposte works even at 0 Stamina!
	# ------------------------------------------------------------------
	player.stamina = 50.0
	player.set("_parry_active_ticks", 8)
	var parry_res: String = player.take_hit(18.0, guard)
	_assert_true(parry_res == "parried", "Active parry window must return 'parried' (got: %s)" % parry_res)
	_assert_true(guard.is_riposte_vulnerable(), "Clean parry MUST open normal enemy to Riposte")
	_assert_true(player.stamina > 60.0, "Clean parry should refund +18 Stamina (got: %.1f)" % player.stamina)

	# Verify Riposte itself is FREE (works even if stamina is 0 & even during combo-loop cooldown!)
	player.stamina = 0.0
	player.set("_combo_loop_cooldown_ticks", 14)
	var did_riposte: bool = bool(player.call("_try_execute_riposte"))
	_assert_true(did_riposte, "Player MUST be able to Riposte a parried enemy even at 0 Stamina")
	player.set("_is_riposting", false)
	player.set("_riposte_tick", -1)
	player.set("_riposte_target", null)
	player.set("_combo_loop_cooldown_ticks", 0)

	# ------------------------------------------------------------------
	# 4. BOSS (SHARD GOLEM): Full Rage + Poise Break NEVER opens Riposte; 3 Parries DO!
	# ------------------------------------------------------------------
	boss.trigger_encounter(player)
	var boss_rage_impact := CombatImpactCalculator.compute_hit_impact(
		80.0, 650.0, Vector3(0.0, 0.0, 1.0), "dragonslayer", true, true, false, 300.0, false
	)
	boss.take_hit(45.0, player, boss_rage_impact, boss.global_position + Vector3(0.0, 2.2, 0.0), Vector3(0.0, 0.0, 1.0))
	_assert_true(boss.was_last_hit_mini_staggered(), "Full Acuity/Rage hit must apply mini-stagger recoil on Shard Golem")
	_assert_true(not boss.is_riposte_vulnerable(), "Boss poise break + full Rage MUST NOT open Riposte on Shard Golem")

	# Parries 1 & 2 crack stance; ONLY parry 3 opens Boss Riposte!
	boss.on_parried_by_player(player)
	_assert_true(not boss.is_riposte_vulnerable() and boss.get_parry_count() == 1, "Boss Parry 1/3 should crack stance without opening Riposte yet")
	boss.on_parried_by_player(player)
	_assert_true(not boss.is_riposte_vulnerable() and boss.get_parry_count() == 2, "Boss Parry 2/3 should crack stance without opening Riposte yet")
	boss.on_parried_by_player(player)
	_assert_true(boss.is_riposte_vulnerable(), "Boss Parry 3/3 MUST open Shard Golem to Riposte")

	# ------------------------------------------------------------------
	# 5. REDUCED ACUITY / RAGE BUILDUP RATE
	# ------------------------------------------------------------------
	player.acuity = 0.0
	player.set("_acuity_active", false)
	for g in [2.4, 2.6, 2.8, 3.0, 3.4, 4.0, 7.5]:
		player.add_acuity(float(g))
	_assert_true(not player.is_acuity_active() and player.acuity < 35.0, "Acuity must build slowly (<35%% after 5-hit combo + dodge + parry, got: %.1f%%)" % player.acuity)

	# ------------------------------------------------------------------
	# 6. COMFORTABLE STAMINA SYSTEM + HUD SYNC
	# ------------------------------------------------------------------
	_assert_true(player.max_stamina >= 120.0, "Base max_stamina should be generous (>=120, got: %.1f)" % player.max_stamina)
	player.stamina = player.max_stamina

	for _i in range(5):
		_assert_true(player.spend_stamina(player.stamina_2h_light_cost), "Each 2H swing in a 5-hit combo must succeed")
	_assert_true(player.stamina >= player.max_stamina * 0.45, "5-hit broadsword combo should leave ample stamina (>=45%%, left: %.1f/%.1f)" % [player.stamina, player.max_stamina])

	player.stamina = 3.0
	_assert_true(player.has_stamina_for_action(), "3.0 stamina must satisfy partial-stamina forgiveness")
	_assert_true(player.spend_stamina(player.stamina_roll_cost), "Roll at 3.0 stamina must succeed via forgiveness")
	_assert_true(is_equal_approx(player.stamina, 0.0), "Stamina should clamp cleanly to 0.0")
	_assert_true(not player.has_stamina_for_action(), "0.0 stamina must block new stamina actions until recovery begins")

	for _t in range(115):
		player.call("_tick_stamina_regen", 1.0 / 30.0)
	_assert_true(player.stamina >= player.max_stamina - 0.5, "Full stamina bar should recover quickly from 0 (got: %.1f/%.1f)" % [player.stamina, player.max_stamina])

	var hud: Node = player.get_node_or_null("PlayerHUD")
	_assert_true(hud != null, "PlayerHUD must exist on Player")
	if hud != null:
		player.spend_stamina(30.0)
		var vb: MedievalVitalBars = hud.get_node_or_null("Root/SafeMargin/HudFrame/TopLeft") as MedievalVitalBars
		_assert_true(vb != null, "MedievalVitalBars TopLeft widget must exist")
		if vb != null:
			var expected_r: float = player.stamina / player.max_stamina
			_assert_true(absf(vb.stamina_ratio - expected_r) < 0.02, "HUD Stamina bar must sync with player.stamina (bar=%.3f vs expected=%.3f)" % [vb.stamina_ratio, expected_r])

	player.stamina = 10.0
	player.set("_parry_active_ticks", 0)
	player.set("_is_guarding", true)
	var gb_res: String = player.take_hit(35.0, guard)
	_assert_true(gb_res == "guard_break", "Heavy hit draining remaining guard stamina must trigger 'guard_break' (got: %s)" % gb_res)
	_assert_true(not player.is_acuity_active() and is_equal_approx(player.acuity, 0.0), "Guard break must wipe Acuity to 0")

	# ------------------------------------------------------------------
	# 7. UNIQUE WEAPON COMBO CHAINS & POST-LOOP COOLDOWN!
	# ------------------------------------------------------------------
	# Move enemies far away so _try_execute_riposte never intercepts swings during combo checks
	guard.position = Vector3(40.0, 0.2, 40.0)
	knight.position = Vector3(45.0, 0.2, 40.0)
	boss.position = Vector3(50.0, 0.2, 40.0)

	var expected_chains := {
		"starter_stick": 2,
		"iron_mace": 3,
		"greataxe": 3,
		"dragonslayer": 3,
		"broadsword": 4,
		"rusted_broadsword": 4,
		"ancient_steel_sword": 4,
		"knight_longsword": 4,
		"ashen_katana": 6,
	}
	for wid in expected_chains.keys():
		var exp_len: int = int(expected_chains[wid])
		player.call("_clear_combat_states")
		player.equip_weapon(str(wid))
		player.stamina = player.max_stamina
		_assert_true(int(player.get_weapon_combo_length(str(wid))) == exp_len, "Weapon %s must report combo length %d" % [wid, exp_len])

		# Step through every hit 1..exp_len and verify finisher triggers strictly on step == exp_len!
		for step in range(1, exp_len + 1):
			player.stamina = player.max_stamina
			player.set("_attack_tick", -1)
			player.set("_combo_window_ticks", 28 if step > 1 else 0)
			var ok: bool = bool(player.call("_trigger_main_hand_normal"))
			_assert_true(ok, "%s combo step %d/%d failed to start" % [wid, step, exp_len])
			_assert_true(int(player.get("_combo_step")) == step, "%s expected _combo_step=%d, got %d" % [wid, step, int(player.get("_combo_step"))])
			var is_fin: bool = bool(player.get("_attack_is_combo_finisher"))
			if step < exp_len:
				_assert_true(not is_fin, "%s step %d/%d should NOT be marked combo finisher yet" % [wid, step, exp_len])
			else:
				_assert_true(is_fin, "%s final step %d/%d MUST be marked combo finisher" % [wid, step, exp_len])

	# Verify post-combo loop cooldown activates when finisher unlocks & blocks immediate Move-1 spam!
	player.call("_clear_combat_states")
	player.equip_weapon("starter_stick")
	player.stamina = player.max_stamina
	# Fire step 1 -> step 2 (finisher)
	_assert_true(bool(player.call("_trigger_main_hand_normal")), "Stick step 1 must fire")
	player.set("_attack_tick", -1)
	player.set("_combo_window_ticks", 20)
	_assert_true(bool(player.call("_trigger_main_hand_normal")), "Stick step 2 (finisher) must fire")
	_assert_true(bool(player.get("_attack_is_combo_finisher")), "Stick step 2 must be finisher")

	# Step physics frames until finisher completes and triggers post-combo loop cooldown!
	var saw_cooldown := false
	for _f in range(90):
		await physics_frame
		if int(player.get_combo_loop_cooldown_ticks()) > 0:
			saw_cooldown = true
			break
	_assert_true(saw_cooldown, "Completing Stick 2-hit loop MUST trigger post-combo loop cooldown")
	_assert_true(not bool(player.call("_trigger_main_hand_normal")), "Spamming R1 during post-combo loop cooldown MUST be blocked")

	# Wait out the brief cooldown (~12 ticks) -> Move 1 can cleanly fire again!
	for _f in range(20):
		await physics_frame
	_assert_true(int(player.get_combo_loop_cooldown_ticks()) == 0, "Post-combo loop cooldown should clear within 20 ticks")
	player.stamina = player.max_stamina
	_assert_true(bool(player.call("_trigger_main_hand_normal")), "Move 1 MUST fire cleanly once post-combo cooldown ends")
	_assert_true(int(player.get("_combo_step")) == 1, "Next combo after cooldown must restart cleanly at step 1")

	# =========================================================================
	# 6. MOVEMENT CORE-FEEL VERIFICATION (Coyote Time & 1-Draw-Call PSX Dust!)
	# =========================================================================
	var dust := player.get_node_or_null("PsxTraversalDust") as PsxTraversalDust
	_assert_true(dust != null and dust.find_child("TraversalDustMMI", true, false) is MultiMeshInstance3D, "Player must mount 1-draw-call PsxTraversalDust pool")
	player.call("_clear_combat_states")
	# Simulate stepping slightly off a ledge with active coyote ticks and pressing jump -> must still launch!
	player.global_position += Vector3(0.0, 2.0, 0.0)
	player.velocity = Vector3.ZERO
	player.set("_coyote_ticks", 3)
	player.set("_buffered_jump_ticks", 4)
	await physics_frame
	_assert_true(player.velocity.y > 4.0, "Coyote time must allow jumping shortly after stepping off a ledge (got vy=%.2f)" % player.velocity.y)
	_assert_true(int(player.get("_coyote_ticks")) == 0, "Consuming coyote jump must immediately clear remaining coyote ticks")

	# =========================================================================
	# 7. FACING-WEDGE INTERACTION DISAMBIGUATION ("Which one did you mean?")
	# =========================================================================
	player.global_position = Vector3(0.0, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	var vis_n := player.get_node_or_null("Visual") as Node3D
	if vis_n:
		vis_n.rotation.y = 0.0 # Facing +Z
	var cam_yaw_n := player.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw_n:
		cam_yaw_n.rotation.y = PI # Camera looking toward +Z
	var pk_front := UniversalItemPickup.new()
	pk_front.name = "FrontPickupTest"
	pk_front.item_preset = "starter_stick"
	pk_front.position = Vector3(0.0, 0.05, 1.5) # Directly in front (+Z), slightly farther (1.5m)
	arena.add_child(pk_front)
	var pk_back := UniversalItemPickup.new()
	pk_back.name = "BackPickupTest"
	pk_back.item_preset = "crimson_vial"
	pk_back.position = Vector3(0.0, 0.05, -1.2) # Behind player (-Z), slightly closer (1.2m)
	arena.add_child(pk_back)
	await process_frame
	player.call("_update_nearest_interactable")
	_assert_true(player.get("_current_interactable") == pk_front, "Facing-wedge targeting must prefer interactable in front (1.5m) over one behind player's back (1.2m)")

	# =========================================================================
	# 8. CONTINUOUS COMBO HIT REGISTRATION (ZERO 0-DAMAGE COMBO SWINGS!)
	# =========================================================================
	pk_front.queue_free()
	pk_back.queue_free()
	guard.queue_free()
	knight.queue_free()
	boss.queue_free()
	await process_frame
	var dummy_scene: PackedScene = preload("res://scenes/entities/enemies/enemy_training_dummy.tscn")
	var dummy: Node = dummy_scene.instantiate()
	dummy.position = Vector3(0.0, 0.05, 1.48)
	arena.add_child(dummy)
	await physics_frame

	for wid_chk in ["starter_stick", "iron_dagger", "broadsword", "ashen_katana", "greataxe"]:
		var exp_steps: int = int(player.get_weapon_combo_length(wid_chk))
		player.call("_clear_combat_states")
		player.hp = player.max_hp
		player.set("_action_lock_ticks", 0)
		player.set("_is_dead", false)
		player.set("_lock_target", null)
		player.equip_weapon(wid_chk)
		player.global_position = Vector3(0.0, 0.05, 0.0)
		player.velocity = Vector3.ZERO
		if vis_n:
			vis_n.rotation.y = 0.0
		player.stamina = player.max_stamina
		dummy.global_position = Vector3(0.0, 0.05, 1.48)
		dummy.velocity = Vector3.ZERO
		dummy.set("hp", 999.0)
		dummy.set("_is_dead", false)
		dummy.set("_hit_stop_ticks", 0)
		dummy.set("_pushback_ticks", 0)
		dummy.set("_stagger_ticks", 0)
		for _g in range(4):
			await physics_frame

		var hp_prev := float(dummy.get("hp"))
		_assert_true(bool(player.call("_trigger_main_hand_normal")), "%s live hit-reg combo must start" % wid_chk)
		var cur_step := int(player.get("_combo_step"))
		var hits_landed := 0
		for _f in range(260):
			player.stamina = player.max_stamina
			if int(player.get("_attack_tick")) >= 4 and not bool(player.get("_attack_is_combo_finisher")):
				player.call("_buffer_attack", "normal")
			await physics_frame
			var next_step := int(player.get("_combo_step"))
			if next_step != cur_step and next_step > 0:
				var dmg_step := hp_prev - float(dummy.get("hp"))
				_assert_true(dmg_step > 0.5, "%s combo step N%d/%d dealt 0 damage!" % [wid_chk, cur_step, exp_steps])
				hits_landed += 1
				hp_prev = float(dummy.get("hp"))
				cur_step = next_step
			if int(player.get("_combo_loop_cooldown_ticks")) > 0:
				var dmg_fin := hp_prev - float(dummy.get("hp"))
				_assert_true(dmg_fin > 0.5, "%s combo finisher N%d/%d dealt 0 damage!" % [wid_chk, cur_step, exp_steps])
				hits_landed += 1
				break
		_assert_true(hits_landed == exp_steps, "%s expected %d/%d combo hits to register, got %d" % [wid_chk, exp_steps, exp_steps, hits_landed])

	# =========================================================================
	# 9. LOCK-ON CAMERA SCREEN-CENTER ANGLE TRACKING (FLAT / SLOPE / BOSS / WALL / UNLOCK)
	# =========================================================================
	player.call("_clear_combat_states")
	player.hp = player.max_hp
	player.set("_action_lock_ticks", 0)
	player.set("_is_dead", false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	if vis_n:
		vis_n.rotation.y = 0.0
	var cam: Camera3D = player.get_node_or_null("CameraYaw/CameraPitch/SpringArm3D/Camera3D") as Camera3D
	var cam_pitch_n: Node3D = player.get_node_or_null("CameraYaw/CameraPitch") as Node3D
	_assert_true(cam != null and cam_pitch_n != null, "Player camera rig nodes must exist")
	var vp_center: Vector2 = cam.get_viewport().get_visible_rect().size * 0.5

	# 9a. Flat close (2.0m), mid (4.5m), far (12.0m), uphill (+3.0m), downhill (-3.0m)
	var cam_cases := [
		{"label": "flat close (2.0m)", "pos": Vector3(0.0, 0.05, -2.0)},
		{"label": "flat mid (4.5m)", "pos": Vector3(0.0, 0.05, -4.5)},
		{"label": "flat far (12.0m)", "pos": Vector3(0.0, 0.05, -12.0)},
		{"label": "uphill (+3.0m)", "pos": Vector3(0.0, 3.05, -5.0)},
		{"label": "downhill (-3.0m)", "pos": Vector3(0.0, -2.95, -4.5)},
	]
	dummy.set("hp", 999.0)
	dummy.set("_is_dead", false)
	dummy.set_physics_process(false)
	for c_idx in range(cam_cases.size()):
		var tc: Dictionary = cam_cases[c_idx]
		dummy.global_position = tc["pos"]
		if c_idx == 0:
			player.call("_set_lock_target", dummy)
		for _t in range(18):
			await physics_frame
		await process_frame
		var aim_p: Vector3 = dummy.get_lock_on_position()
		_assert_true(not cam.is_position_behind(aim_p), "Lock-on %s target must stay in front of camera" % tc["label"])
		var scr: Vector2 = cam.unproject_position(aim_p)
		var err_px: float = scr.distance_to(vp_center)
		_assert_true(err_px < 2.0, "Lock-on %s target must stay centered on screen (err=%.2f px, scr=%s, center=%s)" % [tc["label"], err_px, str(scr), str(vp_center)])
		_assert_true(absf(cam.global_basis.x.y) < 0.002, "Lock-on %s camera must have zero horizon roll (x.y=%.4f)" % [tc["label"], cam.global_basis.x.y])
		_assert_true(cam_pitch_n.rotation.x <= deg_to_rad(-8.5), "Lock-on %s boom pitch must stay elevated above ground (got %.1f deg)" % [tc["label"], rad_to_deg(cam_pitch_n.rotation.x)])

	# 9b. Rapid lateral offset (target suddenly moves sideways while boom hasn't finished orbiting) -> camera angle keeps it centered!
	dummy.global_position = Vector3(4.2, 0.05, -2.4)
	await physics_frame
	await process_frame
	var aim_lat: Vector3 = dummy.get_lock_on_position()
	var scr_lat: Vector2 = cam.unproject_position(aim_lat)
	var err_lat: float = scr_lat.distance_to(vp_center)
	_assert_true(err_lat < 2.0, "Lock-on camera angle must keep target dead-center immediately during sudden lateral motion (err=%.2f px)" % err_lat)

	# 9c. Tall Shard Golem boss (+4.05m chest core) -> centered with elevated ground-safe camera!
	var boss_cam_test: Node = GOLEM_SCENE.instantiate()
	boss_cam_test.position = Vector3(0.0, 0.05, -4.2)
	arena.add_child(boss_cam_test)
	boss_cam_test.set_physics_process(false)
	player.call("_set_lock_target", boss_cam_test)
	for _t in range(18):
		await physics_frame
	await process_frame
	var boss_aim: Vector3 = boss_cam_test.get_lock_on_position()
	var boss_scr: Vector2 = cam.unproject_position(boss_aim)
	var boss_err: float = boss_scr.distance_to(vp_center)
	_assert_true(boss_err < 2.0, "Lock-on Shard Golem core (+4.05m) must stay centered on screen (err=%.2f px)" % boss_err)
	_assert_true(cam.global_position.y > 1.5, "Lock-on Shard Golem camera must stay cleanly above ground (cam_y=%.2f)" % cam.global_position.y)

	# 9d. Wall directly behind player compressing SpringArm3D -> camera angle still centers target!
	var cam_wall := StaticBody3D.new()
	cam_wall.name = "CameraWallTest"
	var cam_wall_cs := CollisionShape3D.new()
	var cam_wall_box := BoxShape3D.new()
	cam_wall_box.size = Vector3(8.0, 6.0, 0.4)
	cam_wall_cs.shape = cam_wall_box
	cam_wall.add_child(cam_wall_cs)
	cam_wall.position = Vector3(0.0, 2.5, 1.45)
	arena.add_child(cam_wall)
	for _t in range(8):
		await physics_frame
	await process_frame
	var wall_err: float = cam.unproject_position(boss_aim).distance_to(vp_center)
	_assert_true(wall_err < 2.0, "Lock-on target must remain centered when SpringArm3D compresses against a wall (err=%.2f px)" % wall_err)
	cam_wall.queue_free()
	boss_cam_test.queue_free()

	# 9e. Seamless unlock: zero 1-frame look direction snap, settles cleanly back to camera.rotation == ZERO
	var fwd_before_unlock: Vector3 = -cam.global_basis.z
	player.call("_set_lock_target", null)
	await physics_frame
	var fwd_after_unlock: Vector3 = -cam.global_basis.z
	_assert_true(fwd_before_unlock.dot(fwd_after_unlock) > 0.998, "Unlocking camera must not snap look direction on frame 0 (dot=%.4f)" % fwd_before_unlock.dot(fwd_after_unlock))
	for _t in range(28):
		await physics_frame
	_assert_true(cam.rotation.length() < 0.01, "Unlocked camera local angle must settle cleanly back to zero (got %s)" % str(cam.rotation))

	arena.queue_free()
	await process_frame
	print("Combat Mechanics (Parry-Only Riposte, Acuity, Stamina & Weapon Combos) Test Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
