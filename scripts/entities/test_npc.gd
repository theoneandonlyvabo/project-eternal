extends CharacterBody3D

const MALE_BODY_SCENE: PackedScene = preload("res://assets/models/player_male_body.glb")
const CLASSIC_HUMANOID_SCENE: PackedScene = preload("res://assets/models/player_humanoid.glb")
const UAL_LIB: AnimationLibrary = preload("res://assets/animations/UAL_Standard.res")
const UAL2_LIB: AnimationLibrary = preload("res://assets/animations/UAL2_Standard.res")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

@export var npc_name: String = "Claude"
@export var is_dedicated_npc: bool = true
@export_enum("story", "ambient", "blacksmith", "merchant") var npc_role: String = "story"
@export_enum("male_body", "humanoid_classic") var body_variant: String = "male_body"
@export var interact_range: float = 2.8
@export var tunic_color: Color = Color(0.16, 0.30, 0.28)
@export var dialogue_tree: Dictionary = {}
@export var ambient_lines: PackedStringArray = PackedStringArray([
	"Keep your guard up near the sparring ring.",
	"Tap B to roll through blows (13 i-frames), hold B to sprint, or press L3 to crouch.",
	"As long as all things persist, humanity will remain."
])

var _visual: Node3D = null
var _anim_player: AnimationPlayer = null
var _bubble: Label3D = null
var _hurtbox_vis: MeshInstance3D = null
var _line_idx: int = 0
var _bubble_ticks: int = 0
var _react_ticks: int = 0
var _in_dialogue: bool = false
var _player_ref: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npcs")
	_build_npc()


func _build_npc() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.78
	col.shape = cap
	col.position.y = 0.89
	add_child(col)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	var scene_src: PackedScene = CLASSIC_HUMANOID_SCENE if body_variant == "humanoid_classic" else MALE_BODY_SCENE
	var model := scene_src.instantiate()
	model.name = "Model"
	_visual.add_child(model)

	var body_mat := StandardMaterial3D.new()
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	body_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	body_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	body_mat.roughness = 1.0
	body_mat.metallic = 0.0
	body_mat.albedo_color = Color(0.76, 0.62, 0.48).lerp(tunic_color, 0.42)
	for mi_node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_node as MeshInstance3D
		mi.material_override = body_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _anim_player == null:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"
		model.add_child(_anim_player)
	_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	if not _anim_player.has_animation_library(&"UAL"):
		_anim_player.add_animation_library(&"UAL", UAL_LIB)
	if not _anim_player.has_animation_library(&"UAL2"):
		_anim_player.add_animation_library(&"UAL2", UAL2_LIB)
	_anim_player.playback_default_blend_time = 0.20
	_play_role_idle(0.0)

	_bubble = Label3D.new()
	_bubble.position = Vector3(0.0, 2.25, 0.0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 24
	_bubble.outline_size = 8
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 480.0
	_bubble.modulate = Color(0.92, 0.96, 0.86)
	var tag := " [Story]" if is_dedicated_npc else " [Ambient]"
	if npc_role == "blacksmith":
		tag = " [Blacksmith]"
	elif npc_role == "merchant":
		tag = " [Merchant]"
	_bubble.text = npc_name + tag
	add_child(_bubble)

	_hurtbox_vis = HitboxDebug.create_capsule_mesh(0.36, 1.78, Color(0.28, 0.58, 0.96, 0.20))
	_hurtbox_vis.name = "NpcHurtboxVis"
	_hurtbox_vis.position.y = 0.89
	add_child(_hurtbox_vis)
	PsxBlobShadow.attach_to(self, 0.54)


func get_interact_prompt() -> String:
	if npc_role == "blacksmith":
		return "Upgrade Weapons (" + npc_name + ")"
	if npc_role == "merchant":
		return "Trade Goods (" + npc_name + ")"
	return "Talk to " + npc_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.1, 0.0)


func _get_role_idle_anim() -> StringName:
	if npc_role == "blacksmith" or npc_role == "story":
		if _anim_player and _anim_player.has_animation(&"UAL2/Idle_FoldArms"):
			return &"UAL2/Idle_FoldArms"
	elif npc_role == "merchant" or npc_role == "ambient":
		if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Lantern"):
			return &"UAL2/Idle_Lantern"
	return &"UAL/Idle"


func _play_role_idle(blend: float = 0.22) -> void:
	if _anim_player == null:
		return
	var clip: StringName = _get_role_idle_anim()
	if _anim_player.has_animation(clip):
		_anim_player.play(clip, blend)


func set_in_dialogue(active: bool) -> void:
	_in_dialogue = active
	if _bubble:
		_bubble.visible = not active
	if _hurtbox_vis:
		_hurtbox_vis.visible = HitboxDebug.enabled and not active
	if _anim_player:
		if active and _anim_player.has_animation(&"UAL/Idle_Talking"):
			_anim_player.play(&"UAL/Idle_Talking", 0.22)
		else:
			_play_role_idle(0.22)


func get_dialogue_camera_pose() -> Dictionary:
	var fwd := Vector3(sin(_visual.rotation.y), 0.0, cos(_visual.rotation.y)).normalized()
	# Position directly in front of NPC's upper chest/face; slight downward tilt frames face in upper-center
	return {
		"pos": global_position + fwd * 1.62 + Vector3(0.0, 1.50, 0.0),
		"look_at": global_position + Vector3(0.0, 1.32, 0.0),
	}


func interact(actor: Node3D) -> void:
	if actor:
		var to_a := actor.global_position - global_position
		_visual.rotation.y = atan2(to_a.x, to_a.z)

	if npc_role == "blacksmith" and actor and actor.has_method("open_blacksmith_menu"):
		if _anim_player and _anim_player.has_animation(&"UAL2/Yes"):
			_anim_player.play(&"UAL2/Yes", 0.16)
			_react_ticks = 60
		actor.open_blacksmith_menu(self)
		return
	if npc_role == "merchant" and actor and actor.has_method("open_shop_menu"):
		if _anim_player and _anim_player.has_animation(&"UAL2/Yes"):
			_anim_player.play(&"UAL2/Yes", 0.16)
			_react_ticks = 60
		actor.open_shop_menu(self)
		return

	if is_dedicated_npc and actor and actor.has_method("start_dedicated_dialogue"):
		actor.start_dedicated_dialogue(self, npc_name, _get_effective_tree())
		return

	# Ambient / minor NPC: quick floating overhead bark without camera hijack
	if ambient_lines.size() > 0 and _bubble:
		_bubble.text = "\"%s\"" % ambient_lines[_line_idx % ambient_lines.size()]
		_line_idx += 1
		_bubble_ticks = 135 # 4.5s at 30 TPS
		if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Rail_Call"):
			_anim_player.play(&"UAL2/Idle_Rail_Call", 0.18)
			_react_ticks = 66


func _get_effective_tree() -> Dictionary:
	if not dialogue_tree.is_empty():
		return dialogue_tree
	return {
		"start": {
			"text": "You woke near the Soul Shrine again. Most folk in Witherfeld forget when the air goes cold, yet here you stand.",
			"choices": [
				{"text": "What is this place?", "next": "about_place"},
				{"text": "Tell me about the Sparring Guard over there.", "next": "about_guard"},
				{"tag": "[Magicka 10]", "text": "I can sense the Shrine pulling at time itself.", "next": "magicka_check"},
				{"text": "I should go.", "next": ""}
			]
		},
		"about_place": {
			"text": "Right now? Just proving grounds between Hearthshore and whatever waits beyond the mist. Every step, slope, and blade swing gets tested here first.",
			"choices": [
				{"text": "And the Soul Shrines?", "next": "about_shrines"},
				{"text": "Let's talk about something else.", "next": "start"},
				{"text": "I've heard enough. Farewell.", "next": ""}
			]
		},
		"about_shrines": {
			"text": "People pray to the old wanderer at those lanterns, hoping fate spares them. Strange thing is—the green flame only answers you.",
			"choices": [
				{"text": "Let's go back.", "next": "start"},
				{"text": "I'll keep moving.", "next": ""}
			]
		},
		"about_guard": {
			"text": "Watch for the red telegraph before he swings. Once you're in combat, B rolls cleanly right into it—thirteen frames of grace, eight frames of recovery. Mistime it and he'll catch you standing up.",
			"choices": [
				{"text": "Good to know. Anything else?", "next": "start"},
				{"text": "I'll test him myself.", "next": ""}
			]
		},
		"magicka_check": {
			"text": "Sharp senses. The Crater left more than scars in this soil... Orion always claimed time could be bent rather than endured. Be careful whose path you listen to.",
			"choices": [
				{"text": "Ask about something else.", "next": "start"},
				{"text": "I'll remember that. Goodbye.", "next": ""}
			]
		}
	}


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 24.0 * delta
		move_and_slide()

	if _react_ticks > 0:
		_react_ticks -= 1
		if _react_ticks == 0 and not _in_dialogue:
			_play_role_idle(0.24)

	if not is_dedicated_npc and _bubble_ticks > 0:
		_bubble_ticks -= 1
		if _bubble_ticks == 0 and _bubble:
			_bubble.text = npc_name + " [Ambient]"

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	if not _in_dialogue and _player_ref and global_position.distance_to(_player_ref.global_position) < 5.5:
		var to_p := _player_ref.global_position - global_position
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to_p.x, to_p.z), clampf(5.0 * delta, 0.0, 1.0))

	if _hurtbox_vis:
		_hurtbox_vis.visible = HitboxDebug.enabled and not _in_dialogue
