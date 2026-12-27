extends Node
class_name PlayerAnimController

# Elden Ring-inspired multi-layer AnimationTree controller (30 TPS physics process)
# with Masahiro Sakurai 4-Phase Attack Pacing (ref: "Breaking Down Attack Animations", youtu.be/LewXWM7HDd8):
#   1. Idle -> Frame-1 Snap into Anticipation (Kamae): skips mushy idle blend & dead lead-in frames.
#   2. Anticipation Coil: readable weight-gathering wind-up silhouette.
#   3. Explosive Action (Kougeki): accelerated active strike locked 1:1 to real FK blade motion.
#   4. Follow-Through Hold + Graceful Return: decelerated impact-pose linger + smooth return to idle,
#      with responsive IASA cancel windows (combo, roll, move-cancel).
# References: Funny-Bones/ELDEN-RING-Combat-Rewrite, jakerieger/Scarlet, Masahiro Sakurai.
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

# Sakurai 4-Phase Attack Profiles calibrated directly from FK bone-velocity measurements on %GeneralSkeleton.
# All timestamps are clip seconds (at 1.0x); speed multipliers shape non-linear combat pacing:
#   [0..snap_end]       -> Frame-1 snap past idle creep into Kamae wind-up (fast)
#   [snap_end..act_s]   -> Readable anticipation coil (weighted)
#   [act_s..act_e]      -> Explosive active strike arc (snappy; hitbox & slash trail locked 1:1 here)
#   [act_e..hold_end]   -> Emphasized follow-through impact hold (slowed for weight & silhouette clarity)
#   [hold_end..length]  -> Graceful recovery return to idle (interruptible via IASA cancel_s / move_cancel_s)
const SAKURAI_ATTACK_PROFILES: Dictionary = {
	&"UAL2/Sword_Regular_A_Full": {
		"snap_end": 0.08, "act_start": 0.17, "act_end": 0.31, "hold_end": 0.50,
		"cancel_s": 0.42, "move_cancel_s": 0.54, "unlock_s": 0.68,
		"snap_spd": 2.25, "windup_spd": 0.88, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.18,
		"frame1_blend": 0.80, "combo_xfade": 0.145,
	},
	&"UAL2/Sword_Regular_B_Full": {
		"snap_end": 0.09, "act_start": 0.20, "act_end": 0.32, "hold_end": 0.50,
		"cancel_s": 0.43, "move_cancel_s": 0.56, "unlock_s": 0.72,
		"snap_spd": 2.20, "windup_spd": 0.90, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.22,
		"frame1_blend": 0.80, "combo_xfade": 0.145,
	},
	&"UAL2/Sword_Regular_C": {
		"snap_end": 0.30, "act_start": 0.59, "act_end": 0.74, "hold_end": 0.96,
		"cancel_s": 0.88, "move_cancel_s": 1.02, "unlock_s": 1.18,
		"snap_spd": 1.90, "windup_spd": 1.08, "active_spd": 1.45, "hold_spd": 0.58, "return_spd": 1.30,
		"frame1_blend": 0.78, "combo_xfade": 0.155,
	},
	&"UAL2/Sword_Dash": {
		"snap_end": 0.14, "act_start": 0.26, "act_end": 0.40, "hold_end": 0.60,
		"cancel_s": 0.52, "move_cancel_s": 0.66, "unlock_s": 0.82,
		"snap_spd": 2.00, "windup_spd": 0.90, "active_spd": 1.42, "hold_spd": 0.58, "return_spd": 1.25,
		"frame1_blend": 0.82, "combo_xfade": 0.150,
	},
	&"UAL2/Sword_Heavy_A": {
		"snap_end": 0.14, "act_start": 0.34, "act_end": 0.55, "hold_end": 0.76,
		"cancel_s": 0.69, "move_cancel_s": 0.82, "unlock_s": 0.96,
		"snap_spd": 2.40, "windup_spd": 0.82, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.12,
		"frame1_blend": 0.78, "combo_xfade": 0.175,
	},
	&"UAL2/Sword_Heavy_B": {
		"snap_end": 0.12, "act_start": 0.36, "act_end": 0.52, "hold_end": 0.72,
		"cancel_s": 0.65, "move_cancel_s": 0.78, "unlock_s": 0.92,
		"snap_spd": 2.15, "windup_spd": 0.92, "active_spd": 1.38, "hold_spd": 0.60, "return_spd": 1.15,
		"frame1_blend": 0.78, "combo_xfade": 0.175,
	},
	&"UAL2/Sword_Heavy_C": {
		"snap_end": 0.08, "act_start": 0.24, "act_end": 0.44, "hold_end": 0.64,
		"cancel_s": 0.58, "move_cancel_s": 0.70, "unlock_s": 0.84,
		"snap_spd": 2.00, "windup_spd": 0.80, "active_spd": 1.35, "hold_spd": 0.56, "return_spd": 1.10,
		"frame1_blend": 0.78, "combo_xfade": 0.175,
	},
	&"UAL2/Sword_Heavy_Slam": {
		"snap_end": 0.14, "act_start": 0.43, "act_end": 0.58, "hold_end": 0.92,
		"cancel_s": 0.92, "move_cancel_s": 1.18, "unlock_s": 1.44,
		"snap_spd": 2.00, "windup_spd": 0.80, "active_spd": 1.48, "hold_spd": 0.65, "return_spd": 1.35,
		"frame1_blend": 0.76, "combo_xfade": 0.185,
	},
	# Trimmed Mixamo mocap combat clips (ComboLib — zero idle lead-in, pose-matched for 4-5 hit flow!)
	&"ComboLib/MixamoStab": {
		"snap_end": 0.06, "act_start": 0.18, "act_end": 0.30, "hold_end": 0.46,
		"cancel_s": 0.39, "move_cancel_s": 0.49, "unlock_s": 0.60,
		"snap_spd": 1.90, "windup_spd": 1.05, "active_spd": 1.45, "hold_spd": 0.62, "return_spd": 1.20,
		"frame1_blend": 0.82, "combo_xfade": 0.145,
	},
	&"ComboLib/MixamoCrossSlash": {
		"snap_end": 0.07, "act_start": 0.23, "act_end": 0.37, "hold_end": 0.56,
		"cancel_s": 0.48, "move_cancel_s": 0.60, "unlock_s": 0.74,
		"snap_spd": 1.95, "windup_spd": 1.08, "active_spd": 1.42, "hold_spd": 0.62, "return_spd": 1.20,
		"frame1_blend": 0.80, "combo_xfade": 0.145,
	},
	&"ComboLib/MixamoUppercut": {
		"snap_end": 0.08, "act_start": 0.24, "act_end": 0.50, "hold_end": 0.70,
		"cancel_s": 0.60, "move_cancel_s": 0.74, "unlock_s": 0.88,
		"snap_spd": 1.90, "windup_spd": 1.15, "active_spd": 1.45, "hold_spd": 0.60, "return_spd": 1.22,
		"frame1_blend": 0.80, "combo_xfade": 0.150,
	},
	&"ComboLib/MixamoHeavySpin": {
		"snap_end": 0.12, "act_start": 0.43, "act_end": 0.73, "hold_end": 1.00,
		"cancel_s": 0.89, "move_cancel_s": 1.06, "unlock_s": 1.24,
		"snap_spd": 1.80, "windup_spd": 1.25, "active_spd": 1.40, "hold_spd": 0.64, "return_spd": 1.25,
		"frame1_blend": 0.78, "combo_xfade": 0.180,
	},
	&"ComboLib/MixamoHeavyUppercut": {
		"snap_end": 0.08, "act_start": 0.28, "act_end": 0.58, "hold_end": 0.84,
		"cancel_s": 0.75, "move_cancel_s": 0.90, "unlock_s": 1.08,
		"snap_spd": 1.80, "windup_spd": 1.08, "active_spd": 1.38, "hold_spd": 0.60, "return_spd": 1.22,
		"frame1_blend": 0.78, "combo_xfade": 0.180,
	},
	&"ComboLib/MixamoSlashRelease": {
		"snap_end": 0.06, "act_start": 0.15, "act_end": 0.44, "hold_end": 0.64,
		"cancel_s": 0.56, "move_cancel_s": 0.68, "unlock_s": 0.84,
		"snap_spd": 2.00, "windup_spd": 1.08, "active_spd": 1.48, "hold_spd": 0.60, "return_spd": 1.25,
		"frame1_blend": 0.80, "combo_xfade": 0.155,
	},
	&"ComboLib/MixamoHeavyRelease": {
		"snap_end": 0.09, "act_start": 0.22, "act_end": 0.36, "hold_end": 0.64,
		"cancel_s": 0.62, "move_cancel_s": 0.78, "unlock_s": 0.96,
		"snap_spd": 1.95, "windup_spd": 0.88, "active_spd": 1.45, "hold_spd": 0.56, "return_spd": 1.22,
		"frame1_blend": 0.78, "combo_xfade": 0.180,
	},
	&"MeleeLib/LightJumpAttack": {
		"snap_end": 0.18, "act_start": 0.20, "act_end": 0.34, "hold_end": 0.417,
		"cancel_s": 0.385, "move_cancel_s": 0.405, "unlock_s": 0.417,
		"snap_spd": 2.80, "windup_spd": 1.00, "active_spd": 1.32, "hold_spd": 0.38, "return_spd": 1.00,
		"frame1_blend": 0.85, "combo_xfade": 0.120,
	},
	&"MeleeLib/HeavyJumpAttack": {
		"snap_end": 0.18, "act_start": 0.20, "act_end": 0.34, "hold_end": 0.417,
		"cancel_s": 0.390, "move_cancel_s": 0.408, "unlock_s": 0.417,
		"snap_spd": 2.60, "windup_spd": 0.95, "active_spd": 1.30, "hold_spd": 0.36, "return_spd": 1.00,
		"frame1_blend": 0.85, "combo_xfade": 0.130,
	},
	&"DualLib/LeftSlash1": {
		"snap_end": 0.08, "act_start": 0.17, "act_end": 0.31, "hold_end": 0.50,
		"cancel_s": 0.42, "move_cancel_s": 0.54, "unlock_s": 0.68,
		"snap_spd": 2.25, "windup_spd": 0.88, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.18,
		"frame1_blend": 0.80, "combo_xfade": 0.145,
	},
	&"DualLib/LeftSlash2": {
		"snap_end": 0.09, "act_start": 0.20, "act_end": 0.32, "hold_end": 0.50,
		"cancel_s": 0.43, "move_cancel_s": 0.56, "unlock_s": 0.72,
		"snap_spd": 2.20, "windup_spd": 0.90, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.22,
		"frame1_blend": 0.80, "combo_xfade": 0.145,
	},
	&"DualLib/LeftSlash3": {
		"snap_end": 0.30, "act_start": 0.59, "act_end": 0.74, "hold_end": 0.96,
		"cancel_s": 0.88, "move_cancel_s": 1.02, "unlock_s": 1.18,
		"snap_spd": 1.90, "windup_spd": 1.08, "active_spd": 1.45, "hold_spd": 0.58, "return_spd": 1.30,
		"frame1_blend": 0.78, "combo_xfade": 0.155,
	},
	&"DualLib/PairedLight1": {
		"snap_end": 0.08, "act_start": 0.17, "act_end": 0.37, "hold_end": 0.55,
		"cancel_s": 0.47, "move_cancel_s": 0.59, "unlock_s": 0.73,
		"snap_spd": 2.25, "windup_spd": 0.88, "active_spd": 1.36, "hold_spd": 0.62, "return_spd": 1.18,
		"frame1_blend": 0.80, "combo_xfade": 0.150,
	},
	&"DualLib/PairedLight2": {
		"snap_end": 0.09, "act_start": 0.20, "act_end": 0.33, "hold_end": 0.52,
		"cancel_s": 0.44, "move_cancel_s": 0.57, "unlock_s": 0.73,
		"snap_spd": 2.20, "windup_spd": 0.90, "active_spd": 1.38, "hold_spd": 0.62, "return_spd": 1.22,
		"frame1_blend": 0.80, "combo_xfade": 0.150,
	},
	&"DualLib/PairedLight3": {
		"snap_end": 0.30, "act_start": 0.59, "act_end": 0.75, "hold_end": 0.98,
		"cancel_s": 0.89, "move_cancel_s": 1.04, "unlock_s": 1.20,
		"snap_spd": 1.90, "windup_spd": 1.08, "active_spd": 1.44, "hold_spd": 0.58, "return_spd": 1.30,
		"frame1_blend": 0.78, "combo_xfade": 0.160,
	},
	&"DualLib/PairedLight4": {
		"snap_end": 0.14, "act_start": 0.26, "act_end": 0.41, "hold_end": 0.62,
		"cancel_s": 0.53, "move_cancel_s": 0.67, "unlock_s": 0.84,
		"snap_spd": 2.00, "windup_spd": 0.90, "active_spd": 1.42, "hold_spd": 0.58, "return_spd": 1.25,
		"frame1_blend": 0.82, "combo_xfade": 0.155,
	},
	&"DualLib/PairedJumpLight": {
		"snap_end": 0.18, "act_start": 0.20, "act_end": 0.34, "hold_end": 0.417,
		"cancel_s": 0.385, "move_cancel_s": 0.405, "unlock_s": 0.417,
		"snap_spd": 2.80, "windup_spd": 1.00, "active_spd": 1.32, "hold_spd": 0.38, "return_spd": 1.00,
		"frame1_blend": 0.85, "combo_xfade": 0.120,
	},
	&"UAL/Punch_Jab": {
		"snap_end": 0.09, "act_start": 0.13, "act_end": 0.21, "hold_end": 0.34,
		"cancel_s": 0.32, "move_cancel_s": 0.36, "unlock_s": 0.40,
		"snap_spd": 2.60, "windup_spd": 0.95, "active_spd": 1.45, "hold_spd": 0.68, "return_spd": 1.25,
		"frame1_blend": 0.85, "combo_xfade": 0.110,
	},
	&"UAL/Punch_Cross": {
		"snap_end": 0.12, "act_start": 0.17, "act_end": 0.27, "hold_end": 0.44,
		"cancel_s": 0.42, "move_cancel_s": 0.48, "unlock_s": 0.54,
		"snap_spd": 2.60, "windup_spd": 0.92, "active_spd": 1.45, "hold_spd": 0.62, "return_spd": 1.25,
		"frame1_blend": 0.85, "combo_xfade": 0.110,
	},
	&"DualLib/LeftHook": {
		"snap_end": 0.08, "act_start": 0.20, "act_end": 0.30, "hold_end": 0.46,
		"cancel_s": 0.44, "move_cancel_s": 0.52, "unlock_s": 0.58,
		"snap_spd": 2.00, "windup_spd": 0.95, "active_spd": 1.42, "hold_spd": 0.60, "return_spd": 1.20,
		"frame1_blend": 0.82, "combo_xfade": 0.115,
	},
	&"UAL2/Melee_Hook_Full": {
		"snap_end": 0.08, "act_start": 0.20, "act_end": 0.30, "hold_end": 0.46,
		"cancel_s": 0.44, "move_cancel_s": 0.52, "unlock_s": 0.58,
		"snap_spd": 2.00, "windup_spd": 0.95, "active_spd": 1.42, "hold_spd": 0.60, "return_spd": 1.20,
		"frame1_blend": 0.82, "combo_xfade": 0.115,
	},
}

var anim_tree: AnimationTree = null
var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _loco_playback: AnimationNodeStateMachinePlayback = null
var _carry_anim_node: AnimationNodeAnimation = null
var _guard_anim_node: AnimationNodeAnimation = null
# Ping-Pong Dual-Channel Upper-Body Action Crossfade (silky 4-hit unarmed combos + potions/casts/parries!)
var _upper_anim_a: AnimationNodeAnimation = null
var _upper_anim_b: AnimationNodeAnimation = null
var _upper_speed_a: AnimationNodeTimeScale = null
var _upper_speed_b: AnimationNodeTimeScale = null
var _upper_xfade: AnimationNodeTransition = null
var _upper_blend: AnimationNodeBlend2 = null
var _upper_anim_node: AnimationNodeAnimation = null # Points to active upper slot
var _active_upper_slot: int = 0
var _upper_blend_weight: float = 0.0
var _upper_blend_target: float = 0.0
var _upper_fade_in_rate: float = 14.0
var _upper_fade_out_rate: float = 6.0
var _upper_remaining_time: float = 0.0
var _upper_fade_out_time: float = 0.16
var _saved_upper_speed_a: float = 1.0
var _saved_upper_speed_b: float = 1.0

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

# Sakurai 4-Phase Non-Linear Attack Pacing state (tracks exact clip time, frozen on hit-stop)
var _action_pacing_enabled: bool = false
var _action_from_combo: bool = false
var _action_clip_time: float = 0.0
var _action_clip_length: float = 1.0
var _action_base_speed: float = 1.0
var _action_profile: Dictionary = {}

var _upper_pacing_enabled: bool = false
var _upper_from_combo: bool = false
var _upper_clip_time: float = 0.0
var _upper_clip_length: float = 1.0
var _upper_base_speed: float = 1.0
var _upper_profile: Dictionary = {}


func setup(model_root: Node3D, anim_player: AnimationPlayer, skeleton: Skeleton3D = null) -> void:
	_anim_player = anim_player
	if model_root == null or anim_player == null:
		return
	_skeleton = skeleton
	if _skeleton == null:
		_skeleton = model_root.get_node_or_null("HumanoidRoot/GeneralSkeleton") as Skeleton3D

	_ensure_looped_retreat_clip(anim_player)
	_build_combo_library(anim_player)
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
# RUNTIME TRIMMED MIXAMO COMBO LIBRARY (ZERO IDLE LEAD-IN, POSE-MATCHED FLOW)
# ---------------------------------------------------------------------------

func _build_combo_library(ap: AnimationPlayer) -> void:
	if ap.has_animation_library(&"ComboLib"):
		return
	var lib := AnimationLibrary.new()
	var specs: Array[Array] = [
		[&"MixamoStab", &"MeleeLib/Stab1", 0.24],
		[&"MixamoCrossSlash", &"MeleeLib/Slash2", 0.16],
		[&"MixamoUppercut", &"MeleeLib/SlashUppercut", 0.28],
		[&"MixamoHeavySpin", &"MeleeLib/HeavySpin", 0.56],
		[&"MixamoHeavyUppercut", &"MeleeLib/HeavyUppercut", 0.72],
		[&"MixamoSlashRelease", &"MeleeLib/SlashRelease", 0.12],
		[&"MixamoHeavyRelease", &"MeleeLib/HeavyRelease", 0.18],
	]
	for spec in specs:
		var dst_name: StringName = spec[0]
		var src_name: StringName = spec[1]
		var trim_s: float = float(spec[2])
		if ap.has_animation(src_name):
			lib.add_animation(dst_name, _slice_trimmed_anim(ap.get_animation(src_name), trim_s))
	ap.add_animation_library(&"ComboLib", lib)


func _slice_trimmed_anim(src: Animation, trim_start: float) -> Animation:
	var dst := Animation.new()
	var new_len := maxf(0.12, src.length - trim_start)
	dst.length = new_len
	dst.loop_mode = Animation.LOOP_NONE
	for tr in range(src.get_track_count()):
		var ttype := src.track_get_type(tr)
		if ttype != Animation.TYPE_ROTATION_3D and ttype != Animation.TYPE_POSITION_3D and ttype != Animation.TYPE_SCALE_3D and ttype != Animation.TYPE_VALUE:
			continue
		var tid := dst.add_track(ttype)
		dst.track_set_path(tid, src.track_get_path(tr))
		dst.track_set_interpolation_type(tid, src.track_get_interpolation_type(tr))
		# Insert exact interpolated start keyframe at t=0.0 so trimmed clip starts glitch-free!
		match ttype:
			Animation.TYPE_ROTATION_3D:
				dst.rotation_track_insert_key(tid, 0.0, src.rotation_track_interpolate(tr, trim_start))
			Animation.TYPE_POSITION_3D:
				dst.position_track_insert_key(tid, 0.0, src.position_track_interpolate(tr, trim_start))
			Animation.TYPE_SCALE_3D:
				dst.scale_track_insert_key(tid, 0.0, src.scale_track_interpolate(tr, trim_start))
			Animation.TYPE_VALUE:
				dst.track_insert_key(tid, 0.0, src.value_track_interpolate(tr, trim_start))
		var kc := src.track_get_key_count(tr)
		for k in range(kc):
			var kt := src.track_get_key_time(tr, k)
			if kt <= trim_start + 0.0005:
				continue
			var nt := minf(new_len, kt - trim_start)
			match ttype:
				Animation.TYPE_ROTATION_3D:
					dst.rotation_track_insert_key(tid, nt, src.track_get_key_value(tr, k))
				Animation.TYPE_POSITION_3D:
					dst.position_track_insert_key(tid, nt, src.track_get_key_value(tr, k))
				Animation.TYPE_SCALE_3D:
					dst.scale_track_insert_key(tid, nt, src.track_get_key_value(tr, k))
				Animation.TYPE_VALUE:
					dst.track_insert_key(tid, nt, src.track_get_key_value(tr, k), src.track_get_key_transition(tr, k))
	return dst


static func _make_smooth_xfade_curve() -> Curve:
	# Smooth cubic Hermite ease-in-out S-curve (0->1 with zero-slope tangents) for fluid combo crossfades!
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.0), 0.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_FREE)
	c.add_point(Vector2(0.5, 0.5), 1.5, 1.5, Curve.TANGENT_FREE, Curve.TANGENT_FREE)
	c.add_point(Vector2(1.0, 1.0), 0.0, 0.0, Curve.TANGENT_FREE, Curve.TANGENT_LINEAR)
	return c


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
	if ap.has_animation(&"UAL2/Sword_Regular_C"):
		var ls3 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_C"), false, 0.0, false)
		lib.add_animation(&"LeftSlash3", ls3)

	# 3. Matched Paired Powerstance 4-Hit Combo synthesized directly from UAL2 Sword_Regular A/B/C + Sword_Dash!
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
		# Weighty twin overhead converging cleave!
		var p3 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Regular_C"), true, 0.0, false)
		lib.add_animation(&"PairedLight3", p3)
	elif ap.has_animation(&"MeleeLib/SlashUppercut"):
		var p3 := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/SlashUppercut"), true, 0.0, false)
		lib.add_animation(&"PairedLight3", p3)
	if ap.has_animation(&"UAL2/Sword_Dash"):
		# Twin lunging X-cross finisher!
		var p4 := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Sword_Dash"), true, 0.0, false)
		lib.add_animation(&"PairedLight4", p4)
	if ap.has_animation(&"MeleeLib/LightJumpAttack"):
		# Mid-air twin-blade downward plunge slam!
		var pj := _synthesize_mirrored_anim(skel, ap.get_animation(&"MeleeLib/LightJumpAttack"), true, 0.0, false)
		lib.add_animation(&"PairedJumpLight", pj)
	if ap.has_animation(&"UAL2/Melee_Hook_Full"):
		# Mirrored left-hand haymaker for 4-hit Unarmed Brawler combo!
		var lh := _synthesize_mirrored_anim(skel, ap.get_animation(&"UAL2/Melee_Hook_Full"), false, 0.0, false)
		lib.add_animation(&"LeftHook", lh)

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

	# 4. Ping-Pong Dual-Channel Upper-Body Action Layer (silky 4-hit unarmed crossfades + Potion/Cast/Parry/Sheathe)
	_upper_anim_a = AnimationNodeAnimation.new()
	_upper_anim_a.animation = &"UAL/Punch_Jab"
	bt.add_node(&"UpperAnimA", _upper_anim_a, Vector2(-140, 220))

	_upper_speed_a = AnimationNodeTimeScale.new()
	bt.add_node(&"UpperSpeedA", _upper_speed_a, Vector2(0, 220))

	_upper_anim_b = AnimationNodeAnimation.new()
	_upper_anim_b.animation = &"UAL/Punch_Cross"
	bt.add_node(&"UpperAnimB", _upper_anim_b, Vector2(-140, 320))

	_upper_speed_b = AnimationNodeTimeScale.new()
	bt.add_node(&"UpperSpeedB", _upper_speed_b, Vector2(0, 320))

	_upper_xfade = AnimationNodeTransition.new()
	_upper_xfade.input_count = 2
	_upper_xfade.set_input_name(0, &"A")
	_upper_xfade.set_input_name(1, &"B")
	_upper_xfade.xfade_time = 0.11
	_upper_xfade.xfade_curve = _make_smooth_xfade_curve()
	_upper_xfade.allow_transition_to_self = false
	bt.add_node(&"UpperXFade", _upper_xfade, Vector2(130, 250))

	_upper_blend = AnimationNodeBlend2.new()
	_apply_upper_body_filter(_upper_blend)
	bt.add_node(&"UpperBlend", _upper_blend, Vector2(240, 20))
	_upper_anim_node = _upper_anim_a

	# 5. Ping-Pong Dual-Channel Full-Body Action Crossfade (ActionA <-> ActionB -> ActionXFade -> ActionBlend)
	#    Allows Swing 1 -> Swing 2 -> Swing 3 -> Swing 4 -> Swing 5 -> Roll to crossfade smoothly with cubic S-curve!
	_full_anim_a = AnimationNodeAnimation.new()
	_full_anim_a.animation = &"MeleeLib/EldenRoll"
	bt.add_node(&"ActionAnimA", _full_anim_a, Vector2(120, 400))

	_full_speed_a = AnimationNodeTimeScale.new()
	bt.add_node(&"ActionSpeedA", _full_speed_a, Vector2(280, 400))

	_full_anim_b = AnimationNodeAnimation.new()
	_full_anim_b.animation = &"MeleeLib/EldenRoll"
	bt.add_node(&"ActionAnimB", _full_anim_b, Vector2(120, 520))

	_full_speed_b = AnimationNodeTimeScale.new()
	bt.add_node(&"ActionSpeedB", _full_speed_b, Vector2(280, 520))

	_action_xfade = AnimationNodeTransition.new()
	_action_xfade.input_count = 2
	_action_xfade.set_input_name(0, &"A")
	_action_xfade.set_input_name(1, &"B")
	_action_xfade.xfade_time = 0.16
	_action_xfade.xfade_curve = _make_smooth_xfade_curve()
	_action_xfade.allow_transition_to_self = false
	bt.add_node(&"ActionXFade", _action_xfade, Vector2(440, 440))

	_action_blend = AnimationNodeBlend2.new()
	bt.add_node(&"ActionBlend", _action_blend, Vector2(540, 60))
	_full_anim_node = _full_anim_a

	# Wire chain
	bt.connect_node(&"LocoSpeed", 0, &"LocoSM")
	bt.connect_node(&"WeaponCarryBlend", 0, &"LocoSpeed")
	bt.connect_node(&"WeaponCarryBlend", 1, &"WeaponCarryAnim")
	bt.connect_node(&"GuardBlend", 0, &"WeaponCarryBlend")
	bt.connect_node(&"GuardBlend", 1, &"GuardAnim")
	bt.connect_node(&"UpperSpeedA", 0, &"UpperAnimA")
	bt.connect_node(&"UpperSpeedB", 0, &"UpperAnimB")
	bt.connect_node(&"UpperXFade", 0, &"UpperSpeedA")
	bt.connect_node(&"UpperXFade", 1, &"UpperSpeedB")
	bt.connect_node(&"UpperBlend", 0, &"GuardBlend")
	bt.connect_node(&"UpperBlend", 1, &"UpperXFade")
	bt.connect_node(&"ActionSpeedA", 0, &"ActionAnimA")
	bt.connect_node(&"ActionSpeedB", 0, &"ActionAnimB")
	bt.connect_node(&"ActionXFade", 0, &"ActionSpeedA")
	bt.connect_node(&"ActionXFade", 1, &"ActionSpeedB")
	bt.connect_node(&"ActionBlend", 0, &"UpperBlend")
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

	# 1. Tick smooth Ping-Pong Full-Body Action Blend & Sakurai 4-Phase Pacing (frozen during hit-stop!)
	if not _hit_stop_frozen:
		_tick_action_blend(delta)
		_tick_upper_pacing(delta)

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


func play_upper_action(anim_name: StringName, speed_scale: float = 1.0, fade_in: float = 0.08, fade_out: float = 0.16) -> void:
	if anim_tree == null or _upper_xfade == null or not _anim_player.has_animation(anim_name):
		return
	_upper_pacing_enabled = false
	_upper_from_combo = false
	var clip: Animation = _anim_player.get_animation(anim_name)
	var eff_spd := maxf(0.15, speed_scale)
	var clip_dur := (clip.length / eff_spd) if clip != null else 0.7

	_active_upper_slot = 1 - _active_upper_slot
	var was_in_upper := _upper_blend_weight > 0.18
	_upper_xfade.xfade_time = clampf(fade_in, 0.07, 0.14) if was_in_upper else 0.0
	if _active_upper_slot == 0:
		_upper_anim_a.animation = anim_name
		_upper_anim_node = _upper_anim_a
		_saved_upper_speed_a = eff_spd
		anim_tree.set("parameters/UpperSpeedA/scale", 0.0 if _hit_stop_frozen else eff_spd)
		anim_tree.set("parameters/UpperXFade/transition_request", &"A")
	else:
		_upper_anim_b.animation = anim_name
		_upper_anim_node = _upper_anim_b
		_saved_upper_speed_b = eff_spd
		anim_tree.set("parameters/UpperSpeedB/scale", 0.0 if _hit_stop_frozen else eff_spd)
		anim_tree.set("parameters/UpperXFade/transition_request", &"B")

	_upper_fade_in_rate = 1.0 / maxf(0.03, fade_in)
	_upper_fade_out_time = clampf(fade_out, 0.08, 0.24)
	_upper_fade_out_rate = 1.0 / maxf(0.06, _upper_fade_out_time)
	_upper_remaining_time = clip_dur
	_upper_blend_target = 1.0
	if was_in_upper:
		_upper_blend_weight = 1.0
		anim_tree.set("parameters/UpperBlend/blend_amount", 1.0)
	_upper_action_active = true


func play_upper_attack_action(anim_name: StringName, base_speed: float = 1.0, fade_out: float = 0.18) -> Dictionary:
	var profile := get_attack_profile(anim_name)
	var eff_base := maxf(0.15, base_speed)
	if anim_tree == null or _upper_xfade == null or not _anim_player.has_animation(anim_name):
		return estimate_phase_ticks(profile, eff_base)
	var clip: Animation = _anim_player.get_animation(anim_name)
	var was_in_upper := _upper_blend_weight > 0.18
	_upper_clip_length = clip.length if clip != null else 0.9
	_upper_clip_time = 0.0
	_upper_base_speed = eff_base
	_upper_profile = profile
	_upper_pacing_enabled = not profile.is_empty()
	_upper_from_combo = was_in_upper
	var start_spd := _sample_phase_speed(eff_base, 0.0, profile, _upper_from_combo) if _upper_pacing_enabled else eff_base

	# Drift outgoing punch smoothly at 0.55x while cubic-crossfading directly into next punch!
	if was_in_upper:
		if _active_upper_slot == 0:
			_saved_upper_speed_a = maxf(0.35, eff_base * 0.55)
			anim_tree.set("parameters/UpperSpeedA/scale", 0.0 if _hit_stop_frozen else _saved_upper_speed_a)
		else:
			_saved_upper_speed_b = maxf(0.35, eff_base * 0.55)
			anim_tree.set("parameters/UpperSpeedB/scale", 0.0 if _hit_stop_frozen else _saved_upper_speed_b)

	_active_upper_slot = 1 - _active_upper_slot
	var combo_xf: float = float(profile.get("combo_xfade", 0.110))
	_upper_xfade.xfade_time = combo_xf if was_in_upper else 0.0

	if _active_upper_slot == 0:
		_upper_anim_a.animation = anim_name
		_upper_anim_node = _upper_anim_a
		_saved_upper_speed_a = start_spd
		anim_tree.set("parameters/UpperSpeedA/scale", 0.0 if _hit_stop_frozen else start_spd)
		anim_tree.set("parameters/UpperXFade/transition_request", &"A")
	else:
		_upper_anim_b.animation = anim_name
		_upper_anim_node = _upper_anim_b
		_saved_upper_speed_b = start_spd
		anim_tree.set("parameters/UpperSpeedB/scale", 0.0 if _hit_stop_frozen else start_spd)
		anim_tree.set("parameters/UpperXFade/transition_request", &"B")

	# From Idle: Sakurai Frame-1 snap (blend=0.84 immediately); from combo: direct 0.11s cubic crossfade!
	_upper_fade_in_rate = 1.0 / 0.028
	_upper_fade_out_time = clampf(fade_out, 0.10, 0.24)
	_upper_fade_out_rate = 1.0 / maxf(0.08, _upper_fade_out_time)
	_upper_remaining_time = _upper_clip_length / maxf(0.20, eff_base)
	_upper_blend_target = 1.0
	if was_in_upper:
		_upper_blend_weight = 1.0
	else:
		_upper_blend_weight = clampf(float(profile.get("frame1_blend", 0.84)), 0.70, 1.0)
	anim_tree.set("parameters/UpperBlend/blend_amount", _upper_blend_weight)
	_upper_action_active = true
	return estimate_phase_ticks(profile, eff_base, _upper_from_combo)


func abort_upper_action(fade_out: float = 0.14) -> void:
	if anim_tree == null:
		return
	_upper_pacing_enabled = false
	_upper_from_combo = false
	_upper_remaining_time = 0.0
	_upper_blend_target = 0.0
	_upper_fade_out_rate = 1.0 / maxf(0.05, fade_out)
	_upper_action_active = false


func play_full_action(anim_name: StringName, speed_scale: float = 1.0, fade_in: float = 0.10, fade_out: float = 0.16) -> void:
	if anim_tree == null or _action_xfade == null or not _anim_player.has_animation(anim_name):
		return
	_action_pacing_enabled = false
	_action_from_combo = false
	var clip: Animation = _anim_player.get_animation(anim_name)
	var eff_spd := maxf(0.15, speed_scale)
	var clip_dur := (clip.length / eff_spd) if clip != null else 0.9

	# Ping-Pong to opposite slot so Swing N -> Roll/Action crossfades DIRECTLY without snapping to idle!
	_active_action_slot = 1 - _active_action_slot
	var was_in_action := _action_blend_weight > 0.18
	_action_xfade.xfade_time = clampf(fade_in, 0.08, 0.18) if was_in_action else 0.0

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


func play_attack_action(anim_name: StringName, base_speed: float = 1.0, fade_out: float = 0.22) -> Dictionary:
	var profile := get_attack_profile(anim_name)
	var eff_base := maxf(0.15, base_speed)
	if anim_tree == null or _action_xfade == null or not _anim_player.has_animation(anim_name):
		return estimate_phase_ticks(profile, eff_base)

	var clip: Animation = _anim_player.get_animation(anim_name)
	var was_in_action := _action_blend_weight > 0.18
	_action_clip_length = clip.length if clip != null else 1.2
	_action_clip_time = 0.0
	_action_base_speed = eff_base
	_action_profile = profile
	_action_pacing_enabled = not profile.is_empty()
	_action_from_combo = was_in_action

	# On Idle -> Swing 1: aggressive Sakurai Frame-1 snap speed (1.8-2.8x).
	# On Combo Swing N -> Swing N+1: smooth momentum-preserving crossfade (0.145-0.185s cubic S-curve,
	# gentle outgoing 0.55x follow-through drift, and softened incoming snap <= 1.28x — zero double-snap pop!).
	var start_spd := _sample_phase_speed(eff_base, 0.0, profile, _action_from_combo) if _action_pacing_enabled else eff_base

	if was_in_action:
		if _active_action_slot == 0:
			_saved_full_speed_a = maxf(0.32, eff_base * 0.55)
			anim_tree.set("parameters/ActionSpeedA/scale", 0.0 if _hit_stop_frozen else _saved_full_speed_a)
		else:
			_saved_full_speed_b = maxf(0.32, eff_base * 0.55)
			anim_tree.set("parameters/ActionSpeedB/scale", 0.0 if _hit_stop_frozen else _saved_full_speed_b)

	_active_action_slot = 1 - _active_action_slot
	var combo_xf: float = float(profile.get("combo_xfade", 0.160))
	_action_xfade.xfade_time = combo_xf if was_in_action else 0.0

	if _active_action_slot == 0:
		_full_anim_a.animation = anim_name
		_full_anim_node = _full_anim_a
		_saved_full_speed_a = start_spd
		anim_tree.set("parameters/ActionSpeedA/scale", 0.0 if _hit_stop_frozen else start_spd)
		anim_tree.set("parameters/ActionXFade/transition_request", &"A")
	else:
		_full_anim_b.animation = anim_name
		_full_anim_node = _full_anim_b
		_saved_full_speed_b = start_spd
		anim_tree.set("parameters/ActionSpeedB/scale", 0.0 if _hit_stop_frozen else start_spd)
		anim_tree.set("parameters/ActionXFade/transition_request", &"B")

	_action_fade_in_rate = 1.0 / 0.033
	_action_fade_out_time = clampf(fade_out, 0.14, 0.28)
	_action_fade_out_rate = 1.0 / maxf(0.08, _action_fade_out_time)
	_action_remaining_time = _action_clip_length / maxf(0.20, eff_base)
	_action_blend_target = 1.0
	if was_in_action:
		_action_blend_weight = 1.0
	else:
		_action_blend_weight = clampf(float(profile.get("frame1_blend", 0.80)), 0.65, 1.0)
	anim_tree.set("parameters/ActionBlend/blend_amount", _action_blend_weight)
	_full_action_active = true
	return estimate_phase_ticks(profile, eff_base, _action_from_combo)


func abort_full_action(fade_out: float = 0.16) -> void:
	if anim_tree == null:
		return
	_action_pacing_enabled = false
	_action_from_combo = false
	_action_remaining_time = 0.0
	_action_blend_target = 0.0
	_action_fade_out_rate = 1.0 / maxf(0.05, fade_out)
	_full_action_active = false


func is_full_action_active() -> bool:
	return _full_action_active


static func get_attack_profile(anim_name: StringName) -> Dictionary:
	if SAKURAI_ATTACK_PROFILES.has(anim_name):
		return SAKURAI_ATTACK_PROFILES[anim_name]
	return {}


static func _sample_phase_speed(base_speed: float, clip_t: float, profile: Dictionary, from_combo: bool = false) -> float:
	if profile.is_empty():
		return maxf(0.15, base_speed)
	var snap_end: float = float(profile.get("snap_end", 0.08))
	var act_start: float = float(profile.get("act_start", 0.20))
	var act_end: float = float(profile.get("act_end", 0.34))
	var hold_end: float = float(profile.get("hold_end", 0.54))
	var mult: float = 1.0
	if clip_t < snap_end:
		var raw_snap: float = float(profile.get("snap_spd", 2.10))
		mult = minf(raw_snap, 1.28) if from_combo else raw_snap
	elif clip_t < act_start:
		mult = float(profile.get("windup_spd", 0.88))
	elif clip_t <= act_end:
		mult = float(profile.get("active_spd", 1.38))
	elif clip_t < hold_end:
		mult = float(profile.get("hold_spd", 0.60))
	else:
		mult = float(profile.get("return_spd", 1.15))
	return maxf(0.15, base_speed * mult)


static func _integrate_wall_ticks(profile: Dictionary, base_speed: float, target_clip_t: float, from_combo: bool = false) -> int:
	if profile.is_empty() or target_clip_t <= 0.0:
		return maxi(1, int(roundf((target_clip_t / maxf(0.15, base_speed)) * 30.0)))
	var snap_m: float = minf(float(profile["snap_spd"]), 1.28) if from_combo else float(profile["snap_spd"])
	var segs: Array[Array] = [
		[0.0, float(profile["snap_end"]), snap_m],
		[float(profile["snap_end"]), float(profile["act_start"]), float(profile["windup_spd"])],
		[float(profile["act_start"]), float(profile["act_end"]), float(profile["active_spd"])],
		[float(profile["act_end"]), float(profile["hold_end"]), float(profile["hold_spd"])],
		[float(profile["hold_end"]), 10.0, float(profile["return_spd"])],
	]
	var wall_s := 0.0
	for seg in segs:
		var a: float = float(seg[0])
		var b: float = float(seg[1])
		var m: float = float(seg[2])
		if target_clip_t <= a:
			break
		var span := minf(target_clip_t, b) - a
		if span > 0.0:
			wall_s += span / maxf(0.15, base_speed * m)
	return maxi(1, int(roundf(wall_s * 30.0)))


static func estimate_phase_ticks(profile: Dictionary, base_speed: float, from_combo: bool = false) -> Dictionary:
	if profile.is_empty():
		return {}
	var act_s := _integrate_wall_ticks(profile, base_speed, float(profile["act_start"]), from_combo)
	var act_e := maxi(act_s + 2, _integrate_wall_ticks(profile, base_speed, float(profile["act_end"]), from_combo))
	var can_t := maxi(act_e + 1, _integrate_wall_ticks(profile, base_speed, float(profile["cancel_s"]), from_combo))
	var mov_t := maxi(can_t + 1, _integrate_wall_ticks(profile, base_speed, float(profile["move_cancel_s"]), from_combo))
	var tot_t := maxi(mov_t + 1, _integrate_wall_ticks(profile, base_speed, float(profile["unlock_s"]), from_combo))
	return {
		"active_start": act_s,
		"active_end": act_e,
		"cancel_tick": can_t,
		"move_cancel_tick": mov_t,
		"total_ticks": tot_t,
	}


func get_attack_clip_time() -> float:
	return _action_clip_time


func get_attack_phase() -> String:
	if not _action_pacing_enabled or _action_profile.is_empty():
		return ""
	if _action_clip_time < float(_action_profile["snap_end"]):
		return "snap"
	if _action_clip_time < float(_action_profile["act_start"]):
		return "windup"
	if _action_clip_time <= float(_action_profile["act_end"]):
		return "active"
	if _action_clip_time < float(_action_profile["hold_end"]):
		return "hold"
	return "return"


func is_attack_pacing_active() -> bool:
	return _action_pacing_enabled and not _action_profile.is_empty()


func is_attack_in_active_window() -> bool:
	if not _action_pacing_enabled or _action_profile.is_empty():
		return false
	return _action_clip_time >= float(_action_profile["act_start"]) and _action_clip_time <= float(_action_profile["act_end"])


func is_attack_past_cancel() -> bool:
	if not _action_pacing_enabled or _action_profile.is_empty():
		return false
	return _action_clip_time >= float(_action_profile["cancel_s"])


func is_attack_past_move_cancel() -> bool:
	if not _action_pacing_enabled or _action_profile.is_empty():
		return false
	return _action_clip_time >= float(_action_profile["move_cancel_s"])


func is_attack_past_unlock() -> bool:
	if not _action_pacing_enabled or _action_profile.is_empty():
		return false
	return _action_clip_time >= float(_action_profile["unlock_s"])


func _tick_action_blend(delta: float) -> void:
	if _action_pacing_enabled and not _action_profile.is_empty():
		var cur_spd := _sample_phase_speed(_action_base_speed, _action_clip_time, _action_profile, _action_from_combo)
		if _active_action_slot == 0:
			_saved_full_speed_a = cur_spd
			anim_tree.set("parameters/ActionSpeedA/scale", cur_spd)
		else:
			_saved_full_speed_b = cur_spd
			anim_tree.set("parameters/ActionSpeedB/scale", cur_spd)
		_action_clip_time = minf(_action_clip_length, _action_clip_time + delta * cur_spd)
		var rem_clip := maxf(0.0, _action_clip_length - _action_clip_time)
		var rem_wall := rem_clip / maxf(0.20, cur_spd)
		_action_remaining_time = rem_wall
		if rem_wall <= _action_fade_out_time:
			_action_blend_target = 0.0
		if rem_clip <= 0.001:
			_action_pacing_enabled = false
			_action_from_combo = false
	elif _action_remaining_time > 0.0:
		_action_remaining_time = maxf(0.0, _action_remaining_time - delta)
		if _action_remaining_time <= _action_fade_out_time:
			_action_blend_target = 0.0

	var rate := _action_fade_in_rate if _action_blend_target > _action_blend_weight else _action_fade_out_rate
	_action_blend_weight = move_toward(_action_blend_weight, _action_blend_target, rate * delta)
	anim_tree.set("parameters/ActionBlend/blend_amount", _action_blend_weight)
	_full_action_active = _action_blend_weight > 0.04 or _action_blend_target > 0.5


func _tick_upper_pacing(delta: float) -> void:
	if _upper_pacing_enabled and not _upper_profile.is_empty():
		var u_spd := _sample_phase_speed(_upper_base_speed, _upper_clip_time, _upper_profile, _upper_from_combo)
		if _active_upper_slot == 0:
			_saved_upper_speed_a = u_spd
			anim_tree.set("parameters/UpperSpeedA/scale", u_spd)
		else:
			_saved_upper_speed_b = u_spd
			anim_tree.set("parameters/UpperSpeedB/scale", u_spd)
		_upper_clip_time = minf(_upper_clip_length, _upper_clip_time + delta * u_spd)
		var rem_clip := maxf(0.0, _upper_clip_length - _upper_clip_time)
		var rem_wall := rem_clip / maxf(0.20, u_spd)
		_upper_remaining_time = rem_wall
		if rem_wall <= _upper_fade_out_time:
			_upper_blend_target = 0.0
		if rem_clip <= 0.001:
			_upper_pacing_enabled = false
			_upper_from_combo = false
	elif _upper_remaining_time > 0.0:
		_upper_remaining_time = maxf(0.0, _upper_remaining_time - delta)
		if _upper_remaining_time <= _upper_fade_out_time:
			_upper_blend_target = 0.0

	var u_rate := _upper_fade_in_rate if _upper_blend_target > _upper_blend_weight else _upper_fade_out_rate
	_upper_blend_weight = move_toward(_upper_blend_weight, _upper_blend_target, u_rate * delta)
	anim_tree.set("parameters/UpperBlend/blend_amount", _upper_blend_weight)
	_upper_action_active = _upper_blend_weight > 0.04 or _upper_blend_target > 0.5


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
		anim_tree.set("parameters/UpperSpeedA/scale", 0.0)
		anim_tree.set("parameters/UpperSpeedB/scale", 0.0)
	else:
		anim_tree.set("parameters/LocoSpeed/scale", _saved_loco_speed)
		anim_tree.set("parameters/ActionSpeedA/scale", _saved_full_speed_a)
		anim_tree.set("parameters/ActionSpeedB/scale", _saved_full_speed_b)
		anim_tree.set("parameters/UpperSpeedA/scale", _saved_upper_speed_a)
		anim_tree.set("parameters/UpperSpeedB/scale", _saved_upper_speed_b)


func tick_full_action_only(delta: float) -> void:
	if anim_tree == null or _hit_stop_frozen:
		return
	_tick_action_blend(delta)


func enter_sit_rest() -> void:
	if anim_tree == null or _loco_playback == null or _is_dead:
		return
	abort_upper_action()
	_upper_blend_weight = 0.0
	anim_tree.set("parameters/UpperBlend/blend_amount", 0.0)
	_action_pacing_enabled = false
	_action_from_combo = false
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
	_upper_blend_weight = 0.0
	anim_tree.set("parameters/UpperBlend/blend_amount", 0.0)
	_action_pacing_enabled = false
	_action_from_combo = false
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
	_upper_blend_weight = 0.0
	anim_tree.set("parameters/UpperBlend/blend_amount", 0.0)
	_action_pacing_enabled = false
	_action_from_combo = false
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
