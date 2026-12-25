extends Node
class_name PlayerAnimController

# Elden Ring-inspired multi-layer AnimationTree controller (30 TPS physics process).
# References: Funny-Bones/ELDEN-RING-Combat-Rewrite (direct action-to-action crossfade,
# weapon-aware air loops, Dual Wield Powerstance / Off-Hand animations) & jakerieger/Scarlet.
#
# Graph layout (AnimationNodeBlendTree):
#   [LocoSM] -> [LocoSpeed] -> [WeaponCarryBlend (upper-body backpedal carry)] -> [GuardBlend (upper-body)]
#            -> [UpperOneShot (upper-body)] -> [ActionBlend (0=Loco, 1=ActionXFade A<->B)] -> [Output]
#
# Key improvement over single-slot OneShot:
#   ActionXFade ping-pongs between ActionA and ActionB so combo chains (Light1->Light2->Light3->Light4,
#   Heavy1->Heavy2, PairedLight1->PairedLight2->PairedLight3, Attack->Roll) crossfade DIRECTLY
#   from the previous swing's follow-through into the next swing's windup with ZERO snap back to idle!

const UPPER_BODY_BONES := [
	"Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
]

const LEFT_ARM_CHAIN := ["LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"]

var anim_tree: AnimationTree = null
var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _loco_playback: AnimationNodeStateMachinePlayback = null
var _carry_anim_node: AnimationNodeAnimation = null
var _guard_anim_node: AnimationNodeAnimation = null
var _upper_anim_node: AnimationNodeAnimation = null
var _upper_oneshot: AnimationNodeOneShot = null
var _upper_speed: AnimationNodeTimeScale = null

# Ping-Pong Dual-Channel Action Crossfade (eliminates combo-chain hard snaps!)
var _full_anim_a: AnimationNodeAnimation = null
var _full_anim_b: AnimationNodeAnimation = null
var _full_speed_a: AnimationNodeTimeScale = null
var _full_speed_b: AnimationNodeTimeScale = null
var _action_xfade: AnimationNodeTransition = null
var _action_blend: AnimationNodeBlend2 = null
var _full_anim_node: AnimationNodeAnimation = null # Always points to most-recently fired slot (backwards-compatible)
var _active_action_slot: int = 0 # 0 = A, 1 = B
var _action_blend_weight: float = 0.0
var _action_blend_target: float = 0.0
var _action_fade_in_rate: float = 10.0
var _action_fade_out_rate: float = 6.0
var _action_remaining_time: float = 0.0
var _action_fade_out_time: float = 0.16

var _loco_blend_pos: Vector2 = Vector2.ZERO
var _crouch_blend: float = 0.0
var _guard_weight: float = 0.0
var _carry_weight: float = 0.0
var _current_loco_state: StringName = &"GroundUnarmed"
var _full_action_active: bool = false
var _upper_action_active: bool = false
var _is_dead: bool = false
var _hit_stop_frozen: bool = false
var _saved_full_speed_a: float = 1.0
var _saved_full_speed_b: float = 1.0
var _saved_upper_speed: float = 1.0
var _saved_loco_speed: float = 1.0


func setup(model_root: Node3D, anim_player: AnimationPlayer, skeleton: Skeleton3D = null) -> void:
	_anim_player = anim_player
	if model_root == null or anim_player == null:
		return
	_skeleton = skeleton
	if _skeleton == null:
		_skeleton = model_root.get_node_or_null("HumanoidRoot/GeneralSkeleton") as Skeleton3D

	_ensure_looped_retreat_clip(anim_player)
	_build_dual_wield_library(anim_player, _skeleton)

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


# ---------------------------------------------------------------------------
# RUNTIME DUAL WIELD & LEFT-HAND ANIMATION SYNTHESIS (EXACT RIG MIRRORING)
# ---------------------------------------------------------------------------

func _build_dual_wield_library(ap: AnimationPlayer, skel: Skeleton3D) -> void:
	if ap.has_animation_library(&"DualLib") or skel == null:
		return
	var lib := AnimationLibrary.new()

	# 1. Dual Wield Ground Locomotion (both arms hold 1H blades poised cleanly at sides!)
	if ap.has_animation(&"MeleeLib/LightIdle"):
		var a := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/LightIdle"), true, 0.0, true)
		lib.add_animation(&"DualIdle", a)
	if ap.has_animation(&"MeleeLib/LightWalking"):
		var a := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/LightWalking"), true, 0.0, true)
		lib.add_animation(&"DualWalk", a)
	if ap.has_animation(&"MeleeLib/LightRunning"):
		var a := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/LightRunning"), true, 0.0, true)
		lib.add_animation(&"DualRun", a)

	# 2. Mismatched Off-Hand Left Combo (UAL2 exact mirrored LeftSlash1 -> LeftSlash2)
	if ap.has_animation(&"UAL2/Sword_Regular_A_Full"):
		var ls1 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_A_Full"), false, 0.0, false)
		lib.add_animation(&"LeftSlash1", ls1)
	elif ap.has_animation(&"MeleeLib/SlashL1"):
		lib.add_animation(&"LeftSlash1", ap.get_animation(&"MeleeLib/SlashL1").duplicate(true))
	if ap.has_animation(&"UAL2/Sword_Regular_B_Full"):
		var ls2 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_B_Full"), false, 0.0, false)
		lib.add_animation(&"LeftSlash2", ls2)
	elif ap.has_animation(&"MeleeLib/Slash2"):
		var ls2 := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/Slash2"), false, 0.0, false)
		lib.add_animation(&"LeftSlash2", ls2)

	# 3. Matched Paired Powerstance Combo synthesized directly from UAL2 Sword_Regular A/B/C!
	if ap.has_animation(&"UAL2/Sword_Regular_A_Full"):
		# Staggered twin-blade slash: right leads, left sweeps right behind (+0.07s)
		var p1 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_A_Full"), true, 0.07, false)
		lib.add_animation(&"PairedLight1", p1)
	elif ap.has_animation(&"MeleeLib/Slash1"):
		var p1 := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/Slash1"), true, 0.07, false)
		lib.add_animation(&"PairedLight1", p1)
	if ap.has_animation(&"UAL2/Sword_Regular_B_Full"):
		# Wide simultaneous scissor X-slash!
		var p2 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_B_Full"), true, 0.0, false)
		lib.add_animation(&"PairedLight2", p2)
	elif ap.has_animation(&"MeleeLib/Slash2"):
		var p2 := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/Slash2"), true, 0.0, false)
		lib.add_animation(&"PairedLight2", p2)
	if ap.has_animation(&"UAL2/Sword_Regular_C"):
		# Weighty twin overhead converging finisher!
		var p3 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_C"), true, 0.0, false)
		lib.add_animation(&"PairedLight3", p3)
	elif ap.has_animation(&"MeleeLib/SlashUppercut"):
		var p3 := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/SlashUppercut"), true, 0.0, false)
		lib.add_animation(&"PairedLight3", p3)
	if ap.has_animation(&"MeleeLib/LightJumpAttack"):
		# Mid-air twin-blade downward plunge slam!
		var pj := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/LightJumpAttack"), true, 0.0, false)
		lib.add_animation(&"PairedJumpLight", pj)

	ap.add_animation_library(&"DualLib", lib)


func _mirror_bone_name(bname: String) -> String:
	if bname.begins_with("Left"):
		return "Right" + bname.substr(4)
	if bname.begins_with("Right"):
		return "Left" + bname.substr(5)
	return bname


func _synthesize_mirrored_anim(skel: Skeleton3D, src: Animation, left_arm_only: bool, time_offset: float, force_loop: bool) -> Animation:
	# Exact mathematical YZ-plane reflection M = diag(-1, 1, 1) using Skeleton3D rest poses.
	# For left_arm_only = true: mirrors RightShoulder..RightHand relative to UpperChest onto LeftShoulder..LeftHand!
	# For left_arm_only = false: mirrors the entire body (Left* <-> Right* + spine/hips yaw/roll)!
	var dst := Animation.new()
	dst.length = src.length
	dst.loop_mode = Animation.LOOP_LINEAR if force_loop else src.loop_mode
	dst.step = 1.0 / 30.0

	var bone_count := skel.get_bone_count()
	if bone_count <= 0 or src.length <= 0.001:
		return src.duplicate(true) as Animation

	# Map source rotation & position tracks by bone index
	var rot_track_by_bone: Dictionary = {} # bone_idx -> track_idx
	var pos_track_by_bone: Dictionary = {}
	var track_prefix := "%GeneralSkeleton:"
	for t in range(src.get_track_count()):
		var p := str(src.track_get_path(t))
		var colon := p.find(":")
		if colon < 0:
			continue
		track_prefix = p.substr(0, colon + 1)
		var bname := p.substr(colon + 1)
		var bidx := skel.find_bone(bname)
		if bidx < 0:
			continue
		var tt := src.track_get_type(t)
		if tt == Animation.TYPE_ROTATION_3D:
			rot_track_by_bone[bidx] = t
		elif tt == Animation.TYPE_POSITION_3D:
			pos_track_by_bone[bidx] = t

	# Precompute rest global bases, parent indices, mirror indices & topological order
	var rest_global: Array[Basis] = []
	var rest_local: Array[Quaternion] = []
	var parent_of: Array[int] = []
	var mirror_of: Array[int] = []
	rest_global.resize(bone_count)
	rest_local.resize(bone_count)
	parent_of.resize(bone_count)
	mirror_of.resize(bone_count)

	for i in range(bone_count):
		rest_global[i] = skel.get_bone_global_rest(i).basis.orthonormalized()
		rest_local[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
		parent_of[i] = skel.get_bone_parent(i)
		var m_idx := skel.find_bone(_mirror_bone_name(skel.get_bone_name(i)))
		mirror_of[i] = m_idx if m_idx >= 0 else i

	# Topological sort (parent always before child)
	var topo: Array[int] = []
	var visited: Dictionary = {}
	for i in range(bone_count):
		var stack: Array[int] = []
		var cur := i
		while cur >= 0 and not visited.has(cur):
			stack.append(cur)
			cur = parent_of[cur]
		for k in range(stack.size() - 1, -1, -1):
			var node_idx: int = stack[k]
			visited[node_idx] = true
			topo.append(node_idx)

	var mirror_mat := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0))
	var upper_chest_idx := skel.find_bone("UpperChest")
	if upper_chest_idx < 0:
		upper_chest_idx = skel.find_bone("Chest")

	var left_arm_set: Dictionary = {}
	for ln in LEFT_ARM_CHAIN:
		var li := skel.find_bone(ln)
		if li >= 0:
			left_arm_set[li] = true

	# Create output tracks for all animated bones
	var out_rot_track: Dictionary = {}
	var out_pos_track: Dictionary = {}
	for bidx in topo:
		if rot_track_by_bone.has(bidx) or (left_arm_only and left_arm_set.has(bidx)):
			var tid := dst.add_track(Animation.TYPE_ROTATION_3D)
			dst.track_set_path(tid, NodePath(track_prefix + skel.get_bone_name(bidx)))
			dst.track_set_interpolation_type(tid, Animation.INTERPOLATION_LINEAR)
			out_rot_track[bidx] = tid
		if pos_track_by_bone.has(bidx):
			var ptid := dst.add_track(Animation.TYPE_POSITION_3D)
			dst.track_set_path(ptid, NodePath(track_prefix + skel.get_bone_name(bidx)))
			dst.track_set_interpolation_type(ptid, Animation.INTERPOLATION_LINEAR)
			out_pos_track[bidx] = ptid

	var sample_steps := maxi(4, int(ceil(src.length * 30.0)))
	var g_pose: Array[Basis] = []
	var g_pose_shifted: Array[Basis] = []
	var g_out: Array[Basis] = []
	g_pose.resize(bone_count)
	g_pose_shifted.resize(bone_count)
	g_out.resize(bone_count)

	for s in range(sample_steps + 1):
		var t := minf(src.length, (float(s) / float(sample_steps)) * src.length)
		var t_shift := clampf(t - time_offset, 0.0, src.length)
		if force_loop and time_offset > 0.001:
			t_shift = fposmod(t - time_offset, src.length)

		# 1. Evaluate source global bone bases at t (and t_shift if staggered)
		for bidx in topo:
			var q_loc: Quaternion = src.rotation_track_interpolate(int(rot_track_by_bone[bidx]), t) if rot_track_by_bone.has(bidx) else rest_local[bidx]
			var p_idx := parent_of[bidx]
			var p_basis := g_pose[p_idx] if p_idx >= 0 else Basis.IDENTITY
			g_pose[bidx] = (p_basis * Basis(q_loc)).orthonormalized()

			if absf(time_offset) > 0.001:
				var q_s: Quaternion = src.rotation_track_interpolate(int(rot_track_by_bone[bidx]), t_shift) if rot_track_by_bone.has(bidx) else rest_local[bidx]
				var ps_basis := g_pose_shifted[p_idx] if p_idx >= 0 else Basis.IDENTITY
				g_pose_shifted[bidx] = (ps_basis * Basis(q_s)).orthonormalized()
			else:
				g_pose_shifted[bidx] = g_pose[bidx]

		# 2. Compute output global bone bases & local quaternions
		var uc_rest := rest_global[upper_chest_idx] if upper_chest_idx >= 0 else Basis.IDENTITY
		var uc_pose_live := g_pose[upper_chest_idx] if upper_chest_idx >= 0 else Basis.IDENTITY
		var uc_pose_shift := g_pose_shifted[upper_chest_idx] if upper_chest_idx >= 0 else Basis.IDENTITY

		for bidx in topo:
			var p_idx := parent_of[bidx]
			var p_out := g_out[p_idx] if p_idx >= 0 else Basis.IDENTITY
			if left_arm_only:
				if left_arm_set.has(bidx):
					# Mirror RightArm counterpart relative to UpperChest, then re-mount onto live UpperChest!
					var src_b := mirror_of[bidx]
					var rel_rest_src := uc_rest.inverse() * rest_global[src_b]
					var rel_pose_src := uc_pose_shift.inverse() * g_pose_shifted[src_b]
					var rel_delta_src := rel_pose_src * rel_rest_src.inverse()
					var rel_delta_mir := (mirror_mat * rel_delta_src * mirror_mat).orthonormalized()
					var rel_rest_dst := uc_rest.inverse() * rest_global[bidx]
					g_out[bidx] = (uc_pose_live * rel_delta_mir * rel_rest_dst).orthonormalized()
				else:
					g_out[bidx] = g_pose[bidx]
			else:
				# Full-body mirror across character sagittal YZ plane!
				var src_b := mirror_of[bidx]
				var delta_src := g_pose_shifted[src_b] * rest_global[src_b].inverse()
				var delta_mir := (mirror_mat * delta_src * mirror_mat).orthonormalized()
				g_out[bidx] = (delta_mir * rest_global[bidx]).orthonormalized()

			if out_rot_track.has(bidx):
				var q_out := (p_out.inverse() * g_out[bidx]).orthonormalized().get_rotation_quaternion()
				dst.rotation_track_insert_key(int(out_rot_track[bidx]), t, q_out)

			if out_pos_track.has(bidx):
				var src_b := bidx if left_arm_only else mirror_of[bidx]
				var p_src: Vector3 = src.position_track_interpolate(int(pos_track_by_bone[src_b]), t) if pos_track_by_bone.has(src_b) else skel.get_bone_rest(bidx).origin
				var p_out_v := p_src if left_arm_only else Vector3(-p_src.x, p_src.y, p_src.z)
				dst.position_track_insert_key(int(out_pos_track[bidx]), t, p_out_v)

	return dst


# ---------------------------------------------------------------------------
# BLEND TREE & STATE MACHINE CONSTRUCTION
# ---------------------------------------------------------------------------

func _build_blend_tree() -> AnimationNodeBlendTree:
	var bt := AnimationNodeBlendTree.new()

	# 1. Base Locomotion StateMachine
	var loco_sm := _build_locomotion_sm()
	bt.add_node(&"LocoSM", loco_sm, Vector2(-680, 0))

	var loco_speed := AnimationNodeTimeScale.new()
	bt.add_node(&"LocoSpeed", loco_speed, Vector2(-470, 0))

	# 2. Upper-body Backpedal Weapon Carry Layer
	_carry_anim_node = AnimationNodeAnimation.new()
	_carry_anim_node.animation = &"MeleeLib/HeavyIdle"
	bt.add_node(&"WeaponCarryAnim", _carry_anim_node, Vector2(-470, 170))

	var carry_blend := AnimationNodeBlend2.new()
	_apply_upper_body_filter(carry_blend)
	bt.add_node(&"WeaponCarryBlend", carry_blend, Vector2(-260, 20))

	# 3. Upper-body Guard Layer (UAL2 Sword_Block_Loop / Idle_Shield_Loop blended over live directional footwork!)
	_guard_anim_node = AnimationNodeAnimation.new()
	_guard_anim_node.animation = &"UAL2/Sword_Block_Loop" if _anim_player.has_animation(&"UAL2/Sword_Block_Loop") else &"MeleeLib/Guarding"
	bt.add_node(&"GuardAnim", _guard_anim_node, Vector2(-260, 190))

	var guard_blend := AnimationNodeBlend2.new()
	_apply_upper_body_filter(guard_blend)
	bt.add_node(&"GuardBlend", guard_blend, Vector2(-50, 20))

	# 4. Upper-body OneShot Layer (Unarmed punches, Potion drink, Arcane cast, Parry, Sheathe)
	_upper_anim_node = AnimationNodeAnimation.new()
	_upper_anim_node.animation = &"UAL/Punch_Jab"
	bt.add_node(&"UpperActionAnim", _upper_anim_node, Vector2(-50, 220))

	_upper_speed = AnimationNodeTimeScale.new()
	bt.add_node(&"UpperActionSpeed", _upper_speed, Vector2(110, 220))

	_upper_oneshot = AnimationNodeOneShot.new()
	_upper_oneshot.fadein_time = 0.08
	_upper_oneshot.fadeout_time = 0.16
	_upper_oneshot.autorestart = false
	_apply_upper_body_filter(_upper_oneshot)
	bt.add_node(&"UpperOneShot", _upper_oneshot, Vector2(190, 20))

	# 5. Ping-Pong Dual-Channel Full-Body Action Crossfade (ActionA <-> ActionB -> ActionXFade -> ActionBlend)
	#    Allows Swing 1 -> Swing 2 -> Swing 3 -> Roll to crossfade DIRECTLY with ZERO snap to idle!
	_full_anim_a = AnimationNodeAnimation.new()
	_full_anim_a.animation = &"MeleeLib/EldenRoll"
	bt.add_node(&"ActionAnimA", _full_anim_a, Vector2(120, 380))

	_full_speed_a = AnimationNodeTimeScale.new()
	bt.add_node(&"ActionSpeedA", _full_speed_a, Vector2(280, 380))

	_full_anim_b = AnimationNodeAnimation.new()
	_full_anim_b.animation = &"MeleeLib/EldenRoll"
	bt.add_node(&"ActionAnimB", _full_anim_b, Vector2(120, 500))

	_full_speed_b = AnimationNodeTimeScale.new()
	bt.add_node(&"ActionSpeedB", _full_speed_b, Vector2(280, 500))

	_action_xfade = AnimationNodeTransition.new()
	_action_xfade.input_count = 2
	_action_xfade.set_input_name(0, &"A")
	_action_xfade.set_input_name(1, &"B")
	_action_xfade.xfade_time = 0.11
	_action_xfade.allow_transition_to_self = false
	bt.add_node(&"ActionXFade", _action_xfade, Vector2(440, 420))

	_action_blend = AnimationNodeBlend2.new()
	bt.add_node(&"ActionBlend", _action_blend, Vector2(540, 60))
	_full_anim_node = _full_anim_a

	# Wire chain
	bt.connect_node(&"LocoSpeed", 0, &"LocoSM")
	bt.connect_node(&"WeaponCarryBlend", 0, &"LocoSpeed")
	bt.connect_node(&"WeaponCarryBlend", 1, &"WeaponCarryAnim")
	bt.connect_node(&"GuardBlend", 0, &"WeaponCarryBlend")
	bt.connect_node(&"GuardBlend", 1, &"GuardAnim")
	bt.connect_node(&"UpperActionSpeed", 0, &"UpperActionAnim")
	bt.connect_node(&"UpperOneShot", 0, &"GuardBlend")
	bt.connect_node(&"UpperOneShot", 1, &"UpperActionSpeed")
	bt.connect_node(&"ActionSpeedA", 0, &"ActionAnimA")
	bt.connect_node(&"ActionSpeedB", 0, &"ActionAnimB")
	bt.connect_node(&"ActionXFade", 0, &"ActionSpeedA")
	bt.connect_node(&"ActionXFade", 1, &"ActionSpeedB")
	bt.connect_node(&"ActionBlend", 0, &"UpperOneShot")
	bt.connect_node(&"ActionBlend", 1, &"ActionXFade")
	bt.connect_node(&"output", 0, &"ActionBlend")

	return bt


func _build_locomotion_sm() -> AnimationNodeStateMachine:
	var sm := AnimationNodeStateMachine.new()
	var back_clip: StringName = &"LoopLib/RetreatLoop" if _anim_player.has_animation(&"LoopLib/RetreatLoop") else &"UAL/Walk_Relaxed"

	# A. GroundUnarmed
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

	# B. GroundSword1H (Single 1H blade / Wand)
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

	# C. GroundDual1H (Dual Wield 1H in BOTH hands — poised twin-blade idle/walk/run!)
	var bs_dual := AnimationNodeBlendSpace2D.new()
	bs_dual.min_space = Vector2(-1.2, -1.2)
	bs_dual.max_space = Vector2(1.2, 1.2)
	bs_dual.sync = true
	var d_idle: StringName = &"DualLib/DualIdle" if _anim_player.has_animation(&"DualLib/DualIdle") else &"MeleeLib/LightIdle"
	var d_walk: StringName = &"DualLib/DualWalk" if _anim_player.has_animation(&"DualLib/DualWalk") else &"MeleeLib/LightWalking"
	var d_run: StringName = &"DualLib/DualRun" if _anim_player.has_animation(&"DualLib/DualRun") else &"MeleeLib/LightRunning"
	_add_bs2_point(bs_dual, Vector2(0.0, 0.0), d_idle, &"d_idle")
	_add_bs2_point(bs_dual, Vector2(0.0, 0.55), d_walk, &"d_walk")
	_add_bs2_point(bs_dual, Vector2(0.0, 1.0), d_run, &"d_run")
	_add_bs2_point(bs_dual, Vector2(0.0, -0.55), back_clip, &"d_back")
	_add_bs2_point(bs_dual, Vector2(-0.55, 0.0), &"MeleeLib/LightStrafeLwalk", &"d_slw")
	_add_bs2_point(bs_dual, Vector2(0.55, 0.0), &"MeleeLib/LightStrafeRwalk", &"d_srw")
	_add_bs2_point(bs_dual, Vector2(-1.0, 0.0), &"MeleeLib/LightStrafeL", &"d_sl")
	_add_bs2_point(bs_dual, Vector2(1.0, 0.0), &"MeleeLib/LightStrafeR", &"d_sr")
	_add_bs2_point(bs_dual, Vector2(-0.65, 0.65), &"MeleeLib/LightStrafe45L", &"d_s45l")
	_add_bs2_point(bs_dual, Vector2(0.65, 0.65), &"MeleeLib/LightStrafe45R", &"d_s45r")
	_add_bs2_point(bs_dual, Vector2(-0.55, -0.55), back_clip, &"d_bl")
	_add_bs2_point(bs_dual, Vector2(0.55, -0.55), back_clip, &"d_br")
	sm.add_node(&"GroundDual1H", bs_dual, Vector2(0, 240))

	# D. GroundGS (Two-Handed weapons)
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
	sm.add_node(&"GroundGS", bs_gs, Vector2(0, 360))

	# E. Crouch 1D BlendSpace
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
	sm.add_node(&"Crouch", bs_crouch, Vector2(260, 0))

	# F. Weapon-Aware Jump & Falling Loops (UAL2 NinjaJump for agile unarmed air; weapon-aware fall loops when armed!)
	var jump_start := AnimationNodeAnimation.new()
	jump_start.animation = &"UAL2/NinjaJump_Start" if _anim_player.has_animation(&"UAL2/NinjaJump_Start") else &"UAL/Jump_Start"
	sm.add_node(&"JumpStart", jump_start, Vector2(260, 120))

	var air_loop := AnimationNodeAnimation.new()
	air_loop.animation = &"UAL2/NinjaJump_Idle" if _anim_player.has_animation(&"UAL2/NinjaJump_Idle") else &"UAL/Jump"
	sm.add_node(&"AirLoop", air_loop, Vector2(460, 120))

	var air_light := AnimationNodeAnimation.new()
	air_light.animation = &"MeleeLib/LightFalling" if _anim_player.has_animation(&"MeleeLib/LightFalling") else &"UAL/Jump"
	sm.add_node(&"AirLoopLight", air_light, Vector2(460, 200))

	var air_heavy := AnimationNodeAnimation.new()
	air_heavy.animation = &"MeleeLib/HeavyFalling" if _anim_player.has_animation(&"MeleeLib/HeavyFalling") else &"UAL/Jump"
	sm.add_node(&"AirLoopHeavy", air_heavy, Vector2(460, 280))

	var dead_node := AnimationNodeAnimation.new()
	dead_node.animation = &"MeleeLib/Die1"
	sm.add_node(&"Dead", dead_node, Vector2(460, 0))

	# G. Soul Shrine Sitting Rest states
	var sit_enter := AnimationNodeAnimation.new()
	sit_enter.animation = &"UAL/Sitting_Enter"
	sm.add_node(&"SitEnter", sit_enter, Vector2(260, 320))

	var sit_idle := AnimationNodeAnimation.new()
	sit_idle.animation = &"UAL/Sitting_Idle"
	sm.add_node(&"SitIdle", sit_idle, Vector2(460, 320))

	var states: Array[StringName] = [
		&"GroundUnarmed", &"GroundSword1H", &"GroundDual1H", &"GroundGS",
		&"Crouch", &"JumpStart", &"AirLoop", &"AirLoopLight", &"AirLoopHeavy",
		&"Dead", &"SitEnter", &"SitIdle",
	]
	for a: StringName in states:
		for b: StringName in states:
			if a == b:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			var is_air_b: bool = (b == &"JumpStart" or b == &"AirLoop" or b == &"AirLoopLight" or b == &"AirLoopHeavy")
			var is_air_a: bool = (a == &"JumpStart" or a == &"AirLoop" or a == &"AirLoopLight" or a == &"AirLoopHeavy")
			tr.xfade_time = 0.08 if (b == &"JumpStart" or b == &"Dead") else (0.12 if (is_air_a or is_air_b) else 0.16)
			if a == &"SitEnter" and b == &"SitIdle":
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


func _ground_state_for_weapon(weapon_id: String, is_sheathed: bool = false, is_dual_wielding: bool = false) -> StringName:
	if weapon_id.is_empty() or is_sheathed:
		return &"GroundUnarmed"
	if InventorySystem.is_weapon_two_handed(weapon_id):
		return &"GroundGS"
	if is_dual_wielding:
		return &"GroundDual1H"
	return &"GroundSword1H"


func _air_state_for_weapon(weapon_id: String, is_sheathed: bool = false) -> StringName:
	if weapon_id.is_empty() or is_sheathed:
		return &"AirLoop"
	if InventorySystem.is_weapon_two_handed(weapon_id):
		return &"AirLoopHeavy"
	return &"AirLoopLight"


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
	is_sheathed: bool = false,
	is_dual_wielding: bool = false
) -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return

	# 1. Tick smooth Ping-Pong Full-Body Action Blend (frozen during hit-stop!)
	if not _hit_stop_frozen:
		if _action_remaining_time > 0.0:
			_action_remaining_time = maxf(0.0, _action_remaining_time - delta)
			if _action_remaining_time <= _action_fade_out_time:
				_action_blend_target = 0.0
		var rate := _action_fade_in_rate if _action_blend_target > _action_blend_weight else _action_fade_out_rate
		_action_blend_weight = move_toward(_action_blend_weight, _action_blend_target, rate * delta)
		anim_tree.set("parameters/ActionBlend/blend_amount", _action_blend_weight)
		_full_action_active = _action_blend_weight > 0.04 or _action_blend_target > 0.5

	# 2. Choose weapon-aware locomotion state machine target
	var target_state: StringName = _ground_state_for_weapon(weapon_id, is_sheathed, is_dual_wielding)
	if jumped:
		target_state = &"JumpStart"
	elif not is_on_floor:
		if _current_loco_state == &"JumpStart":
			# Transition smoothly into weapon-aware fall loop once jump start completes
			var cur_air := _loco_playback.get_current_play_position()
			if cur_air >= 0.14:
				target_state = _air_state_for_weapon(weapon_id, is_sheathed)
			else:
				target_state = &"JumpStart"
		else:
			target_state = _air_state_for_weapon(weapon_id, is_sheathed)
	elif is_crouching:
		target_state = &"Crouch"

	if target_state != _current_loco_state:
		_current_loco_state = target_state
		_loco_playback.travel(target_state)

	# 3. Smooth 2D directional blend coordinates
	var target_vec := Vector2(clampf(local_strafe_x, -1.0, 1.0), clampf(local_forward_y, -1.0, 1.0))
	_loco_blend_pos = _loco_blend_pos.lerp(target_vec, clampf(12.0 * delta, 0.0, 1.0))
	anim_tree.set("parameters/LocoSM/GroundUnarmed/blend_position", _loco_blend_pos)
	anim_tree.set("parameters/LocoSM/GroundSword1H/blend_position", _loco_blend_pos)
	anim_tree.set("parameters/LocoSM/GroundDual1H/blend_position", _loco_blend_pos)
	anim_tree.set("parameters/LocoSM/GroundGS/blend_position", _loco_blend_pos)

	var crouch_target := clampf(target_vec.length(), 0.0, 1.0) if is_crouching else 0.0
	_crouch_blend = lerpf(_crouch_blend, crouch_target, clampf(12.0 * delta, 0.0, 1.0))
	anim_tree.set("parameters/LocoSM/Crouch/blend_position", _crouch_blend)

	_saved_loco_speed = clampf(loco_speed_scale, 0.55, 1.45)
	anim_tree.set("parameters/LocoSpeed/scale", 0.0 if _hit_stop_frozen else _saved_loco_speed)

	# 4. Upper-body Backpedal Weapon Carry overlay
	var has_drawn_weapon := not weapon_id.is_empty() and not is_sheathed
	if has_drawn_weapon and _carry_anim_node:
		var carry_clip: StringName = &"MeleeLib/HeavyIdle" if InventorySystem.is_weapon_two_handed(weapon_id) else (&"DualLib/DualIdle" if (is_dual_wielding and _anim_player.has_animation(&"DualLib/DualIdle")) else &"MeleeLib/LightIdle")
		if _carry_anim_node.animation != carry_clip:
			_carry_anim_node.animation = carry_clip
	var backpedaling := has_drawn_weapon and is_on_floor and not is_crouching and _loco_blend_pos.y < -0.14
	var carry_target := 1.0 if backpedaling else 0.0
	_carry_weight = move_toward(_carry_weight, carry_target, (1.0 / 0.12) * delta)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", _carry_weight)

	# 5. Upper-body Guard overlay (UAL2 Sword_Block_Loop for weapons, Idle_Shield for unarmed!)
	if _guard_anim_node:
		var want_guard_clip: StringName
		if has_drawn_weapon and _anim_player.has_animation(&"UAL2/Sword_Block_Loop"):
			want_guard_clip = &"UAL2/Sword_Block_Loop"
		elif not has_drawn_weapon and _anim_player.has_animation(&"UAL2/Idle_Shield"):
			want_guard_clip = &"UAL2/Idle_Shield"
		else:
			want_guard_clip = &"MeleeLib/Guarding"
		if _guard_anim_node.animation != want_guard_clip:
			_guard_anim_node.animation = want_guard_clip
	var guard_target := 1.0 if (is_guarding and is_on_floor and not is_crouching and not _full_action_active and not _upper_action_active) else 0.0
	_guard_weight = move_toward(_guard_weight, guard_target, (1.0 / 0.12) * delta)
	anim_tree.set("parameters/GuardBlend/blend_amount", _guard_weight)

	_upper_action_active = bool(anim_tree.get("parameters/UpperOneShot/active"))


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


func play_full_action(anim_name: StringName, speed_scale: float = 1.0, fade_in: float = 0.10, fade_out: float = 0.16) -> void:
	if anim_tree == null or _action_xfade == null or not _anim_player.has_animation(anim_name):
		return
	var clip: Animation = _anim_player.get_animation(anim_name)
	var eff_spd := maxf(0.15, speed_scale)
	var clip_dur := (clip.length / eff_spd) if clip != null else 0.9

	# Ping-Pong to opposite slot so Swing N -> Swing N+1 crossfades DIRECTLY without snapping to idle!
	_active_action_slot = 1 - _active_action_slot
	var was_in_action := _action_blend_weight > 0.18
	_action_xfade.xfade_time = clampf(fade_in, 0.06, 0.18) if was_in_action else 0.0

	if _active_action_slot == 0:
		_full_anim_a.animation = anim_name
		_full_anim_node = _full_anim_a
		_saved_full_speed_a = eff_spd
		anim_tree.set("parameters/ActionSpeedA/scale", 0.0 if _hit_stop_frozen else eff_spd)
		anim_tree.set("parameters/ActionXFade/transition_request", &"A")
	else:
		_full_anim_b.animation = anim_name
		_full_anim_node = _full_anim_b
		_saved_full_speed_b = eff_spd
		anim_tree.set("parameters/ActionSpeedB/scale", 0.0 if _hit_stop_frozen else eff_spd)
		anim_tree.set("parameters/ActionXFade/transition_request", &"B")

	_action_fade_in_rate = 1.0 / maxf(0.04, fade_in)
	_action_fade_out_time = clampf(fade_out, 0.08, 0.24)
	_action_fade_out_rate = 1.0 / maxf(0.06, _action_fade_out_time)
	_action_remaining_time = clip_dur
	_action_blend_target = 1.0
	if was_in_action:
		_action_blend_weight = 1.0
		anim_tree.set("parameters/ActionBlend/blend_amount", 1.0)
	_full_action_active = true


func abort_full_action(fade_out: float = 0.14) -> void:
	if anim_tree == null:
		return
	_action_remaining_time = 0.0
	_action_blend_target = 0.0
	_action_fade_out_rate = 1.0 / maxf(0.05, fade_out)
	_full_action_active = false


func get_clip_duration_ticks(anim_name: StringName, speed_scale: float = 1.0) -> int:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return 30
	var a: Animation = _anim_player.get_animation(anim_name)
	return maxi(10, int(roundf((a.length / maxf(0.15, speed_scale)) * 30.0)))


func set_hit_stop(frozen: bool) -> void:
	if _hit_stop_frozen == frozen or anim_tree == null:
		return
	_hit_stop_frozen = frozen
	if frozen:
		anim_tree.set("parameters/LocoSpeed/scale", 0.0)
		anim_tree.set("parameters/ActionSpeedA/scale", 0.0)
		anim_tree.set("parameters/ActionSpeedB/scale", 0.0)
		anim_tree.set("parameters/UpperActionSpeed/scale", 0.0)
	else:
		anim_tree.set("parameters/LocoSpeed/scale", _saved_loco_speed)
		anim_tree.set("parameters/ActionSpeedA/scale", _saved_full_speed_a)
		anim_tree.set("parameters/ActionSpeedB/scale", _saved_full_speed_b)
		anim_tree.set("parameters/UpperActionSpeed/scale", _saved_upper_speed)


func tick_full_action_only(delta: float) -> void:
	if anim_tree == null or _hit_stop_frozen:
		return
	if _action_remaining_time > 0.0:
		_action_remaining_time = maxf(0.0, _action_remaining_time - delta)
		if _action_remaining_time <= _action_fade_out_time:
			_action_blend_target = 0.0
	var rate := _action_fade_in_rate if _action_blend_target > _action_blend_weight else _action_fade_out_rate
	_action_blend_weight = move_toward(_action_blend_weight, _action_blend_target, rate * delta)
	anim_tree.set("parameters/ActionBlend/blend_amount", _action_blend_weight)
	_full_action_active = _action_blend_weight > 0.04 or _action_blend_target > 0.5


func enter_sit_rest() -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return
	abort_upper_action()
	_action_remaining_time = 0.0
	_action_blend_target = 0.0
	_action_blend_weight = 0.0
	anim_tree.set("parameters/ActionBlend/blend_amount", 0.0)
	anim_tree.set("parameters/GuardBlend/blend_amount", 0.0)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", 0.0)
	anim_tree.set("parameters/LocoSpeed/scale", 1.0)
	_current_loco_state = &"SitEnter"
	_loco_playback.travel(&"SitEnter")


func exit_sit_rest(weapon_id: String = "", is_sheathed: bool = false, is_dual_wielding: bool = false) -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return
	var target: StringName = _ground_state_for_weapon(weapon_id, is_sheathed, is_dual_wielding)
	_current_loco_state = target
	_loco_playback.travel(target)
	play_full_action(&"UAL/Sitting_Exit", 1.05, 0.08, 0.18)


func play_death() -> void:
	if anim_tree == null or _loco_playback == null:
		return
	_is_dead = true
	set_hit_stop(false)
	abort_upper_action()
	_action_remaining_time = 0.0
	_action_blend_target = 0.0
	_action_blend_weight = 0.0
	anim_tree.set("parameters/ActionBlend/blend_amount", 0.0)
	anim_tree.set("parameters/GuardBlend/blend_amount", 0.0)
	anim_tree.set("parameters/WeaponCarryBlend/blend_amount", 0.0)
	_current_loco_state = &"Dead"
	_loco_playback.travel(&"Dead")


func reset_alive(weapon_id: String = "", is_sheathed: bool = false, is_dual_wielding: bool = false) -> void:
	if anim_tree == null or _loco_playback == null:
		return
	_is_dead = false
	set_hit_stop(false)
	abort_upper_action()
	_action_remaining_time = 0.0
	_action_blend_target = 0.0
	_action_blend_weight = 0.0
	anim_tree.set("parameters/ActionBlend/blend_amount", 0.0)
	_loco_blend_pos = Vector2.ZERO
	_guard_weight = 0.0
	_carry_weight = 0.0
	var target: StringName = _ground_state_for_weapon(weapon_id, is_sheathed, is_dual_wielding)
	_current_loco_state = target
	_loco_playback.start(target)


func get_loco_blend_pos() -> Vector2:
	return _loco_blend_pos
