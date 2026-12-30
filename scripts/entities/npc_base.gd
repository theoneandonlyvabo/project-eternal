extends CharacterBody3D
class_name NPCBase

signal npc_defeated(npc: Node3D, killer: Node3D)

const MALE_BODY_SCENE: PackedScene = preload("res://assets/models/characters/humanoid_base.glb")
const CLASSIC_HUMANOID_SCENE: PackedScene = preload("res://assets/models/characters/humanoid_classic.glb")
const UAL_LIB: AnimationLibrary = preload("res://assets/animations/ual_standard.res")
const UAL2_LIB: AnimationLibrary = preload("res://assets/animations/ual2_standard.res")
const MELEE_LIB: AnimationLibrary = preload("res://assets/animations/melee_lib.res")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const PsxBloodBurstScript := preload("res://scripts/vfx/psx_blood_burst.gd")
const LootTableScript := preload("res://scripts/systems/loot_table.gd")
const UniversalItemPickupScript := preload("res://scripts/world/universal_item_pickup.gd")

@export var npc_name: String = "Claude"
@export var is_dedicated_npc: bool = true
@export_enum("story", "ambient", "blacksmith", "merchant") var npc_role: String = "story"
@export var has_shop: bool = false # Modular shop toggle: ANY NPC can open trade goods alongside dialogue!
@export var enable_voice_grunts: bool = true # Short non-VO retro RPG vocal hum/grunt cues during dialogue
@export var voice_pitch_hz: float = 152.0
@export_enum("male_body", "humanoid_classic") var body_variant: String = "male_body"
@export var interact_range: float = 2.8
@export var initial_facing_yaw: float = 0.0
@export var tunic_color: Color = Color(0.16, 0.30, 0.28)
@export var loot_pool_id: String = ""
@export var max_hp: float = 0.0 # 0 -> auto-tuned by npc_role
@export var max_poise: float = 55.0
@export var body_weight: float = 74.0
@export var move_speed: float = 2.65
@export var attack_damage: float = 12.0
@export var attack_range: float = 2.2
@export var reward_withershards: int = 45
@export var reward_coins: int = 0
@export var dialogue_tree: Dictionary = {}
@export var ambient_lines: PackedStringArray = PackedStringArray([
	"Keep your guard up near the sparring ring.",
	"Tap B to roll through blows (13 i-frames), hold B to sprint, or press L3 to crouch.",
	"As long as all things persist, humanity will remain."
])

const BAR_WIDTH: float = 0.82
const BAR_HEIGHT: float = 0.036

var hp: float = 100.0
var poise: float = 55.0
var _is_dead: bool = false
var _is_hostile: bool = false
var _spawn_pos: Vector3 = Vector3.ZERO
var _spawn_yaw: float = 0.0

var _body_col: CollisionShape3D = null
var _sleep_frozen: bool = false
var _visual: Node3D = null
var _anim_player: AnimationPlayer = null
var _bubble: Label3D = null
var _hurtbox_vis: MeshInstance3D = null
var _telegraph_orb: MeshInstance3D = null
var _riposte_orb: MeshInstance3D = null
var _hp_bar_pivot: Node3D = null
var _hp_fill_anchor: Node3D = null
var _hp_trail_anchor: Node3D = null
var _damage_label: Label3D = null
var _status_label: Label3D = null

var _hit_flash_mat: StandardMaterial3D = null
var _flash_meshes: Array[MeshInstance3D] = []
var _hit_flash_ticks: int = 0
var _hurt_flash_ticks: int = 0
var _hit_stop_ticks: int = 0
var _saved_anim_speed: float = 1.0
var _current_anim: StringName = &""

var _line_idx: int = 0
var _bubble_ticks: int = 0
var _react_ticks: int = 0
var _in_dialogue: bool = false
var _player_ref: Node3D = null
var _dialogue_actor_ref: Node3D = null
var _dialogue_ui_ref: Node = null
var _hand_prop_pivot: Node3D = null
var _held_item_node: Node3D = null
var _held_item_id: String = ""
var _voice_player: AudioStreamPlayer3D = null
var _dialogue_gesture_ticks: int = 0

# Combat & Health bar runtime state (30 TPS)
var _state: String = "peaceful" # peaceful, chase, windup, strike, recover, hurt, staggered, riposte_open, riposte_locked, dead
var _state_ticks: int = 0
var _cooldown_ticks: int = 0
var _poise_regen_delay: int = 0
var _riposte_open_ticks: int = 0
var _riposte_from_parry: bool = false
var _status_clear_ticks: int = 0
var _hit_applied: bool = false
var _trail_ratio: float = 1.0
var _trail_hold_ticks: int = 0
var _damage_accum: float = 0.0
var _damage_hold_ticks: int = 0
var _damage_alpha: float = 0.0
var _pushback_vel: Vector3 = Vector3.ZERO
var _pushback_ticks: int = 0
var _pushback_total_ticks: int = 8
var _pending_pushback_vel: Vector3 = Vector3.ZERO
var _pending_pushback_ticks: int = 0
var _last_impact_pushed: bool = false
var _last_impact_mini_staggered: bool = false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npcs")
	add_to_group("damageable")
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35

	if max_hp <= 0.0:
		match npc_role:
			"blacksmith":
				max_hp = 160.0
				attack_damage = 18.0
				body_weight = 94.0
				reward_withershards = 65
			"story":
				max_hp = 120.0
				attack_damage = 14.0
				reward_withershards = 60
			"merchant":
				max_hp = 95.0
				attack_damage = 11.0
				reward_withershards = 50
			_:
				max_hp = 85.0
				attack_damage = 12.0
				reward_withershards = 35

	hp = max_hp
	poise = max_poise
	_spawn_pos = global_position
	var world_init_yaw := initial_facing_yaw if absf(initial_facing_yaw) > 0.0001 else global_rotation.y
	rotation.y = 0.0
	_spawn_yaw = world_init_yaw
	_build_npc()


func get_facing_yaw() -> float:
	if _visual != null and is_inside_tree():
		var fwd := _visual.global_basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			return atan2(fwd.x, fwd.z)
	if _visual != null:
		return wrapf(rotation.y + _visual.rotation.y, -PI, PI)
	return rotation.y


func set_facing_world_yaw(world_yaw: float, lerp_weight: float = 1.0) -> void:
	if _visual == null:
		rotation.y = world_yaw if lerp_weight >= 1.0 else lerp_angle(rotation.y, world_yaw, lerp_weight)
		return
	var parent_yaw := global_rotation.y if is_inside_tree() else rotation.y
	var target_local := wrapf(world_yaw - parent_yaw, -PI, PI)
	if lerp_weight >= 1.0:
		_visual.rotation.y = target_local
	else:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_local, lerp_weight)


func is_dead() -> bool:
	return _is_dead


func is_hostile() -> bool:
	return _is_hostile and not _is_dead


func is_engaged_with_player() -> bool:
	return _is_hostile and not _is_dead


func get_total_weight() -> float:
	return body_weight


func is_sleep_frozen() -> bool:
	return _sleep_frozen


func set_sleep_frozen(frozen: bool) -> void:
	if get_meta("permanently_vanished", false) or get_meta("hidden_until_shrine", false):
		frozen = true
	if _sleep_frozen == frozen:
		return
	_sleep_frozen = frozen
	process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	if _visual != null and is_instance_valid(_visual):
		_visual.visible = not frozen
	if frozen and _hp_bar_pivot != null and is_instance_valid(_hp_bar_pivot):
		_hp_bar_pivot.visible = false
	if _body_col != null and is_instance_valid(_body_col):
		_body_col.disabled = frozen or _is_dead
	var bsh := get_node_or_null(PsxBlobShadow.NODE_NAME) as PsxBlobShadow
	if bsh != null:
		bsh.set_shadow_culled(frozen)


func get_hurtbox_radius() -> float:
	return 0.40


func get_lock_on_position() -> Vector3:
	return global_position + Vector3(0.0, 1.32, 0.0)


func is_riposte_vulnerable() -> bool:
	return not _is_dead and _state == "riposte_open" and _riposte_open_ticks > 0 and _riposte_from_parry


func get_riposte_range() -> float:
	return 2.65


func get_riposte_stand_distance() -> float:
	return 1.18


func on_parried_by_player(_actor: Node3D = null) -> void:
	if _is_dead:
		return
	_state = "riposte_open"
	_state_ticks = 90
	_riposte_open_ticks = 90
	_riposte_from_parry = true
	if _telegraph_orb:
		_telegraph_orb.visible = false
	if _riposte_orb:
		_riposte_orb.visible = true
	_set_status("PARRIED! [R1] RIPOSTE", Color(1.0, 0.90, 0.32), 90)
	if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break"):
		_play_anim(&"UAL2/Idle_Shield_Break", 0.08, 0.72, true)
	elif _anim_player and _anim_player.has_animation(&"MeleeLib/Hurt2"):
		_play_anim(&"MeleeLib/Hurt2", 0.08, 0.75, true)


func begin_riposte_victim(attacker: Node3D) -> void:
	if _is_dead:
		return
	_state = "riposte_locked"
	_state_ticks = 95
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	if _telegraph_orb:
		_telegraph_orb.visible = false
	if _riposte_orb:
		_riposte_orb.visible = false
	velocity = Vector3.ZERO
	if attacker:
		var to_a := attacker.global_position - global_position
		set_facing_world_yaw(atan2(to_a.x, to_a.z), 1.0)
	_set_status("CRITICAL!", Color(1.0, 0.86, 0.28), 64)
	if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break"):
		_play_anim(&"UAL2/Idle_Shield_Break", 0.06, 0.42, true)


func receive_riposte_stage1(damage: float, attacker: Node3D, impact: Dictionary) -> void:
	if _is_dead:
		return
	var applied := maxf(1.0, damage)
	if hp - applied < 1.0:
		applied = maxf(0.0, hp - 1.0)
	if applied > 0.0:
		hp = maxf(1.0, hp - applied)
		_trail_hold_ticks = 14
		_damage_accum = applied
		_damage_hold_ticks = 52
		_damage_alpha = 1.0
		if _damage_label:
			_damage_label.text = "-%d" % int(roundf(_damage_accum))
			_damage_label.modulate = Color(0.84, 0.76, 0.58, 1.0)
	var strike_dir := (global_position - attacker.global_position) if attacker else Vector3.FORWARD
	strike_dir.y = 0.0
	strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else Vector3.FORWARD
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	PsxBloodBurstScript.spawn_at(vfx_parent, global_position + Vector3(0.0, 1.24, 0.0), strike_dir, 1.15)
	var hs := clampi(int(impact.get("hit_stop_frames", 4)), 1, 5)
	_hit_stop_ticks = maxi(_hit_stop_ticks, hs)
	_trigger_hit_flash(4 + hs)
	_state = "riposte_locked"
	_state_ticks = 75
	var impale_clip: StringName = &"MeleeLib/Hurt2" if (_anim_player and _anim_player.has_animation(&"MeleeLib/Hurt2")) else &"UAL/Hit_Chest"
	_play_anim(impale_clip, 0.06, 0.48, true)
	if _anim_player and _hit_stop_ticks > 0:
		_anim_player.speed_scale = 0.0


func receive_riposte(damage: float, attacker: Node3D, impact: Dictionary, total_crit_display: float = -1.0) -> void:
	if _is_dead:
		return
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	poise = max_poise
	if _riposte_orb:
		_riposte_orb.visible = false
	var show_dmg := total_crit_display if total_crit_display > 0.0 else damage
	_set_status("RIPOSTE CRIT! -%d" % int(roundf(show_dmg)), Color(1.0, 0.88, 0.30), 54)
	var strike_dir := (global_position - attacker.global_position) if attacker else Vector3.FORWARD
	strike_dir.y = 0.0
	strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else Vector3.FORWARD
	var fin_impact := impact.duplicate()
	fin_impact["pushes_back"] = true
	fin_impact["pushback_velocity"] = strike_dir * 6.4
	fin_impact["pushback_ticks"] = 9
	fin_impact["is_riposte"] = true
	take_hit(damage, attacker, fin_impact, global_position + Vector3(0.0, 1.22, 0.0), strike_dir)


func _init_hit_flash_material() -> void:
	_hit_flash_mat = StandardMaterial3D.new()
	_hit_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_flash_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.96)


func _trigger_hit_flash(ticks: int = 5) -> void:
	_hit_flash_ticks = maxi(_hit_flash_ticks, ticks)
	_sync_hit_flash()


func _sync_hit_flash() -> void:
	var active := _hit_flash_ticks > 0
	var alpha := 0.0
	if active:
		alpha = 0.96 if (_hit_flash_ticks >= 3 or _hit_stop_ticks > 0) else clampf(float(_hit_flash_ticks) / 3.0, 0.0, 0.96)
	if _hit_flash_mat != null:
		_hit_flash_mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _hit_flash_mat if (active and _hit_flash_mat != null) else null


func _build_npc() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.78
	col.shape = cap
	col.position.y = 0.89
	add_child(col)
	_body_col = col

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	set_facing_world_yaw(_spawn_yaw, 1.0)

	_flash_meshes.clear()
	_init_hit_flash_material()

	var scene_src: PackedScene = CLASSIC_HUMANOID_SCENE if body_variant == "humanoid_classic" else MALE_BODY_SCENE
	var model := scene_src.instantiate()
	model.name = "Model"
	_visual.add_child(model)

	var body_mat := PsxTexturePalette.make_psx_material(
		Color(0.84, 0.76, 0.66).lerp(tunic_color, 0.45),
		"tunic_cloth",
		0.70
	)
	for mi_node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_node as MeshInstance3D
		mi.material_override = body_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash_meshes.append(mi)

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
	if not _anim_player.has_animation_library(&"MeleeLib"):
		_anim_player.add_animation_library(&"MeleeLib", MELEE_LIB)
	_anim_player.playback_default_blend_time = 0.20
	_play_role_idle(0.0)
	_attach_hand_prop_socket(model)
	_setup_voice_grunt_player()

	# Combat telegraph & riposte orbs (visible only when provoked!)
	_telegraph_orb = MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.16
	om.height = 0.32
	om.radial_segments = 8
	om.rings = 4
	_telegraph_orb.mesh = om
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.34, 0.18)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.24, 0.12)
	tmat.emission_energy_multiplier = 3.0
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_orb.material_override = tmat
	_telegraph_orb.position = Vector3(0.0, 1.52, 0.45)
	_telegraph_orb.visible = false
	_visual.add_child(_telegraph_orb)

	_riposte_orb = MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.21
	rm.height = 0.42
	rm.radial_segments = 8
	rm.rings = 4
	_riposte_orb.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.92, 0.42)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.82, 0.22)
	rmat.emission_energy_multiplier = 4.0
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_riposte_orb.material_override = rmat
	_riposte_orb.position = Vector3(0.0, 1.24, 0.26)
	_riposte_orb.visible = false
	_visual.add_child(_riposte_orb)

	_bubble = Label3D.new()
	_bubble.position = Vector3(0.0, 2.22, 0.0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font = MedievalUIStyle.get_body_font()
	_bubble.font_size = 34
	_bubble.pixel_size = 0.0025
	_bubble.outline_size = 6
	_bubble.outline_modulate = Color(0.02, 0.018, 0.016, 0.78)
	_bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 480.0
	_bubble.modulate = Color(0.84, 0.81, 0.75, 0.96)
	_bubble.text = _get_default_bubble_text()
	add_child(_bubble)

	_build_health_bar()

	_hurtbox_vis = HitboxDebug.create_capsule_mesh(0.36, 1.78, Color(0.28, 0.58, 0.96, 0.20))
	_hurtbox_vis.name = "NpcHurtboxVis"
	_hurtbox_vis.position.y = 0.89
	_hurtbox_vis.visible = HitboxDebug.enabled
	add_child(_hurtbox_vis)
	PsxBlobShadow.attach_to(self, 0.54)


func _get_default_bubble_text() -> String:
	var tag := " [Story]" if is_dedicated_npc else " [Ambient]"
	if npc_role == "blacksmith":
		tag = " [Blacksmith]"
	elif npc_role == "merchant":
		tag = " [Merchant]"
	return npc_name + tag


func _build_health_bar() -> void:
	_hp_bar_pivot = Node3D.new()
	_hp_bar_pivot.name = "HealthBarPivot"
	_hp_bar_pivot.position = Vector3(0.0, 2.18, 0.0)
	_hp_bar_pivot.visible = false # Hidden while peaceful & undamaged!
	add_child(_hp_bar_pivot)

	var rim := MeshInstance3D.new()
	var rim_q := QuadMesh.new()
	rim_q.size = Vector2(BAR_WIDTH + 0.024, BAR_HEIGHT + 0.018)
	rim.mesh = rim_q
	rim.material_override = _make_bar_mat(Color(0.38, 0.345, 0.29, 0.88), 0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_pivot.add_child(rim)

	var bg := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(BAR_WIDTH + 0.010, BAR_HEIGHT + 0.008)
	bg.mesh = bg_q
	bg.position.z = 0.002
	bg.material_override = _make_bar_mat(Color(0.038, 0.036, 0.033, 0.94), 1)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_pivot.add_child(bg)

	_hp_trail_anchor = Node3D.new()
	_hp_trail_anchor.position = Vector3(-BAR_WIDTH * 0.5, 0.0, 0.005)
	_hp_bar_pivot.add_child(_hp_trail_anchor)
	var trail_mi := MeshInstance3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	trail_mi.mesh = tq
	trail_mi.position.x = BAR_WIDTH * 0.5
	trail_mi.material_override = _make_bar_mat(Color(0.66, 0.57, 0.40, 0.94), 2)
	trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_trail_anchor.add_child(trail_mi)

	_hp_fill_anchor = Node3D.new()
	_hp_fill_anchor.position = Vector3(-BAR_WIDTH * 0.5, 0.0, 0.008)
	_hp_bar_pivot.add_child(_hp_fill_anchor)
	var fill_mi := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	fill_mi.mesh = fq
	fill_mi.position.x = BAR_WIDTH * 0.5
	fill_mi.material_override = _make_bar_mat(Color(0.49, 0.165, 0.155, 1.0), 3)
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_fill_anchor.add_child(fill_mi)

	var name_lbl := Label3D.new()
	name_lbl.position = Vector3(0.0, 0.072, 0.009)
	name_lbl.font = MedievalUIStyle.get_body_font()
	name_lbl.font_size = 34
	name_lbl.pixel_size = 0.0024
	name_lbl.outline_size = 6
	name_lbl.outline_modulate = Color(0.02, 0.018, 0.016, 0.78)
	name_lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_lbl.modulate = Color(0.84, 0.81, 0.75, 0.96)
	name_lbl.text = npc_name
	_hp_bar_pivot.add_child(name_lbl)

	_damage_label = Label3D.new()
	_damage_label.name = "DamageLabel"
	_damage_label.position = Vector3(BAR_WIDTH * 0.5, -0.076, 0.010)
	_damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_damage_label.font = MedievalUIStyle.get_body_font()
	_damage_label.font_size = 38
	_damage_label.pixel_size = 0.0024
	_damage_label.outline_size = 6
	_damage_label.outline_modulate = Color(0.02, 0.018, 0.016, 0.80)
	_damage_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_damage_label.modulate = Color(0.84, 0.78, 0.68, 0.0)
	_damage_label.text = ""
	_hp_bar_pivot.add_child(_damage_label)

	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 0.165, 0.009)
	_status_label.font = MedievalUIStyle.get_display_font()
	_status_label.font_size = 30
	_status_label.pixel_size = 0.0024
	_status_label.outline_size = 6
	_status_label.outline_modulate = Color(0.02, 0.018, 0.016, 0.80)
	_status_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_status_label.text = ""
	_hp_bar_pivot.add_child(_status_label)


func _make_bar_mat(col: Color, prio: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.render_priority = prio
	return mat


func _set_status(text: String, col: Color, clear_after_ticks: int = 36) -> void:
	if _status_label:
		_status_label.text = text
		_status_label.modulate = col
	_status_clear_ticks = clear_after_ticks


func _play_anim(anim_name: StringName, blend: float = 0.16, speed: float = 1.0, force: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if force or _current_anim != anim_name:
		_current_anim = anim_name
		_anim_player.play(anim_name, blend)
	_saved_anim_speed = speed
	_anim_player.speed_scale = 0.0 if _hit_stop_ticks > 0 else speed


func _sync_health_bar(delta: float) -> void:
	if _hp_bar_pivot == null:
		return
	_hp_bar_pivot.visible = (not _is_dead) and (_is_hostile or hp < max_hp) and (not _in_dialogue)
	if _bubble:
		_bubble.visible = (not _is_dead) and (not _in_dialogue) and (not _hp_bar_pivot.visible)
	if not _hp_bar_pivot.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_hp_bar_pivot.global_basis = cam.global_basis

	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	if _trail_ratio > ratio:
		if _trail_hold_ticks > 0:
			_trail_hold_ticks -= 1
		else:
			_trail_ratio = move_toward(_trail_ratio, ratio, 0.55 * delta)
	else:
		_trail_ratio = ratio

	if _hp_fill_anchor:
		_hp_fill_anchor.scale.x = maxf(0.0001, ratio)
		_hp_fill_anchor.visible = ratio > 0.001
	if _hp_trail_anchor:
		_hp_trail_anchor.scale.x = maxf(0.0001, _trail_ratio)
		_hp_trail_anchor.visible = _trail_ratio > 0.001

	if _damage_hold_ticks > 0:
		_damage_hold_ticks -= 1
	elif _damage_alpha > 0.0:
		_damage_alpha = move_toward(_damage_alpha, 0.0, 2.4 * delta)
		if _damage_label:
			_damage_label.modulate = Color(0.84, 0.78, 0.68, _damage_alpha)
			if _damage_alpha <= 0.001:
				_damage_label.text = ""
				_damage_accum = 0.0


func can_interact(_actor: Node3D) -> bool:
	return not _is_dead and not _is_hostile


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
		_current_anim = clip
		_anim_player.play(clip, blend)
		_anim_player.speed_scale = 1.0


func _attach_hand_prop_socket(model: Node) -> void:
	var skel := model.get_node_or_null("HumanoidRoot/GeneralSkeleton") as Skeleton3D
	if skel != null:
		var rh_idx := skel.find_bone("RightHand")
		if rh_idx >= 0:
			var rh := BoneAttachment3D.new()
			rh.name = "NpcRightHandSocket"
			rh.bone_name = "RightHand"
			rh.bone_idx = rh_idx
			skel.add_child(rh)
			_hand_prop_pivot = Node3D.new()
			_hand_prop_pivot.name = "HandPropPivot"
			_hand_prop_pivot.transform = Transform3D(
				Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)),
				Vector3(0.0, 0.09, 0.03)
			)
			rh.add_child(_hand_prop_pivot)
			return
	_hand_prop_pivot = Node3D.new()
	_hand_prop_pivot.name = "HandPropPivot"
	_hand_prop_pivot.position = Vector3(0.24, 1.18, 0.34)
	_visual.add_child(_hand_prop_pivot)


func _setup_voice_grunt_player() -> void:
	_voice_player = AudioStreamPlayer3D.new()
	_voice_player.name = "NonVoVoiceGruntPlayer"
	_voice_player.position = Vector3(0.0, 1.56, 0.12)
	_voice_player.max_distance = 14.0
	_voice_player.volume_db = -10.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 16000.0
	gen.buffer_length = 0.28
	_voice_player.stream = gen
	_visual.add_child(_voice_player)


func play_voice_grunt(mood: String = "greet") -> void:
	# Synthesizes a subtle retro PS1 non-VO vocal hum/grunt (zero voice acting, zero external WAV dependencies).
	if not enable_voice_grunts or _voice_player == null or not is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	var base_hz := clampf(voice_pitch_hz, 85.0, 290.0)
	var pitch_end := base_hz * 0.92
	var dur_sec := 0.16
	match mood.to_lower():
		"surprised", "gasp":
			base_hz *= 1.18
			pitch_end = base_hz * 1.12
			dur_sec = 0.14
		"hmph", "stern", "warn":
			base_hz *= 0.88
			pitch_end = base_hz * 0.78
			dur_sec = 0.18
		"offer", "affirm", "yes":
			base_hz *= 1.04
			pitch_end = base_hz * 1.10
			dur_sec = 0.15
		"farewell":
			base_hz *= 0.96
			pitch_end = base_hz * 0.82
			dur_sec = 0.19
		_:
			pitch_end = base_hz * 0.94
			dur_sec = 0.16
	_voice_player.play()
	var pb := _voice_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var mix_rate := 16000.0
	var frames := mini(pb.get_frames_available(), int(dur_sec * mix_rate))
	var phase := 0.0
	for i in range(frames):
		var u := float(i) / float(maxi(1, frames))
		var hz := lerpf(base_hz, pitch_end, u)
		phase += TAU * hz / mix_rate
		var env := sin(u * PI)
		var sample := (sin(phase) * 0.62 + sin(phase * 2.0) * 0.26 + sin(phase * 3.0) * 0.10) * env * 0.28
		pb.push_frame(Vector2(sample, sample))


func anim_custom(clip_name: String, return_to_talk_ticks: int = 52) -> StringName:
	if _anim_player == null:
		return &""
	var resolved: StringName = StringName(clip_name)
	match clip_name.to_lower():
		"greet", "wave", "surprised", "arms_out":
			resolved = &"UAL2/Idle_Rail_Call" if _anim_player.has_animation(&"UAL2/Idle_Rail_Call") else &"UAL/Idle_Talking"
		"nod", "yes", "affirm":
			resolved = &"UAL2/Yes" if _anim_player.has_animation(&"UAL2/Yes") else &"UAL/Idle_Talking"
		"offer", "hand_off", "hand_off_item_01", "interact":
			resolved = &"UAL/Interact" if _anim_player.has_animation(&"UAL/Interact") else &"UAL2/Yes"
		"fold_arms", "stern", "idle_fold":
			resolved = &"UAL2/Idle_FoldArms" if _anim_player.has_animation(&"UAL2/Idle_FoldArms") else &"UAL/Idle"
		"talk", "idle_talk":
			resolved = &"UAL/Idle_Talking"
		"idle":
			resolved = _get_role_idle_anim()
		_:
			if not _anim_player.has_animation(resolved):
				resolved = &"UAL/Idle_Talking"
	if _anim_player.has_animation(resolved):
		_play_anim(resolved, 0.14, 1.0, true)
		if _in_dialogue and resolved != &"UAL/Idle_Talking" and return_to_talk_ticks > 0:
			_dialogue_gesture_ticks = return_to_talk_ticks
		elif not _in_dialogue and return_to_talk_ticks > 0:
			_react_ticks = return_to_talk_ticks
	return resolved


func spawn_item_in_hand(item_id: String) -> Node3D:
	clear_hand_item()
	if item_id.is_empty() or _hand_prop_pivot == null:
		return null
	var prop := UniversalItemPickupScript.build_prop_mesh_for_id(item_id)
	prop.name = "HeldDialogueProp_" + item_id
	prop.scale = Vector3.ONE * 0.85
	_hand_prop_pivot.add_child(prop)
	_held_item_node = prop
	_held_item_id = item_id
	return prop


func get_held_item_id() -> String:
	return _held_item_id


func hand_item_to_player(item_id: String = "") -> void:
	var eff_id := item_id if not item_id.is_empty() else _held_item_id
	if eff_id.is_empty():
		return
	if _held_item_node == null or not is_instance_valid(_held_item_node) or _held_item_id != eff_id:
		spawn_item_in_hand(eff_id)
	anim_custom("hand_off", 44)
	play_voice_grunt("offer")
	if _held_item_node == null or not is_instance_valid(_held_item_node):
		return
	# Detach into world space and glide smoothly toward the player/camera for readable physical hand-off!
	var world_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var prop := _held_item_node
	var start_xform := prop.global_transform
	_held_item_node = null
	_held_item_id = ""
	if world_parent != null and prop.get_parent() != null:
		prop.get_parent().remove_child(prop)
		world_parent.add_child(prop)
		prop.global_transform = start_xform
		var fy := get_facing_yaw()
		var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
		var dest := global_position + fwd * 1.15 + Vector3(0.0, 1.24, 0.0)
		var tw := prop.create_tween()
		tw.set_parallel(true)
		tw.tween_property(prop, "global_position", dest, 0.42)
		tw.tween_property(prop, "scale", Vector3.ONE * 0.20, 0.44)
		tw.chain().tween_callback(prop.queue_free)
	else:
		prop.queue_free()


func clear_hand_item() -> void:
	if _held_item_node != null and is_instance_valid(_held_item_node):
		_held_item_node.queue_free()
	_held_item_node = null
	_held_item_id = ""


func play_dialogue_choreography(node_data: Dictionary) -> void:
	if node_data.is_empty():
		return
	var anim_tag := str(node_data.get("npc_anim", ""))
	if not anim_tag.is_empty():
		anim_custom(anim_tag)
	var hold_id := str(node_data.get("hold_item", ""))
	if not hold_id.is_empty():
		spawn_item_in_hand(hold_id)
	var hand_id := str(node_data.get("hand_item", ""))
	if not hand_id.is_empty():
		hand_item_to_player(hand_id)
	elif bool(node_data.get("clear_hand", false)):
		clear_hand_item()
	var grunt := str(node_data.get("voice_grunt", ""))
	if not grunt.is_empty():
		play_voice_grunt(grunt)


func _on_dialogue_node_entered(_node_id: String, node_data: Dictionary) -> void:
	if not _in_dialogue or _is_dead:
		return
	play_dialogue_choreography(node_data)


func _on_npc_dialogue_action(action_id: String) -> void:
	if not _in_dialogue or _is_dead:
		return
	if action_id == "open_npc_shop" and has_shop and _dialogue_actor_ref != null and is_instance_valid(_dialogue_actor_ref):
		if _dialogue_ui_ref != null and _dialogue_ui_ref.has_method("close_dialogue"):
			_dialogue_ui_ref.close_dialogue()
		if _dialogue_actor_ref.has_method("open_shop_menu"):
			_dialogue_actor_ref.open_shop_menu(self)


func set_in_dialogue(active: bool) -> void:
	_in_dialogue = active
	_dialogue_gesture_ticks = 0
	if _bubble:
		_bubble.visible = not active and not _is_hostile and not _is_dead
	if _hurtbox_vis:
		_hurtbox_vis.visible = HitboxDebug.enabled and not active and not _is_dead
	if active:
		_bind_dialogue_ui_signals()
		if _anim_player and _anim_player.has_animation(&"UAL/Idle_Talking"):
			_play_anim(&"UAL/Idle_Talking", 0.22, 1.0, true)
		play_voice_grunt("greet")
		if _dialogue_ui_ref != null and _dialogue_ui_ref.has_method("get_current_node_data"):
			var start_data: Dictionary = _dialogue_ui_ref.get_current_node_data()
			if not start_data.is_empty():
				play_dialogue_choreography(start_data)
	else:
		_unbind_dialogue_ui_signals()
		clear_hand_item()
		if _anim_player:
			_play_role_idle(0.22)


func _bind_dialogue_ui_signals() -> void:
	var actor := _dialogue_actor_ref if (_dialogue_actor_ref != null and is_instance_valid(_dialogue_actor_ref)) else _player_ref
	if actor == null or not is_instance_valid(actor):
		return
	var dui: Node = actor.get("dialogue_ui") as Node
	if dui == null:
		return
	_dialogue_ui_ref = dui
	if dui.has_signal("dialogue_node_entered") and not dui.dialogue_node_entered.is_connected(_on_dialogue_node_entered):
		dui.dialogue_node_entered.connect(_on_dialogue_node_entered)
	if dui.has_signal("dialogue_action_triggered") and not dui.dialogue_action_triggered.is_connected(_on_npc_dialogue_action):
		dui.dialogue_action_triggered.connect(_on_npc_dialogue_action)


func _unbind_dialogue_ui_signals() -> void:
	if _dialogue_ui_ref != null and is_instance_valid(_dialogue_ui_ref):
		if _dialogue_ui_ref.has_signal("dialogue_node_entered") and _dialogue_ui_ref.dialogue_node_entered.is_connected(_on_dialogue_node_entered):
			_dialogue_ui_ref.dialogue_node_entered.disconnect(_on_dialogue_node_entered)
		if _dialogue_ui_ref.has_signal("dialogue_action_triggered") and _dialogue_ui_ref.dialogue_action_triggered.is_connected(_on_npc_dialogue_action):
			_dialogue_ui_ref.dialogue_action_triggered.disconnect(_on_npc_dialogue_action)
	_dialogue_ui_ref = null


func get_dialogue_camera_pose() -> Dictionary:
	var fy := get_facing_yaw()
	var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
	return {
		"pos": global_position + fwd * 1.62 + Vector3(0.0, 1.50, 0.0),
		"look_at": global_position + Vector3(0.0, 1.32, 0.0),
	}


func interact(actor: Node3D) -> void:
	if _is_dead or _is_hostile:
		return
	if actor:
		var to_a := actor.global_position - global_position
		set_facing_world_yaw(atan2(to_a.x, to_a.z), 1.0)

	if npc_role == "blacksmith" and actor and actor.has_method("open_blacksmith_menu"):
		if _anim_player and _anim_player.has_animation(&"UAL2/Yes"):
			_play_anim(&"UAL2/Yes", 0.16, 1.0, true)
			_react_ticks = 60
		actor.open_blacksmith_menu(self)
		return
	if npc_role == "merchant" and actor and actor.has_method("open_shop_menu"):
		if _anim_player and _anim_player.has_animation(&"UAL2/Yes"):
			_play_anim(&"UAL2/Yes", 0.16, 1.0, true)
			_react_ticks = 60
		actor.open_shop_menu(self)
		return

	if is_dedicated_npc and actor and actor.has_method("start_dedicated_dialogue"):
		_dialogue_actor_ref = actor
		actor.start_dedicated_dialogue(self, npc_name, _get_effective_tree())
		return

	if has_shop and actor and actor.has_method("open_shop_menu"):
		anim_custom("yes", 54)
		actor.open_shop_menu(self)
		return

	if ambient_lines.size() > 0 and _bubble:
		_bubble.text = "\"%s\"" % ambient_lines[_line_idx % ambient_lines.size()]
		_line_idx += 1
		_bubble_ticks = 135
		if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Rail_Call"):
			_play_anim(&"UAL2/Idle_Rail_Call", 0.18, 1.0, true)
			_react_ticks = 66


func take_hit(damage: float, attacker: Node3D, impact: Dictionary = {}, hit_point: Vector3 = Vector3.INF, hit_dir: Vector3 = Vector3.ZERO) -> void:
	if _is_dead:
		return

	var was_peaceful := not _is_hostile
	_is_hostile = true
	clear_hand_item()
	hp = maxf(0.0, hp - maxf(1.0, damage))
	HitboxDebug.log("COMBAT", "NPC %s hit -%.0f (HP %.0f/%.0f)" % [npc_name, damage, hp, max_hp])

	_trail_hold_ticks = 12
	if _damage_hold_ticks > 0:
		_damage_accum += damage
	else:
		_damage_accum = damage
	_damage_hold_ticks = 48
	_damage_alpha = 1.0
	if _damage_label:
		_damage_label.text = "-%d" % int(roundf(_damage_accum))
		_damage_label.modulate = Color(0.84, 0.78, 0.68, 1.0)
	if _hp_bar_pivot:
		_hp_bar_pivot.visible = true
	if _bubble:
		_bubble.visible = false

	var strike_dir := hit_dir
	if attacker:
		var to_atk := attacker.global_position - global_position
		set_facing_world_yaw(atan2(to_atk.x, to_atk.z), 1.0)
		if strike_dir.length_squared() < 0.001:
			var away := global_position - attacker.global_position
			away.y = 0.0
			strike_dir = away.normalized() if away.length_squared() > 0.001 else Vector3.FORWARD

	var blood_pos := hit_point if hit_point.is_finite() else (global_position + Vector3(0.0, 1.08, 0.0))
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var is_rip_vfx := bool(impact.get("is_riposte", false))
	var blood_intensity := clampf(0.85 + damage / 48.0 + (0.45 if is_rip_vfx else 0.0) + (0.25 if hp <= 0.0 else 0.0), 0.85, 1.70)
	PsxBloodBurstScript.spawn_at(vfx_parent, blood_pos, strike_dir, blood_intensity)

	var hs_frames := clampi(int(impact.get("hit_stop_frames", 2)), 1, 5)
	_hit_stop_ticks = maxi(_hit_stop_ticks, hs_frames)
	_last_impact_pushed = bool(impact.get("pushes_back", false))
	if _last_impact_pushed:
		_pending_pushback_vel = impact.get("pushback_velocity", Vector3.ZERO)
		_pending_pushback_ticks = maxi(1, int(impact.get("pushback_ticks", 8)))
	else:
		_pending_pushback_vel = Vector3.ZERO
		_pending_pushback_ticks = 0
		_pushback_vel = Vector3.ZERO
		_pushback_ticks = 0

	if _telegraph_orb:
		_telegraph_orb.visible = false
	_hurt_flash_ticks = 6 + hs_frames
	_trigger_hit_flash(4 + hs_frames)

	if hp <= 0.0:
		_die(attacker)
		return

	if was_peaceful:
		var bark := "DEFEND YOURSELF!"
		if npc_role == "blacksmith":
			bark = "YOU'LL TASTE IRON!"
		elif npc_role == "merchant":
			bark = "THIEF! GUARDS!"
		elif "old man" in npc_name.to_lower() or "halvard" in npc_name.to_lower() or "keeper" in npc_name.to_lower():
			bark = "FOOLISH WANDERER..."
		_set_status(bark, Color(1.0, 0.42, 0.30), 48)

	var is_mini_stagger := bool(impact.get("mini_stagger", false))
	var is_riposte_hit := bool(impact.get("is_riposte", false))
	_last_impact_mini_staggered = is_mini_stagger

	var poise_dmg := float(impact.get("poise_damage", 18.0))
	if not is_riposte_hit and _riposte_open_ticks <= 0 and poise_dmg > 0.0:
		poise = maxf(0.0, poise - poise_dmg)
		_poise_regen_delay = 120
		if poise <= 0.0:
			poise = max_poise
			_state = "staggered"
			_state_ticks = 28
			_cooldown_ticks = maxi(_cooldown_ticks, 34)
			_set_status("STAGGERED!", Color(1.0, 0.84, 0.42), 28)
			var sb_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
			_play_anim(sb_clip, 0.06, 1.08, true)
			if _anim_player and _hit_stop_ticks > 0:
				_anim_player.speed_scale = 0.0
			return

	if is_riposte_hit or is_mini_stagger:
		_state = "staggered"
		_state_ticks = 28
		_cooldown_ticks = maxi(_cooldown_ticks, 34)
		var stag_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
		_play_anim(stag_clip, 0.06, 1.12, true)
	else:
		_state = "hurt"
		_state_ticks = 18
		_cooldown_ticks = maxi(_cooldown_ticks, 30)
		var hurt_clip: StringName = &"MeleeLib/Hurt1" if (_anim_player and _anim_player.has_animation(&"MeleeLib/Hurt1")) else &"UAL/Hit_Chest"
		_play_anim(hurt_clip, 0.06, 0.90, true)
	if _anim_player and _hit_stop_ticks > 0:
		_anim_player.speed_scale = 0.0


func _die(killer: Node3D) -> void:
	_is_dead = true
	_is_hostile = false
	_state = "dead"
	remove_from_group("interactable")
	if _last_impact_pushed and _pending_pushback_ticks > 0:
		_pushback_vel = _pending_pushback_vel
		_pushback_ticks = _pending_pushback_ticks
		_pushback_total_ticks = _pending_pushback_ticks
		_pending_pushback_vel = Vector3.ZERO
		_pending_pushback_ticks = 0
	else:
		velocity = Vector3.ZERO
	_hit_stop_ticks = 0
	if _visual:
		_visual.position = Vector3.ZERO
	if _telegraph_orb:
		_telegraph_orb.visible = false
	if _riposte_orb:
		_riposte_orb.visible = false
	if _hp_bar_pivot:
		_hp_bar_pivot.visible = false
	if _bubble:
		_bubble.visible = false
	if _hurtbox_vis:
		_hurtbox_vis.visible = false
	if _body_col and _pushback_ticks <= 0:
		_body_col.disabled = true

	var killer_actor: Node = killer if killer != null else _player_ref
	if killer_actor and is_instance_valid(killer_actor) and killer_actor.has_method("grant_currency") and (reward_withershards > 0 or reward_coins > 0):
		var msg := "+%d WITHERSHARDS" % reward_withershards if reward_coins <= 0 else "+%d WITHERSHARDS  ·  +%d COINS" % [reward_withershards, reward_coins]
		killer_actor.grant_currency(reward_withershards, reward_coins, msg)

	var drop_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var pool_id := LootTableScript.resolve_npc_pool_id(self)
	LootTableScript.spawn_corpse_loot_for(pool_id, self, drop_parent, killer_actor, npc_name)
	HitboxDebug.log("COMBAT", "NPC %s slain (pool=%s)" % [npc_name, pool_id])

	# Special Withershard projection emerald dissolve puff if The Island Keeper is slain
	if pool_id == "npc_island_keeper" and drop_parent != null:
		_spawn_emerald_dissolve_puff(drop_parent, global_position)

	_play_anim(&"MeleeLib/Die1", 0.08, 1.0, true)
	npc_defeated.emit(self, killer)


func _spawn_emerald_dissolve_puff(parent: Node, world_pos: Vector3) -> void:
	var burst := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.70
	sm.height = 1.75
	sm.radial_segments = 8
	sm.rings = 4
	burst.mesh = sm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.46, 1.0, 0.74, 0.78)
	burst.material_override = bmat
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(burst)
	burst.global_position = world_pos + Vector3(0.0, 1.0, 0.0)
	var tw := burst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3(2.4, 1.9, 2.4), 0.55)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.58)
	tw.chain().tween_callback(burst.queue_free)


func _get_effective_tree() -> Dictionary:
	var base_tree: Dictionary
	if not dialogue_tree.is_empty():
		base_tree = dialogue_tree.duplicate(true)
	else:
		base_tree = {
			"start": {
				"text": "You woke near the Soul Shrine again. Most folk in Witherfeld forget when the air goes cold, yet here you stand.",
				"npc_anim": "greet",
				"voice_grunt": "greet",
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
	# Modular shop toggle: any dedicated NPC with has_shop = true automatically offers trade!
	if has_shop and base_tree.has("start") and base_tree["start"] is Dictionary:
		var start_node: Dictionary = base_tree["start"]
		var choices: Array = start_node.get("choices", [])
		var already_has_shop := false
		for cv in choices:
			if cv is Dictionary and str((cv as Dictionary).get("action", "")) == "open_npc_shop":
				already_has_shop = true
				break
		if not already_has_shop:
			var insert_at := maxi(0, choices.size() - 1)
			choices.insert(insert_at, {"tag": "[Trade]", "text": "Show me what goods you carry.", "action": "open_npc_shop", "next": ""})
			start_node["choices"] = choices
	return base_tree


func _physics_process(delta: float) -> void:
	if _hit_flash_ticks > 0:
		if _hit_stop_ticks <= 0:
			_hit_flash_ticks -= 1
		_sync_hit_flash()

	if _is_dead:
		if _pushback_ticks > 0:
			var dt_t := float(_pushback_ticks) / float(maxi(1, _pushback_total_ticks))
			velocity.x = _pushback_vel.x * dt_t
			velocity.z = _pushback_vel.z * dt_t
			velocity.y = 0.0 if is_on_floor() else velocity.y - 24.0 * delta
			_pushback_ticks -= 1
			move_and_slide()
			if _pushback_ticks <= 0 and _body_col:
				_body_col.disabled = true
		return

	if _hit_stop_ticks > 0:
		_hit_stop_ticks -= 1
		if _anim_player:
			_anim_player.speed_scale = 0.0
		if _visual:
			var j := 0.024 if (_hit_stop_ticks % 2 == 0) else -0.024
			_visual.position = Vector3(j, 0.0, -j * 0.6)
		if _hit_stop_ticks == 0:
			if _visual:
				_visual.position = Vector3.ZERO
			if _anim_player:
				_anim_player.speed_scale = _saved_anim_speed
			if _pending_pushback_ticks > 0:
				_pushback_vel = _pending_pushback_vel
				_pushback_ticks = _pending_pushback_ticks
				_pushback_total_ticks = _pending_pushback_ticks
				_pending_pushback_vel = Vector3.ZERO
				_pending_pushback_ticks = 0
		_sync_health_bar(delta)
		return

	if not is_on_floor():
		velocity.y -= 24.0 * delta

	if _status_clear_ticks > 0:
		_status_clear_ticks -= 1
		if _status_clear_ticks == 0 and _status_label:
			_status_label.text = ""
	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1
	if _cooldown_ticks > 0 and _state != "hurt" and _state != "staggered" and _state != "riposte_open":
		_cooldown_ticks -= 1
	if _poise_regen_delay > 0:
		_poise_regen_delay -= 1
	elif poise < max_poise and _riposte_open_ticks <= 0:
		poise = minf(max_poise, poise + 14.0 * delta)

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D

	if _state == "riposte_locked":
		velocity.x = 0.0
		velocity.z = 0.0
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "chase"
		move_and_slide()
		_sync_health_bar(delta)
		return

	if _state == "riposte_open":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_riposte_open_ticks -= 1
		if _riposte_orb:
			_riposte_orb.visible = _riposte_open_ticks > 0
		if _riposte_open_ticks <= 0:
			_riposte_from_parry = false
			_state = "chase"
			if _riposte_orb:
				_riposte_orb.visible = false
		move_and_slide()
		_sync_health_bar(delta)
		return

	if _state == "hurt" or _state == "staggered":
		if _pushback_ticks > 0:
			var t := float(_pushback_ticks) / float(maxi(1, _pushback_total_ticks))
			velocity.x = _pushback_vel.x * t
			velocity.z = _pushback_vel.z * t
			_pushback_ticks -= 1
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "chase" if _is_hostile else "peaceful"
		move_and_slide()
		_sync_health_bar(delta)
		return

	if _is_hostile:
		_step_hostile_self_defense(delta)
		move_and_slide()
		_sync_health_bar(delta)
		if _hurtbox_vis:
			_hurtbox_vis.visible = HitboxDebug.enabled and not _is_dead
		return

	# Peaceful ambient/story NPC idle behavior
	velocity.x = 0.0
	velocity.z = 0.0
	move_and_slide()

	if _in_dialogue and _dialogue_gesture_ticks > 0:
		_dialogue_gesture_ticks -= 1
		if _dialogue_gesture_ticks == 0 and _anim_player and _anim_player.has_animation(&"UAL/Idle_Talking"):
			_play_anim(&"UAL/Idle_Talking", 0.20, 1.0, true)

	if _react_ticks > 0:
		_react_ticks -= 1
		if _react_ticks == 0 and not _in_dialogue:
			_play_role_idle(0.24)

	if not is_dedicated_npc and _bubble_ticks > 0:
		_bubble_ticks -= 1
		if _bubble_ticks == 0 and _bubble:
			_bubble.text = _get_default_bubble_text()

	if not _in_dialogue and _player_ref and global_position.distance_to(_player_ref.global_position) < 5.5:
		var to_p := _player_ref.global_position - global_position
		set_facing_world_yaw(atan2(to_p.x, to_p.z), clampf(5.0 * delta, 0.0, 1.0))

	_sync_health_bar(delta)
	if _hurtbox_vis:
		_hurtbox_vis.visible = HitboxDebug.enabled and not _in_dialogue


func _step_hostile_self_defense(delta: float) -> void:
	var player_alive := _player_ref != null and is_instance_valid(_player_ref) and not ("_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")))
	if not player_alive:
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_play_anim(&"UAL/Idle", 0.20, 1.0)
		return

	var to_player := _player_ref.global_position - global_position
	to_player.y = 0.0
	var dist_player := to_player.length()

	if _state == "windup":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if dist_player > 0.1:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(9.0 * delta, 0.0, 1.0))
		if _telegraph_orb:
			_telegraph_orb.visible = true
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "strike"
			_state_ticks = 6
			_hit_applied = false
			_play_anim(&"UAL2/Melee_Hook_Full", 0.07, 1.06, true)
		return

	if _state == "strike":
		if _telegraph_orb:
			_telegraph_orb.visible = false
		var strike_yaw := get_facing_yaw()
		var fwd := Vector3(sin(strike_yaw), 0.0, cos(strike_yaw))
		velocity.x = fwd.x * 2.5
		velocity.z = fwd.z * 2.5
		var strike_center := global_position + fwd * 1.15 + Vector3(0.0, 1.10, 0.0)
		if not _hit_applied and _player_ref:
			var player_torso := _player_ref.global_position + Vector3(0.0, 0.95, 0.0)
			if strike_center.distance_to(player_torso) <= 1.40:
				_hit_applied = true
				if _player_ref.has_method("take_hit"):
					var outcome: String = str(_player_ref.take_hit(attack_damage, self))
					if outcome == "parried":
						return
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "recover"
			_state_ticks = 18
			_cooldown_ticks = 34
		return

	if _state == "recover":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "chase"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		return

	# Chase & engage player facing strictly forward (zero moonwalk!)
	var dist_home := Vector2(global_position.x - _spawn_pos.x, global_position.z - _spawn_pos.z).length()
	if dist_player <= attack_range and _cooldown_ticks <= 0:
		set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(10.0 * delta, 0.0, 1.0))
		_state = "windup"
		_state_ticks = 16
		_play_anim(&"MeleeLib/Guarding", 0.10, 1.0, true)
	elif dist_player > attack_range * 0.85 and dist_player <= 18.0 and dist_home < 22.0:
		var dir := to_player.normalized()
		set_facing_world_yaw(atan2(dir.x, dir.z), clampf(11.0 * delta, 0.0, 1.0))
		var fy := get_facing_yaw()
		var align := Vector3(sin(fy), 0.0, cos(fy)).dot(dir)
		var move_scale := clampf((align - 0.50) / 0.50, 0.0, 1.0)
		velocity.x = dir.x * move_speed * move_scale
		velocity.z = dir.z * move_speed * move_scale
		_play_anim(&"UAL/Walk_Relaxed" if move_scale > 0.25 else &"UAL/Idle", 0.18, 1.02)
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if dist_player > 0.1:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(6.0 * delta, 0.0, 1.0))
		_play_anim(&"UAL/Idle", 0.18, 1.0)
