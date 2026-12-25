extends Node
class_name PlayerAnimController

# Elden Ring-inspired multi-layer AnimationTree controller (30 TPS physics process).
# References: Funny-Bones/ELDEN-RING-Combat-Rewrite (rig.rs Blend/Layers/Phase Sync) & jakerieger/Scarlet.
#
# Graph layout (AnimationNodeBlendTree):
#   [LocoSM] -> [LocoSpeed] -> [WeaponCarryBlend (upper-body backpedal carry)] -> [GuardBlend (upper-body)]
#            -> [UpperOneShot (upper-body)] -> [FullOneShot (full-body)] -> [Output]
#
# Locomotion states in LocoSM:
#   - GroundUnarmed : UAL Idle/Walk/Sprint + LightStrafe* + RetreatLoop
#   - GroundSword1H : MeleeLib LightIdle/LightWalking/LightRunning + LightStrafe* + RetreatLoop (Regular Broadsword)
#   - GroundGS      : MeleeLib HeavyIdle/HeavyWalking/HeavyRunning + HeavyStrafe* + RetreatLoop (Dragonslayer Greatsword)
#   - Crouch, JumpStart, AirLoop, Dead

const UPPER_BODY_BONES := [
	"Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
]

var anim_tree: AnimationTree = null
var _anim_player: AnimationPlayer = null
var _loco_playback: AnimationNodeStateMachinePlayback = null
var _carry_anim_node: AnimationNodeAnimation = null
var _upper_anim_node: AnimationNodeAnimation = null
var _upper_oneshot: AnimationNodeOneShot = null
var _upper_speed: AnimationNodeTimeScale = null
var _full_anim_node: AnimationNodeAnimation = null
var _full_oneshot: AnimationNodeOneShot = null
var _full_speed: AnimationNodeTimeScale = null

var _loco_blend_pos: Vector2 = Vector2.ZERO
var _crouch_blend: float = 0.0
var _guard_weight: float = 0.0
var _carry_weight: float = 0.0
var _current_loco_state: StringName = &"GroundUnarmed"
var _full_action_active: bool = false
var _upper_action_active: bool = false
var _is_dead: bool = false
var _hit_stop_frozen: bool = false
var _saved_full_speed: float = 1.0
var _saved_upper_speed: float = 1.0
var _saved_loco_speed: float = 1.0


func setup(model_root: Node3D, anim_player: AnimationPlayer) -> void:
	_anim_player = anim_player
	if model_root == null or anim_player == null:
		return

	_ensure_looped_retreat_clip(anim_player)

	anim_tree = AnimationTree.new()
	anim_tree.name = "PlayerAnimTree"
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	anim_tree.root_node = NodePath("..") # Model root (same root as AnimationPlayer)
	model_root.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)

	var tree_root := _build_blend_tree()
	anim_tree.tree_root = tree_root
	anim_tree.active = true

	_loco_playback = anim_tree.get("parameters/LocoSM/playback") as AnimationNodeStateMachinePlayback
	if _loco_playback:
		_loco_playback.start(&"GroundUnarmed")


func _ensure_looped_retreat_clip(ap: AnimationPlayer) -> void:
	# MeleeLib/Retreat is an in-place backpedal clip authored with loop_mode = 0; duplicate it looped into LoopLib!
	if ap.has_animation(&"LoopLib/RetreatLoop"):
		return
	if not ap.has_animation(&"MeleeLib/Retreat"):
		return
	var src: Animation = ap.get_animation(&"MeleeLib/Retreat")
	var dup: Animation = src.duplicate(true) as Animation
	dup.loop_mode = Animation.LOOP_LINEAR
	var lib := AnimationLibrary.new()
	lib.add_animation(&"RetreatLoop", dup)
	ap.add_animation_library(&"LoopLib", lib)


func _build_blend_tree() -> AnimationNodeBlendTree:
	var bt := AnimationNodeBlendTree.new()

	# 1. Base Locomotion StateMachine (phase-synced 2D directional BlendSpaces + Crouch + Air + Dead)
	var loco_sm := _build_locomotion_sm()
	bt.add_node(&"LocoSM", loco_sm, Vector2(-640, 0))

	var loco_speed := AnimationNodeTimeScale.new()
	bt.add_node(&"LocoSpeed", loco_speed, Vector2(-430, 0))

	# 2. Upper-body Backpedal Weapon Carry Layer (keeps Greatsword on shoulder or Broadsword poised when retreating!)
	_carry_anim_node = AnimationNodeAnimation.new()
	_carry_anim_node.animation = &"MeleeLib/HeavyIdle"
	bt.add_node(&"WeaponCarryAnim", _carry_anim_node, Vector2(-430, 170))

	var carry_blend := AnimationNodeBlend2.new()
	_apply_upper_body_filter(carry_blend)
	bt.add_node(&"WeaponCarryBlend", carry_blend, Vector2(-220, 20))

	# 3. Upper-body Guard Layer (Elden Ring 0.12s arm layer over live directional footwork!)
	var guard_anim := AnimationNodeAnimation.new()
	guard_anim.animation = &"MeleeLib/Guarding"
	bt.add_node(&"GuardAnim", guard_anim, Vector2(-220, 190))

	var guard_blend := AnimationNodeBlend2.new()
	_apply_upper_body_filter(guard_blend)
	bt.add_node(&"GuardBlend", guard_blend, Vector2(-20, 20))

	# 4. Upper-body OneShot Layer (Unarmed punches, Potion drink, Arcane cast, Parry, GuardBlocked over moving legs!)
	_upper_anim_node = AnimationNodeAnimation.new()
	_upper_anim_node.animation = &"UAL/Punch_Jab"
	bt.add_node(&"UpperActionAnim", _upper_anim_node, Vector2(-20, 220))

	_upper_speed = AnimationNodeTimeScale.new()
	bt.add_node(&"UpperActionSpeed", _upper_speed, Vector2(140, 220))

	_upper_oneshot = AnimationNodeOneShot.new()
	_upper_oneshot.fadein_time = 0.08
	_upper_oneshot.fadeout_time = 0.16
	_upper_oneshot.autorestart = false
	_apply_upper_body_filter(_upper_oneshot)
	bt.add_node(&"UpperOneShot", _upper_oneshot, Vector2(220, 20))

	# 5. Full-body OneShot Layer (Broadsword/Greatsword swings, Directional Rolls, Vault/Mantle, Hard Landing, Hurt)
	_full_anim_node = AnimationNodeAnimation.new()
	_full_anim_node.animation = &"MeleeLib/EldenRoll"
	bt.add_node(&"FullActionAnim", _full_anim_node, Vector2(220, 220))

	_full_speed = AnimationNodeTimeScale.new()
	bt.add_node(&"FullActionSpeed", _full_speed, Vector2(380, 220))

	_full_oneshot = AnimationNodeOneShot.new()
	_full_oneshot.fadein_time = 0.10
	_full_oneshot.fadeout_time = 0.18
	_full_oneshot.autorestart = false
	bt.add_node(&"FullOneShot", _full_oneshot, Vector2(460, 20))

	# Wire chain
	bt.connect_node(&"LocoSpeed", 0, &"LocoSM")
	bt.connect_node(&"WeaponCarryBlend", 0, &"LocoSpeed")
	bt.connect_node(&"WeaponCarryBlend", 1, &"WeaponCarryAnim")
	bt.connect_node(&"GuardBlend", 0, &"WeaponCarryBlend")
	bt.connect_node(&"GuardBlend", 1, &"GuardAnim")
	bt.connect_node(&"UpperActionSpeed", 0, &"UpperActionAnim")
	bt.connect_node(&"UpperOneShot", 0, &"GuardBlend")
	bt.connect_node(&"UpperOneShot", 1, &"UpperActionSpeed")
	bt.connect_node(&"FullActionSpeed", 0, &"FullActionAnim")
	bt.connect_node(&"FullOneShot", 0, &"UpperOneShot")
	bt.connect_node(&"FullOneShot", 1, &"FullActionSpeed")
	bt.connect_node(&"output", 0, &"FullOneShot")

	return bt


func _build_locomotion_sm() -> AnimationNodeStateMachine:
	var sm := AnimationNodeStateMachine.new()
	var back_clip: StringName = &"LoopLib/RetreatLoop" if _anim_player.has_animation(&"LoopLib/RetreatLoop") else &"UAL/Walk_Relaxed"

	# A. GroundUnarmed: 2D phase-synced directional BlendSpace2D (Idle, Walk, Sprint, 8-way Strafe, Backpedal)
	var bs_unarmed := AnimationNodeBlendSpace2D.new()
	bs_unarmed.min_space = Vector2(-1.2, -1.2)
	bs_unarmed.max_space = Vector2(1.2, 1.2)
	bs_unarmed.sync = true
	_add_bs2_point(bs_unarmed, Vector2(0.0, 0.0), &"UAL/Idle", &"u_idle")
	_add_bs2_point(bs_unarmed, Vector2(0.0, 0.55), &"UAL/Walk_Relaxed", &"u_walk")
	_add_bs2_point(bs_unarmed, Vector2(0.0, 1.0), &"UAL/Sprint", &"u_sprint")
	_add_bs2_point(bs_unarmed, Vector2(0.0, -0.55), back_clip, &"u_back")
	_add_bs2_point(bs_unarmed, Vector2(-0.55, 0.0), &"MeleeLib/LightStrafeLwalk", &"u_slw")
	_add_bs2_point(bs_unarmed, Vector2(0.55, 0.0), &"MeleeLib/LightStrafeRwalk", &"u_srw")
	_add_bs2_point(bs_unarmed, Vector2(-1.0, 0.0), &"MeleeLib/LightStrafeL", &"u_sl")
	_add_bs2_point(bs_unarmed, Vector2(1.0, 0.0), &"MeleeLib/LightStrafeR", &"u_sr")
	_add_bs2_point(bs_unarmed, Vector2(-0.65, 0.65), &"MeleeLib/LightStrafe45L", &"u_s45l")
	_add_bs2_point(bs_unarmed, Vector2(0.65, 0.65), &"MeleeLib/LightStrafe45R", &"u_s45r")
	_add_bs2_point(bs_unarmed, Vector2(-0.55, -0.55), back_clip, &"u_bl")
	_add_bs2_point(bs_unarmed, Vector2(0.55, -0.55), back_clip, &"u_br")
	sm.add_node(&"GroundUnarmed", bs_unarmed, Vector2(0, 0))

	# B. GroundSword1H: 2D phase-synced BlendSpace2D for 1H Regular Broadsword (cohesive 79-track Light* set!)
	var bs_sword := AnimationNodeBlendSpace2D.new()
	bs_sword.min_space = Vector2(-1.2, -1.2)
	bs_sword.max_space = Vector2(1.2, 1.2)
	bs_sword.sync = true
	_add_bs2_point(bs_sword, Vector2(0.0, 0.0), &"MeleeLib/LightIdle", &"s_idle")
	_add_bs2_point(bs_sword, Vector2(0.0, 0.55), &"MeleeLib/LightWalking", &"s_walk")
	_add_bs2_point(bs_sword, Vector2(0.0, 1.0), &"MeleeLib/LightRunning", &"s_run")
	_add_bs2_point(bs_sword, Vector2(0.0, -0.55), back_clip, &"s_back")
	_add_bs2_point(bs_sword, Vector2(-0.55, 0.0), &"MeleeLib/LightStrafeLwalk", &"s_slw")
	_add_bs2_point(bs_sword, Vector2(0.55, 0.0), &"MeleeLib/LightStrafeRwalk", &"s_srw")
	_add_bs2_point(bs_sword, Vector2(-1.0, 0.0), &"MeleeLib/LightStrafeL", &"s_sl")
	_add_bs2_point(bs_sword, Vector2(1.0, 0.0), &"MeleeLib/LightStrafeR", &"s_sr")
	_add_bs2_point(bs_sword, Vector2(-0.65, 0.65), &"MeleeLib/LightStrafe45L", &"s_s45l")
	_add_bs2_point(bs_sword, Vector2(0.65, 0.65), &"MeleeLib/LightStrafe45R", &"s_s45r")
	_add_bs2_point(bs_sword, Vector2(-0.55, -0.55), back_clip, &"s_bl")
	_add_bs2_point(bs_sword, Vector2(0.55, -0.55), back_clip, &"s_br")
	sm.add_node(&"GroundSword1H", bs_sword, Vector2(0, 120))

	# C. GroundGS: 2D phase-synced BlendSpace2D for Greatsword (cohesive 79-track authored Heavy* Souls-like set!)
	var bs_gs := AnimationNodeBlendSpace2D.new()
	bs_gs.min_space = Vector2(-1.2, -1.2)
	bs_gs.max_space = Vector2(1.2, 1.2)
	bs_gs.sync = true
	_add_bs2_point(bs_gs, Vector2(0.0, 0.0), &"MeleeLib/HeavyIdle", &"g_idle")
	_add_bs2_point(bs_gs, Vector2(0.0, 0.55), &"MeleeLib/HeavyWalking", &"g_walk")
	_add_bs2_point(bs_gs, Vector2(0.0, 1.0), &"MeleeLib/HeavyRunning", &"g_run")
	_add_bs2_point(bs_gs, Vector2(0.0, -0.55), back_clip, &"g_back")
	_add_bs2_point(bs_gs, Vector2(-0.55, 0.0), &"MeleeLib/HeavyStrafeLWalk", &"g_slw")
	_add_bs2_point(bs_gs, Vector2(0.55, 0.0), &"MeleeLib/HeavyStrafeRWalk", &"g_srw")
	_add_bs2_point(bs_gs, Vector2(-1.0, 0.0), &"MeleeLib/HeavyStrafeL", &"g_sl")
	_add_bs2_point(bs_gs, Vector2(1.0, 0.0), &"MeleeLib/HeavyStrafeR", &"g_sr")
	_add_bs2_point(bs_gs, Vector2(-0.65, 0.65), &"MeleeLib/HeavyStrafe45L", &"g_s45l")
	_add_bs2_point(bs_gs, Vector2(0.65, 0.65), &"MeleeLib/HeavyStrafe45R", &"g_s45r")
	_add_bs2_point(bs_gs, Vector2(-0.55, -0.55), back_clip, &"g_bl")
	_add_bs2_point(bs_gs, Vector2(0.55, -0.55), back_clip, &"g_br")
	sm.add_node(&"GroundGS", bs_gs, Vector2(0, 240))

	# D. Crouch 1D BlendSpace (Idle <-> Fwd)
	var bs_crouch := AnimationNodeBlendSpace1D.new()
	bs_crouch.min_space = 0.0
	bs_crouch.max_space = 1.0
	bs_crouch.sync = true
	var c_idle := AnimationNodeAnimation.new()
	c_idle.animation = &"UAL/Crouch_Idle"
	var c_fwd := AnimationNodeAnimation.new()
	c_fwd.animation = &"UAL/Crouch_Fwd"
	bs_crouch.add_blend_point(c_idle, 0.0, -1, &"c_idle")
	bs_crouch.add_blend_point(c_fwd, 1.0, -1, &"c_fwd")
	sm.add_node(&"Crouch", bs_crouch, Vector2(240, 0))

	# E. JumpStart, AirLoop, Dead
	var jump_start := AnimationNodeAnimation.new()
	jump_start.animation = &"UAL/Jump_Start"
	sm.add_node(&"JumpStart", jump_start, Vector2(240, 140))

	var air_loop := AnimationNodeAnimation.new()
	air_loop.animation = &"UAL/Jump"
	sm.add_node(&"AirLoop", air_loop, Vector2(440, 140))

	var dead_node := AnimationNodeAnimation.new()
	dead_node.animation = &"MeleeLib/Die1"
	sm.add_node(&"Dead", dead_node, Vector2(440, 0))

	# F. Soul Shrine Sitting Rest states (UAL/Sitting_Enter -> UAL/Sitting_Idle)
	var sit_enter := AnimationNodeAnimation.new()
	sit_enter.animation = &"UAL/Sitting_Enter"
	sm.add_node(&"SitEnter", sit_enter, Vector2(240, 240))

	var sit_idle := AnimationNodeAnimation.new()
	sit_idle.animation = &"UAL/Sitting_Idle"
	sm.add_node(&"SitIdle", sit_idle, Vector2(440, 240))

	# Smooth crossfade transitions between every locomotion state!
	var states := [&"GroundUnarmed", &"GroundSword1H", &"GroundGS", &"Crouch", &"JumpStart", &"AirLoop", &"Dead", &"SitEnter", &"SitIdle"]
	for a in states:
		for b in states:
			if a == b:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			tr.xfade_time = 0.08 if b == &"JumpStart" or b == &"Dead" else (0.14 if a == &"AirLoop" or b == &"AirLoop" else 0.18)
			if a == &"JumpStart" and b == &"AirLoop":
				tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
				tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
			elif a == &"SitEnter" and b == &"SitIdle":
				tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
				tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
			sm.add_transition(a, b, tr)

	var start_tr := AnimationNodeStateMachineTransition.new()
	start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition(&"Start", &"GroundUnarmed", start_tr)

	return sm


func _add_bs2_point(bs: AnimationNodeBlendSpace2D, pos: Vector2, anim_name: StringName, pt_name: StringName) -> void:
	var node := AnimationNodeAnimation.new()
	node.animation = anim_name
	bs.add_blend_point(node, pos, -1, pt_name)


func _apply_upper_body_filter(node: AnimationNode) -> void:
	node.filter_enabled = true
	for bone in UPPER_BODY_BONES:
		node.set_filter_path(NodePath("%GeneralSkeleton:" + str(bone)), true)


func _ground_state_for_weapon(weapon_id: String, is_sheathed: bool = false) -> StringName:
	if weapon_id.is_empty() or is_sheathed:
		return &"GroundUnarmed"
	if InventorySystem.is_weapon_two_handed(weapon_id):
		return &"GroundGS"
	return &"GroundSword1H"


# ---------------------------------------------------------------------------
# PUBLIC PLAYBACK & BLEND API (30 TPS)
# ---------------------------------------------------------------------------

func update_locomotion(
	delta: float,
	local_strafe_x: float,
	local_forward_y: float,
	is_crouching: bool,
	is_on_floor: bool,
	jumped: bool,
	is_guarding: bool,
	weapon_id: String,
	loco_speed_scale: float = 1.0,
	is_sheathed: bool = false
) -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return

	# 1. Choose locomotion state machine target
	var target_state: StringName = _ground_state_for_weapon(weapon_id, is_sheathed)
	if jumped:
		target_state = &"JumpStart"
	elif not is_on_floor:
		if _current_loco_state != &"JumpStart":
			target_state = &"AirLoop"
		else:
			target_state = &"JumpStart"
	elif is_crouching:
		target_state = &"Crouch"

	if target_state != _current_loco_state:
		_current_loco_state = target_state
		_loco_playback.travel(target_state)

	# 2. Smooth 2D directional blend coordinates (prevents jerky snapping between 8 directions!)
	var target_vec := Vector2(clampf(local_strafe_x, -1.0, 1.0), clampf(local_forward_y, -1.0, 1.0))
	_loco_blend_pos = _loco_blend_pos.lerp(target_vec, clampf(12.0 * delta, 0.0, 1.0))
	anim_tree.set("parameters/LocoSM/GroundUnarmed/blend_position", _loco_blend_pos)
	anim_tree.set("parameters/LocoSM/GroundSword1H/blend_position", _loco_blend_pos)
	anim_tree.set("parameters/LocoSM/GroundGS/blend_position", _loco_blend_pos)

	var crouch_target := clampf(target_vec.length(), 0.0, 1.0) if is_crouching else 0.0
	_crouch_blend = lerpf(_crouch_blend, crouch_target, clampf(12.0 * delta, 0.0, 1.0))
	anim_tree.set("parameters/LocoSM/Crouch/blend_position", _crouch_blend)

	_saved_loco_speed = clampf(loco_speed_scale, 0.55, 1.45)
	anim_tree.set("parameters/LocoSpeed/scale", 0.0 if _hit_stop_frozen else _saved_loco_speed)

	# 3. Upper-body Backpedal Weapon Carry overlay ONLY while retreating with an unsheathed weapon!
	var has_drawn_weapon := not weapon_id.is_empty() and not is_sheathed
	if has_drawn_weapon and _carry_anim_node:
		var carry_clip: StringName = &"MeleeLib/HeavyIdle" if InventorySystem.is_weapon_two_handed(weapon_id) else &"MeleeLib/LightIdle"
		if _carry_anim_node.animation != carry_clip:
			_carry_anim_node.animation = carry_clip
	var backpedaling := has_drawn_weapon and is_on_floor and not is_crouching and _loco_blend_pos.y < -0.14
	var carry_target := 1.0 if backpedaling else 0.0
	_carry_weight = move_toward(_carry_weight, carry_target, (1.0 / 0.12) * delta)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", _carry_weight)

	# 4. Upper-body Guard overlay (Elden Ring LAYER_BLEND = 0.12s over moving directional legs!)
	var guard_target := 1.0 if (is_guarding and is_on_floor and not is_crouching and not _full_action_active and not _upper_action_active) else 0.0
	_guard_weight = move_toward(_guard_weight, guard_target, (1.0 / 0.12) * delta)
	anim_tree.set("parameters/GuardBlend/blend_amount", _guard_weight)

	# Sync active flags from OneShot state
	_upper_action_active = bool(anim_tree.get("parameters/UpperOneShot/active"))
	_full_action_active = bool(anim_tree.get("parameters/FullOneShot/active"))


func play_upper_action(anim_name: StringName, speed_scale: float = 1.0, fade_in: float = 0.08, fade_out: float = 0.16) -> void:
	if anim_tree == null or _upper_anim_node == null or not _anim_player.has_animation(anim_name):
		return
	_upper_anim_node.animation = anim_name
	_upper_oneshot.fadein_time = fade_in
	_upper_oneshot.fadeout_time = fade_out
	_saved_upper_speed = speed_scale
	anim_tree.set("parameters/UpperActionSpeed/scale", 0.0 if _hit_stop_frozen else speed_scale)
	anim_tree.set("parameters/UpperOneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_upper_action_active = true


func abort_upper_action() -> void:
	if anim_tree == null:
		return
	anim_tree.set("parameters/UpperOneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_upper_action_active = false


func play_full_action(anim_name: StringName, speed_scale: float = 1.0, fade_in: float = 0.10, fade_out: float = 0.18) -> void:
	if anim_tree == null or _full_anim_node == null or not _anim_player.has_animation(anim_name):
		return
	_full_anim_node.animation = anim_name
	_full_oneshot.fadein_time = fade_in
	_full_oneshot.fadeout_time = fade_out
	_saved_full_speed = speed_scale
	anim_tree.set("parameters/FullActionSpeed/scale", 0.0 if _hit_stop_frozen else speed_scale)
	anim_tree.set("parameters/FullOneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_full_action_active = true


func abort_full_action() -> void:
	if anim_tree == null:
		return
	anim_tree.set("parameters/FullOneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_full_action_active = false


func set_hit_stop(frozen: bool) -> void:
	if _hit_stop_frozen == frozen or anim_tree == null:
		return
	_hit_stop_frozen = frozen
	if frozen:
		anim_tree.set("parameters/LocoSpeed/scale", 0.0)
		anim_tree.set("parameters/FullActionSpeed/scale", 0.0)
		anim_tree.set("parameters/UpperActionSpeed/scale", 0.0)
	else:
		anim_tree.set("parameters/LocoSpeed/scale", _saved_loco_speed)
		anim_tree.set("parameters/FullActionSpeed/scale", _saved_full_speed)
		anim_tree.set("parameters/UpperActionSpeed/scale", _saved_upper_speed)


func enter_sit_rest() -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return
	abort_upper_action()
	abort_full_action()
	anim_tree.set("parameters/GuardBlend/blend_amount", 0.0)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", 0.0)
	_current_loco_state = &"SitEnter"
	_loco_playback.travel(&"SitEnter")


func exit_sit_rest(weapon_id: String = "", is_sheathed: bool = false) -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return
	var target: StringName = _ground_state_for_weapon(weapon_id, is_sheathed)
	_current_loco_state = target
	_loco_playback.travel(target)
	play_full_action(&"UAL/Sitting_Exit", 1.25, 0.08, 0.16)


func play_death() -> void:
	if anim_tree == null or _loco_playback == null:
		return
	_is_dead = true
	set_hit_stop(false)
	abort_upper_action()
	abort_full_action()
	anim_tree.set("parameters/GuardBlend/blend_amount", 0.0)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", 0.0)
	_current_loco_state = &"Dead"
	_loco_playback.travel(&"Dead")


func reset_alive(weapon_id: String = "", is_sheathed: bool = false) -> void:
	if anim_tree == null or _loco_playback == null:
		return
	_is_dead = false
	set_hit_stop(false)
	abort_upper_action()
	abort_full_action()
	_loco_blend_pos = Vector2.ZERO
	_guard_weight = 0.0
	_carry_weight = 0.0
	var target: StringName = _ground_state_for_weapon(weapon_id, is_sheathed)
	_current_loco_state = target
	_loco_playback.start(target)


func get_loco_blend_pos() -> Vector2:
	return _loco_blend_pos
