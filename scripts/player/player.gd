extends CharacterBody3D

const GAME_TPS: int = 30
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const DragonslayerBuilder := preload("res://scripts/weapons/dragonslayer_builder.gd")

signal roll_started
signal roll_iframes_ended
signal roll_finished

@export_group("Vitals")
@export var max_hp: float = 100.0
@export var potion_heal: float = 35.0

@export_group("Movement")
@export var slow_walk_speed: float = 1.8
@export var crouch_speed: float = 1.75
@export var walk_speed: float = 3.2
@export var sprint_speed: float = 6.0
@export var roll_speed: float = 7.4
@export var roll_iframes_ticks: int = 13
@export var roll_recovery_ticks: int = 8
@export var jump_velocity: float = 8.4
@export var jump_gravity: float = 22.0
@export var fall_gravity: float = 27.0
@export var ground_accel: float = 12.0
@export var ground_decel: float = 14.0
@export var air_accel: float = 4.5
@export var turn_speed: float = 10.0
@export var b_double_tap_ticks: int = 7
# Vault / climb strictly allowed only near 3/4 player height (1.78m * 0.75 = 1.335m)
@export var vault_min_height: float = 1.05
@export var vault_max_height: float = 1.45

@export_group("Third-Person Camera")
@export var mouse_sensitivity: float = 0.0028
@export var stick_look_yaw_speed: float = 2.8
@export var stick_look_pitch_speed: float = 2.1
@export var stick_deadzone: float = 0.12
@export var camera_height: float = 1.58
@export var crouch_camera_height: float = 1.15
@export var shoulder_offset: float = 0.0
@export var camera_follow_speed: float = 14.0
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 42.0
@export var default_pitch_deg: float = -7.0
@export var default_zoom: float = 3.35
@export var min_zoom: float = 2.2
@export var max_zoom: float = 5.5
@export var zoom_step: float = 0.35
@export var base_fov: float = 52.0
@export var sprint_fov: float = 56.0
@export var lock_on_range: float = 18.0

@onready var visual: Node3D = $Visual
@onready var model_root: Node3D = $Visual/Model
@onready var anim_player: AnimationPlayer = $Visual/Model/AnimationPlayer
@onready var hand_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/RightHandSocket/HandPivot") as Marker3D
@onready var body_collider: CollisionShape3D = $CollisionShape3D
@onready var camera_yaw: Node3D = $CameraYaw
@onready var camera_pitch: Node3D = $CameraYaw/CameraPitch
@onready var spring_arm: SpringArm3D = $CameraYaw/CameraPitch/SpringArm3D
@onready var camera: Camera3D = $CameraYaw/CameraPitch/SpringArm3D/Camera3D
@onready var dialogue_camera: Camera3D = get_node_or_null("DialogueCamera") as Camera3D
@onready var interact_prompt_ui: CanvasLayer = get_node_or_null("InteractPromptUI")
@onready var dialogue_ui: CanvasLayer = get_node_or_null("DialogueUI")
@onready var player_hud: CanvasLayer = get_node_or_null("PlayerHUD")

var hp: float = 100.0
var _revive_ticks: int = 0
var _target_zoom: float = 3.35
var _current_anim: StringName = &""
var _current_cam_height: float = 1.58
var _using_gamepad: bool = false
var _current_interactable: Node3D = null
var _in_dialogue: bool = false
var _dialogue_exit_cooldown_ticks: int = 0
var _dialogue_npc: Node3D = null
var _dialogue_cam_target_pos: Vector3 = Vector3.ZERO
var _dialogue_cam_look_at: Vector3 = Vector3.ZERO

# States (all timed in exact 30 TPS integer ticks)
var _is_crouching: bool = false
var _sprint_toggled: bool = false
var _is_rolling: bool = false
var _roll_tick: int = -1
var _iframes_active: bool = false
var _roll_dir: Vector3 = Vector3.ZERO
var _b_pending_crouch: bool = false
var _b_pending_ticks: int = 0
var _just_exited_roll: bool = false

var _action_lock_ticks: int = 0
var _parry_active_ticks: int = 0
var _pending_hit_ticks: int = 0
var _pending_hit_damage: float = 0.0
var _attack_hitbox_vis_ticks: int = 0
var _hurt_flash_ticks: int = 0
var _combo_step: int = 0
var _was_on_floor: bool = true
var _air_peak_vy: float = 0.0

# Equipped Weapon & Two-Handed Active Sweep State (30 TPS)
var equipped_weapon: String = "" # "" = unarmed, "dragonslayer" = 2H Dragonslayer Greatsword
var _equipped_weapon_node: Node3D = null
var _attack_tick: int = -1
var _attack_total_ticks: int = 0
var _attack_active_start: int = 0
var _attack_active_end: int = 0
var _attack_cancel_tick: int = 999
var _attack_damage: float = 0.0
var _attack_lunge_speed: float = 0.0
var _attack_hit_targets: Array[int] = []
var _combo_window_ticks: int = 0
var _in_jump_attack: bool = false

# Vault & Ledge Mantle Traversal State (30 TPS)
var _is_climbing: bool = false
var _climb_is_vault: bool = false
var _climb_tick: int = 0
var _climb_total_ticks: int = 15
var _climb_start_pos: Vector3 = Vector3.ZERO
var _climb_target_pos: Vector3 = Vector3.ZERO
var _climb_apex_y: float = 0.0
var _climb_yaw: float = 0.0
var _climb_cooldown_ticks: int = 0

# Hitbox / Hurtbox visual debug nodes
var _hurtbox_vis: MeshInstance3D = null
var _attack_hitbox_vis: MeshInstance3D = null
var _sword_hitbox_vis: MeshInstance3D = null
var _debug_hud_label: Label = null

# Camera lock-on / recenter (R3)
var _lock_target: Node3D = null
var _recentering_camera: bool = false
var _recenter_target_yaw: float = 0.0


func _ready() -> void:
	_target_zoom = default_zoom
	_current_cam_height = camera_height
	camera_pitch.position.x = shoulder_offset
	spring_arm.spring_length = default_zoom
	spring_arm.add_excluded_object(get_rid())

	camera_yaw.top_level = true
	camera_yaw.global_position = _get_camera_anchor()

	if anim_player:
		# Lock skeletal animations & animation events to fixed 30 TPS physics ticks
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		anim_player.playback_default_blend_time = 0.20
		_play_anim(&"UAL/Idle", 0.0)

	hp = max_hp
	if player_hud and player_hud.has_method("set_health"):
		player_hud.set_health(hp, max_hp, 0.0)

	if dialogue_ui and dialogue_ui.has_signal("dialogue_closed"):
		dialogue_ui.dialogue_closed.connect(_on_dialogue_closed)

	_setup_hitbox_visuals()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _play_anim(full_name: StringName, blend: float = 0.20, speed_scale: float = 1.0, force_restart: bool = false) -> void:
	if anim_player == null or not anim_player.has_animation(full_name):
		return
	if force_restart or _current_anim != full_name:
		_current_anim = full_name
		anim_player.play(full_name, blend)
	anim_player.speed_scale = speed_scale


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_set_using_gamepad(true)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.25:
			_set_using_gamepad(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		_set_using_gamepad(false)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length_squared() > 4.0:
			_set_using_gamepad(false)


func _set_using_gamepad(flag: bool) -> void:
	if _using_gamepad == flag:
		return
	_using_gamepad = flag
	if interact_prompt_ui and interact_prompt_ui.has_method("set_input_mode"):
		interact_prompt_ui.set_input_mode(_using_gamepad)
	if dialogue_ui and dialogue_ui.has_method("set_input_mode"):
		dialogue_ui.set_input_mode(_using_gamepad)


func start_dedicated_dialogue(npc: Node3D, npc_name: String, dialogue_tree: Dictionary) -> void:
	if _in_dialogue or dialogue_ui == null:
		return
	_in_dialogue = true
	_dialogue_npc = npc
	_is_rolling = false
	_iframes_active = false
	_b_pending_crouch = false
	_sprint_toggled = false
	_action_lock_ticks = 0
	_attack_tick = -1
	_in_jump_attack = false
	_lock_target = null
	velocity = Vector3.ZERO

	# Hide 3rd-person player model & debug hitboxes (Fallout: New Vegas / Skyrim face-to-face focus)
	visual.visible = false
	if _hurtbox_vis:
		_hurtbox_vis.visible = false
	if _attack_hitbox_vis:
		_attack_hitbox_vis.visible = false
	if _sword_hitbox_vis:
		_sword_hitbox_vis.visible = false
	if _debug_hud_label:
		_debug_hud_label.visible = false
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(false)

	if npc and npc.has_method("set_in_dialogue"):
		npc.set_in_dialogue(true)

	# Compute eye-level face-to-face camera pose from NPC facing
	if npc and npc.has_method("get_dialogue_camera_pose"):
		var pose: Dictionary = npc.get_dialogue_camera_pose()
		_dialogue_cam_target_pos = pose.get("pos", npc.global_position + Vector3(0.0, 1.50, 1.65))
		_dialogue_cam_look_at = pose.get("look_at", npc.global_position + Vector3(0.0, 1.34, 0.0))
	elif npc:
		var dir_to_p := global_position - npc.global_position
		dir_to_p.y = 0.0
		dir_to_p = dir_to_p.normalized() if dir_to_p.length_squared() > 0.01 else Vector3.BACK
		_dialogue_cam_target_pos = npc.global_position + dir_to_p * 1.65 + Vector3(0.0, 1.50, 0.0)
		_dialogue_cam_look_at = npc.global_position + Vector3(0.0, 1.34, 0.0)

	if dialogue_camera:
		dialogue_camera.global_transform = camera.global_transform
		dialogue_camera.fov = camera.fov
		dialogue_camera.current = true

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	dialogue_ui.open_dialogue(npc_name, dialogue_tree, _using_gamepad)


func _on_dialogue_closed() -> void:
	_in_dialogue = false
	_dialogue_exit_cooldown_ticks = 5
	if _dialogue_npc and is_instance_valid(_dialogue_npc) and _dialogue_npc.has_method("set_in_dialogue"):
		_dialogue_npc.set_in_dialogue(false)
	_dialogue_npc = null

	visual.visible = true
	if camera:
		camera.current = true
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_update_hitbox_visuals()


func _unhandled_input(event: InputEvent) -> void:
	if _in_dialogue:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_recentering_camera = false
		if _lock_target == null:
			camera_yaw.rotate_y(-event.relative.x * mouse_sensitivity)
			camera_pitch.rotation.x = clamp(
				camera_pitch.rotation.x - event.relative.y * mouse_sensitivity,
				deg_to_rad(min_pitch_deg),
				deg_to_rad(max_pitch_deg)
			)

	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE and event.button_index == MOUSE_BUTTON_LEFT:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = clamp(_target_zoom - zoom_step, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = clamp(_target_zoom + zoom_step, min_zoom, max_zoom)

	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F3:
		HitboxDebug.enabled = not HitboxDebug.enabled
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_BACK:
		HitboxDebug.enabled = not HitboxDebug.enabled

	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	if _in_dialogue:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= fall_gravity * delta
			move_and_slide()
		if dialogue_camera:
			dialogue_camera.global_position = dialogue_camera.global_position.lerp(_dialogue_cam_target_pos, clampf(10.0 * delta, 0.0, 1.0))
			if dialogue_camera.global_position.distance_squared_to(_dialogue_cam_look_at) > 0.01:
				var desired_xform := Transform3D(Basis.IDENTITY, dialogue_camera.global_position).looking_at(_dialogue_cam_look_at, Vector3.UP)
				dialogue_camera.global_basis = dialogue_camera.global_basis.orthonormalized().slerp(desired_xform.basis.orthonormalized(), clampf(10.0 * delta, 0.0, 1.0))
			dialogue_camera.fov = lerpf(dialogue_camera.fov, 40.0, clampf(8.0 * delta, 0.0, 1.0))
		return

	if _dialogue_exit_cooldown_ticks > 0:
		_dialogue_exit_cooldown_ticks -= 1
	if _climb_cooldown_ticks > 0:
		_climb_cooldown_ticks -= 1

	# Active Vault / Ledge Mantle deterministic 30 TPS traversal
	if _is_climbing:
		_step_vault_or_mantle(delta)
		return

	_process_stick_camera(delta)
	_update_nearest_interactable()
	if _attack_hitbox_vis_ticks > 0:
		_attack_hitbox_vis_ticks -= 1
	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1
	if _revive_ticks > 0:
		_revive_ticks -= 1
		if _revive_ticks == 0 and hp <= 0.0:
			hp = max_hp
			if player_hud and player_hud.has_method("set_health"):
				player_hud.set_health(hp, max_hp, 0.0)
	_update_hitbox_visuals()

	var on_floor := is_on_floor()

	if not on_floor:
		var g := jump_gravity if velocity.y > 0.0 else fall_gravity
		velocity.y -= g * delta
		_air_peak_vy = minf(_air_peak_vy, velocity.y)
	elif not _was_on_floor:
		if _in_jump_attack:
			_in_jump_attack = false
			_start_weapon_attack(&"MeleeLib/GS_JumpAttack", 18, 2, 10, 15, 52.0, 2.5, 1.0)
		elif _air_peak_vy < -14.5 and not _is_rolling:
			_action_lock_ticks = 13
			_play_anim(&"MeleeLib/LandHard", 0.10, 1.35, true)
		_air_peak_vy = 0.0

	_was_on_floor = on_floor

	# R3: Lock-on nearest enemy OR snap camera behind character facing
	if Input.is_action_just_pressed("lock_on"):
		_handle_lock_on_or_recenter()

	# Proportional analog Left Stick (and WASD) vector — preserves stick deflection magnitude 0..1
	var raw_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward", stick_deadzone)
	var move_strength := clampf(raw_move.length(), 0.0, 1.0)
	var cam_basis := Basis(Vector3.UP, camera_yaw.rotation.y)
	var direction := Vector3.ZERO
	if move_strength > 0.0:
		var dir_2d := raw_move / move_strength
		direction = (cam_basis * Vector3(dir_2d.x, 0.0, dir_2d.y)).normalized()

	# L3 (toggle sprint while moving) / Shift (hold sprint)
	if Input.is_action_just_pressed("sprint") and move_strength > 0.25:
		_sprint_toggled = not _sprint_toggled
		if _sprint_toggled and _is_crouching:
			_set_crouch(false)
	if move_strength < 0.2:
		_sprint_toggled = false

	# B (and C/Ctrl): Wait b_double_tap_ticks (7 ticks @ 30 TPS) before crouching so double-tap B rolls cleanly
	var can_roll_cancel := _attack_tick < 0 or _attack_tick >= _attack_cancel_tick
	if _dialogue_exit_cooldown_ticks <= 0 and Input.is_action_just_pressed("crouch") and on_floor and not _is_rolling and _action_lock_ticks <= 0 and can_roll_cancel:
		if _b_pending_crouch:
			_b_pending_crouch = false
			_b_pending_ticks = 0
			_attack_tick = -1
			_start_roll(direction)
		else:
			_b_pending_crouch = true
			_b_pending_ticks = b_double_tap_ticks

	if _b_pending_crouch:
		_b_pending_ticks -= 1
		if _b_pending_ticks <= 0:
			_b_pending_crouch = false
			if on_floor and not _is_rolling and _action_lock_ticks <= 0:
				_set_crouch(not _is_crouching)
				if _is_crouching:
					_sprint_toggled = false

	# Active EldenRoll motion — exact 30 TPS tick timeline:
	#   Ticks 0..12  (13 i-frames from roll start): launch + airborne dive-hop + shoulder roll
	#   Ticks 13..20 (8 recovery frames): i-frames off, smooth stand-up deceleration (~4.15m distance)
	if _is_rolling:
		_roll_tick += 1
		var total_roll_ticks := roll_iframes_ticks + roll_recovery_ticks
		if _roll_tick >= total_roll_ticks:
			_is_rolling = false
			_roll_tick = -1
			if _iframes_active:
				_iframes_active = false
				roll_iframes_ended.emit()
			_just_exited_roll = true
			roll_finished.emit()
		else:
			if _iframes_active and _roll_tick >= roll_iframes_ticks:
				_iframes_active = false
				roll_iframes_ended.emit()
			var speed_factor := 1.0
			if _roll_tick < 3:
				speed_factor = 0.90
			elif _roll_tick < roll_iframes_ticks:
				speed_factor = 1.0
			else:
				var rec_ticks := maxi(1, roll_recovery_ticks)
				var rec_t := clampf(float(_roll_tick - roll_iframes_ticks + 1) / float(rec_ticks), 0.0, 1.0)
				speed_factor = lerpf(1.0, 0.16, rec_t)
			velocity.x = _roll_dir.x * roll_speed * speed_factor
			velocity.z = _roll_dir.z * roll_speed * speed_factor
			move_and_slide()
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return

	# Active action lock (two-handed greatsword heavy strikes, fists, item use, parry, hard landing — 30 TPS)
	if _parry_active_ticks > 0:
		_parry_active_ticks -= 1
	if _combo_window_ticks > 0:
		_combo_window_ticks -= 1
	if _pending_hit_ticks > 0:
		_pending_hit_ticks -= 1
		if _pending_hit_ticks == 0:
			_apply_melee_hit(_pending_hit_damage)

	if _attack_tick >= 0:
		_attack_tick += 1
		# Allow smooth R1/R2 combo chaining or roll-cancel once recovery window opens
		if _attack_tick >= _attack_cancel_tick and on_floor:
			if Input.is_action_just_pressed("main_hand_normal") and (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
				_trigger_main_hand_normal()
				move_and_slide()
				_update_camera(delta, false)
				_update_hitbox_visuals()
				return
			if Input.is_action_just_pressed("main_hand_power"):
				_trigger_main_hand_power()
				move_and_slide()
				_update_camera(delta, false)
				_update_hitbox_visuals()
				return

		# Active multi-frame greatsword cleave hitbox traveling along the physical blade!
		if _attack_tick >= _attack_active_start and _attack_tick <= _attack_active_end:
			_check_blade_sweep_hits(_attack_damage)

		# Heavy forward lunge step during strike acceleration, then weighty deceleration
		var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
		if _attack_tick >= _attack_active_start - 4 and _attack_tick <= _attack_active_end:
			velocity.x = lerpf(velocity.x, fwd.x * _attack_lunge_speed, clampf(14.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, fwd.z * _attack_lunge_speed, clampf(14.0 * delta, 0.0, 1.0))
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(11.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(11.0 * delta, 0.0, 1.0))

		if _attack_tick >= _attack_total_ticks:
			_attack_tick = -1
			_combo_window_ticks = 14
		else:
			move_and_slide()
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return

	if _action_lock_ticks > 0:
		_action_lock_ticks -= 1
		velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		move_and_slide()
		_update_camera(delta, false)
		_update_hitbox_visuals()
		return

	# Mid-air Jump Attack with Dragonslayer Greatsword (A + R1 / R2)
	if not on_floor and equipped_weapon == "dragonslayer" and not _in_jump_attack:
		if Input.is_action_just_pressed("main_hand_normal") or Input.is_action_just_pressed("main_hand_power"):
			_in_jump_attack = true
			_play_anim(&"MeleeLib/GS_JumpAttack", 0.08, 0.85, true)

	# Face buttons & triggers
	if _dialogue_exit_cooldown_ticks <= 0 and on_floor and _handle_action_buttons():
		move_and_slide()
		_update_camera(delta, false)
		_update_hitbox_visuals()
		return

	# A / Space: Vault / climb ONLY when Jump + active directional input toward a ~3/4-player-height destination!
	# Standing jump alone (move_strength <= 0.35) or obstacles outside [vault_min_height, vault_max_height] always normal Jump.
	var jumped_this_frame := false
	if Input.is_action_just_pressed("jump"):
		_b_pending_crouch = false
		if on_floor and _climb_cooldown_ticks <= 0 and move_strength > 0.35 and _try_vault_or_mantle(direction):
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return
		elif on_floor:
			if _is_crouching:
				_set_crouch(false)
			velocity.y = jump_velocity
			jumped_this_frame = true

	var is_guarding := Input.is_action_pressed("offhand_normal") and on_floor
	var is_alt_walk := Input.is_key_pressed(KEY_ALT)
	var holding_shift := Input.is_key_pressed(KEY_SHIFT)
	var is_sprinting := (_sprint_toggled or holding_shift) and move_strength > 0.55 and not is_alt_walk and not _is_crouching and not is_guarding

	var max_move_speed := walk_speed
	if _is_crouching:
		max_move_speed = crouch_speed
	elif is_guarding or is_alt_walk:
		max_move_speed = slow_walk_speed
	elif is_sprinting:
		max_move_speed = sprint_speed

	var curved_strength := pow(move_strength, 1.15)
	var desired_speed := max_move_speed * curved_strength

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	if move_strength > 0.0:
		var accel := ground_accel if on_floor else air_accel
		horiz_vel = horiz_vel.lerp(direction * desired_speed, clampf(accel * delta, 0.0, 1.0))
		if _lock_target != null and is_instance_valid(_lock_target):
			var to_target := _lock_target.global_position - global_position
			var lock_yaw := atan2(to_target.x, to_target.z)
			visual.rotation.y = lerp_angle(visual.rotation.y, lock_yaw, clampf(turn_speed * delta, 0.0, 1.0))
		else:
			var target_yaw := atan2(direction.x, direction.z)
			visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	else:
		var decel := ground_decel if on_floor else air_accel * 0.4
		horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(decel * delta, 0.0, 1.0))

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	move_and_slide()
	_update_camera(delta, is_sprinting and horiz_vel.length() > walk_speed * 1.15)
	_update_animation(horiz_vel.length(), is_sprinting, is_guarding, jumped_this_frame)
	_update_hitbox_visuals()


func _handle_action_buttons() -> bool:
	# Y / E: Interact / Pick Up
	if Input.is_action_just_pressed("interact"):
		_trigger_interact()
		return false

	# X / R: Use Item (22 ticks @ 30 TPS — heals HP to test HUD)
	if Input.is_action_just_pressed("use_item"):
		_b_pending_crouch = false
		_set_crouch(false)
		_sprint_toggled = false
		_action_lock_ticks = 22
		heal(potion_heal)
		_play_anim(&"MeleeLib/UsePotion", 0.12, 1.35, true)
		return true

	# R1 / LMB: Main Hand Attack (Two-Handed Dragonslayer Cleave Combo OR Unarmed Fist Combo)
	if Input.is_action_just_pressed("main_hand_normal") and (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_trigger_main_hand_normal()
		return true

	# R2 / Q: Main Hand Power Attack (Two-Handed Dragonslayer Overhead Slam OR Unarmed Power Cross)
	if Input.is_action_just_pressed("main_hand_power"):
		_trigger_main_hand_power()
		return true

	# L2 / F: Offhand Secondary / Parry (13 ticks lock, 8 active parry ticks @ 30 TPS)
	if Input.is_action_just_pressed("offhand_secondary"):
		_b_pending_crouch = false
		_set_crouch(false)
		_sprint_toggled = false
		_action_lock_ticks = 13
		_parry_active_ticks = 8
		_play_anim(&"MeleeLib/GuardParry", 0.10, 1.15, true)
		return true

	return false


func _update_nearest_interactable() -> void:
	var best_node: Node3D = null
	var best_dist := INF
	var origin := global_position + Vector3(0.0, 0.9, 0.0)

	for node in get_tree().get_nodes_in_group("interactable"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if not node.has_method("interact"):
			continue
		if node.has_method("can_interact") and not bool(node.can_interact(self)):
			continue

		var max_range: float = float(node.get_interact_range()) if node.has_method("get_interact_range") else 2.9
		var target_pos: Vector3 = node.get_interact_position() if node.has_method("get_interact_position") else (node as Node3D).global_position
		var d := origin.distance_to(target_pos)
		if d <= max_range and d < best_dist:
			best_dist = d
			best_node = node as Node3D

	_current_interactable = best_node
	if interact_prompt_ui == null:
		return

	if _current_interactable != null:
		var action_text: String = str(_current_interactable.get_interact_prompt()) if _current_interactable.has_method("get_interact_prompt") else "Interact"
		interact_prompt_ui.show_prompt(action_text, _using_gamepad)
	else:
		interact_prompt_ui.hide_prompt()


func _trigger_interact() -> void:
	if _current_interactable == null or not is_instance_valid(_current_interactable):
		_update_nearest_interactable()
	if _current_interactable != null and _current_interactable.has_method("interact"):
		_current_interactable.interact(self)
		_update_nearest_interactable()


func _try_vault_or_mantle(dir: Vector3) -> bool:
	var h_dir := Vector3(dir.x, 0.0, dir.z)
	if h_dir.length_squared() < 0.01:
		return false
	h_dir = h_dir.normalized()

	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var exclude: Array[RID] = [get_rid()]

	# 1. Detect vertical obstacle wall face directly ahead (check lower + upper torso probes)
	var wall_hit: Dictionary = {}
	for probe_y in [0.62, 1.22, 1.65]:
		var from_p := global_position + Vector3(0.0, probe_y, 0.0)
		var to_p := from_p + h_dir * 0.92
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1, exclude)
		var res := space.intersect_ray(q)
		if not res.is_empty():
			var collider: Object = res.get("collider")
			if collider is CharacterBody3D or (collider is Node and ((collider as Node).is_in_group("enemies") or (collider as Node).is_in_group("interactable"))):
				continue
			var n: Vector3 = res["normal"]
			if absf(n.y) < 0.38:
				wall_hit = res
				break

	if wall_hit.is_empty():
		return false

	var hit_pos: Vector3 = wall_hit["position"]
	var wall_n: Vector3 = wall_hit["normal"]
	var wall_in := Vector3(-wall_n.x, 0.0, -wall_n.z).normalized()
	# Directional input must actively aim toward the obstacle destination
	if wall_in.dot(h_dir) < 0.65:
		return false

	# 2. Probe top surface right past the wall face (0.18m inward catches thin barriers too)
	var top_probe_xz := Vector3(hit_pos.x, 0.0, hit_pos.z) + wall_in * 0.18
	var top_from := Vector3(top_probe_xz.x, global_position.y + vault_max_height + 0.85, top_probe_xz.z)
	var top_to := Vector3(top_probe_xz.x, global_position.y + 0.20, top_probe_xz.z)
	var top_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top_from, top_to, 1, exclude))
	if top_hit.is_empty():
		return false

	var top_normal: Vector3 = top_hit["normal"]
	if top_normal.y < 0.78:
		return false

	var ledge_pos: Vector3 = top_hit["position"]
	var climb_h := ledge_pos.y - global_position.y
	# Strictly enforce 3/4 player height band (~1.335m): below or above threshold -> normal Jump only!
	if climb_h < vault_min_height or climb_h > vault_max_height:
		return false

	# Ensure player's chest path up to top isn't blocked by a ceiling/overhang
	var up_check_from := global_position + Vector3(0.0, 0.9, 0.0)
	var up_check_to := Vector3(global_position.x, ledge_pos.y + 0.55, global_position.z)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(up_check_from, up_check_to, 1, exclude)).is_empty():
		return false

	# 3. Thin barrier at 3/4 height -> VAULT OVER
	for far_dist in [1.18, 1.52]:
		var far_xz := Vector3(hit_pos.x, 0.0, hit_pos.z) + wall_in * float(far_dist)
		var clear_from := Vector3(hit_pos.x, ledge_pos.y + 0.48, hit_pos.z) - wall_in * 0.15
		var clear_to := Vector3(far_xz.x, ledge_pos.y + 0.48, far_xz.z)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(clear_from, clear_to, 1, exclude)).is_empty():
			var far_from := Vector3(far_xz.x, ledge_pos.y + 0.65, far_xz.z)
			var far_to := Vector3(far_xz.x, global_position.y - 1.60, far_xz.z)
			var far_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(far_from, far_to, 1, exclude))
			if not far_hit.is_empty():
				var far_pos: Vector3 = far_hit["position"]
				if far_pos.y < ledge_pos.y - 0.35 and (far_hit["normal"] as Vector3).y >= 0.75:
					var far_head := space.intersect_ray(PhysicsRayQueryParameters3D.create(far_pos + Vector3(0.0, 0.15, 0.0), far_pos + Vector3(0.0, 1.85, 0.0), 1, exclude))
					if far_head.is_empty():
						_begin_vault_or_mantle(true, far_pos, ledge_pos.y + 0.14, wall_in)
						return true

	# 4. Solid ledge/platform at 3/4 height -> MANTLE UP onto destination
	var land_pos := Vector3(ledge_pos.x, ledge_pos.y, ledge_pos.z) + wall_in * 0.34
	var head_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(land_pos + Vector3(0.0, 0.15, 0.0), land_pos + Vector3(0.0, 1.82, 0.0), 1, exclude))
	if not head_hit.is_empty():
		return false

	_begin_vault_or_mantle(false, land_pos, ledge_pos.y, wall_in)
	return true


func _begin_vault_or_mantle(is_vault: bool, target_pos: Vector3, apex_y: float, wall_in: Vector3) -> void:
	_set_crouch(false)
	_is_rolling = false
	_iframes_active = false
	_attack_tick = -1
	_in_jump_attack = false
	_action_lock_ticks = 0
	_b_pending_crouch = false

	_is_climbing = true
	_climb_is_vault = is_vault
	_climb_tick = 0
	_climb_total_ticks = 15 if is_vault else 21
	_climb_start_pos = global_position
	_climb_target_pos = target_pos
	_climb_apex_y = apex_y
	_climb_yaw = atan2(wall_in.x, wall_in.z)
	velocity = Vector3.ZERO
	if body_collider:
		body_collider.disabled = true

	if is_vault:
		_play_anim(&"MeleeLib/VaultOver", 0.08, 1.0, true)
	else:
		_play_anim(&"MeleeLib/LedgeMantle", 0.10, 1.0, true)


func _step_vault_or_mantle(delta: float) -> void:
	_climb_tick += 1
	var u := clampf(float(_climb_tick) / float(maxi(1, _climb_total_ticks)), 0.0, 1.0)
	visual.rotation.y = lerp_angle(visual.rotation.y, _climb_yaw, clampf(16.0 * delta, 0.0, 1.0))

	if _climb_is_vault:
		# Smooth horizontal pass over barrier + clean parabolic height clearing apex_y at u=0.45
		var horiz_u := u * u * (3.0 - 2.0 * u)
		var pos := _climb_start_pos.lerp(_climb_target_pos, horiz_u)
		var base_y := lerpf(_climb_start_pos.y, _climb_target_pos.y, horiz_u)
		var lift := maxf(0.0, _climb_apex_y - base_y)
		pos.y = base_y + sin(u * PI) * (lift + 0.12)
		global_position = pos
	else:
		# Two-stage ledge climb: pull vertically up to lip (u=0..0.58), then step cleanly onto top (u=0.58..1.0)
		var vert_u := smoothstep(0.0, 0.62, u)
		var horiz_u := lerpf(0.0, 0.22, smoothstep(0.0, 0.52, u)) + lerpf(0.0, 0.78, smoothstep(0.48, 1.0, u))
		var x := lerpf(_climb_start_pos.x, _climb_target_pos.x, horiz_u)
		var z := lerpf(_climb_start_pos.z, _climb_target_pos.z, horiz_u)
		var y := lerpf(_climb_start_pos.y, _climb_target_pos.y, vert_u)
		global_position = Vector3(x, y, z)

	if _climb_tick >= _climb_total_ticks:
		global_position = _climb_target_pos
		if body_collider:
			body_collider.disabled = false
		_is_climbing = false
		_climb_cooldown_ticks = 8
		_air_peak_vy = 0.0
		_was_on_floor = true
		velocity = Vector3.ZERO

	_update_camera(delta, false)
	_update_hitbox_visuals()


func _set_crouch(enable: bool) -> void:
	_is_crouching = enable
	if body_collider and body_collider.shape is CapsuleShape3D:
		var cap := body_collider.shape as CapsuleShape3D
		cap.height = 1.24 if _is_crouching else 1.78
		body_collider.position.y = cap.height * 0.5
	# Real UAL/Crouch_Idle & UAL/Crouch_Fwd lower the skeleton naturally — no fake model offset!
	model_root.position.y = 0.0


func is_invincible() -> bool:
	return _iframes_active


func is_parrying() -> bool:
	return _parry_active_ticks > 0


func heal(amount: float) -> void:
	if amount <= 0.0 or hp >= max_hp:
		return
	var gained := minf(amount, max_hp - hp)
	hp += gained
	if player_hud and player_hud.has_method("set_health"):
		player_hud.set_health(hp, max_hp, gained)


func take_hit(damage: float, attacker: Node3D) -> String:
	if is_invincible():
		return "dodged"
	if is_parrying():
		return "parried"
	_is_rolling = false
	_attack_tick = -1
	_in_jump_attack = false
	_pending_hit_ticks = 0
	_action_lock_ticks = 9
	_hurt_flash_ticks = 6
	hp = maxf(0.0, hp - damage)
	if player_hud and player_hud.has_method("set_health"):
		player_hud.set_health(hp, max_hp, -damage)
	if hp <= 0.0:
		# Brief delay so empty bar & "-XX" text are clearly visible before sandbox auto-revive
		_revive_ticks = 20
	if attacker:
		var to_a := attacker.global_position - global_position
		visual.rotation.y = atan2(to_a.x, to_a.z)
	_play_anim(&"MeleeLib/Hurt1", 0.08, 1.35, true)
	return "hit"


func equip_weapon(weapon_id: String) -> void:
	if _equipped_weapon_node and is_instance_valid(_equipped_weapon_node):
		_equipped_weapon_node.queue_free()
		_equipped_weapon_node = null

	equipped_weapon = weapon_id
	_combo_step = 0
	if weapon_id == "dragonslayer" and hand_pivot:
		_equipped_weapon_node = DragonslayerBuilder.build_sword_node()
		hand_pivot.add_child(_equipped_weapon_node)
		# Attach WYSIWYG red sword hitbox sphere right onto the colossal iron blade!
		if _sword_hitbox_vis == null:
			_sword_hitbox_vis = HitboxDebug.create_sphere_mesh(1.05, HitboxDebug.COL_HITBOX_ACTIVE)
			_sword_hitbox_vis.name = "SwordHitboxVis"
			_sword_hitbox_vis.position = Vector3(0.0, 1.18, 0.0)
			_sword_hitbox_vis.visible = false
			hand_pivot.add_child(_sword_hitbox_vis)
		_play_anim(&"MeleeLib/GS_Idle", 0.18, 1.0, true)


func _trigger_main_hand_normal() -> void:
	_b_pending_crouch = false
	_set_crouch(false)
	_sprint_toggled = false
	if equipped_weapon == "dragonslayer":
		var chaining := _attack_tick >= 0 or _combo_window_ticks > 0
		_combo_step = (2 if _combo_step == 1 and chaining else 1)
		if _combo_step == 1:
			# Elden Ring 2H Greatsword R1 #1: Crushing diagonal right-to-left cleave (42 ticks @ 30 TPS)
			_start_weapon_attack(&"MeleeLib/GS_Heavy1", 40, 14, 22, 27, 38.0, 3.6, 1.05)
		else:
			# Elden Ring 2H Greatsword R1 #2: Heavy reverse sweep left-to-right (36 ticks @ 30 TPS)
			_start_weapon_attack(&"MeleeLib/GS_Heavy2", 34, 11, 19, 25, 44.0, 3.8, 1.06)
		return

	_combo_step = (_combo_step + 1) % 2
	if _combo_step == 1:
		_action_lock_ticks = 13
		_pending_hit_ticks = 5
		_pending_hit_damage = 14.0
		_play_anim(&"UAL/Punch_Jab", 0.10, 1.45, true)
	else:
		_action_lock_ticks = 16
		_pending_hit_ticks = 6
		_pending_hit_damage = 18.0
		_play_anim(&"UAL/Punch_Cross", 0.10, 1.40, true)


func _trigger_main_hand_power() -> void:
	_b_pending_crouch = false
	_set_crouch(false)
	_sprint_toggled = false
	if equipped_weapon == "dragonslayer":
		_combo_step = 0
		# Elden Ring 2H Greatsword R2: Overhead earth-crushing vertical slam (46 ticks @ 30 TPS)
		_start_weapon_attack(&"MeleeLib/GS_HeavySlam", 46, 18, 25, 36, 65.0, 4.2, 1.0)
		return

	_action_lock_ticks = 20
	_pending_hit_ticks = 8
	_pending_hit_damage = 28.0
	_play_anim(&"UAL/Punch_Cross", 0.12, 1.10, true)


func _start_weapon_attack(anim_name: StringName, total_ticks: int, act_start: int, act_end: int, cancel_tick: int, dmg: float, lunge: float, anim_spd: float) -> void:
	_attack_tick = 0
	_attack_total_ticks = total_ticks
	_attack_active_start = act_start
	_attack_active_end = act_end
	_attack_cancel_tick = cancel_tick
	_attack_damage = dmg
	_attack_lunge_speed = lunge
	_attack_hit_targets.clear()
	_play_anim(anim_name, 0.12, anim_spd, true)


func _check_blade_sweep_hits(damage: float) -> void:
	var blade_center := global_position + Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)) * 1.65 + Vector3(0.0, 1.05, 0.0)
	if hand_pivot:
		blade_center = hand_pivot.to_global(Vector3(0.0, 1.18, 0.0))
	var sweep_radius := 1.05
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		var iid := node.get_instance_id()
		if _attack_hit_targets.has(iid):
			continue
		var enemy_torso := (node as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		if blade_center.distance_to(enemy_torso) <= sweep_radius + 0.42:
			_attack_hit_targets.append(iid)
			node.take_hit(damage, self)


func _apply_melee_hit(damage: float) -> void:
	_attack_hitbox_vis_ticks = 4
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	var hitbox_center := global_position + fwd * 1.10 + Vector3(0.0, 1.10, 0.0)
	var hitbox_radius := 1.00
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		var enemy_torso := (node as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		if hitbox_center.distance_to(enemy_torso) <= hitbox_radius + 0.38:
			node.take_hit(damage, self)


func _setup_hitbox_visuals() -> void:
	_hurtbox_vis = HitboxDebug.create_capsule_mesh(0.36, 1.78, HitboxDebug.COL_HURTBOX_PLAYER)
	_hurtbox_vis.name = "HurtboxVis"
	_hurtbox_vis.position.y = 0.89
	add_child(_hurtbox_vis)

	_attack_hitbox_vis = HitboxDebug.create_sphere_mesh(1.00, HitboxDebug.COL_HITBOX_ACTIVE)
	_attack_hitbox_vis.name = "AttackHitboxVis"
	_attack_hitbox_vis.position = Vector3(0.0, 1.10, 1.10)
	_attack_hitbox_vis.visible = false
	visual.add_child(_attack_hitbox_vis)

	var debug_parent: Node = interact_prompt_ui.get_node_or_null("Root") if interact_prompt_ui else null
	if debug_parent:
		var lbl := Label.new()
		lbl.name = "HitboxDebugLegend"
		lbl.anchor_top = 1.0
		lbl.anchor_bottom = 1.0
		lbl.offset_left = 18.0
		lbl.offset_top = -46.0
		lbl.offset_right = 760.0
		lbl.offset_bottom = -12.0
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 0.92, 0.88))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		debug_parent.add_child(lbl)
		_debug_hud_label = lbl


func _update_hitbox_visuals() -> void:
	var show_dbg := HitboxDebug.enabled and not _in_dialogue
	if _hurtbox_vis:
		_hurtbox_vis.visible = show_dbg
		if show_dbg:
			var h := 1.24 if _is_crouching else 1.78
			var cm := _hurtbox_vis.mesh as CapsuleMesh
			if cm and not is_equal_approx(cm.height, h + 0.02):
				cm.height = h + 0.02
			_hurtbox_vis.position.y = h * 0.5
			var mat := _hurtbox_vis.material_override as StandardMaterial3D
			if mat:
				if _hurt_flash_ticks > 0:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_HIT_FLASH
				elif is_invincible():
					mat.albedo_color = HitboxDebug.COL_HURTBOX_IFRAME
				elif _is_rolling:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_RECOVERY
				elif is_parrying():
					mat.albedo_color = HitboxDebug.COL_HURTBOX_PARRY
				else:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_PLAYER

	if _attack_hitbox_vis:
		_attack_hitbox_vis.visible = show_dbg and _attack_hitbox_vis_ticks > 0
	var gs_active := _attack_tick >= _attack_active_start and _attack_tick <= _attack_active_end
	if _sword_hitbox_vis:
		_sword_hitbox_vis.visible = show_dbg and gs_active

	if _debug_hud_label:
		_debug_hud_label.visible = show_dbg
		if show_dbg:
			var state_txt := "VULNERABLE (Green)"
			if is_invincible():
				state_txt = "I-FRAME %d/%d (Cyan)" % [_roll_tick + 1, roll_iframes_ticks]
			elif _is_rolling:
				state_txt = "ROLL RECOVERY %d/%d (Amber)" % [_roll_tick - roll_iframes_ticks + 1, roll_recovery_ticks]
			elif is_parrying():
				state_txt = "PARRY ACTIVE (Gold)"
			elif gs_active:
				state_txt = "DRAGONSLAYER HITBOX ACTIVE (Red)"
			elif _attack_hitbox_vis_ticks > 0:
				state_txt = "ATTACK HITBOX ACTIVE (Red)"
			_debug_hud_label.text = "[F3 / Select] Hitbox Debug ON  |  %s\nHurtbox: Green (Norm) · Cyan (13 i-frames) · Amber (8 Recovery) · Gold (Parry)  |  Attack Hitbox: Red" % state_txt


func get_roll_tick() -> int:
	return _roll_tick


func get_remaining_iframes() -> int:
	if not _iframes_active or _roll_tick < 0:
		return 0
	return maxi(0, roll_iframes_ticks - _roll_tick)


func _start_roll(input_direction: Vector3) -> void:
	_b_pending_crouch = false
	_b_pending_ticks = 0
	_set_crouch(false)
	_is_rolling = true
	_roll_tick = -1
	_iframes_active = roll_iframes_ticks > 0
	_just_exited_roll = false
	if input_direction != Vector3.ZERO:
		_roll_dir = input_direction
		visual.rotation.y = atan2(_roll_dir.x, _roll_dir.z)
	else:
		_roll_dir = Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	# Scale 25-frame MeleeLib/EldenRoll clip to match exact 21 roll ticks (13 i-frames + 8 recovery) at 30 TPS
	var total_roll_ticks := maxi(1, roll_iframes_ticks + roll_recovery_ticks)
	var roll_anim_speed := 25.0 / float(total_roll_ticks)
	_play_anim(&"MeleeLib/EldenRoll", 0.14, roll_anim_speed, true)
	roll_started.emit()


func _handle_lock_on_or_recenter() -> void:
	if _lock_target != null:
		_lock_target = null
		return

	var candidate := _find_lock_on_target()
	if candidate != null:
		_lock_target = candidate
		_recentering_camera = false
	else:
		_recentering_camera = true
		_recenter_target_yaw = visual.rotation.y + PI


func _find_lock_on_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var cam_fwd := -camera.global_transform.basis.z
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var to_e: Vector3 = (node as Node3D).global_position - global_position
		var dist := to_e.length()
		if dist > lock_on_range or dist < 0.5:
			continue
		var dot := cam_fwd.normalized().dot(to_e.normalized())
		if dot < 0.25:
			continue
		var score := dist * (1.5 - dot)
		if score < best_score:
			best_score = score
			best = node as Node3D
	return best


func _process_stick_camera(delta: float) -> void:
	var look_vec := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down", stick_deadzone)
	var look_mag := look_vec.length()
	if look_mag <= 0.0:
		return

	_recentering_camera = false
	if _lock_target != null:
		return

	var curved := lerpf(look_mag, look_mag * look_mag, 0.65)
	var scaled := (look_vec / look_mag) * curved
	camera_yaw.rotate_y(-scaled.x * stick_look_yaw_speed * delta)
	camera_pitch.rotation.x = clamp(
		camera_pitch.rotation.x - scaled.y * stick_look_pitch_speed * delta,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)


func _get_camera_anchor() -> Vector3:
	return global_position + Vector3(0.0, _current_cam_height, 0.0)


func _update_camera(delta: float, sprinting: bool) -> void:
	var desired_height := crouch_camera_height if _is_crouching else camera_height
	_current_cam_height = lerpf(_current_cam_height, desired_height, clampf(10.0 * delta, 0.0, 1.0))

	var target_pos := _get_camera_anchor()
	var follow_t := clampf(camera_follow_speed * delta, 0.0, 1.0)
	camera_yaw.global_position = camera_yaw.global_position.lerp(target_pos, follow_t)

	if _lock_target != null:
		if not is_instance_valid(_lock_target) or _lock_target.global_position.distance_to(global_position) > lock_on_range * 1.25:
			_lock_target = null
		else:
			var to_target := _lock_target.global_position - camera_yaw.global_position
			var desired_yaw := atan2(-to_target.x, -to_target.z)
			camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, desired_yaw, clampf(10.0 * delta, 0.0, 1.0))
			camera_pitch.rotation.x = lerpf(camera_pitch.rotation.x, deg_to_rad(-12.0), clampf(8.0 * delta, 0.0, 1.0))
	elif _recentering_camera:
		camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, _recenter_target_yaw, clampf(14.0 * delta, 0.0, 1.0))
		camera_pitch.rotation.x = lerpf(camera_pitch.rotation.x, deg_to_rad(default_pitch_deg), clampf(14.0 * delta, 0.0, 1.0))
		if absf(angle_difference(camera_yaw.rotation.y, _recenter_target_yaw)) < 0.02:
			_recentering_camera = false

	camera_pitch.position.x = lerpf(camera_pitch.position.x, shoulder_offset, clampf(10.0 * delta, 0.0, 1.0))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_zoom, clampf(10.0 * delta, 0.0, 1.0))

	var target_fov := sprint_fov if sprinting else base_fov
	camera.fov = lerpf(camera.fov, target_fov, clampf(6.0 * delta, 0.0, 1.0))


func _update_animation(horiz_speed: float, is_sprinting: bool, is_guarding: bool, jumped: bool) -> void:
	# Give a slightly longer smooth blend when transitioning out of a roll into locomotion
	var loco_blend := 0.24 if _just_exited_roll else 0.20
	_just_exited_roll = false

	if jumped:
		_play_anim(&"UAL/Jump_Start", 0.08, 1.4, true)
		return

	if not is_on_floor():
		if velocity.y > 1.5 and _current_anim == &"UAL/Jump_Start":
			return
		_play_anim(&"UAL/Jump", 0.16, 1.0)
		return

	if _is_crouching:
		if horiz_speed < 0.20:
			_play_anim(&"UAL/Crouch_Idle", loco_blend, 1.0)
		else:
			var c_scale := clampf(horiz_speed / crouch_speed, 0.65, 1.35)
			_play_anim(&"UAL/Crouch_Fwd", loco_blend, c_scale)
		return

	if is_guarding and horiz_speed < 0.35:
		_play_anim(&"MeleeLib/Guarding", 0.16, 1.0)
		return

	if horiz_speed < 0.20:
		if equipped_weapon == "dragonslayer":
			_play_anim(&"MeleeLib/GS_Idle", loco_blend, 1.0)
		else:
			_play_anim(&"UAL/Idle", loco_blend, 1.0)
	elif is_sprinting and horiz_speed > walk_speed * 1.15:
		var scale := clampf(horiz_speed / sprint_speed, 0.85, 1.15)
		if equipped_weapon == "dragonslayer":
			_play_anim(&"MeleeLib/GS_Run", loco_blend, scale)
		else:
			_play_anim(&"UAL/Sprint", loco_blend, scale)
	else:
		# Relaxed walk unarmed, or weighted 2H over-shoulder carry with Dragonslayer Greatsword
		var scale := clampf(horiz_speed / 2.35, 0.55, 1.42)
		if equipped_weapon == "dragonslayer":
			_play_anim(&"MeleeLib/GS_Walk", loco_blend, clampf(scale * 0.90, 0.55, 1.25))
		else:
			_play_anim(&"UAL/Walk_Relaxed", loco_blend, scale)
