extends SceneTree
# Headless functional verification for DebugConsole (` backtick toggle), FPS/Clock/Latency telemetry,
# Godot 4.8 Logger capture, console commands, and Enemy/Boss red hit-area gating.
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_debug_console.gd

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _make_backtick_key(pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_QUOTELEFT
	ev.physical_keycode = KEY_QUOTELEFT
	ev.unicode = 96
	ev.pressed = pressed
	ev.echo = false
	return ev


func _run() -> void:
	# 1. Default state before DebugConsole mounts: HitboxDebug OFF!
	_assert_true(not HitboxDebug.enabled, "HitboxDebug.enabled must default to false")

	var console_script := load("res://scripts/debug/debug_console.gd")
	var dbg: CanvasLayer = console_script.new()
	root.add_child(dbg)
	await process_frame
	await physics_frame

	_assert_true(not dbg.is_debug_mode(), "DebugConsole should start hidden (OFF)")
	_assert_true(not HitboxDebug.enabled, "HitboxDebug.enabled should stay false when DebugConsole starts")
	_assert_true(not dbg.get_node("Root").visible, "DebugConsole Root must be invisible initially")

	# 2. Spawn TestEnemy & ShardGolemBoss and verify red hit areas stay HIDDEN while Debug Mode is OFF!
	var enemy_scene := load("res://scenes/modular/entities/enemy_sparring_guard.tscn") as PackedScene
	var boss_scene := load("res://scenes/modular/entities/boss_shard_golem.tscn") as PackedScene
	var enemy: Node3D = enemy_scene.instantiate()
	var boss: Node3D = boss_scene.instantiate()
	root.add_child(enemy)
	root.add_child(boss)
	await physics_frame
	await physics_frame

	# Force enemy windup & boss jab/ground_smash/spin/jump_smash while Debug Mode is OFF
	enemy.set("_state", "strike")
	enemy.call("_update_hitbox_visuals")
	var enemy_hurt: MeshInstance3D = enemy.get("_hurtbox_vis")
	var enemy_atk: MeshInstance3D = enemy.get("_attack_hitbox_vis")
	_assert_true(enemy_hurt != null and not enemy_hurt.visible, "Enemy hurtbox must be hidden outside ` debug mode")
	_assert_true(enemy_atk != null and not enemy_atk.visible, "Enemy red attack hitbox must be hidden outside ` debug mode")

	boss.call("start_attack", "ground_smash")
	boss.call("_step_ground_smash", 1.0 / 30.0, Vector3.FORWARD)
	boss.call("_update_debug_vis")
	var boss_cone: MeshInstance3D = boss.get("_telegraph_cone")
	var boss_hurt: MeshInstance3D = boss.get("_hurtbox_vis")
	_assert_true(boss_hurt != null and not boss_hurt.visible, "Boss hurtbox must be hidden outside ` debug mode")
	_assert_true(boss_cone != null and not boss_cone.visible, "Boss red ground_smash hit area must be hidden outside ` debug mode")

	boss.call("start_attack", "jab")
	boss.call("_step_jab", 1.0 / 30.0, Vector3.FORWARD)
	var boss_jab: MeshInstance3D = boss.get("_telegraph_jab")
	_assert_true(boss_jab != null and not boss_jab.visible, "Boss red jab hit area must be hidden outside ` debug mode")

	boss.call("start_attack", "spin")
	boss.call("_step_spin", 1.0 / 30.0)
	var boss_spin: MeshInstance3D = boss.get("_telegraph_spin_ring")
	_assert_true(boss_spin != null and not boss_spin.visible, "Boss red spin hit area must be hidden outside ` debug mode")

	boss.call("start_attack", "jump_smash")
	boss.call("_step_jump_smash", 1.0 / 30.0, Vector3.FORWARD)
	var boss_jump: MeshInstance3D = boss.get("_telegraph_jump_circle")
	_assert_true(boss_jump != null and not boss_jump.visible, "Boss red jump_smash hit area must be hidden outside ` debug mode")

	# 3. Toggle Debug Mode ON via backtick (`) input event!
	dbg.call("_input", _make_backtick_key(true))
	await process_frame
	await physics_frame

	_assert_true(dbg.is_debug_mode(), "Pressing ` must activate Debug Mode")
	_assert_true(HitboxDebug.enabled, "Pressing ` must enable HitboxDebug")
	_assert_true(dbg.get_node("Root").visible, "DebugConsole Root must become visible when ` pressed")

	# Verify enemy & boss red hit areas NOW light up!
	enemy.set("_state", "strike")
	enemy.call("_update_hitbox_visuals")
	_assert_true(enemy_hurt.visible, "Enemy hurtbox must turn visible in ` debug mode")
	_assert_true(enemy_atk.visible, "Enemy red attack hitbox must turn visible in ` debug mode")

	boss.call("start_attack", "ground_smash")
	boss.call("_step_ground_smash", 1.0 / 30.0, Vector3.FORWARD)
	boss.call("_update_debug_vis")
	_assert_true(boss_hurt.visible, "Boss hurtbox must turn visible in ` debug mode")
	_assert_true(boss_cone.visible, "Boss red ground_smash hit area must turn visible in ` debug mode")

	# 4. Verify Game Clock, Physics Ticks, Input-to-Physics Latency, Engine Logger, & Commands!
	var snap: Dictionary = dbg.get_telemetry_snapshot()
	_assert_true(float(snap["game_clock_sec"]) > 0.0, "Game clock must advance during physics ticks")
	_assert_true(int(snap["sim_ticks"]) > 0, "Simulation tick counter must increment")
	_assert_true(float(snap["frame_ms"]) > 0.0, "Frame latency ms must be measured")

	var before_logs: int = dbg.get_log_count()
	print("DEBUG_CONSOLE_PROBE_MESSAGE_42")
	await process_frame
	_assert_true(dbg.get_log_count() > before_logs, "Godot 4.8 Logger hook must capture print() into console log")

	var cmd_out: String = dbg.execute_command("hitbox off")
	_assert_true(not HitboxDebug.enabled and cmd_out.contains("OFF"), "'hitbox off' command must disable HitboxDebug")
	boss.call("_update_debug_vis")
	_assert_true(not boss_cone.visible and not boss_hurt.visible, "Disabling hitbox via command must hide boss hit areas immediately")

	dbg.execute_command("hitbox on")
	_assert_true(HitboxDebug.enabled, "'hitbox on' command must re-enable HitboxDebug")

	dbg.execute_command("timescale 0.5")
	_assert_true(is_equal_approx(Engine.time_scale, 0.5), "'timescale 0.5' must set Engine.time_scale")
	dbg.execute_command("timescale 1.0")

	dbg.execute_command("clear")
	_assert_true(dbg.get_log_count() == 0, "'clear' command must empty log entries")

	# 5. Toggle Debug Mode OFF via backtick (`) again -> everything hides cleanly!
	dbg.call("_input", _make_backtick_key(true))
	await process_frame
	await physics_frame

	_assert_true(not dbg.is_debug_mode(), "Second ` press must deactivate Debug Mode")
	_assert_true(not HitboxDebug.enabled, "Second ` press must turn HitboxDebug OFF")
	_assert_true(not dbg.get_node("Root").visible, "DebugConsole Root must hide when deactivated")

	enemy.call("_update_hitbox_visuals")
	boss.call("_update_debug_vis")
	_assert_true(not enemy_hurt.visible and not enemy_atk.visible, "Enemy hit areas must hide when leaving ` debug mode")
	_assert_true(not boss_hurt.visible and not boss_cone.visible, "Boss hit areas must hide when leaving ` debug mode")

	enemy.queue_free()
	boss.queue_free()
	dbg.queue_free()
	await process_frame

	print("DebugConsole Verification Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
