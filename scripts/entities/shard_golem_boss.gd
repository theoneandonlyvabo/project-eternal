@tool
extends CharacterBody3D
class_name ShardGolemBoss

# First Boss: SHARD GOLEM
#   - Colossal stone + Withershard construct (~5x player bulk, ~6.4m towering hunched posture)
#   - 1000 HP, 650 kg mass (immovable against player weight pushback), slow, heavy, high-area moveset
#   - 4 distinct 30 TPS telegraphed attacks:
#       1. jab          : default forward fist smash
#       2. ground_smash : delayed overhead slam into forward cone AoE shockwave
#       3. spin         : wide 360+ deg sweeping arm spin hitting ONLY middle-to-upper body height (duckable via L3 Crouch!)
#       4. jump_smash   : heavy forward leap + radial landing impact smash
#   - Triggers dedicated Boss Fight mode (Top-Center Boss Bar + Boss Name + Combat State)

signal encounter_started(boss: Node3D)
signal boss_health_changed(current_hp: float, max_hp_val: float, delta_amount: float)
signal boss_defeated(boss: Node3D)
signal encounter_ended(boss: Node3D)

const GolemBuilder := preload("res://scripts/entities/shard_golem_builder.gd")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const PsxBloodBurstScript := preload("res://scripts/vfx/psx_blood_burst.gd")
const LootTableScript := preload("res://scripts/systems/loot_table.gd")

@export var boss_name: String = "SHARD GOLEM"
@export var boss_subtitle: String = "COLOSSUS OF WITHERED STONE"
@export var loot_pool_id: String = "boss_shard_golem"
@export var boss_scale_ratio: float = 5.0 # ~5x player scale -> drives proportional Boss Fight camera zoom-out!
@export var max_hp: float = 1000.0
@export var max_poise: float = 140.0
@export var parries_to_break: int = 3 # Big enemy/boss requires 3 clean parries (or poise break) before Riposte opens!
@export var body_weight: float = 520.0
@export var gear_weight: float = 130.0
@export var move_speed: float = 1.95
@export var turn_speed: float = 2.6
@export var encounter_radius: float = 17.5
@export var leash_radius: float = 34.0
@export var reward_withershards: int = 500
@export var reward_coins: int = 150

# Attack geometry constants (1 unit = 1m, tuned for 5x colossal silhouette!)
const JAB_RANGE: float = 6.2
const JAB_HALF_WIDTH: float = 1.75
const JAB_DAMAGE: float = 24.0

const GROUND_SMASH_RANGE: float = 10.6
const GROUND_SMASH_HALF_ANGLE_DEG: float = 36.0
const GROUND_SMASH_DAMAGE: float = 36.0

const SPIN_RADIUS: float = 6.5
const SPIN_MIN_Y: float = 1.48 # Mid-to-upper body band! Standing player (1.78m) is HIT; Crouching player (1.24m) DUCKS UNDER!
const SPIN_MAX_Y: float = 5.30
const SPIN_DAMAGE: float = 28.0

const JUMP_SMASH_RADIUS: float = 5.2
const JUMP_SMASH_APEX: float = 4.8
const JUMP_SMASH_DAMAGE: float = 40.0

var hp: float = 1000.0
var poise: float = 140.0
var _poise_regen_delay: int = 0
var _parry_count: int = 0
var _riposte_open_ticks: int = 0
var _riposte_from_parry: bool = false
var _riposte_orb: MeshInstance3D = null
var _is_dead: bool = false
var _sleep_frozen: bool = false
var _encounter_active: bool = false
var _spawn_pos: Vector3 = Vector3.ZERO
var _spawn_yaw: float = 0.0
var _player_ref: Node3D = null

# Rig & VFX nodes
var _rig: Dictionary = {}
var _visual: Node3D = null
var _body_col: CollisionShape3D = null
var _telegraph_root: Node3D = null
var _telegraph_cone: MeshInstance3D = null
var _telegraph_jab: MeshInstance3D = null
var _telegraph_spin_ring: MeshInstance3D = null
var _telegraph_jump_circle: MeshInstance3D = null
var _telegraph_mat: StandardMaterial3D = null
var _hurtbox_vis: MeshInstance3D = null

# Deterministic 30 TPS boss AI & animation state
var _state: String = "dormant" # dormant, awaken, chase, jab, ground_smash, spin, jump_smash, dead
var _state_tick: int = 0
var _cooldown_ticks: int = 0
var _hit_stop_ticks: int = 0
var _hurt_flash_ticks: int = 0
var _hit_flash_ticks: int = 0
var _hit_flash_mat: StandardMaterial3D = null
var _flash_meshes: Array[MeshInstance3D] = []
var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _hit_applied: bool = false
var _last_attack: String = ""
var _attack_cycle_idx: int = 0
var _last_impact_pushed: bool = false
var _last_impact_mini_staggered: bool = false
var _mini_stagger_ticks: int = 0

# Jump Smash trajectory state
var _jump_start_pos: Vector3 = Vector3.ZERO
var _jump_target_pos: Vector3 = Vector3.ZERO
var _active_corpse_loot: Node3D = null


func _ready() -> void:
	hp = max_hp
	poise = max_poise
	_spawn_pos = global_position
	var world_init_yaw := global_rotation.y if is_inside_tree() else rotation.y
	rotation.y = 0.0
	_spawn_yaw = world_init_yaw
	_build_boss()
	set_facing_world_yaw(_spawn_yaw, 1.0)
	PsxBlobShadow.attach_to(self, 2.55)
	if not Engine.is_editor_hint():
		add_to_group("enemies")
		add_to_group("bosses")
		add_to_group("damageable")


func is_riposte_vulnerable() -> bool:
	return not _is_dead and _state == "riposte_open" and _riposte_open_ticks > 0 and _riposte_from_parry


func is_sleep_frozen() -> bool:
	return _sleep_frozen


func set_sleep_frozen(frozen: bool) -> void:
	if _sleep_frozen == frozen:
		return
	_sleep_frozen = frozen
	process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	if _visual != null and is_instance_valid(_visual):
		_visual.visible = not frozen
	if frozen:
		_hide_all_telegraphs()
	if _body_col != null and is_instance_valid(_body_col):
		_body_col.disabled = frozen or _is_dead
	var bsh := get_node_or_null(PsxBlobShadow.NODE_NAME) as PsxBlobShadow
	if bsh != null:
		bsh.set_shadow_culled(frozen)


func get_riposte_range() -> float:
	return 5.0


func get_riposte_stand_distance() -> float:
	return 2.75


func begin_riposte_victim(attacker: Node3D) -> void:
	if _is_dead:
		return
	_state = "riposte_locked"
	_state_tick = 0
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	_hide_all_telegraphs()
	if _riposte_orb:
		_riposte_orb.visible = false
	velocity = Vector3.ZERO
	if attacker:
		var to_a := attacker.global_position - global_position
		set_facing_world_yaw(atan2(to_a.x, to_a.z), 1.0)


func receive_riposte_stage1(damage: float, attacker: Node3D, impact: Dictionary) -> void:
	if _is_dead:
		return
	var applied := maxf(1.0, damage)
	if hp - applied < 1.0:
		applied = maxf(0.0, hp - 1.0)
	if applied > 0.0:
		hp = maxf(1.0, hp - applied)
		boss_health_changed.emit(hp, max_hp, -applied)
	var strike_dir := (global_position - attacker.global_position) if attacker else Vector3.FORWARD
	strike_dir.y = 0.0
	strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else Vector3.FORWARD
	var spawn_p := global_position + Vector3(0.0, 2.35, 0.0)
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	PsxBloodBurstScript.spawn_at(vfx_parent, spawn_p, strike_dir, 1.25)
	_spawn_rock_chips(spawn_p, strike_dir, 8)
	var hs := clampi(int(impact.get("hit_stop_frames", 3)), 1, 5)
	_hit_stop_ticks = maxi(_hit_stop_ticks, hs)
	_trigger_hit_flash(4 + hs)
	_state = "riposte_locked"
	_state_tick = 0


func get_parry_count() -> int:
	return _parry_count


func on_parried_by_player(player: Node3D = null) -> void:
	_on_parried_by_player(player)


func _on_parried_by_player(player: Node3D) -> void:
	if _is_dead or _state == "riposte_open":
		return
	_parry_count += 1
	_poise_regen_delay = 180
	poise = maxf(0.0, poise - (max_poise / float(maxi(1, parries_to_break))))
	_hide_all_telegraphs()
	_hit_applied = true
	_spawn_rock_chips(global_position + Vector3(0.0, 2.5, 0.0), Vector3.UP, 10)
	if _parry_count >= parries_to_break:
		_enter_boss_riposte_open(player)
	else:
		# Recoil briefly — needs more parries before colossal boss kneels for Riposte!
		_mini_stagger_ticks = 14
		_state = "chase"
		_state_tick = 0
		_cooldown_ticks = 22
		if player and player.has_signal("banner_requested"):
			player.banner_requested.emit("PARRY %d/%d  ·  STANCE CRACKING" % [_parry_count, parries_to_break], Color(1.0, 0.88, 0.44), 48)


func _enter_boss_riposte_open(actor: Node3D = null) -> void:
	_parry_count = 0
	poise = max_poise
	_state = "riposte_open"
	_state_tick = 0
	_riposte_open_ticks = 105 # 3.5s kneeling parry-riposte window!
	_riposte_from_parry = true
	_mini_stagger_ticks = 0
	_hide_all_telegraphs()
	if _riposte_orb:
		_riposte_orb.visible = true
	_spawn_rock_chips(global_position + Vector3(0.0, 3.0, 0.0), Vector3.UP, 14)
	var target_p: Node3D = actor if actor != null else _player_ref
	if target_p and target_p.has_signal("banner_requested"):
		target_p.banner_requested.emit("PARRY BREAK  ·  [R1] RIPOSTE!", Color(1.0, 0.92, 0.36), 75)


func receive_riposte(damage: float, attacker: Node3D, impact: Dictionary, total_crit_display: float = -1.0) -> void:
	if _is_dead:
		return
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	_parry_count = 0
	poise = max_poise
	_state = "chase"
	_state_tick = 0
	_cooldown_ticks = 30
	if _riposte_orb:
		_riposte_orb.visible = false
	var show_dmg := total_crit_display if total_crit_display > 0.0 else damage
	if attacker and attacker.has_signal("banner_requested"):
		attacker.banner_requested.emit("CRITICAL RIPOSTE  ·  -%d" % int(roundf(show_dmg)), Color(1.0, 0.86, 0.32), 62)
	take_hit(damage, attacker, impact, global_position + Vector3(0.0, 2.4, 0.0), Vector3.ZERO)


func is_boss() -> bool:
	return true


func get_boss_scale_ratio() -> float:
	return boss_scale_ratio


func is_dead() -> bool:
	return _is_dead


func is_encounter_active() -> bool:
	return _encounter_active and not _is_dead


func is_engaged_with_player() -> bool:
	return _encounter_active and not _is_dead


func get_total_weight() -> float:
	return body_weight + gear_weight


func get_hurtbox_radius() -> float:
	return 1.85


func get_lock_on_position() -> Vector3:
	# Center of Shard Golem's glowing chest Withershard core (pelvis 2.05 + torso 0.55 + chest 1.45 = 4.05m)
	return global_position + Vector3(0.0, 4.05, 0.0)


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


func get_hit_stop_ticks() -> int:
	return _hit_stop_ticks


func was_last_hit_pushed_back() -> bool:
	return _last_impact_pushed


func was_last_hit_mini_staggered() -> bool:
	return _last_impact_mini_staggered


func is_hit_flashing() -> bool:
	return _hit_flash_ticks > 0


func _init_hit_flash_material() -> void:
	_hit_flash_mat = StandardMaterial3D.new()
	_hit_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_flash_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.94)


func _trigger_hit_flash(ticks: int = 5) -> void:
	_hit_flash_ticks = maxi(_hit_flash_ticks, ticks)
	_sync_hit_flash()


func _sync_hit_flash() -> void:
	var active := _hit_flash_ticks > 0 and _hit_flash_mat != null
	if active:
		var alpha := 0.94 if (_hit_flash_ticks >= 3 or _hit_stop_ticks > 0) else clampf(float(_hit_flash_ticks) / 3.0, 0.0, 0.94)
		_hit_flash_mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _hit_flash_mat if active else null


func get_current_state() -> String:
	return _state


func _build_boss() -> void:
	var old := get_node_or_null("Visual")
	if old:
		remove_child(old)
		old.queue_free()
	var old_col := get_node_or_null("BodyCol")
	if old_col:
		remove_child(old_col)
		old_col.queue_free()

	var col := CollisionShape3D.new()
	col.name = "BodyCol"
	var cap := CapsuleShape3D.new()
	cap.radius = 1.65
	cap.height = 5.40
	col.shape = cap
	col.position.y = 2.70
	add_child(col)
	_body_col = col

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_rig = GolemBuilder.build_golem_rig()
	_visual.add_child(_rig["root"])

	_flash_meshes.clear()
	_init_hit_flash_material()
	var rig_root: Node = _rig.get("root") as Node
	if rig_root:
		for node in rig_root.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi != null:
				_flash_meshes.append(mi)

	_build_telegraphs()

	_hurtbox_vis = HitboxDebug.create_capsule_mesh(1.85, 5.60, HitboxDebug.COL_HURTBOX_ENEMY)
	_hurtbox_vis.name = "BossHurtboxVis"
	_hurtbox_vis.position.y = 2.80
	_hurtbox_vis.visible = false
	add_child(_hurtbox_vis)

	# Glowing golden chest Riposte marker when Boss Stance Breaks!
	_riposte_orb = MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.55
	rm.height = 1.10
	rm.radial_segments = 10
	rm.rings = 6
	_riposte_orb.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.92, 0.42)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.84, 0.24)
	rmat.emission_energy_multiplier = 4.6
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_riposte_orb.material_override = rmat
	_riposte_orb.position = Vector3(0.0, 2.35, 1.35)
	_riposte_orb.visible = false
	_visual.add_child(_riposte_orb)


func _build_telegraphs() -> void:
	_telegraph_root = Node3D.new()
	_telegraph_root.name = "Telegraphs"
	_visual.add_child(_telegraph_root)

	_telegraph_mat = StandardMaterial3D.new()
	_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_telegraph_mat.albedo_color = Color(1.0, 0.22, 0.16, 0.30)

	# 1. Ground Smash forward cone telegraph (range 10.6m, +-36 deg)
	var st_cone := SurfaceTool.new()
	st_cone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad := deg_to_rad(GROUND_SMASH_HALF_ANGLE_DEG)
	var segs := 14
	var o := Vector3(0.0, 0.08, 0.6)
	for i in range(segs):
		var a0 := lerpf(-half_rad, half_rad, float(i) / float(segs))
		var a1 := lerpf(-half_rad, half_rad, float(i + 1) / float(segs))
		var p0 := Vector3(sin(a0) * GROUND_SMASH_RANGE, 0.08, cos(a0) * GROUND_SMASH_RANGE)
		var p1 := Vector3(sin(a1) * GROUND_SMASH_RANGE, 0.08, cos(a1) * GROUND_SMASH_RANGE)
		for v in [o, p1, p0]:
			st_cone.set_normal(Vector3.UP)
			st_cone.add_vertex(v)
	_telegraph_cone = MeshInstance3D.new()
	_telegraph_cone.mesh = st_cone.commit()
	_telegraph_cone.material_override = _telegraph_mat
	_telegraph_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_cone.visible = false
	_telegraph_root.add_child(_telegraph_cone)

	# 2. Jab forward rectangular lane telegraph
	_telegraph_jab = MeshInstance3D.new()
	var jm := BoxMesh.new()
	jm.size = Vector3(JAB_HALF_WIDTH * 2.0, 0.06, JAB_RANGE - 0.8)
	_telegraph_jab.mesh = jm
	_telegraph_jab.material_override = _telegraph_mat
	_telegraph_jab.position = Vector3(0.0, 0.08, 0.8 + (JAB_RANGE - 0.8) * 0.5)
	_telegraph_jab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_jab.visible = false
	_telegraph_root.add_child(_telegraph_jab)

	# 3. Spin mid-to-upper body elevated cylinder ring (explicitly positioned at y = SPIN_MIN_Y..4.4 so crouch clearance is crystal clear!)
	_telegraph_spin_ring = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = SPIN_RADIUS
	sm.bottom_radius = SPIN_RADIUS
	sm.height = 2.60
	sm.radial_segments = 12
	sm.rings = 1
	sm.cap_top = false
	sm.cap_bottom = false
	_telegraph_spin_ring.mesh = sm
	_telegraph_spin_ring.material_override = _telegraph_mat
	_telegraph_spin_ring.position = Vector3(0.0, SPIN_MIN_Y + 1.30, 0.0)
	_telegraph_spin_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_spin_ring.visible = false
	_telegraph_root.add_child(_telegraph_spin_ring)

	# 4. Jump Smash landing AoE circle (top_level so it stays locked onto the ground target while boss is airborne!)
	_telegraph_jump_circle = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = JUMP_SMASH_RADIUS
	cm.bottom_radius = JUMP_SMASH_RADIUS
	cm.height = 0.08
	cm.radial_segments = 12
	_telegraph_jump_circle.mesh = cm
	_telegraph_jump_circle.material_override = _telegraph_mat
	_telegraph_jump_circle.top_level = true
	_telegraph_jump_circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_jump_circle.visible = false
	add_child(_telegraph_jump_circle)


func _hide_all_telegraphs() -> void:
	if _telegraph_cone:
		_telegraph_cone.visible = false
	if _telegraph_jab:
		_telegraph_jab.visible = false
	if _telegraph_spin_ring:
		_telegraph_spin_ring.visible = false
	if _telegraph_jump_circle:
		_telegraph_jump_circle.visible = false


func _set_glow_intensity(alert_ratio: float) -> void:
	var shard_mat: StandardMaterial3D = _rig.get("shard_mat")
	var eye_mat: StandardMaterial3D = _rig.get("eye_mat")
	var light: OmniLight3D = _rig.get("core_light")
	if shard_mat:
		var col := Color(0.18, 0.92, 0.74).lerp(Color(1.0, 0.24, 0.16), alert_ratio)
		shard_mat.emission = col
		shard_mat.emission_energy_multiplier = lerpf(1.6, 4.2, alert_ratio)
	if eye_mat:
		var ecol := Color(0.98, 0.22, 0.86).lerp(Color(1.0, 0.18, 0.10), alert_ratio)
		eye_mat.emission = ecol
		eye_mat.albedo_color = ecol
		eye_mat.emission_energy_multiplier = lerpf(2.8, 5.2, alert_ratio)
	if light:
		light.light_color = Color(0.26, 0.94, 0.76).lerp(Color(1.0, 0.30, 0.18), alert_ratio)
		light.light_energy = lerpf(1.8, 4.4, alert_ratio)


# ---------------------------------------------------------------------------
# ENCOUNTER, DAMAGE & SHRINE RESET
# ---------------------------------------------------------------------------

func trigger_encounter(actor: Node3D = null) -> void:
	if _is_dead or _encounter_active:
		return
	if actor != null:
		_player_ref = actor
	_encounter_active = true
	_state = "awaken"
	_state_tick = 0
	_cooldown_ticks = 18
	encounter_started.emit(self)
	HitboxDebug.log("BOSS", "%s encounter started (HP %.0f)" % [boss_name, hp])
	if _player_ref and _player_ref.has_method("on_boss_encounter_started"):
		_player_ref.on_boss_encounter_started(self)


func reset_for_shrine_respawn() -> void:
	if _active_corpse_loot != null and is_instance_valid(_active_corpse_loot):
		_active_corpse_loot.queue_free()
	_active_corpse_loot = null
	var was_active := _encounter_active
	_is_dead = false
	_encounter_active = false
	hp = max_hp
	poise = max_poise
	_poise_regen_delay = 0
	_parry_count = 0
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	if _riposte_orb:
		_riposte_orb.visible = false
	_state = "dormant"
	_state_tick = 0
	_cooldown_ticks = 0
	_hit_stop_ticks = 0
	_hurt_flash_ticks = 0
	_hit_flash_ticks = 0
	_sync_hit_flash()
	_hit_applied = false
	_last_attack = ""
	_attack_cycle_idx = 0
	_last_impact_mini_staggered = false
	_mini_stagger_ticks = 0
	velocity = Vector3.ZERO
	rotation.y = 0.0
	global_position = _spawn_pos
	if _visual:
		_visual.position = Vector3.ZERO
		set_facing_world_yaw(_spawn_yaw, 1.0)
	if _body_col:
		_body_col.disabled = false
	_hide_all_telegraphs()
	_set_glow_intensity(0.0)
	_apply_dormant_pose(1.0)
	if was_active:
		encounter_ended.emit(self)
		if _player_ref and is_instance_valid(_player_ref) and _player_ref.has_method("on_boss_encounter_ended"):
			_player_ref.on_boss_encounter_ended(self)


func take_hit(damage: float, attacker: Node3D, impact: Dictionary = {}, hit_point: Vector3 = Vector3.INF, hit_dir: Vector3 = Vector3.ZERO) -> void:
	if _is_dead:
		return
	if not _encounter_active:
		trigger_encounter(attacker)

	var applied_dmg := maxf(1.0, damage)
	hp = maxf(0.0, hp - applied_dmg)
	boss_health_changed.emit(hp, max_hp, -applied_dmg)
	HitboxDebug.log("BOSS", "%s hit -%.0f (HP %.0f/%.0f · Poise %.0f)" % [boss_name, applied_dmg, hp, max_hp, poise])

	var strike_dir := hit_dir
	if strike_dir.length_squared() < 0.001 and attacker:
		strike_dir = (global_position - attacker.global_position)
		strike_dir.y = 0.0
		strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else Vector3.FORWARD

	# Spawn cohesive PSX blood-gush VFX + Withershard rock chips
	var spawn_p := hit_point if hit_point.is_finite() else (global_position + Vector3(0.0, 2.2, 0.0))
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var is_rip_vfx := bool(impact.get("is_riposte", false))
	var burst_int := clampf(1.05 + applied_dmg / 52.0 + (0.45 if is_rip_vfx else 0.0), 1.0, 1.75)
	PsxBloodBurstScript.spawn_at(vfx_parent, spawn_p, strike_dir, burst_int)
	_spawn_rock_chips(spawn_p, strike_dir, 9 if is_rip_vfx else 6)

	# Dual-side Hit-Stop (1..5f) — Golem is 650kg so NEVER pushed back unless attacker > 650kg!
	var hs_frames := clampi(int(impact.get("hit_stop_frames", 3)), 1, 5)
	_hit_stop_ticks = maxi(_hit_stop_ticks, hs_frames)
	_last_impact_pushed = bool(impact.get("pushes_back", false))
	_last_impact_mini_staggered = bool(impact.get("mini_stagger", false))
	_hurt_flash_ticks = 6 + hs_frames
	_trigger_hit_flash(4 + hs_frames)

	if hp <= 0.0:
		_die(attacker)
		return

	# Poise depletion staggers the boss briefly (NEVER opens Riposte — Parry ONLY!);
	# Peak Acuity (Rage full) purely triggers mini-stagger recoil!
	var is_riposte_hit := bool(impact.get("is_riposte", false))
	var poise_dmg := float(impact.get("poise_damage", 18.0))
	if not is_riposte_hit and _state != "riposte_open" and poise_dmg > 0.0:
		poise = maxf(0.0, poise - poise_dmg)
		_poise_regen_delay = 180 # 6.0s grace before boss poise recovers
		if poise <= 0.0 and _state != "jump_smash":
			poise = max_poise
			_mini_stagger_ticks = 18
			_hide_all_telegraphs()
			_state = "chase"
			_state_tick = 0
			_hit_applied = false
			_cooldown_ticks = maxi(_cooldown_ticks, 18)
			_spawn_rock_chips(spawn_p, Vector3.UP, 10)
			if attacker and attacker.has_signal("banner_requested"):
				attacker.banner_requested.emit("BOSS STAGGERED!", Color(1.0, 0.86, 0.44), 48)
			return

	if _last_impact_mini_staggered and _state != "jump_smash" and _state != "riposte_open":
		_mini_stagger_ticks = 12
		_hide_all_telegraphs()
		_state = "chase"
		_state_tick = 0
		_hit_applied = false
		_cooldown_ticks = maxi(_cooldown_ticks, 12)
		_spawn_rock_chips(spawn_p, Vector3.UP, 8)


func _die(killer: Node3D) -> void:
	_is_dead = true
	_encounter_active = false
	_state = "dead"
	_state_tick = 0
	_hit_stop_ticks = 0
	velocity = Vector3.ZERO
	_hide_all_telegraphs()
	_set_glow_intensity(0.0)
	if _visual:
		_visual.position = Vector3.ZERO
	if _body_col:
		_body_col.disabled = true
	_spawn_rock_chips(global_position + Vector3(0.0, 3.0, 0.0), Vector3.UP, 24)
	if killer and killer.has_method("grant_currency"):
		killer.grant_currency(reward_withershards, reward_coins, "GREAT FOE FELLED  ·  +%d WITHERSHARDS" % reward_withershards)
	var drop_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var pool_id := LootTableScript.resolve_enemy_pool_id(self)
	if _active_corpse_loot != null and is_instance_valid(_active_corpse_loot):
		_active_corpse_loot.queue_free()
	_active_corpse_loot = LootTableScript.spawn_corpse_loot_for(pool_id, self, drop_parent, killer if killer != null else _player_ref, boss_name)
	boss_defeated.emit(self)
	HitboxDebug.log("BOSS", "%s defeated!" % boss_name)
	encounter_ended.emit(self)
	if _player_ref and is_instance_valid(_player_ref) and _player_ref.has_method("on_boss_defeated"):
		_player_ref.on_boss_defeated(self)


# ---------------------------------------------------------------------------
# DETERMINISTIC 30 TPS SIMULATION & 4-ATTACK BOSS AI
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D

	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1
	if _hit_flash_ticks > 0:
		if _hit_stop_ticks <= 0:
			_hit_flash_ticks -= 1
		_sync_hit_flash()

	# Death collapse animation
	if _is_dead:
		_state_tick += 1
		_animate_death(delta)
		_update_debug_vis()
		return

	# Impact Hit-Stop freeze (1..5 frames @ 30 TPS) with heavy rock shudder!
	if _hit_stop_ticks > 0:
		_hit_stop_ticks -= 1
		if _visual:
			var j := 0.045 if (_hit_stop_ticks % 2 == 0) else -0.045
			_visual.position = Vector3(j, 0.0, -j * 0.6)
		if _hit_stop_ticks == 0 and _visual:
			_visual.position = Vector3.ZERO
		_update_debug_vis()
		return

	# Peak Acuity Mini-Stagger recoil on colossal boss (12 ticks = 0.40s brief jolt & interrupt!)
	if _mini_stagger_ticks > 0:
		_mini_stagger_ticks -= 1
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		var u := float(_mini_stagger_ticks) / 12.0
		_pose_limbs(
			Vector3(0.0, -0.18 * u, -0.22 * u),
			Vector3(-0.34 * u, 0.16 * sin(u * PI), 0.0),
			Vector3(-0.45 * u, 0.0, 0.55 * u + 0.18),
			Vector3(-0.35 * u, 0.0, 0.0),
			Vector3(-0.45 * u, 0.0, -0.55 * u - 0.18),
			Vector3(-0.35 * u, 0.0, 0.0),
			delta, 16.0
		)
		move_and_slide()
		_update_debug_vis()
		return

	if _cooldown_ticks > 0:
		_cooldown_ticks -= 1
	if _poise_regen_delay > 0:
		_poise_regen_delay -= 1
	elif poise < max_poise and _state != "riposte_open":
		poise = minf(max_poise, poise + 12.0 * delta)

	if not is_on_floor() and _state != "jump_smash":
		velocity.y -= 28.0 * delta

	var dist_player := INF
	var to_player := Vector3.ZERO
	var player_alive := false
	if _player_ref != null and is_instance_valid(_player_ref):
		player_alive = not ("_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")))
		to_player = _player_ref.global_position - global_position
		to_player.y = 0.0
		dist_player = to_player.length()

	# 1. Dormant state: awaken when player approaches Boss Arena!
	if _state == "dormant":
		velocity.x = 0.0
		velocity.z = 0.0
		_idle_phase += delta
		_apply_dormant_pose(delta)
		if player_alive and dist_player <= encounter_radius:
			trigger_encounter(_player_ref)
		move_and_slide()
		_update_debug_vis()
		return

	# Drop encounter cleanly if player leaves far beyond leash radius
	if _encounter_active and (not player_alive or global_position.distance_to(_player_ref.global_position) > leash_radius):
		if not player_alive:
			velocity.x = 0.0
			velocity.z = 0.0
			move_and_slide()
			return
		reset_for_shrine_respawn()
		return

	# 2. Awaken beat (30 ticks = 1.0s rising roar)
	if _state == "awaken":
		_state_tick += 1
		velocity.x = 0.0
		velocity.z = 0.0
		if dist_player > 0.2:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(4.0 * delta, 0.0, 1.0))
		var t := clampf(float(_state_tick) / 30.0, 0.0, 1.0)
		_set_glow_intensity(sin(t * PI) * 0.85)
		_animate_awaken(t, delta)
		if _state_tick >= 30:
			_state = "chase"
			_state_tick = 0
			_set_glow_intensity(0.15)
		move_and_slide()
		_update_debug_vis()
		return

	if _state == "riposte_locked":
		velocity.x = 0.0
		velocity.z = 0.0
		_state_tick += 1
		_set_glow_intensity(1.0 if (_state_tick % 6 < 3) else 0.45)
		var recoil := sin(clampf(float(_state_tick) / 22.0, 0.0, 1.0) * PI)
		_pose_limbs(
			Vector3(0.0, -1.32, 0.30 - recoil * 0.28),
			Vector3(0.74 - recoil * 0.25, 0.0, 0.0),
			Vector3(-0.30 - recoil * 0.35, 0.0, 0.56 + recoil * 0.20),
			Vector3(-0.55, 0.0, 0.0),
			Vector3(-0.30 - recoil * 0.35, 0.0, -0.56 - recoil * 0.20),
			Vector3(-0.55, 0.0, 0.0),
			delta, 9.0
		)
		if _state_tick >= 105:
			_state = "chase"
			_state_tick = 0
		move_and_slide()
		_update_debug_vis()
		return

	# 3. Kneeling Stance-Broken Riposte Window OR Active Boss Attacks
	if _state == "riposte_open":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_riposte_open_ticks -= 1
		_set_glow_intensity(0.65 + 0.35 * sin(float(_riposte_open_ticks) * 0.4))
		# Colossal Shard Golem kneels forward exposing its glowing core for a critical Riposte!
		_pose_limbs(
			Vector3(0.0, -1.25, 0.45),
			Vector3(0.68, 0.0, 0.0),
			Vector3(-0.35, 0.0, 0.48),
			Vector3(-0.55, 0.0, 0.0),
			Vector3(-0.35, 0.0, -0.48),
			Vector3(-0.55, 0.0, 0.0),
			delta, 7.5
		)
		if _riposte_open_ticks <= 0:
			_riposte_from_parry = false
			_state = "chase"
			_state_tick = 0
			_cooldown_ticks = 26
			if _riposte_orb:
				_riposte_orb.visible = false
		move_and_slide()
		_update_debug_vis()
		return

	match _state:
		"jab":
			_step_jab(delta, to_player)
		"ground_smash":
			_step_ground_smash(delta, to_player)
		"spin":
			_step_spin(delta)
		"jump_smash":
			_step_jump_smash(delta, to_player)
		_:
			_step_chase(delta, to_player, dist_player)

	if _state != "jump_smash":
		move_and_slide()
	_update_debug_vis()


func _step_chase(delta: float, to_player: Vector3, dist_player: float) -> void:
	_hide_all_telegraphs()
	_set_glow_intensity(0.15)
	if dist_player > 0.2:
		var target_yaw := atan2(to_player.x, to_player.z)
		set_facing_world_yaw(target_yaw, clampf(turn_speed * delta, 0.0, 1.0))

	# Choose one of the 4 attacks when off cooldown!
	if _cooldown_ticks <= 0 and dist_player <= 15.5:
		var chosen := _choose_next_attack(dist_player)
		start_attack(chosen)
		return

	if dist_player > 4.2:
		var dir := to_player.normalized()
		velocity.x = lerpf(velocity.x, dir.x * move_speed, clampf(6.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, dir.z * move_speed, clampf(6.0 * delta, 0.0, 1.0))
		_walk_phase += delta * 2.4
		_animate_walk(delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		_idle_phase += delta * 1.8
		_animate_idle(delta)


func _choose_next_attack(dist: float) -> String:
	# Deterministic varied boss move selection across all 4 moves based on distance!
	if dist >= 8.8:
		return "jump_smash" if _last_attack != "jump_smash" else "ground_smash"
	var pattern := ["jab", "ground_smash", "spin", "jump_smash"]
	if dist <= 5.4:
		pattern = ["jab", "spin", "ground_smash", "jab"]
	elif dist <= 8.8:
		pattern = ["ground_smash", "jab", "jump_smash", "spin"]
	var pick: String = pattern[_attack_cycle_idx % pattern.size()]
	_attack_cycle_idx += 1
	return pick


func start_attack(attack_name: String) -> void:
	_state = attack_name
	_state_tick = 0
	_hit_applied = false
	_last_attack = attack_name
	_hide_all_telegraphs()
	velocity.x = 0.0
	velocity.z = 0.0

	if attack_name == "jump_smash":
		_jump_start_pos = global_position
		var fy := get_facing_yaw()
		var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
		if _player_ref != null and is_instance_valid(_player_ref):
			var delta_xz := _player_ref.global_position - global_position
			delta_xz.y = 0.0
			var d := clampf(delta_xz.length(), 4.5, 12.5)
			var dir := delta_xz.normalized() if delta_xz.length_squared() > 0.01 else fwd
			_jump_target_pos = Vector3(global_position.x + dir.x * d, _spawn_pos.y, global_position.z + dir.z * d)
		else:
			_jump_target_pos = Vector3(global_position.x + fwd.x * 7.5, _spawn_pos.y, global_position.z + fwd.z * 7.5)


# ---------------------------------------------------------------------------
# ATTACK 1: JAB (Default forward heavy punch)
# Windup: ticks 1..22 | Active: 23..28 | Recovery: 29..50
# ---------------------------------------------------------------------------
func _step_jab(delta: float, to_player: Vector3) -> void:
	_state_tick += 1
	velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))

	if _state_tick <= 22:
		if _state_tick <= 14 and to_player.length_squared() > 0.04:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(3.2 * delta, 0.0, 1.0))
		var u := float(_state_tick) / 22.0
		_telegraph_jab.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.34, 0.16, lerpf(0.16, 0.44, u))
		_set_glow_intensity(lerpf(0.2, 0.9, u))
		_pose_limbs(
			Vector3(0.0, -0.15 * u, 0.0),
			Vector3(0.10, -0.42 * u, 0.0), # torso twists right back
			Vector3(-0.35 * u, 0.0, 0.25),
			Vector3(-0.95 * u, 0.0, 0.0),
			Vector3(0.65 * u, 0.0, -0.35), # right arm pulled back!
			Vector3(-1.15 * u, 0.0, 0.0),
			delta
		)
	elif _state_tick <= 28:
		var u := float(_state_tick - 22) / 6.0
		_telegraph_jab.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.14, 0.12, 0.56)
		_set_glow_intensity(1.0)
		var fy := get_facing_yaw()
		var fwd := Vector3(sin(fy), 0.0, cos(fy))
		velocity.x = fwd.x * 3.8 * (1.0 - u * 0.5)
		velocity.z = fwd.z * 3.8 * (1.0 - u * 0.5)
		_pose_limbs(
			Vector3(0.0, -0.18, 0.25 * u),
			Vector3(0.26, 0.52 * u, 0.0), # twist sharply left as right fist punches forward!
			Vector3(0.35, 0.0, 0.35),
			Vector3(-0.45, 0.0, 0.0),
			Vector3(-1.45, 0.0, -0.10), # right arm punched straight ahead!
			Vector3(-0.12, 0.0, 0.0),
			delta, 24.0
		)
		if not _hit_applied:
			_check_jab_hit()
	elif _state_tick <= 50:
		_telegraph_jab.visible = false
		_set_glow_intensity(0.2)
		_animate_idle(delta, 5.5)
	else:
		_finish_attack(24)


func _check_jab_hit() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var fy := get_facing_yaw()
	var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var rel := _player_ref.global_position - global_position
	var along := rel.x * fwd.x + rel.z * fwd.z
	var side := absf(rel.x * right.x + rel.z * right.z)
	var dy := _player_ref.global_position.y - global_position.y
	if along >= 0.6 and along <= JAB_RANGE + 0.36 and side <= JAB_HALF_WIDTH + 0.36 and dy >= -0.8 and dy <= 3.6:
		_hit_applied = true
		if _player_ref.has_method("take_hit"):
			_player_ref.take_hit(JAB_DAMAGE, self)


# ---------------------------------------------------------------------------
# ATTACK 2: GROUND SMASH (Delayed overhead slam -> forward CONE AoE damage)
# Delayed Windup: ticks 1..42 | Active Slam: 43..48 | Recovery: 49..80
# ---------------------------------------------------------------------------
func _step_ground_smash(delta: float, to_player: Vector3) -> void:
	_state_tick += 1
	velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))

	if _state_tick <= 42:
		# Track slowly in first half of delayed windup, then lock cone direction so player can dodge cleanly!
		if _state_tick <= 22 and to_player.length_squared() > 0.04:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(2.4 * delta, 0.0, 1.0))
		var u := clampf(float(_state_tick) / 28.0, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(float(_state_tick) * 0.55)
		_telegraph_cone.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.24, 0.14, lerpf(0.16, 0.42, u) + (0.10 * pulse if _state_tick > 26 else 0.0))
		_set_glow_intensity(lerpf(0.3, 1.0, u))
		# Raise BOTH massive fists high overhead and hold during the delayed tension beat!
		_pose_limbs(
			Vector3(0.0, 0.22 * u, -0.15 * u),
			Vector3(-0.34 * u, 0.0, 0.0),
			Vector3(-2.65 * u, 0.0, 0.22),
			Vector3(-0.35 * u, 0.0, 0.0),
			Vector3(-2.65 * u, 0.0, -0.22),
			Vector3(-0.35 * u, 0.0, 0.0),
			delta, 7.5
		)
	elif _state_tick <= 48:
		_telegraph_cone.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.12, 0.10, 0.60)
		_set_glow_intensity(1.0)
		# Slam BOTH colossal fists straight into the ground!
		_pose_limbs(
			Vector3(0.0, -0.68, 0.42),
			Vector3(0.58, 0.0, 0.0),
			Vector3(-0.82, 0.0, 0.14),
			Vector3(-0.22, 0.0, 0.0),
			Vector3(-0.82, 0.0, -0.14),
			Vector3(-0.22, 0.0, 0.0),
			delta, 26.0
		)
		if _state_tick == 43:
			var fy := get_facing_yaw()
			var fwd := Vector3(sin(fy), 0.0, cos(fy))
			_spawn_cone_shockwave(fwd)
		if not _hit_applied:
			_check_ground_smash_hit()
	elif _state_tick <= 80:
		_telegraph_cone.visible = false
		_set_glow_intensity(0.18)
		if _state_tick <= 60:
			# Brief heavy recovery with fists planted in the ground (punish window!)
			_pose_limbs(
				Vector3(0.0, -0.60, 0.35),
				Vector3(0.48, 0.0, 0.0),
				Vector3(-0.76, 0.0, 0.16),
				Vector3(-0.20, 0.0, 0.0),
				Vector3(-0.76, 0.0, -0.16),
				Vector3(-0.20, 0.0, 0.0),
				delta, 5.0
			)
		else:
			_animate_idle(delta, 4.5)
	else:
		_finish_attack(34)


func _check_ground_smash_hit() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var fy := get_facing_yaw()
	var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
	var rel := _player_ref.global_position - global_position
	var flat := Vector3(rel.x, 0.0, rel.z)
	var dist := flat.length()
	var dy := _player_ref.global_position.y - global_position.y
	if dist <= GROUND_SMASH_RANGE + 0.36 and dy >= -1.0 and dy <= 2.4:
		var cos_half := cos(deg_to_rad(GROUND_SMASH_HALF_ANGLE_DEG))
		if dist < 2.1 or fwd.dot(flat / dist) >= cos_half:
			_hit_applied = true
			if _player_ref.has_method("take_hit"):
				_player_ref.take_hit(GROUND_SMASH_DAMAGE, self)


# ---------------------------------------------------------------------------
# ATTACK 3: SPIN (360+ deg sweeping arm spin — hits ONLY middle-to-upper body height!)
# Windup: ticks 1..30 | Active Spin: 31..54 | Recovery: 55..82
# Standing player (1.78m) is HIT; Crouching player (L3/C, 1.24m < 1.48m) DUCKS CLEANLY UNDER!
# ---------------------------------------------------------------------------
func _step_spin(delta: float) -> void:
	_state_tick += 1
	velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	var torso: Node3D = _rig.get("torso")

	if _state_tick <= 30:
		var u := float(_state_tick) / 30.0
		_telegraph_spin_ring.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.30, 0.16, lerpf(0.14, 0.38, u))
		_set_glow_intensity(lerpf(0.25, 0.95, u))
		# Coil torso back and extend both colossal boulder arms horizontally at mid-to-upper height!
		_pose_limbs(
			Vector3(0.0, -0.32 * u, 0.0),
			Vector3(0.06, -0.85 * u, 0.0),
			Vector3(0.0, 0.0, 1.48 * u),
			Vector3(0.0, 0.0, 0.10),
			Vector3(0.0, 0.0, -1.48 * u),
			Vector3(0.0, 0.0, -0.10),
			delta, 9.0
		)
	elif _state_tick <= 54:
		var u := float(_state_tick - 30) / 24.0
		_telegraph_spin_ring.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.14, 0.12, 0.44)
		_set_glow_intensity(1.0)
		# Sweep full 420-degree horizontal arm helicopter spin!
		if torso:
			torso.rotation.y = lerpf(-0.85, -0.85 + TAU * 1.18, u)
		_pose_limbs(
			Vector3(0.0, -0.34, 0.0),
			Vector3(0.08, torso.rotation.y if torso else 0.0, 0.0),
			Vector3(0.0, 0.0, 1.52),
			Vector3(0.0, 0.0, 0.06),
			Vector3(0.0, 0.0, -1.52),
			Vector3(0.0, 0.0, -0.06),
			delta, 18.0
		)
		if not _hit_applied:
			_check_spin_hit()
	elif _state_tick <= 82:
		_telegraph_spin_ring.visible = false
		_set_glow_intensity(0.2)
		if torso:
			torso.rotation.y = lerp_angle(torso.rotation.y, 0.0, clampf(6.0 * delta, 0.0, 1.0))
		_animate_idle(delta, 5.0)
	else:
		if torso:
			torso.rotation.y = 0.0
		_finish_attack(30)


func _check_spin_hit() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var rel := _player_ref.global_position - global_position
	var horiz_dist := Vector2(rel.x, rel.z).length()
	if horiz_dist > SPIN_RADIUS + 0.36:
		return
	# STRICT MIDDLE-TO-UPPER BODY HEIGHT CHECK:
	#   Standing player height = 1.78m -> head at y + 1.78m (>= SPIN_MIN_Y 1.48m) -> HIT!
	#   Crouching player height = 1.24m -> head at y + 1.24m (< SPIN_MIN_Y 1.48m) -> SAFE!
	var is_crouching := "_is_crouching" in _player_ref and bool(_player_ref.get("_is_crouching"))
	var player_h := 1.24 if is_crouching else 1.78
	var player_feet_y := _player_ref.global_position.y
	var player_head_y := player_feet_y + player_h
	var band_bottom := global_position.y + SPIN_MIN_Y
	var band_top := global_position.y + SPIN_MAX_Y
	if player_head_y >= band_bottom and player_feet_y <= band_top:
		_hit_applied = true
		if _player_ref.has_method("take_hit"):
			_player_ref.take_hit(SPIN_DAMAGE, self)


# ---------------------------------------------------------------------------
# ATTACK 4: JUMP SMASH (Forward leap + radial AoE smash on landing)
# Windup crouch: ticks 1..26 | Airborne Leap: 27..50 | Landing Smash: 51..56 | Recovery: 57..92
# ---------------------------------------------------------------------------
func _step_jump_smash(delta: float, to_player: Vector3) -> void:
	_state_tick += 1

	if _state_tick <= 26:
		if _state_tick <= 14 and to_player.length_squared() > 0.04:
			var dir := to_player.normalized()
			set_facing_world_yaw(atan2(dir.x, dir.z), clampf(3.8 * delta, 0.0, 1.0))
			var d := clampf(to_player.length(), 4.5, 12.5)
			_jump_target_pos = Vector3(global_position.x + dir.x * d, _spawn_pos.y, global_position.z + dir.z * d)
		var u := float(_state_tick) / 26.0
		_telegraph_jump_circle.visible = HitboxDebug.enabled
		_telegraph_jump_circle.global_position = _jump_target_pos + Vector3(0.0, 0.08, 0.0)
		_telegraph_mat.albedo_color = Color(1.0, 0.28, 0.14, lerpf(0.16, 0.42, u))
		_set_glow_intensity(lerpf(0.3, 0.95, u))
		# Deep coiled boulder crouch before launch!
		_pose_limbs(
			Vector3(0.0, -0.75 * u, 0.0),
			Vector3(0.45 * u, 0.0, 0.0),
			Vector3(0.55 * u, 0.0, 0.35),
			Vector3(-0.65 * u, 0.0, 0.0),
			Vector3(0.55 * u, 0.0, -0.35),
			Vector3(-0.65 * u, 0.0, 0.0),
			delta, 9.0
		)
	elif _state_tick <= 50:
		# Parabolic heavy boulder leap toward locked landing target!
		var u := float(_state_tick - 26) / 24.0
		var pos := _jump_start_pos.lerp(_jump_target_pos, u)
		pos.y = lerpf(_jump_start_pos.y, _jump_target_pos.y, u) + sin(u * PI) * JUMP_SMASH_APEX
		global_position = pos
		_telegraph_jump_circle.visible = HitboxDebug.enabled
		_telegraph_jump_circle.global_position = _jump_target_pos + Vector3(0.0, 0.08, 0.0)
		_telegraph_mat.albedo_color = Color(1.0, 0.16, 0.12, lerpf(0.36, 0.56, u))
		_set_glow_intensity(1.0)
		# Arms raised high overhead mid-air ready to slam down!
		_pose_limbs(
			Vector3(0.0, 0.25, 0.0),
			Vector3(-0.22 + 0.55 * u, 0.0, 0.0),
			Vector3(-2.55 + 0.65 * u, 0.0, 0.25),
			Vector3(-0.35, 0.0, 0.0),
			Vector3(-2.55 + 0.65 * u, 0.0, -0.25),
			Vector3(-0.35, 0.0, 0.0),
			delta, 14.0
		)
	elif _state_tick <= 56:
		global_position = _jump_target_pos
		_telegraph_jump_circle.visible = HitboxDebug.enabled
		_telegraph_mat.albedo_color = Color(1.0, 0.10, 0.10, 0.65)
		_set_glow_intensity(1.0)
		_pose_limbs(
			Vector3(0.0, -0.82, 0.32),
			Vector3(0.62, 0.0, 0.0),
			Vector3(-0.78, 0.0, 0.18),
			Vector3(-0.20, 0.0, 0.0),
			Vector3(-0.78, 0.0, -0.18),
			Vector3(-0.20, 0.0, 0.0),
			delta, 28.0
		)
		if _state_tick == 51:
			_spawn_radial_shockwave(_jump_target_pos, JUMP_SMASH_RADIUS)
		if not _hit_applied:
			_check_jump_smash_hit()
	elif _state_tick <= 92:
		_telegraph_jump_circle.visible = false
		_set_glow_intensity(0.18)
		if _state_tick <= 70:
			_pose_limbs(
				Vector3(0.0, -0.68, 0.25),
				Vector3(0.48, 0.0, 0.0),
				Vector3(-0.68, 0.0, 0.20),
				Vector3(-0.22, 0.0, 0.0),
				Vector3(-0.68, 0.0, -0.20),
				Vector3(-0.22, 0.0, 0.0),
				delta, 5.0
			)
		else:
			_animate_idle(delta, 4.5)
	else:
		_finish_attack(38)


func _check_jump_smash_hit() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var rel := _player_ref.global_position - _jump_target_pos
	var horiz := Vector2(rel.x, rel.z).length()
	var dy := _player_ref.global_position.y - _jump_target_pos.y
	if horiz <= JUMP_SMASH_RADIUS + 0.36 and dy >= -1.0 and dy <= 2.6:
		_hit_applied = true
		if _player_ref.has_method("take_hit"):
			_player_ref.take_hit(JUMP_SMASH_DAMAGE, self)


func _finish_attack(cooldown: int) -> void:
	_hide_all_telegraphs()
	_state = "chase"
	_state_tick = 0
	_cooldown_ticks = cooldown
	_set_glow_intensity(0.15)


# ---------------------------------------------------------------------------
# PROCEDURAL 30 TPS RIG ANIMATION HELPERS
# ---------------------------------------------------------------------------

func _apply_dormant_pose(delta: float) -> void:
	_pose_limbs(
		Vector3(0.0, -0.45, 0.0),
		Vector3(0.32, 0.0, 0.0),
		Vector3(-0.25, 0.0, 0.22),
		Vector3(-0.40, 0.0, 0.0),
		Vector3(-0.25, 0.0, -0.22),
		Vector3(-0.40, 0.0, 0.0),
		delta, 6.0
	)


func _animate_awaken(t: float, delta: float) -> void:
	var roar := sin(t * PI)
	_pose_limbs(
		Vector3(0.0, lerpf(-0.45, 0.18, roar), 0.0),
		Vector3(lerpf(0.32, -0.24, roar), 0.0, 0.0),
		Vector3(-0.65 * roar, 0.0, 0.65 * roar + 0.18),
		Vector3(-0.55 * roar, 0.0, 0.0),
		Vector3(-0.65 * roar, 0.0, -0.65 * roar - 0.18),
		Vector3(-0.55 * roar, 0.0, 0.0),
		delta, 10.0
	)


func _animate_idle(delta: float, blend_spd: float = 7.0) -> void:
	var sway := sin(_idle_phase)
	_pose_limbs(
		Vector3(0.0, sway * 0.08, 0.0),
		Vector3(0.12 + sway * 0.03, 0.0, sway * 0.03),
		Vector3(-0.14 + sway * 0.05, 0.0, 0.22),
		Vector3(-0.28, 0.0, 0.0),
		Vector3(-0.14 - sway * 0.05, 0.0, -0.22),
		Vector3(-0.28, 0.0, 0.0),
		delta, blend_spd
	)
	_pose_legs(0.0, 0.0, delta, blend_spd)


func _animate_walk(delta: float) -> void:
	var s := sin(_walk_phase)
	var bob := absf(cos(_walk_phase)) * 0.18
	_pose_limbs(
		Vector3(0.0, -0.06 + bob, 0.0),
		Vector3(0.18, s * 0.12, -s * 0.06),
		Vector3(-0.18 - s * 0.35, 0.0, 0.24),
		Vector3(-0.32, 0.0, 0.0),
		Vector3(-0.18 + s * 0.35, 0.0, -0.24),
		Vector3(-0.32, 0.0, 0.0),
		delta, 10.0
	)
	_pose_legs(s * 0.42, -s * 0.42, delta, 10.0)


func _animate_death(delta: float) -> void:
	var u := clampf(float(_state_tick) / 36.0, 0.0, 1.0)
	var bp: Node3D = _rig.get("body_pivot")
	if bp:
		bp.position.y = lerpf(bp.position.y, -1.65, clampf(4.5 * delta, 0.0, 1.0))
		bp.rotation.x = lerpf(bp.rotation.x, 1.38 * u, clampf(4.5 * delta, 0.0, 1.0))


func _pose_limbs(body_off: Vector3, torso_rot: Vector3, l_sh: Vector3, l_fa: Vector3, r_sh: Vector3, r_fa: Vector3, delta: float, spd: float = 10.0) -> void:
	var k := clampf(spd * delta, 0.0, 1.0)
	var bp: Node3D = _rig.get("body_pivot")
	var torso: Node3D = _rig.get("torso")
	var ls: Node3D = _rig.get("l_shoulder")
	var lf: Node3D = _rig.get("l_forearm")
	var rs: Node3D = _rig.get("r_shoulder")
	var rf: Node3D = _rig.get("r_forearm")
	if bp:
		bp.position = bp.position.lerp(body_off, k)
	if torso:
		torso.rotation = torso.rotation.lerp(torso_rot, k)
	if ls:
		ls.rotation = ls.rotation.lerp(l_sh, k)
	if lf:
		lf.rotation = lf.rotation.lerp(l_fa, k)
	if rs:
		rs.rotation = rs.rotation.lerp(r_sh, k)
	if rf:
		rf.rotation = rf.rotation.lerp(r_fa, k)


func _pose_legs(l_hip_x: float, r_hip_x: float, delta: float, spd: float = 10.0) -> void:
	var k := clampf(spd * delta, 0.0, 1.0)
	var lh: Node3D = _rig.get("l_hip")
	var rh: Node3D = _rig.get("r_hip")
	if lh:
		lh.rotation.x = lerpf(lh.rotation.x, l_hip_x, k)
	if rh:
		rh.rotation.x = lerpf(rh.rotation.x, r_hip_x, k)


# ---------------------------------------------------------------------------
# PSX SHOCKWAVE & SHATTER ROCK VFX
# ---------------------------------------------------------------------------

func _spawn_cone_shockwave(fwd: Vector3) -> void:
	var parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	if parent == null:
		return
	var right := fwd.cross(Vector3.UP).normalized()
	for raw_dist in [3.2, 6.0, 8.8]:
		for raw_side in [-1.0, 0.0, 1.0]:
			var dist: float = float(raw_dist)
			var side: float = float(raw_side)
			var spread: float = side * dist * 0.44
			var pos: Vector3 = global_position + fwd * dist + right * spread + Vector3(0.0, 0.25, 0.0)
			_spawn_rock_chips(pos, Vector3.UP + fwd * 0.4, 5)


func _spawn_radial_shockwave(center: Vector3, radius: float) -> void:
	for i in range(8):
		var a := (float(i) / 8.0) * TAU
		var dir := Vector3(cos(a), 0.35, sin(a)).normalized()
		var pos := center + Vector3(cos(a), 0.0, sin(a)) * (radius * 0.65) + Vector3(0.0, 0.25, 0.0)
		_spawn_rock_chips(pos, dir, 4)


func _spawn_rock_chips(world_pos: Vector3, dir: Vector3, count: int) -> void:
	var parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	if parent == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = count
	p.lifetime = 0.62
	p.direction = (dir + Vector3(0.0, 0.65, 0.0)).normalized()
	p.spread = 52.0
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 7.4
	p.gravity = Vector3(0.0, -18.0, 0.0)
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0

	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.14, 0.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.30, 0.32) if (count % 2 == 0) else Color(0.22, 0.86, 0.72)
	mat.roughness = 0.86
	bm.material = mat
	p.mesh = bm
	parent.add_child(p)
	p.global_position = world_pos
	p.emitting = true
	p.finished.connect(p.queue_free)


func _update_debug_vis() -> void:
	var show_dbg := HitboxDebug.enabled and not _is_dead
	if _hurtbox_vis:
		_hurtbox_vis.visible = show_dbg
		if show_dbg:
			var mat := _hurtbox_vis.material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = HitboxDebug.COL_HURTBOX_HIT_FLASH if _hurt_flash_ticks > 0 else HitboxDebug.COL_HURTBOX_ENEMY
	if not show_dbg:
		_hide_all_telegraphs()
