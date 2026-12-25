extends CharacterBody3D

const MANNYQUIN_SCENE: PackedScene = preload("res://assets/characters/mannyquin.glb")
const MELEE_LIB: AnimationLibrary = preload("res://assets/animations/MeleeLib.res")
const UAL_LIB: AnimationLibrary = preload("res://assets/animations/UAL_Standard.res")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

@export var entity_name: String = "Training Dummy"
@export var is_sparring_ai: bool = false
@export var max_hp: float = 100.0
@export var move_speed: float = 2.4
@export var aggro_range: float = 9.5
@export var attack_range: float = 2.3
@export var patrol_radius: float = 4.5
@export var cloak_color: Color = Color(0.32, 0.12, 0.14)
@export var armor_visible: bool = true
@export var reward_withershards: int = 75
@export var reward_coins: int = 20

const BAR_WIDTH: float = 1.12
const BAR_HEIGHT: float = 0.095

var hp: float = 100.0
var _spawn_pos: Vector3 = Vector3.ZERO
var _body_col: CollisionShape3D = null
var _is_dead: bool = false
var _spawn_yaw: float = 0.0
var _visual: Node3D = null
var _anim_player: AnimationPlayer = null
var _hp_bar_pivot: Node3D = null
var _hp_fill_anchor: Node3D = null
var _hp_trail_anchor: Node3D = null
var _damage_label: Label3D = null
var _status_label: Label3D = null
var _telegraph_orb: MeshInstance3D = null
var _hurtbox_vis: MeshInstance3D = null
var _attack_hitbox_vis: MeshInstance3D = null
var _hurt_flash_ticks: int = 0
var _current_anim: StringName = &""
var _player_ref: Node3D = null

# Health bar delayed trail & rolling "-XX" damage text (30 TPS)
var _trail_ratio: float = 1.0
var _trail_hold_ticks: int = 0
var _damage_accum: float = 0.0
var _damage_hold_ticks: int = 0
var _damage_alpha: float = 0.0
var _reset_hp_ticks: int = 0

# 30 TPS integer state timers
var _state: String = "idle" # idle, patrol, chase, windup, strike, recover, hurt, staggered
var _state_ticks: int = 0
var _cooldown_ticks: int = 0
var _status_clear_ticks: int = 0
var _patrol_dir: float = 1.0
var _hit_applied: bool = false


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_spawn_pos = global_position
	_spawn_yaw = rotation.y
	_build_body()


func is_dead() -> bool:
	return _is_dead


func is_engaged_with_player() -> bool:
	if _is_dead or not is_sparring_ai or _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if _state in ["windup", "strike", "recover", "hurt", "staggered"]:
		return true
	var dist_home := Vector2(global_position.x - _spawn_pos.x, global_position.z - _spawn_pos.z).length()
	var to_p := _player_ref.global_position - global_position
	to_p.y = 0.0
	return to_p.length() <= aggro_range and dist_home < 13.0


func reset_for_shrine_respawn() -> void:
	_is_dead = false
	hp = max_hp
	_trail_ratio = 1.0
	_trail_hold_ticks = 0
	_damage_accum = 0.0
	_damage_hold_ticks = 0
	_damage_alpha = 0.0
	_reset_hp_ticks = 0
	_state = "idle"
	_state_ticks = 0
	_cooldown_ticks = 0
	_status_clear_ticks = 0
	_hurt_flash_ticks = 0
	velocity = Vector3.ZERO
	global_position = _spawn_pos
	if _visual:
		_visual.rotation.y = _spawn_yaw
	if _body_col:
		_body_col.disabled = false
	if _hp_bar_pivot:
		_hp_bar_pivot.visible = true
	if _telegraph_orb:
		_telegraph_orb.visible = false
	if _damage_label:
		_damage_label.text = ""
	if _status_label:
		_status_label.text = ""
	_play_anim(&"UAL/Idle", 0.0, 1.0, true)


func _build_body() -> void:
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

	var model := MANNYQUIN_SCENE.instantiate()
	model.name = "Model"
	_visual.add_child(model)

	var skel := model.get_node_or_null("godot_rig/GeneralSkeleton")
	if skel:
		var skin_mat := StandardMaterial3D.new()
		skin_mat.albedo_color = Color(0.55, 0.52, 0.48) if not is_sparring_ai else Color(0.66, 0.56, 0.48)
		skin_mat.roughness = 0.90

		var cloth_mat := StandardMaterial3D.new()
		cloth_mat.albedo_color = cloak_color
		cloth_mat.roughness = 0.92

		var armor_mat := StandardMaterial3D.new()
		armor_mat.albedo_color = Color(0.22, 0.24, 0.27)
		armor_mat.metallic = 0.40
		armor_mat.roughness = 0.68

		for child_name in ["Hair", "Lashes"]:
			var n := skel.get_node_or_null(child_name) as Node3D
			if n:
				n.visible = false

		var helm := skel.get_node_or_null("Helm") as MeshInstance3D
		if helm:
			helm.visible = armor_visible
			helm.set_surface_override_material(0, armor_mat)

		var armor := skel.get_node_or_null("Armor") as MeshInstance3D
		if armor:
			armor.visible = armor_visible
			armor.set_surface_override_material(0, armor_mat)

		var body_mesh := skel.get_node_or_null("MannyQuinn") as MeshInstance3D
		if body_mesh:
			body_mesh.set_surface_override_material(0, skin_mat)
			if body_mesh.get_surface_override_material_count() > 1:
				body_mesh.set_surface_override_material(1, cloth_mat)

	_anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _anim_player:
		_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		if not _anim_player.has_animation_library(&"UAL"):
			_anim_player.add_animation_library(&"UAL", UAL_LIB)
		if not _anim_player.has_animation_library(&"MeleeLib"):
			_anim_player.add_animation_library(&"MeleeLib", MELEE_LIB)
		_anim_player.playback_default_blend_time = 0.16
		_play_anim(&"UAL/Idle", 0.0, 1.0)

	# High-contrast emissive combat telegraph cue (per VISUAL_STYLE spec!)
	_telegraph_orb = MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.18
	orb_mesh.height = 0.36
	orb_mesh.radial_segments = 8
	orb_mesh.rings = 4
	_telegraph_orb.mesh = orb_mesh
	var tele_mat := StandardMaterial3D.new()
	tele_mat.albedo_color = Color(1.0, 0.32, 0.18)
	tele_mat.emission_enabled = true
	tele_mat.emission = Color(1.0, 0.25, 0.12)
	tele_mat.emission_energy_multiplier = 3.2
	tele_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_orb.material_override = tele_mat
	_telegraph_orb.position = Vector3(0.0, 1.55, 0.45)
	_telegraph_orb.visible = false
	_visual.add_child(_telegraph_orb)

	# Visual hurtbox capsule & forward attack hitbox sphere (toggled via F3 / Select)
	_hurtbox_vis = HitboxDebug.create_capsule_mesh(0.36, 1.78, HitboxDebug.COL_HURTBOX_ENEMY)
	_hurtbox_vis.name = "EnemyHurtboxVis"
	_hurtbox_vis.position.y = 0.89
	add_child(_hurtbox_vis)

	_attack_hitbox_vis = HitboxDebug.create_sphere_mesh(1.10, HitboxDebug.COL_HITBOX_ACTIVE)
	_attack_hitbox_vis.name = "EnemyAttackHitboxVis"
	_attack_hitbox_vis.position = Vector3(0.0, 1.10, 1.20)
	_attack_hitbox_vis.visible = false
	_visual.add_child(_attack_hitbox_vis)

	# World-space 3D Health Bar + delayed gold trail + "-XX" damage text directly underneath
	_build_health_bar()


func _build_health_bar() -> void:
	_hp_bar_pivot = Node3D.new()
	_hp_bar_pivot.name = "HealthBarPivot"
	_hp_bar_pivot.position = Vector3(0.0, 2.18, 0.0)
	add_child(_hp_bar_pivot)

	# Dark obsidian frame/background
	var bg := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(BAR_WIDTH + 0.05, BAR_HEIGHT + 0.04)
	bg.mesh = bg_q
	bg.material_override = _make_bar_mat(Color(0.05, 0.055, 0.065, 0.90), 0)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_pivot.add_child(bg)

	# Delayed amber-gold damage trail bar (anchored left edge so scale.x drains right -> left)
	_hp_trail_anchor = Node3D.new()
	_hp_trail_anchor.position = Vector3(-BAR_WIDTH * 0.5, 0.0, 0.004)
	_hp_bar_pivot.add_child(_hp_trail_anchor)
	var trail_mi := MeshInstance3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	trail_mi.mesh = tq
	trail_mi.position.x = BAR_WIDTH * 0.5
	trail_mi.material_override = _make_bar_mat(Color(0.86, 0.64, 0.24, 0.96), 1)
	trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_trail_anchor.add_child(trail_mi)

	# Active crimson HP fill bar
	_hp_fill_anchor = Node3D.new()
	_hp_fill_anchor.position = Vector3(-BAR_WIDTH * 0.5, 0.0, 0.008)
	_hp_bar_pivot.add_child(_hp_fill_anchor)
	var fill_mi := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	fill_mi.mesh = fq
	fill_mi.position.x = BAR_WIDTH * 0.5
	fill_mi.material_override = _make_bar_mat(Color(0.76, 0.14, 0.16, 1.0), 2)
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_fill_anchor.add_child(fill_mi)

	# Enemy Name above bar
	var name_lbl := Label3D.new()
	name_lbl.position = Vector3(0.0, 0.13, 0.008)
	name_lbl.font_size = 24
	name_lbl.outline_size = 7
	name_lbl.modulate = Color(0.92, 0.92, 0.88)
	name_lbl.text = entity_name
	_hp_bar_pivot.add_child(name_lbl)

	# Damage delta text ("-14", "-32", etc.) directly underneath the health bar
	_damage_label = Label3D.new()
	_damage_label.name = "DamageLabel"
	_damage_label.position = Vector3(BAR_WIDTH * 0.5, -0.14, 0.01)
	_damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_damage_label.font_size = 30
	_damage_label.outline_size = 8
	_damage_label.modulate = Color(1.0, 0.42, 0.34, 0.0)
	_damage_label.text = ""
	_hp_bar_pivot.add_child(_damage_label)

	# Transient combat feedback tag above name ("TELEGRAPH!", "DODGED (i-frame!)", "PARRIED!")
	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 0.31, 0.008)
	_status_label.font_size = 26
	_status_label.outline_size = 8
	_status_label.text = ""
	_hp_bar_pivot.add_child(_status_label)


func _make_bar_mat(col: Color, prio: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.render_priority = prio
	return mat


func _sync_health_bar(delta: float) -> void:
	if _hp_bar_pivot:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_hp_bar_pivot.global_basis = cam.global_basis

	if _reset_hp_ticks > 0:
		_reset_hp_ticks -= 1
		if _reset_hp_ticks == 0 and hp <= 0.0:
			hp = max_hp
			_trail_ratio = 1.0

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
			_damage_label.modulate = Color(1.0, 0.42, 0.34, _damage_alpha)
			if _damage_alpha <= 0.001:
				_damage_label.text = ""
				_damage_accum = 0.0


func _play_anim(anim_name: StringName, blend: float = 0.16, speed: float = 1.0, force: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if force or _current_anim != anim_name:
		_current_anim = anim_name
		_anim_player.play(anim_name, blend)
	_anim_player.speed_scale = speed


func _set_status(text: String, col: Color, clear_after_ticks: int = 36) -> void:
	if _status_label:
		_status_label.text = text
		_status_label.modulate = col
	_status_clear_ticks = clear_after_ticks


func take_hit(damage: float, attacker: Node3D) -> void:
	if _is_dead:
		return
	hp = maxf(0.0, hp - damage)
	_trail_hold_ticks = 12
	if _damage_hold_ticks > 0:
		_damage_accum += damage
	else:
		_damage_accum = damage
	_damage_hold_ticks = 48 # 1.6s at 30 TPS
	_damage_alpha = 1.0
	if _damage_label:
		_damage_label.text = "-%d" % int(roundf(_damage_accum))
		_damage_label.modulate = Color(1.0, 0.42, 0.34, 1.0)

	if attacker:
		var to_atk := attacker.global_position - global_position
		_visual.rotation.y = atan2(to_atk.x, to_atk.z)

	_telegraph_orb.visible = false
	_hurt_flash_ticks = 6

	if hp <= 0.0:
		if is_sparring_ai:
			_is_dead = true
			_state = "dead"
			velocity = Vector3.ZERO
			if _body_col:
				_body_col.disabled = true
			if _hp_bar_pivot:
				_hp_bar_pivot.visible = false
			if attacker and attacker.has_method("grant_currency"):
				attacker.grant_currency(reward_withershards, reward_coins, "+%d WITHERSHARDS  ·  +%d COINS" % [reward_withershards, reward_coins])
			_play_anim(&"MeleeLib/Die1", 0.08, 1.0, true)
			return
		else:
			# Immortal Training Dummy resets after brief beat and grants practice shards
			_reset_hp_ticks = 24
			if attacker and attacker.has_method("grant_currency"):
				attacker.grant_currency(15, 0)

	_state = "hurt"
	_state_ticks = 14
	_play_anim(&"MeleeLib/Hurt1", 0.08, 1.25, true)


func _physics_process(delta: float) -> void:
	if _is_dead:
		if _hurtbox_vis:
			_hurtbox_vis.visible = false
		if _attack_hitbox_vis:
			_attack_hitbox_vis.visible = false
		return

	if not is_on_floor():
		velocity.y -= 24.0 * delta

	if _status_clear_ticks > 0:
		_status_clear_ticks -= 1
		if _status_clear_ticks == 0 and _status_label:
			_status_label.text = ""

	if _cooldown_ticks > 0:
		_cooldown_ticks -= 1
	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D

	if _state == "hurt" or _state == "staggered":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "idle"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		move_and_slide()
		_sync_health_bar(delta)
		_update_hitbox_visuals()
		return

	if not is_sparring_ai:
		velocity.x = 0.0
		velocity.z = 0.0
		_play_anim(&"UAL/Idle", 0.18, 1.0)
		move_and_slide()
		_sync_health_bar(delta)
		_update_hitbox_visuals()
		return

	_step_sparring_ai(delta)
	move_and_slide()
	_sync_health_bar(delta)
	_update_hitbox_visuals()


func _step_sparring_ai(delta: float) -> void:
	var dist_player := INF
	var to_player := Vector3.ZERO
	if _player_ref:
		to_player = _player_ref.global_position - global_position
		to_player.y = 0.0
		dist_player = to_player.length()

	# 1. Active combat attack timeline (30 TPS):
	#    windup: 18 ticks (0.60s bright red telegraph) -> strike: 6 active ticks -> recover: 18 ticks
	if _state == "windup":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if dist_player > 0.1:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to_player.x, to_player.z), clampf(8.0 * delta, 0.0, 1.0))
		_telegraph_orb.visible = true
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "strike"
			_state_ticks = 6
			_hit_applied = false
			_play_anim(&"UAL/Punch_Cross", 0.08, 1.25, true)
		return

	if _state == "strike":
		_telegraph_orb.visible = false
		var fwd := Vector3(sin(_visual.rotation.y), 0.0, cos(_visual.rotation.y))
		velocity.x = fwd.x * 2.6
		velocity.z = fwd.z * 2.6
		var strike_center := global_position + fwd * 1.20 + Vector3(0.0, 1.10, 0.0)
		if not _hit_applied and _player_ref:
			var player_torso := _player_ref.global_position + Vector3(0.0, 0.95, 0.0)
			if strike_center.distance_to(player_torso) <= 1.10 + 0.36:
				_hit_applied = true
				if _player_ref.has_method("take_hit"):
					var outcome: String = str(_player_ref.take_hit(15.0, self))
					if outcome == "dodged":
						_set_status("DODGED (i-frame!)", Color(0.35, 1.0, 0.68), 42)
					elif outcome == "parried":
						_set_status("PARRIED!", Color(1.0, 0.90, 0.32), 54)
						_state = "staggered"
						_state_ticks = 34
						_play_anim(&"MeleeLib/Hurt2", 0.08, 0.85, true)
						return
					elif outcome == "blocked":
						_set_status("BLOCKED!", Color(0.68, 0.86, 1.0), 36)
					elif outcome == "guard_break":
						_set_status("GUARD BREAK!", Color(1.0, 0.56, 0.24), 48)
					elif outcome == "dead":
						_set_status("", Color.WHITE, 1)
					else:
						_set_status("HIT PLAYER!", Color(1.0, 0.34, 0.28), 42)
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "recover"
			_state_ticks = 20
			_cooldown_ticks = 36
		return

	if _state == "recover":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "idle"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		return

	# 2. Chase & attack when player is in sparring zone (without leash-running across the whole map)
	var dist_home := Vector2(global_position.x - _spawn_pos.x, global_position.z - _spawn_pos.z).length()
	if _player_ref and dist_player <= aggro_range and dist_home < 13.0:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to_player.x, to_player.z), clampf(8.0 * delta, 0.0, 1.0))
		if dist_player <= attack_range and _cooldown_ticks <= 0:
			_state = "windup"
			_state_ticks = 18
			_set_status("TELEGRAPH!", Color(1.0, 0.45, 0.24), 20)
			_play_anim(&"MeleeLib/Guarding", 0.12, 1.0, true)
			return
		elif dist_player > attack_range * 0.85:
			var dir := to_player.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
			_play_anim(&"UAL/Walk_Relaxed", 0.18, 1.05)
			return
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			_play_anim(&"UAL/Idle", 0.18, 1.0)
			return

	# 3. Calm patrol loop around spawn anchor
	var target_x := _spawn_pos.x + _patrol_dir * patrol_radius
	var to_wp := Vector3(target_x - global_position.x, 0.0, _spawn_pos.z - global_position.z)
	if to_wp.length() < 0.45:
		_patrol_dir *= -1.0
	else:
		var dir := to_wp.normalized()
		velocity.x = dir.x * (move_speed * 0.65)
		velocity.z = dir.z * (move_speed * 0.65)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), clampf(6.0 * delta, 0.0, 1.0))
		_play_anim(&"UAL/Walk_Relaxed", 0.20, 0.78)


func _update_hitbox_visuals() -> void:
	var show_dbg := HitboxDebug.enabled
	if _hurtbox_vis:
		_hurtbox_vis.visible = show_dbg
		if show_dbg:
			var hmat := _hurtbox_vis.material_override as StandardMaterial3D
			if hmat:
				hmat.albedo_color = HitboxDebug.COL_HURTBOX_HIT_FLASH if _hurt_flash_ticks > 0 else HitboxDebug.COL_HURTBOX_ENEMY

	if _attack_hitbox_vis:
		var show_atk := show_dbg and (_state == "windup" or _state == "strike")
		_attack_hitbox_vis.visible = show_atk
		if show_atk:
			var amat := _attack_hitbox_vis.material_override as StandardMaterial3D
			if amat:
				amat.albedo_color = HitboxDebug.COL_HITBOX_ACTIVE if _state == "strike" else HitboxDebug.COL_HITBOX_WINDUP
