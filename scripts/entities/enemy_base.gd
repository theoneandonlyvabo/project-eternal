extends CharacterBody3D
class_name EnemyBase

signal enemy_defeated(enemy: Node)

const DEFAULT_ENEMY_SCENE: PackedScene = preload("res://assets/models/characters/enemy_skeleton.glb")
const MALE_BODY_SCENE: PackedScene = preload("res://assets/models/characters/humanoid_base.glb")
const CLASSIC_HUMANOID_SCENE: PackedScene = preload("res://assets/models/characters/humanoid_classic.glb")
const MELEE_LIB: AnimationLibrary = preload("res://assets/animations/melee_lib.res")
const UAL_LIB: AnimationLibrary = preload("res://assets/animations/ual_standard.res")
const UAL2_LIB: AnimationLibrary = preload("res://assets/animations/ual2_standard.res")
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const PsxBloodBurstScript := preload("res://scripts/vfx/psx_blood_burst.gd")
const WeaponMeshBuilder := preload("res://scripts/weapons/weapon_mesh_builder.gd")
const ArcaneBoltScript := preload("res://scripts/weapons/arcane_bolt.gd")
const LootTableScript := preload("res://scripts/systems/loot_table.gd")

@export_enum("skeleton", "arcane_acolyte", "shield_knight", "wither_hound", "wraith", "hollowed_ghoul", "cave_spider") var enemy_archetype: String = "skeleton"
@export var loot_pool_id: String = ""
@export var model_scene: PackedScene = DEFAULT_ENEMY_SCENE
@export var entity_name: String = "Skeleton"
@export var is_sparring_ai: bool = false
@export var has_vision_cone: bool = false
@export var max_hp: float = 100.0
@export var max_poise: float = 65.0
@export var parries_required: int = 1
@export var body_weight: float = 78.0
@export var gear_weight: float = 0.0
@export var move_speed: float = 2.4
@export var vision_range: float = 11.5
@export var vision_half_angle_deg: float = 52.0
@export var alert_radius: float = 12.0
@export var detect_time_ticks: int = 60   # 2.0s in vision cone -> Alerted / In Combat
@export var deaggro_time_ticks: int = 150 # 5.0s outside radius & vision cone -> Out of Combat
@export var attack_range: float = 2.3
@export var attack_damage: float = 15.0
@export var post_hit_attack_delay_ticks: int = 34 # ~1.13s @ 30 TPS cooldown AFTER hitstun ends so player can combo cleanly!
@export var patrol_radius: float = 4.5
@export var initial_patrol_dir: float = 1.0
@export var initial_facing_yaw: float = 0.0
@export var cloak_color: Color = Color(0.32, 0.12, 0.14)
@export var armor_visible: bool = true
@export var reward_withershards: int = 75
@export var reward_coins: int = 20

# Flat customizable damage-type resistance multipliers (< 0 = auto-tuned by archetype; 1.0 = neutral; >1 = weak; <1 = resistant)
@export var slash_damage_mult: float = -1.0
@export var blunt_damage_mult: float = -1.0
@export var pierce_damage_mult: float = -1.0
@export var arcane_damage_mult: float = -1.0

# Zone-bound custom territory aggro (inspired by God's Tears Field Demon cornfield aggro)
@export var use_territory_aggro: bool = false:
	set(v):
		use_territory_aggro = v
		if is_inside_tree():
			_sync_vision_cone_visual()
@export var territory_half_extents: Vector3 = Vector3(8.0, 4.0, 8.0)
@export var territory_area_path: NodePath = NodePath("")

# Dormant / Statue head-snap stalking mode (stays eerie & still, snapping toward player until triggered)
@export var dormant_statue_mode: bool = false:
	set(v):
		dormant_statue_mode = v
		if is_inside_tree() and not _is_dead and not _is_alerted:
			_is_dormant = v
			_sync_vision_cone_visual()
@export var dormant_watch_radius: float = 13.0
@export var dormant_wake_radius: float = 3.6

# Passive-unless-provoked mode (standard Hollowed Ghouls shamble docilely until player initiates combat!)
@export var provoke_only: bool = false
@export var aggressive_shard_variant: bool = false

# Fodder stumble quirk (optional vulnerable stumble after missing an attack; never opens Parry-Only Riposte)
@export var can_stumble_fodder: bool = false
@export_range(0.0, 1.0, 0.05) var stumble_chance: float = 0.18

const BAR_WIDTH: float = 0.84
const BAR_HEIGHT: float = 0.036

var hp: float = 100.0
var poise: float = 65.0
var _poise_regen_delay: int = 0
var _riposte_open_ticks: int = 0
var _riposte_from_parry: bool = false
var _parry_count: int = 0
var _last_hit_was_shield_blocked: bool = false
var _riposte_orb: MeshInstance3D = null
var _hound_rig: Node3D = null
var _hound_body_pivot: Node3D = null
var _hound_head_pivot: Node3D = null
var _hound_legs: Array[Node3D] = []
var _hound_anim_phase: float = 0.0
var _spider_rig: Node3D = null
var _spider_body_pivot: Node3D = null
var _spider_legs: Array[Node3D] = []
var _spider_anim_phase: float = 0.0
var _wraith_rig: Node3D = null
var _wraith_body_pivot: Node3D = null
var _wraith_arms: Array[Node3D] = []
var _wraith_strips: Array[Node3D] = []
var _wraith_anim_phase: float = 0.0
var _wraith_blink_cd: int = 0
var _wraith_is_ranged_attack: bool = false
var _ghoul_rig: Node3D = null
var _ghoul_body_pivot: Node3D = null
var _ghoul_head_pivot: Node3D = null
var _ghoul_arms: Array[Node3D] = []
var _ghoul_legs: Array[Node3D] = []
var _ghoul_anim_phase: float = 0.0
var _provoked: bool = false
var _hound_pounce_cd: int = 0
var _hound_is_pounce: bool = false
var _is_dormant: bool = false
var _sleep_frozen: bool = false
var _stumble_cd: int = 0
var _damage_type_mults: Dictionary = {}
var _last_damage_mult: float = 1.0
var _territory_area_ref: Area3D = null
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
var _vision_cone_vis: MeshInstance3D = null
var _vision_cone_mat: StandardMaterial3D = null
var _hurtbox_vis: MeshInstance3D = null
var _attack_hitbox_vis: MeshInstance3D = null
var _hurt_flash_ticks: int = 0
var _hit_flash_ticks: int = 0
var _hit_flash_mat: StandardMaterial3D = null
var _flash_meshes: Array[MeshInstance3D] = []
var _flash_emission_mats: Array[StandardMaterial3D] = []
var _current_anim: StringName = &""
var _player_ref: Node3D = null
var _active_corpse_loot: Node3D = null

# Vision cone detection & 5s de-aggro state (30 TPS)
var _detect_ticks: int = 0
var _is_alerted: bool = false
var _lose_sight_ticks: int = 0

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
var _patrol_stuck_ticks: int = 0
var _last_patrol_pos: Vector3 = Vector3.ZERO
var _hit_applied: bool = false
var _hit_stop_ticks: int = 0
var _saved_anim_speed: float = 1.0
var _pushback_vel: Vector3 = Vector3.ZERO
var _pushback_ticks: int = 0
var _pushback_total_ticks: int = 8
var _pending_pushback_vel: Vector3 = Vector3.ZERO
var _pending_pushback_ticks: int = 0
var _last_impact_pushed: bool = false
var _last_impact_mini_staggered: bool = false


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("damageable")
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35
	hp = max_hp
	poise = max_poise
	_spawn_pos = global_position
	_last_patrol_pos = global_position
	var world_init_yaw := initial_facing_yaw if absf(initial_facing_yaw) > 0.0001 else global_rotation.y
	rotation.y = 0.0
	_spawn_yaw = world_init_yaw
	_patrol_dir = -1.0 if initial_patrol_dir < 0.0 else 1.0
	_init_archetype_damage_modifiers()
	_is_dormant = dormant_statue_mode
	if not territory_area_path.is_empty():
		_territory_area_ref = get_node_or_null(territory_area_path) as Area3D
	_build_body()
	PsxBlobShadow.attach_to(self, 0.56)


func _init_archetype_damage_modifiers() -> void:
	var s := 1.0
	var b := 1.0
	var p := 1.0
	var a := 1.0
	match enemy_archetype:
		"skeleton":
			s = 0.90
			b = 1.35
			p = 0.78
			a = 1.10
		"wraith":
			s = 0.72
			b = 0.85
			p = 0.72
			a = 1.40
		"shield_knight":
			s = 0.80
			b = 1.25
			p = 0.95
			a = 1.20
		"wither_hound":
			s = 1.20
			b = 1.00
			p = 1.15
			a = 1.05
		"arcane_acolyte":
			s = 1.15
			b = 1.10
			p = 1.20
			a = 0.75
		"hollowed_ghoul":
			s = 1.22
			b = 1.05
			p = 1.12
			a = 1.15
		"cave_spider":
			s = 1.15
			b = 1.30
			p = 1.10
			a = 1.10
	_damage_type_mults = {
		"slash": slash_damage_mult if slash_damage_mult >= 0.0 else s,
		"blunt": blunt_damage_mult if blunt_damage_mult >= 0.0 else b,
		"pierce": pierce_damage_mult if pierce_damage_mult >= 0.0 else p,
		"arcane": arcane_damage_mult if arcane_damage_mult >= 0.0 else a,
		"true": 1.0,
	}


func get_damage_multiplier(damage_type: String) -> float:
	if damage_type == "true" or damage_type.is_empty():
		return 1.0
	return float(_damage_type_mults.get(damage_type.to_lower(), 1.0))


func get_last_damage_multiplier() -> float:
	return _last_damage_mult


func is_dormant_stalking() -> bool:
	return _is_dormant and not _is_dead


func is_stumbled() -> bool:
	return _state == "stumbled" and not _is_dead


func trigger_stumble(duration_ticks: int = 42) -> void:
	if _is_dead or _state == "riposte_open" or _state == "riposte_locked":
		return
	_state = "stumbled"
	_state_ticks = maxi(12, duration_ticks)
	_stumble_cd = 150
	_telegraph_orb.visible = false
	_set_status("STUMBLED!", Color(0.96, 0.86, 0.44), _state_ticks)
	var st_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
	_play_anim(st_clip, 0.08, 0.65, true)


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
		if _hp_bar_pivot != null and is_instance_valid(_hp_bar_pivot):
			_hp_bar_pivot.visible = false
		if _telegraph_orb != null and is_instance_valid(_telegraph_orb):
			_telegraph_orb.visible = false
		if _vision_cone_vis != null and is_instance_valid(_vision_cone_vis):
			_vision_cone_vis.visible = false
	if _body_col != null and is_instance_valid(_body_col):
		_body_col.disabled = frozen or _is_dead
	var bsh := get_node_or_null(PsxBlobShadow.NODE_NAME) as PsxBlobShadow
	if bsh != null:
		bsh.set_shadow_culled(frozen)
	if not frozen and (_player_ref == null or not is_instance_valid(_player_ref)) and is_inside_tree():
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D


func wake_from_dormant(alert_now: bool = true) -> void:
	if _sleep_frozen:
		set_sleep_frozen(false)
	if not _is_dormant:
		return
	_is_dormant = false
	if alert_now:
		_is_alerted = true
		_detect_ticks = detect_time_ticks
		_lose_sight_ticks = 0
		_set_status("AWAKENED!", Color(1.0, 0.34, 0.24), 42)
	_sync_vision_cone_visual()


func is_player_in_territory() -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if "_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")):
		return false
	if _territory_area_ref != null and is_instance_valid(_territory_area_ref):
		return _territory_area_ref.overlaps_body(_player_ref)
	var d := _player_ref.global_position - _spawn_pos
	return absf(d.x) <= territory_half_extents.x and absf(d.y) <= territory_half_extents.y and absf(d.z) <= territory_half_extents.z


func is_riposte_vulnerable() -> bool:
	return not _is_dead and _state == "riposte_open" and _riposte_open_ticks > 0 and _riposte_from_parry


func get_riposte_range() -> float:
	return 2.65


func get_riposte_stand_distance() -> float:
	return 1.18


func enter_riposte_vulnerable(banner_txt: String = "PARRIED! [R1] RIPOSTE", duration_ticks: int = 90, from_parry: bool = true) -> void:
	if _is_dead or not from_parry:
		return
	_state = "riposte_open"
	_state_ticks = duration_ticks
	_riposte_open_ticks = duration_ticks
	_riposte_from_parry = true
	_telegraph_orb.visible = false
	if _riposte_orb:
		_riposte_orb.visible = true
	_set_status(banner_txt, Color(1.0, 0.90, 0.32), duration_ticks)
	HitboxDebug.log("COMBAT", "%s parried -> riposte open (%dt)" % [entity_name, duration_ticks])
	if _anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break"):
		_play_anim(&"UAL2/Idle_Shield_Break", 0.08, 0.72, true)
	elif _anim_player and _anim_player.has_animation(&"MeleeLib/Parried"):
		_play_anim(&"MeleeLib/Parried", 0.08, 0.72, true)
	else:
		_play_anim(&"MeleeLib/Hurt2", 0.08, 0.75, true)


func begin_riposte_victim(attacker: Node3D) -> void:
	if _is_dead:
		return
	_state = "riposte_locked"
	_state_ticks = 95
	_riposte_open_ticks = 0
	_riposte_from_parry = false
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
	# Stage 1 (Impale / Drive-In): apply 30% crit damage, keep at >=1 HP until Stage 2 Finisher kills cleanly!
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
	# Stay upright during slow Stage 1 impale recoil (never collapse flat before Stage 2 finisher!)
	var impale_clip: StringName = &"MeleeLib/Hurt2" if (_anim_player and _anim_player.has_animation(&"MeleeLib/Hurt2")) else &"UAL/Hit_Chest"
	_play_anim(impale_clip, 0.06, 0.48, true)
	if _anim_player and _hit_stop_ticks > 0:
		_anim_player.speed_scale = 0.0


func on_parried_by_player(_actor: Node3D = null) -> void:
	# Normal enemies open on 1 parry; heavy elites (Shield Knight) require parries_required parries!
	var req := maxi(1, parries_required)
	if req <= 1:
		enter_riposte_vulnerable("PARRIED! [R1] RIPOSTE", 90)
		return
	_parry_count += 1
	_telegraph_orb.visible = false
	if _parry_count >= req:
		_parry_count = 0
		enter_riposte_vulnerable("GUARD SHATTERED! [R1] RIPOSTE", 96)
	else:
		_state = "staggered"
		_state_ticks = 22
		_cooldown_ticks = 28
		_set_status("PARRIED (%d/%d)" % [_parry_count, req], Color(1.0, 0.86, 0.36), 36)
		var p_clip: StringName = &"MeleeLib/Parried" if (_anim_player and _anim_player.has_animation(&"MeleeLib/Parried")) else &"MeleeLib/Hurt2"
		_play_anim(p_clip, 0.06, 0.90, true)


func get_parry_count() -> int:
	return _parry_count


func was_last_hit_shield_blocked() -> bool:
	return _last_hit_was_shield_blocked


func is_shield_blocking_from(attacker: Node3D, impact: Dictionary) -> bool:
	if enemy_archetype != "shield_knight" or _is_dead:
		return false
	if _state == "riposte_open" or _state == "riposte_locked" or _state == "staggered" or _state == "strike":
		return false
	if bool(impact.get("is_riposte", false)) or bool(impact.get("is_heavy", false)):
		return false
	if attacker == null:
		return false
	var to_atk := attacker.global_position - global_position
	to_atk.y = 0.0
	if to_atk.length_squared() < 0.001:
		return true
	var fwd := Vector3(sin(get_facing_yaw()), 0.0, cos(get_facing_yaw())).normalized()
	return fwd.dot(to_atk.normalized()) >= 0.35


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
	# Finisher blasts humanoid enemy backward cleanly even if light weapon!
	var fin_impact := impact.duplicate()
	fin_impact["pushes_back"] = true
	fin_impact["pushback_velocity"] = strike_dir * 6.8
	fin_impact["pushback_ticks"] = 9
	fin_impact["is_riposte"] = true
	take_hit(damage, attacker, fin_impact, global_position + Vector3(0.0, 1.22, 0.0), strike_dir)


func is_dead() -> bool:
	return _is_dead


func get_total_weight() -> float:
	return body_weight + gear_weight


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
	for mat in _flash_emission_mats:
		if is_instance_valid(mat):
			mat.emission_enabled = active
			if active:
				mat.emission = Color(1.0, 0.98, 0.92)
				mat.emission_energy_multiplier = 2.8 * alpha


func is_engaged_with_player() -> bool:
	return not _is_dead and _is_alerted


func get_detection_ratio() -> float:
	if _is_alerted:
		return 1.0
	return clampf(float(_detect_ticks) / float(maxi(1, detect_time_ticks)), 0.0, 1.0)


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


func get_lock_on_position() -> Vector3:
	if enemy_archetype == "cave_spider":
		return global_position + Vector3(0.0, 0.56, 0.0)
	if enemy_archetype == "wither_hound":
		return global_position + Vector3(0.0, 0.68, 0.0)
	# Upper chest / sternum on 1.78m humanoid
	return global_position + Vector3(0.0, 1.32, 0.0)


func get_hurtbox_radius() -> float:
	if enemy_archetype == "cave_spider":
		return 0.46
	if enemy_archetype == "wither_hound":
		return 0.44
	if enemy_archetype == "shield_knight":
		return 0.46
	return 0.42


func _has_line_of_sight_to_player() -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space == null:
		return true
	var eye_y := 0.65 if enemy_archetype == "cave_spider" else (0.88 if enemy_archetype == "wither_hound" else 1.50)
	var from_eye := global_position + Vector3(0.0, eye_y, 0.0)
	var player_crouched := "_is_crouching" in _player_ref and bool(_player_ref.get("_is_crouching"))
	var exclude: Array[RID] = [get_rid()]
	if _player_ref is CollisionObject3D:
		exclude.append((_player_ref as CollisionObject3D).get_rid())
	for other in get_tree().get_nodes_in_group("damageable"):
		if other is CollisionObject3D and other != self:
			exclude.append((other as CollisionObject3D).get_rid())
	var probe_ys: Array = [0.78, 1.08] if player_crouched else [1.18, 1.62]
	for py_v in probe_ys:
		var py := float(py_v)
		var to_target := _player_ref.global_position + Vector3(0.0, py, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from_eye, to_target, 1, exclude))
		if hit.is_empty():
			return true
	return false


func _can_see_player() -> bool:
	if _is_dead or not has_vision_cone:
		return false
	if (_player_ref == null or not is_instance_valid(_player_ref)) and is_inside_tree():
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if "_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")):
		return false
	var to_p := _player_ref.global_position - global_position
	var flat := Vector3(to_p.x, 0.0, to_p.z)
	var dist := flat.length()
	if dist > vision_range:
		return false
	if dist > 0.25:
		var yaw := get_facing_yaw()
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
		var cos_half := cos(deg_to_rad(vision_half_angle_deg))
		if fwd.dot(flat / dist) < cos_half:
			return false
	return _has_line_of_sight_to_player()


func _can_sense_player_nearby() -> bool:
	if _is_dead or not has_vision_cone or _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if "_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")):
		return false
	var to_p := _player_ref.global_position - global_position
	if absf(to_p.y) > 2.6:
		return false
	var dist := Vector2(to_p.x, to_p.z).length()
	var player_crouched := "_is_crouching" in _player_ref and bool(_player_ref.get("_is_crouching"))
	var p_spd := 0.0
	if _player_ref is CharacterBody3D:
		var pv := (_player_ref as CharacterBody3D).velocity
		p_spd = Vector2(pv.x, pv.z).length()
	var sense_radius := 1.25 if player_crouched else (5.2 if p_spd > 4.2 else 3.4)
	if dist > sense_radius:
		return false
	return _has_line_of_sight_to_player()


func _is_player_in_combat_radius() -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if "_is_dead" in _player_ref and bool(_player_ref.get("_is_dead")):
		return false
	var flat := _player_ref.global_position - global_position
	flat.y = 0.0
	return flat.length() <= alert_radius


func _update_vision_and_alert() -> void:
	if _is_dead:
		_is_alerted = false
		_detect_ticks = 0
		_lose_sight_ticks = 0
		return

	# Passive-unless-provoked Hollowed Ghouls shamble/crouch peacefully until hit by player!
	if provoke_only and not _provoked:
		_is_alerted = false
		_detect_ticks = 0
		_lose_sight_ticks = 0
		_sync_vision_cone_visual()
		return

	# Dormant statue mode: stays eerily still snapping facing toward player until provoked or approached closely
	if _is_dormant:
		if _player_ref != null and is_instance_valid(_player_ref):
			var d_flat := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
			if d_flat <= dormant_wake_radius or (use_territory_aggro and is_player_in_territory()):
				wake_from_dormant(true)
		_sync_vision_cone_visual()
		return

	# Zone-bound custom territory aggro (e.g., church nave, cornfield/garden yard, crypt chamber)
	if use_territory_aggro:
		var in_zone := is_player_in_territory()
		if in_zone:
			_is_alerted = true
			_detect_ticks = detect_time_ticks
			_lose_sight_ticks = 0
		elif _is_alerted:
			_lose_sight_ticks += 1
			var exit_limit := mini(deaggro_time_ticks, 60)
			if _lose_sight_ticks >= exit_limit:
				_is_alerted = false
				_detect_ticks = 0
				_lose_sight_ticks = 0
				_state = "idle"
				_set_status("LEFT TERRITORY", Color(0.72, 0.80, 0.76), 36)
		_sync_vision_cone_visual()
		return

	if not has_vision_cone:
		_is_alerted = false
		_detect_ticks = 0
		_lose_sight_ticks = 0
		return

	var sees := _can_see_player()
	var sensed := false if sees else _can_sense_player_nearby()
	if not _is_alerted:
		if sees or sensed:
			var flat_d := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
			var step := 2 if (flat_d < 4.5 or sensed) else 1
			_detect_ticks = mini(detect_time_ticks, _detect_ticks + step)
			var pct := int(roundf(float(_detect_ticks) / float(maxi(1, detect_time_ticks)) * 100.0))
			if _detect_ticks >= detect_time_ticks:
				_is_alerted = true
				_lose_sight_ticks = 0
				_set_status("! DETECTED !", Color(1.0, 0.28, 0.22), 45)
			else:
				_set_status("? %d%%" % pct, Color(1.0, 0.84, 0.30), 6)
		elif _detect_ticks > 0:
			_detect_ticks = maxi(0, _detect_ticks - 2)
			if _detect_ticks == 0 and _status_label and _status_label.text.begins_with("?"):
				_status_label.text = ""
	else:
		# Stay alerted while player is inside enemy radius OR visible in vision cone.
		# Leave both for 5.0 seconds (150 ticks) -> drop combat!
		if sees or _is_player_in_combat_radius():
			_lose_sight_ticks = 0
		else:
			_lose_sight_ticks += 1
			var rem_sec := maxf(0.0, float(deaggro_time_ticks - _lose_sight_ticks) / 30.0)
			if _status_clear_ticks <= 0:
				_set_status("SEARCHING %.1fs" % rem_sec, Color(0.96, 0.72, 0.32), 4)
			if _lose_sight_ticks >= deaggro_time_ticks:
				_is_alerted = false
				_detect_ticks = 0
				_lose_sight_ticks = 0
				_state = "idle"
				_set_status("LOST SIGHT", Color(0.72, 0.80, 0.76), 36)

	_sync_vision_cone_visual()


func _sync_vision_cone_visual() -> void:
	if _vision_cone_vis == null or _vision_cone_mat == null:
		return
	_vision_cone_vis.visible = has_vision_cone and not _is_dead and not _is_dormant and not use_territory_aggro
	if not _vision_cone_vis.visible:
		return
	if _is_alerted:
		_vision_cone_mat.albedo_color = Color(0.95, 0.22, 0.18, 0.18)
	elif _detect_ticks > 0:
		var t := get_detection_ratio()
		_vision_cone_mat.albedo_color = Color(0.96, 0.82, 0.24, lerpf(0.16, 0.30, t))
	else:
		_vision_cone_mat.albedo_color = Color(0.90, 0.86, 0.48, 0.11)


func reset_for_shrine_respawn() -> void:
	if _active_corpse_loot != null and is_instance_valid(_active_corpse_loot):
		_active_corpse_loot.queue_free()
	_active_corpse_loot = null
	_is_dead = false
	_is_alerted = false
	_is_dormant = dormant_statue_mode
	_detect_ticks = 0
	_lose_sight_ticks = 0
	_hound_pounce_cd = 0
	_stumble_cd = 0
	hp = max_hp
	poise = max_poise
	_poise_regen_delay = 0
	_riposte_open_ticks = 0
	_riposte_from_parry = false
	_parry_count = 0
	_last_hit_was_shield_blocked = false
	if _riposte_orb:
		_riposte_orb.visible = false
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
	_patrol_dir = -1.0 if initial_patrol_dir < 0.0 else 1.0
	_patrol_stuck_ticks = 0
	_last_patrol_pos = _spawn_pos
	_hurt_flash_ticks = 0
	_hit_flash_ticks = 0
	_sync_hit_flash()
	_hit_stop_ticks = 0
	_pushback_vel = Vector3.ZERO
	_pushback_ticks = 0
	_pending_pushback_vel = Vector3.ZERO
	_pending_pushback_ticks = 0
	_last_impact_pushed = false
	_last_impact_mini_staggered = false
	velocity = Vector3.ZERO
	rotation.y = 0.0
	global_position = _spawn_pos
	if _visual:
		_visual.visible = true
		_visual.position = Vector3.ZERO
		set_facing_world_yaw(_spawn_yaw, 1.0)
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
	_sync_vision_cone_visual()
	_play_anim(&"UAL/Idle", 0.0, 1.0, true)


func _build_body() -> void:
	var is_hound := (enemy_archetype == "wither_hound")
	var is_spider := (enemy_archetype == "cave_spider")
	var is_low_beast := is_hound or is_spider
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44 if is_spider else (0.40 if is_hound else 0.36)
	cap.height = 0.88 if is_spider else (0.94 if is_hound else 1.78)
	col.shape = cap
	col.position.y = cap.height * 0.5
	add_child(col)
	_body_col = col

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	set_facing_world_yaw(_spawn_yaw, 1.0)

	_flash_meshes.clear()
	_flash_emission_mats.clear()
	_init_hit_flash_material()

	if is_hound:
		_build_wither_hound_mesh()
	elif is_spider:
		_build_cave_spider_mesh()
	elif enemy_archetype == "wraith":
		_build_wraith_mesh()
	elif enemy_archetype == "hollowed_ghoul":
		_build_hollowed_ghoul_mesh()
	else:
		_build_humanoid_or_skeleton_mesh()

	# High-contrast emissive combat telegraph cue (per VISUAL_STYLE spec!)
	_telegraph_orb = MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.18
	orb_mesh.height = 0.36
	orb_mesh.radial_segments = 8
	orb_mesh.rings = 4
	_telegraph_orb.mesh = orb_mesh
	var tele_mat := StandardMaterial3D.new()
	if enemy_archetype == "arcane_acolyte":
		tele_mat.albedo_color = Color(0.42, 0.88, 1.0)
		tele_mat.emission = Color(0.32, 0.72, 1.0)
	elif enemy_archetype == "wraith":
		tele_mat.albedo_color = Color(0.46, 1.0, 0.76)
		tele_mat.emission = Color(0.32, 0.94, 0.68)
	elif is_spider:
		tele_mat.albedo_color = Color(0.86, 1.0, 0.28)
		tele_mat.emission = Color(0.68, 0.94, 0.18)
	else:
		tele_mat.albedo_color = Color(1.0, 0.32, 0.18)
		tele_mat.emission = Color(1.0, 0.25, 0.12)
	tele_mat.emission_enabled = true
	tele_mat.emission_energy_multiplier = 3.2
	tele_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_orb.material_override = tele_mat
	_telegraph_orb.position = Vector3(0.0, 0.72 if is_spider else (0.86 if is_hound else 1.55), 0.65 if is_low_beast else 0.45)
	_telegraph_orb.visible = false
	_visual.add_child(_telegraph_orb)

	# Bright golden Riposte / Stance-Break glint right on enemy chest!
	_riposte_orb = MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.22
	rm.height = 0.44
	rm.radial_segments = 8
	rm.rings = 4
	_riposte_orb.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.92, 0.42)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.82, 0.22)
	rmat.emission_energy_multiplier = 4.2
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_riposte_orb.material_override = rmat
	_riposte_orb.position = Vector3(0.0, 0.56 if is_spider else (0.68 if is_hound else 1.24), 0.48 if is_low_beast else 0.26)
	_riposte_orb.visible = false
	_visual.add_child(_riposte_orb)

	# Ground-projected Vision Cone wedge for readable stealth / 2s detection zone
	if has_vision_cone:
		_build_vision_cone_mesh()

	# Visual hurtbox capsule & forward attack hitbox sphere (shown only in ` Debug Mode)
	_hurtbox_vis = HitboxDebug.create_capsule_mesh(cap.radius, cap.height, HitboxDebug.COL_HURTBOX_ENEMY)
	_hurtbox_vis.name = "EnemyHurtboxVis"
	_hurtbox_vis.position.y = cap.height * 0.5
	_hurtbox_vis.visible = HitboxDebug.enabled
	add_child(_hurtbox_vis)

	_attack_hitbox_vis = HitboxDebug.create_sphere_mesh(0.92 if is_low_beast else 1.10, HitboxDebug.COL_HITBOX_ACTIVE)
	_attack_hitbox_vis.name = "EnemyAttackHitboxVis"
	_attack_hitbox_vis.position = Vector3(0.0, 0.58 if is_spider else (0.68 if is_hound else 1.10), 1.02 if is_low_beast else 1.20)
	_attack_hitbox_vis.visible = false
	_visual.add_child(_attack_hitbox_vis)

	# World-space 3D Health Bar + delayed gold trail + "-XX" damage text directly underneath
	_build_health_bar()
	if is_spider and _hp_bar_pivot:
		_hp_bar_pivot.position.y = 1.34
	elif is_hound and _hp_bar_pivot:
		_hp_bar_pivot.position.y = 1.44


func _build_humanoid_or_skeleton_mesh() -> void:
	var scene_res: PackedScene = model_scene
	if enemy_archetype == "arcane_acolyte":
		scene_res = CLASSIC_HUMANOID_SCENE
	elif enemy_archetype == "shield_knight":
		scene_res = MALE_BODY_SCENE
	elif scene_res == null:
		scene_res = DEFAULT_ENEMY_SCENE

	var model := scene_res.instantiate()
	model.name = "Model"
	_visual.add_child(model)

	if enemy_archetype == "arcane_acolyte" or enemy_archetype == "shield_knight":
		var body_tex := "armor_plate" if enemy_archetype == "shield_knight" else "tunic_cloth"
		var body_col := Color(0.76, 0.78, 0.84) if enemy_archetype == "shield_knight" else Color(0.46, 0.36, 0.70)
		var body_mat := PsxTexturePalette.make_psx_material(body_col, body_tex, 0.80 if enemy_archetype == "shield_knight" else 0.70)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for s_idx in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s_idx, body_mat)
			_flash_meshes.append(mi)
		_attach_archetype_equipment(model)
	else:
		# Default rigged PSX Skeleton: preserve alpha-scissored PSX texture with crisp Nearest filtering
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var surf_count := mi.mesh.get_surface_count()
			var used_emission_flash := false
			for s_idx in range(surf_count):
				var base_mat := mi.get_active_material(s_idx)
				if base_mat is StandardMaterial3D:
					var inst_mat := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					inst_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					inst_mat.roughness = 0.90
					mi.set_surface_override_material(s_idx, inst_mat)
					if inst_mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						_flash_emission_mats.append(inst_mat)
						used_emission_flash = true
			if not used_emission_flash:
				_flash_meshes.append(mi)

	_anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _anim_player == null:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"
		model.add_child(_anim_player)
	if _anim_player:
		_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		if not _anim_player.has_animation_library(&"UAL"):
			_anim_player.add_animation_library(&"UAL", UAL_LIB)
		if not _anim_player.has_animation_library(&"UAL2"):
			_anim_player.add_animation_library(&"UAL2", UAL2_LIB)
		if not _anim_player.has_animation_library(&"MeleeLib"):
			_anim_player.add_animation_library(&"MeleeLib", MELEE_LIB)
		_anim_player.playback_default_blend_time = 0.16
		_play_anim(&"UAL/Idle", 0.0, 1.0)


func _attach_archetype_equipment(model: Node) -> void:
	var skel := model.get_node_or_null("HumanoidRoot/GeneralSkeleton") as Skeleton3D
	var rh_parent: Node3D = _visual
	var lh_parent: Node3D = _visual
	if skel != null:
		var rh_idx := skel.find_bone("RightHand")
		if rh_idx >= 0:
			var rh := BoneAttachment3D.new()
			rh.name = "EnemyRightHandSocket"
			rh.bone_name = "RightHand"
			rh.bone_idx = rh_idx
			skel.add_child(rh)
			var hp := Node3D.new()
			hp.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0.0, 0.085, 0.025))
			rh.add_child(hp)
			rh_parent = hp
		var lh_idx := skel.find_bone("LeftHand")
		if lh_idx >= 0:
			var lh := BoneAttachment3D.new()
			lh.name = "EnemyLeftHandSocket"
			lh.bone_name = "LeftHand"
			lh.bone_idx = lh_idx
			skel.add_child(lh)
			lh_parent = lh

	if enemy_archetype == "arcane_acolyte":
		var staff := WeaponMeshBuilder.build_weapon_node("elder_staff")
		staff.name = "AcolyteStaff"
		rh_parent.add_child(staff)
	elif enemy_archetype == "shield_knight":
		var sword := WeaponMeshBuilder.build_weapon_node("broadsword")
		sword.name = "KnightBroadsword"
		rh_parent.add_child(sword)
		var shield := _build_kite_shield_node()
		shield.name = "KnightKiteShield"
		if lh_parent == _visual:
			shield.position = Vector3(-0.42, 1.05, 0.36)
		else:
			shield.position = Vector3(0.06, 0.04, 0.10)
			shield.rotation_degrees = Vector3(0.0, 16.0, 88.0)
		lh_parent.add_child(shield)


func _build_kite_shield_node() -> Node3D:
	var root := Node3D.new()
	var face_mat := PsxTexturePalette.make_psx_material(Color(0.95, 0.92, 0.90), "shield_kite", 1.0)
	face_mat.uv1_triplanar = false
	var rim_mat := PsxTexturePalette.make_psx_material(Color(0.46, 0.48, 0.52), "blade_steel", 1.0)

	# Upper kite shield plate (UV-mapped directly to 64x64 psx_shield_kite.png)
	var upper := MeshInstance3D.new()
	var ub := BoxMesh.new()
	ub.size = Vector3(0.56, 0.62, 0.06)
	upper.mesh = ub
	upper.position = Vector3(0.0, 0.14, 0.0)
	upper.set_surface_override_material(0, face_mat)
	root.add_child(upper)
	_flash_meshes.append(upper)

	# Lower tapered kite tip
	var tip := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.34, 0.36, 0.055)
	tip.mesh = tb
	tip.position = Vector3(0.0, -0.30, 0.0)
	tip.rotation_degrees.z = 45.0
	tip.set_surface_override_material(0, rim_mat)
	root.add_child(tip)
	_flash_meshes.append(tip)
	return root


func _build_wither_hound_mesh() -> void:
	# Compact low-poly PSX quadruped beast (~115 tris total, procedural 30 TPS animation!)
	_hound_rig = Node3D.new()
	_hound_rig.name = "WitherHoundRig"
	_visual.add_child(_hound_rig)

	_hound_body_pivot = Node3D.new()
	_hound_body_pivot.position = Vector3(0.0, 0.56, 0.0)
	_hound_rig.add_child(_hound_body_pivot)

	var hide_mat := PsxTexturePalette.make_psx_material(Color(0.28, 0.24, 0.24), "bedrock", 0.58)
	var bone_mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.72, 0.64), "cobblestone", 0.58)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(1.0, 0.72, 0.26)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.56, 0.16)
	eye_mat.emission_energy_multiplier = 3.4

	# Gaunt chest & ribcage
	var chest := _add_hound_box(_hound_body_pivot, Vector3(0.42, 0.34, 0.62), Vector3(0.0, 0.04, 0.16), hide_mat)
	chest.name = "HoundChest"
	# Narrow flank & haunches
	var flank := _add_hound_box(_hound_body_pivot, Vector3(0.32, 0.26, 0.52), Vector3(0.0, 0.02, -0.34), hide_mat)
	flank.name = "HoundFlank"
	# Bony Withershard spine ridge spikes
	for i in range(4):
		var sp := _add_hound_box(_hound_body_pivot, Vector3(0.07, 0.16, 0.11), Vector3(0.0, 0.22 - float(i) * 0.015, 0.30 - float(i) * 0.22), bone_mat)
		sp.rotation_degrees.x = -24.0
	# Whip tail
	var tail := _add_hound_box(_hound_body_pivot, Vector3(0.08, 0.08, 0.44), Vector3(0.0, 0.08, -0.76), hide_mat)
	tail.rotation_degrees.x = 22.0

	# Articulated Head & Snout
	_hound_head_pivot = Node3D.new()
	_hound_head_pivot.position = Vector3(0.0, 0.14, 0.52)
	_hound_body_pivot.add_child(_hound_head_pivot)
	_add_hound_box(_hound_head_pivot, Vector3(0.28, 0.24, 0.34), Vector3(0.0, 0.04, 0.10), hide_mat)
	_add_hound_box(_hound_head_pivot, Vector3(0.18, 0.14, 0.30), Vector3(0.0, -0.02, 0.34), bone_mat) # Gaunt skull snout
	var ear_l := _add_hound_box(_hound_head_pivot, Vector3(0.06, 0.16, 0.09), Vector3(-0.11, 0.20, 0.04), hide_mat)
	ear_l.rotation_degrees.z = 16.0
	var ear_r := _add_hound_box(_hound_head_pivot, Vector3(0.06, 0.16, 0.09), Vector3(0.11, 0.20, 0.04), hide_mat)
	ear_r.rotation_degrees.z = -16.0
	for ex in [-0.08, 0.08]:
		var eye := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.055, 0.04, 0.04)
		eye.mesh = eb
		eye.position = Vector3(ex, 0.08, 0.26)
		eye.material_override = eye_mat
		_hound_head_pivot.add_child(eye)

	# 4 Articulated Legs (FL, FR, BL, BR)
	_hound_legs.clear()
	var leg_anchors := [
		Vector3(-0.18, -0.06,  0.34),
		Vector3( 0.18, -0.06,  0.34),
		Vector3(-0.15, -0.06, -0.44),
		Vector3( 0.15, -0.06, -0.44),
	]
	for lp in leg_anchors:
		var pivot := Node3D.new()
		pivot.position = lp
		_hound_body_pivot.add_child(pivot)
		_add_hound_box(pivot, Vector3(0.11, 0.52, 0.12), Vector3(0.0, -0.24, 0.0), hide_mat)
		_hound_legs.append(pivot)


func _add_hound_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_flash_meshes.append(mi)
	return mi


func _animate_wither_hound(delta: float) -> void:
	if _hound_body_pivot == null:
		return
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if _is_dead:
		_hound_body_pivot.position.y = lerpf(_hound_body_pivot.position.y, 0.20, clampf(10.0 * delta, 0.0, 1.0))
		_hound_body_pivot.rotation.z = lerpf(_hound_body_pivot.rotation.z, PI * 0.48, clampf(10.0 * delta, 0.0, 1.0))
		return
	_hound_body_pivot.rotation.z = lerpf(_hound_body_pivot.rotation.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
	if _state == "windup":
		# Coiled low predator crouch ready to pounce!
		_hound_body_pivot.position.y = lerpf(_hound_body_pivot.position.y, 0.40, clampf(14.0 * delta, 0.0, 1.0))
		_hound_body_pivot.rotation.x = lerpf(_hound_body_pivot.rotation.x, -0.26, clampf(14.0 * delta, 0.0, 1.0))
	elif _state == "strike":
		# Lunging pounce stretch forward!
		_hound_body_pivot.position.y = lerpf(_hound_body_pivot.position.y, 0.72, clampf(16.0 * delta, 0.0, 1.0))
		_hound_body_pivot.rotation.x = lerpf(_hound_body_pivot.rotation.x, 0.24, clampf(16.0 * delta, 0.0, 1.0))
	elif _state == "riposte_open" or _state == "staggered":
		_hound_body_pivot.position.y = lerpf(_hound_body_pivot.position.y, 0.44, clampf(10.0 * delta, 0.0, 1.0))
		_hound_body_pivot.rotation.x = lerpf(_hound_body_pivot.rotation.x, 0.14, clampf(10.0 * delta, 0.0, 1.0))
	else:
		_hound_anim_phase += delta * (13.0 if horiz_spd > 0.6 else 3.2)
		var bob := absf(sin(_hound_anim_phase)) * (0.09 if horiz_spd > 0.6 else 0.02)
		_hound_body_pivot.position.y = lerpf(_hound_body_pivot.position.y, 0.56 + bob, clampf(12.0 * delta, 0.0, 1.0))
		_hound_body_pivot.rotation.x = lerpf(_hound_body_pivot.rotation.x, sin(_hound_anim_phase) * (0.14 if horiz_spd > 0.6 else 0.02), clampf(12.0 * delta, 0.0, 1.0))

	if _hound_legs.size() == 4:
		var swing := sin(_hound_anim_phase) * (0.68 if horiz_spd > 0.6 else 0.06)
		if _state == "strike":
			_hound_legs[0].rotation.x = -0.85
			_hound_legs[1].rotation.x = -0.85
			_hound_legs[2].rotation.x = 0.75
			_hound_legs[3].rotation.x = 0.75
		else:
			_hound_legs[0].rotation.x = swing
			_hound_legs[1].rotation.x = swing * 0.85 + 0.12
			_hound_legs[2].rotation.x = -swing
			_hound_legs[3].rotation.x = -swing * 0.85 - 0.12


func _build_cave_spider_mesh() -> void:
	# Chunky low-poly PS1 Cave Spider (~180 tris, 8 articulated jointed legs >=0.075m thick, glowing eyes & fangs!)
	_spider_rig = Node3D.new()
	_spider_rig.name = "CaveSpiderRig"
	_visual.add_child(_spider_rig)

	_spider_body_pivot = Node3D.new()
	_spider_body_pivot.position = Vector3(0.0, 0.44, 0.0)
	_spider_rig.add_child(_spider_body_pivot)

	var chitin_dark := PsxTexturePalette.make_psx_material(Color(0.20, 0.19, 0.22), "bedrock", 0.62)
	var chitin_moss := PsxTexturePalette.make_psx_material(Color(0.32, 0.36, 0.30), "cobblestone", 0.58)
	var fang_mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.72, 0.62), "cobblestone", 0.55)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(0.84, 1.0, 0.38)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.64, 0.96, 0.22)
	eye_mat.emission_energy_multiplier = 3.2

	# Chunky cephalothorax (head-thorax carapace)
	_add_hound_box(_spider_body_pivot, Vector3(0.46, 0.28, 0.48), Vector3(0.0, 0.02, 0.18), chitin_dark)
	_add_hound_box(_spider_body_pivot, Vector3(0.36, 0.12, 0.34), Vector3(0.0, 0.16, 0.14), chitin_moss)
	# Bulbous angled rear abdomen with pale chitin ridges
	var abd := _add_hound_box(_spider_body_pivot, Vector3(0.62, 0.46, 0.68), Vector3(0.0, 0.16, -0.44), chitin_dark)
	abd.rotation_degrees.x = -14.0
	var abd_cap := _add_hound_box(_spider_body_pivot, Vector3(0.46, 0.16, 0.48), Vector3(0.0, 0.38, -0.46), chitin_moss)
	abd_cap.rotation_degrees.x = -16.0

	# Chunky mandibles / fangs protruding forward (+Z)
	for side: float in [-1.0, 1.0]:
		var chelicera := _add_hound_box(_spider_body_pivot, Vector3(0.11, 0.15, 0.22), Vector3(side * 0.13, -0.04, 0.46), chitin_dark)
		chelicera.rotation_degrees.x = 18.0
		var fang := _add_hound_box(_spider_body_pivot, Vector3(0.075, 0.16, 0.085), Vector3(side * 0.11, -0.14, 0.56), fang_mat)
		fang.rotation_degrees.x = -20.0
		fang.rotation_degrees.z = -side * 12.0

	# Glowing cluster eyes across the brow
	for ex: float in [-0.14, -0.055, 0.055, 0.14]:
		var ey := 0.08 if absf(ex) < 0.09 else 0.05
		var eye := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.055, 0.048, 0.045)
		eye.mesh = eb
		eye.position = Vector3(ex, ey, 0.42)
		eye.material_override = eye_mat
		_spider_body_pivot.add_child(eye)

	# 8 Chunky Articulated Jointed Legs (4 left, 4 right) — obeys PS1 Chunky Minimum Radius Rule (>=0.08m)!
	_spider_legs.clear()
	var z_offsets: Array[float] = [0.30, 0.14, -0.02, -0.18]
	var yaw_spreads: Array[float] = [34.0, 12.0, -14.0, -36.0]
	for li in range(4):
		for side: float in [-1.0, 1.0]:
			var lp := Node3D.new()
			lp.position = Vector3(side * 0.22, 0.02, z_offsets[li])
			lp.rotation_degrees.y = side * yaw_spreads[li]
			lp.set_meta("side", side)
			lp.set_meta("pair_idx", li)
			_spider_body_pivot.add_child(lp)
			var femur := _add_hound_box(lp, Vector3(0.46, 0.095, 0.095), Vector3(side * 0.22, 0.14, 0.0), chitin_dark)
			femur.rotation_degrees.z = side * 32.0
			var tibia := _add_hound_box(lp, Vector3(0.09, 0.56, 0.09), Vector3(side * 0.48, -0.08, 0.0), chitin_moss if li % 2 == 0 else chitin_dark)
			tibia.rotation_degrees.z = -side * 16.0
			_spider_legs.append(lp)


func _animate_cave_spider(delta: float) -> void:
	if _spider_body_pivot == null:
		return
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if _is_dead:
		_spider_body_pivot.position.y = lerpf(_spider_body_pivot.position.y, 0.24, clampf(10.0 * delta, 0.0, 1.0))
		_spider_body_pivot.rotation.z = lerpf(_spider_body_pivot.rotation.z, PI * 0.88, clampf(9.0 * delta, 0.0, 1.0))
		for lp in _spider_legs:
			var side := float(lp.get_meta("side", 1.0))
			lp.rotation.z = lerpf(lp.rotation.z, side * 0.55, clampf(10.0 * delta, 0.0, 1.0))
		return

	_spider_body_pivot.rotation.z = lerpf(_spider_body_pivot.rotation.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
	if _state == "windup":
		_spider_body_pivot.position.y = lerpf(_spider_body_pivot.position.y, 0.54, clampf(14.0 * delta, 0.0, 1.0))
		_spider_body_pivot.rotation.x = lerpf(_spider_body_pivot.rotation.x, -0.34, clampf(14.0 * delta, 0.0, 1.0))
	elif _state == "strike":
		_spider_body_pivot.position.y = lerpf(_spider_body_pivot.position.y, 0.36, clampf(18.0 * delta, 0.0, 1.0))
		_spider_body_pivot.rotation.x = lerpf(_spider_body_pivot.rotation.x, 0.24, clampf(18.0 * delta, 0.0, 1.0))
	elif _state == "riposte_open" or _state == "staggered" or _state == "stumbled":
		_spider_body_pivot.position.y = lerpf(_spider_body_pivot.position.y, 0.34, clampf(10.0 * delta, 0.0, 1.0))
		_spider_body_pivot.rotation.x = lerpf(_spider_body_pivot.rotation.x, -0.18, clampf(10.0 * delta, 0.0, 1.0))
	else:
		_spider_anim_phase += delta * (15.5 if horiz_spd > 0.5 else 3.8)
		var bob := absf(sin(_spider_anim_phase)) * (0.06 if horiz_spd > 0.5 else 0.018)
		_spider_body_pivot.position.y = lerpf(_spider_body_pivot.position.y, 0.44 + bob, clampf(12.0 * delta, 0.0, 1.0))
		_spider_body_pivot.rotation.x = lerpf(_spider_body_pivot.rotation.x, sin(_spider_anim_phase * 0.5) * 0.05, clampf(10.0 * delta, 0.0, 1.0))

	for i in range(_spider_legs.size()):
		var lp := _spider_legs[i]
		var side := float(lp.get_meta("side", 1.0))
		var pair_idx := int(lp.get_meta("pair_idx", 0))
		if _state == "windup" and pair_idx == 0:
			lp.rotation.z = lerpf(lp.rotation.z, side * 0.62, clampf(14.0 * delta, 0.0, 1.0))
			lp.rotation.x = lerpf(lp.rotation.x, -0.35, clampf(14.0 * delta, 0.0, 1.0))
		else:
			var alt := 0.0 if ((pair_idx + (0 if side < 0.0 else 1)) % 2 == 0) else PI
			var amp := 0.42 if horiz_spd > 0.5 else 0.05
			lp.rotation.z = sin(_spider_anim_phase + alt) * amp * 0.65
			lp.rotation.x = cos(_spider_anim_phase + alt) * amp


func _build_wraith_mesh() -> void:
	# Floating tattered dark-hooded specter (~150 tris, zero solid legs, dissolving into smoke strips!)
	_wraith_rig = Node3D.new()
	_wraith_rig.name = "WraithRig"
	_visual.add_child(_wraith_rig)

	_wraith_body_pivot = Node3D.new()
	_wraith_body_pivot.position = Vector3(0.0, 1.18, 0.0)
	_wraith_rig.add_child(_wraith_body_pivot)

	var cloak_mat := PsxTexturePalette.make_psx_material(Color(0.20, 0.22, 0.24), "tunic_cloth", 0.75)
	var shroud_dark := PsxTexturePalette.make_psx_material(Color(0.11, 0.13, 0.15), "tunic_cloth", 0.85)
	var bone_mat := PsxTexturePalette.make_psx_material(Color(0.70, 0.68, 0.60), "cobblestone", 0.62)

	var void_mat := StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = Color(0.02, 0.025, 0.03)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(0.64, 1.0, 0.78)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.42, 0.96, 0.72)
	eye_mat.emission_energy_multiplier = 3.2

	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.albedo_color = Color(0.24, 0.34, 0.30, 0.42)

	# Hunched draped upper cloak & shoulders
	var torso := _add_hound_box(_wraith_body_pivot, Vector3(0.56, 0.64, 0.36), Vector3(0.0, 0.10, 0.0), cloak_mat)
	torso.rotation_degrees.x = 12.0
	var mantle := _add_hound_box(_wraith_body_pivot, Vector3(0.76, 0.24, 0.44), Vector3(0.0, 0.38, 0.02), shroud_dark)
	mantle.rotation_degrees.x = 14.0

	# Deep pointed faceless Nazgul-style hood + shadowy void + eerie pinprick eyes
	var hood_back := _add_hound_box(_wraith_body_pivot, Vector3(0.36, 0.44, 0.42), Vector3(0.0, 0.66, 0.04), shroud_dark)
	hood_back.rotation_degrees.x = 16.0
	var hood_peak := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.02
	pm.bottom_radius = 0.20
	pm.height = 0.34
	pm.radial_segments = 5
	hood_peak.mesh = pm
	hood_peak.material_override = shroud_dark
	hood_peak.position = Vector3(0.0, 0.92, -0.06)
	hood_peak.rotation_degrees.x = -34.0
	_wraith_body_pivot.add_child(hood_peak)
	_flash_meshes.append(hood_peak)

	var face_void := MeshInstance3D.new()
	var fbm := BoxMesh.new()
	fbm.size = Vector3(0.24, 0.30, 0.10)
	face_void.mesh = fbm
	face_void.material_override = void_mat
	face_void.position = Vector3(0.0, 0.64, 0.21)
	_wraith_body_pivot.add_child(face_void)

	for ex in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		var ebm := BoxMesh.new()
		ebm.size = Vector3(0.036, 0.026, 0.026)
		eye.mesh = ebm
		eye.material_override = eye_mat
		eye.position = Vector3(ex, 0.68, 0.26)
		_wraith_body_pivot.add_child(eye)

	# Faint emerald Withershard spark inside tattered chest hollow
	var core := MeshInstance3D.new()
	var csm := CylinderMesh.new()
	csm.top_radius = 0.01
	csm.bottom_radius = 0.065
	csm.height = 0.18
	csm.radial_segments = 4
	core.mesh = csm
	core.material_override = eye_mat
	core.position = Vector3(0.0, 0.18, 0.16)
	_wraith_body_pivot.add_child(core)

	# 6 Shredded tattered cloak ribbons trailing below torso (zero solid legs!)
	_wraith_strips.clear()
	for si in range(6):
		var ang := (TAU / 6.0) * float(si)
		var strip_pivot := Node3D.new()
		strip_pivot.position = Vector3(cos(ang) * 0.22, -0.18, sin(ang) * 0.16)
		strip_pivot.rotation.y = -ang
		_wraith_body_pivot.add_child(strip_pivot)
		var sh := 0.72 + float(si % 3) * 0.16
		var strip := _add_hound_box(strip_pivot, Vector3(0.16, sh, 0.05), Vector3(0.0, -sh * 0.48, 0.0), cloak_mat if si % 2 == 0 else shroud_dark)
		strip.rotation_degrees.z = 8.0 if si % 2 == 0 else -6.0
		_wraith_strips.append(strip_pivot)

	# Trailing dark charcoal-emerald smoke cone below the tattered hem
	var tail_mist := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.34
	tm.bottom_radius = 0.06
	tm.height = 0.92
	tm.radial_segments = 6
	tail_mist.mesh = tm
	tail_mist.material_override = mist_mat
	tail_mist.position = Vector3(0.0, -0.58, -0.06)
	tail_mist.rotation_degrees.x = -12.0
	_wraith_body_pivot.add_child(tail_mist)

	# Two articulated gaunt clawed arms reaching out of ragged sleeves
	_wraith_arms.clear()
	for side_x in [-0.36, 0.36]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side_x, 0.34, 0.06)
		_wraith_body_pivot.add_child(arm_pivot)
		var sleeve := _add_hound_box(arm_pivot, Vector3(0.16, 0.48, 0.18), Vector3(0.0, -0.22, 0.14), cloak_mat)
		sleeve.rotation_degrees.x = -42.0
		var hand := _add_hound_box(arm_pivot, Vector3(0.09, 0.16, 0.12), Vector3(0.0, -0.44, 0.36), bone_mat)
		hand.rotation_degrees.x = -24.0
		for ci in [-0.03, 0.0, 0.03]:
			var claw := _add_hound_box(arm_pivot, Vector3(0.018, 0.12, 0.022), Vector3(ci, -0.50, 0.44), bone_mat)
			claw.rotation_degrees.x = -58.0
		_wraith_arms.append(arm_pivot)


func _animate_wraith(delta: float) -> void:
	if _wraith_body_pivot == null:
		return
	if _is_dead:
		_wraith_body_pivot.position.y = lerpf(_wraith_body_pivot.position.y, 0.25, clampf(6.0 * delta, 0.0, 1.0))
		_wraith_body_pivot.scale = _wraith_body_pivot.scale.lerp(Vector3(0.2, 0.05, 0.2), clampf(6.0 * delta, 0.0, 1.0))
		return
	_wraith_body_pivot.scale = Vector3.ONE
	_wraith_anim_phase += delta * 3.4
	var hover_y := 1.22 + sin(_wraith_anim_phase) * 0.14
	var lean_x := 0.16
	if _state == "windup":
		hover_y += 0.16
		lean_x = -0.14
	elif _state == "strike":
		lean_x = 0.42
	elif _state == "riposte_open" or _state == "staggered":
		hover_y = 0.96
		lean_x = -0.22
	_wraith_body_pivot.position.y = lerpf(_wraith_body_pivot.position.y, hover_y, clampf(10.0 * delta, 0.0, 1.0))
	_wraith_body_pivot.rotation.x = lerpf(_wraith_body_pivot.rotation.x, lean_x, clampf(10.0 * delta, 0.0, 1.0))
	_wraith_body_pivot.rotation.z = sin(_wraith_anim_phase * 0.7) * 0.08

	for i in range(_wraith_strips.size()):
		var st := _wraith_strips[i]
		st.rotation.x = -0.18 + sin(_wraith_anim_phase * 1.4 + float(i) * 1.1) * 0.18

	if _wraith_arms.size() == 2:
		var arm_pitch := -0.15 + sin(_wraith_anim_phase) * 0.10
		if _state == "windup":
			arm_pitch = -1.15
		elif _state == "strike":
			arm_pitch = 0.78
		_wraith_arms[0].rotation.x = lerpf(_wraith_arms[0].rotation.x, arm_pitch, clampf(14.0 * delta, 0.0, 1.0))
		_wraith_arms[1].rotation.x = lerpf(_wraith_arms[1].rotation.x, arm_pitch * 0.92, clampf(14.0 * delta, 0.0, 1.0))


func _build_hollowed_ghoul_mesh() -> void:
	# Hunched zombie-like Hollowed Ghoul (~185 tris, gaunt exposed knobby spine, elongated clawed arms,
	# tattered burial loincloth — glowing emerald eyes & jaw mist when aggressive_shard_variant == true!)
	_ghoul_rig = Node3D.new()
	_ghoul_rig.name = "HollowedGhoulRig"
	_visual.add_child(_ghoul_rig)

	_ghoul_body_pivot = Node3D.new()
	_ghoul_body_pivot.position = Vector3(0.0, 0.78, 0.0)
	_ghoul_rig.add_child(_ghoul_body_pivot)

	var skin_col := Color(0.60, 0.58, 0.50) if not aggressive_shard_variant else Color(0.56, 0.62, 0.54)
	var skin_mat := PsxTexturePalette.make_psx_material(skin_col, "clay", 0.72)
	var dark_flesh := PsxTexturePalette.make_psx_material(Color(0.36, 0.30, 0.28), "ds_dark_loam", 0.78)
	var rag_mat := PsxTexturePalette.make_psx_material(Color(0.28, 0.24, 0.20), "tunic_cloth", 0.85)
	var bone_mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.72, 0.62), "cobblestone", 0.62)
	var shackle_mat := PsxTexturePalette.make_psx_material(Color(0.34, 0.36, 0.38), "psx_riveted_iron", 0.70)

	# Hunched emaciated torso + sunken belly + loincloth rags
	_add_hound_box(_ghoul_body_pivot, Vector3(0.34, 0.24, 0.24), Vector3(0.0, 0.0, 0.0), rag_mat)
	var cloth_f := _add_hound_box(_ghoul_body_pivot, Vector3(0.24, 0.34, 0.06), Vector3(0.0, -0.18, 0.13), rag_mat)
	cloth_f.rotation_degrees.x = -12.0
	var waist := _add_hound_box(_ghoul_body_pivot, Vector3(0.26, 0.26, 0.20), Vector3(0.0, 0.20, 0.05), dark_flesh)
	waist.rotation_degrees.x = 24.0
	var chest := _add_hound_box(_ghoul_body_pivot, Vector3(0.46, 0.38, 0.30), Vector3(0.0, 0.44, 0.18), skin_mat)
	chest.rotation_degrees.x = 34.0
	# Exposed knobby vertebral spine bumps protruding along hunched back (signature ghoul silhouette!)
	for si in range(4):
		var t_s := float(si) / 3.0
		var knob := _add_hound_box(_ghoul_body_pivot, Vector3(0.09, 0.11, 0.12), Vector3(0.0, 0.26 + t_s * 0.34, -0.05 + t_s * 0.14), bone_mat)
		knob.rotation_degrees.x = -22.0

	# Gaunt skull-like head craned forward
	_ghoul_head_pivot = Node3D.new()
	_ghoul_head_pivot.position = Vector3(0.0, 0.62, 0.34)
	_ghoul_body_pivot.add_child(_ghoul_head_pivot)
	_add_hound_box(_ghoul_head_pivot, Vector3(0.26, 0.28, 0.28), Vector3(0.0, 0.06, 0.04), skin_mat)
	var jaw := _add_hound_box(_ghoul_head_pivot, Vector3(0.20, 0.12, 0.22), Vector3(0.0, -0.09, 0.08), dark_flesh)
	jaw.rotation_degrees.x = 14.0

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if aggressive_shard_variant:
		eye_mat.albedo_color = Color(0.36, 1.0, 0.56)
		eye_mat.emission_enabled = true
		eye_mat.emission = Color(0.28, 1.0, 0.50)
		eye_mat.emission_energy_multiplier = 3.4
		# Faint internal Withershard green mist puff around mouth/jaw (ate shards!)
		var jaw_glow := MeshInstance3D.new()
		var jgm := SphereMesh.new()
		jgm.radius = 0.12; jgm.height = 0.14; jgm.radial_segments = 6; jgm.rings = 3
		jaw_glow.mesh = jgm
		var jg_mat := StandardMaterial3D.new()
		jg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		jg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		jg_mat.albedo_color = Color(0.30, 0.96, 0.52, 0.48)
		jaw_glow.material_override = jg_mat
		jaw_glow.position = Vector3(0.0, -0.08, 0.18)
		_ghoul_head_pivot.add_child(jaw_glow)
	else:
		eye_mat.albedo_color = Color(0.06, 0.07, 0.06)
	for ex in [-0.06, 0.06]:
		var eye := MeshInstance3D.new()
		var ebm := BoxMesh.new()
		ebm.size = Vector3(0.048, 0.036, 0.032)
		eye.mesh = ebm
		eye.material_override = eye_mat
		eye.position = Vector3(ex, 0.08, 0.18)
		_ghoul_head_pivot.add_child(eye)

	# Elongated hunched clawed arms (reaching low toward knees — chunky PS1 radii!)
	_ghoul_arms.clear()
	for sx in [-0.28, 0.28]:
		var ap := Node3D.new()
		ap.position = Vector3(sx, 0.54, 0.20)
		_ghoul_body_pivot.add_child(ap)
		var uarm := _add_hound_box(ap, Vector3(0.13, 0.44, 0.13), Vector3(0.0, -0.20, 0.04), skin_mat)
		uarm.rotation_degrees.x = -12.0
		var farm := _add_hound_box(ap, Vector3(0.12, 0.46, 0.12), Vector3(0.0, -0.58, 0.16), dark_flesh)
		farm.rotation_degrees.x = -26.0
		var claw := _add_hound_box(ap, Vector3(0.13, 0.18, 0.14), Vector3(0.0, -0.82, 0.26), bone_mat)
		claw.rotation_degrees.x = -38.0
		_ghoul_arms.append(ap)

	# Crouched springy legs w/ bandaged ankles & rusted shackle
	_ghoul_legs.clear()
	for sx in [-0.14, 0.14]:
		var lp := Node3D.new()
		lp.position = Vector3(sx, 0.72, 0.0)
		_ghoul_rig.add_child(lp)
		var thigh := _add_hound_box(lp, Vector3(0.15, 0.42, 0.16), Vector3(0.0, -0.18, 0.06), skin_mat)
		thigh.rotation_degrees.x = -22.0
		var shin := _add_hound_box(lp, Vector3(0.13, 0.42, 0.14), Vector3(0.0, -0.50, -0.02), rag_mat)
		shin.rotation_degrees.x = 18.0
		_add_hound_box(lp, Vector3(0.16, 0.08, 0.16), Vector3(0.0, -0.62, -0.03), shackle_mat)
		_add_hound_box(lp, Vector3(0.14, 0.09, 0.24), Vector3(0.0, -0.68, 0.05), skin_mat)
		_ghoul_legs.append(lp)


func _animate_hollowed_ghoul(delta: float) -> void:
	if _ghoul_body_pivot == null:
		return
	if _is_dead:
		_ghoul_body_pivot.position.y = lerpf(_ghoul_body_pivot.position.y, 0.18, clampf(8.0 * delta, 0.0, 1.0))
		_ghoul_body_pivot.rotation.x = lerpf(_ghoul_body_pivot.rotation.x, 1.48, clampf(8.0 * delta, 0.0, 1.0))
		return
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	var is_passive_idle := (provoke_only and not _provoked and not _is_alerted)
	_ghoul_anim_phase += delta * (1.8 if is_passive_idle else (9.5 if horiz_spd > 0.4 else 3.2))

	var body_y := (0.60 if is_passive_idle else 0.78) + sin(_ghoul_anim_phase) * (0.03 if is_passive_idle else 0.07)
	var body_pitch := 0.36 if is_passive_idle else 0.14
	if _state == "windup":
		body_y = 0.90
		body_pitch = -0.26
	elif _state == "strike":
		body_y = 0.70
		body_pitch = 0.54
	elif _state == "staggered" or _state == "hurt" or _state == "riposte_open":
		body_pitch = -0.35

	_ghoul_body_pivot.position.y = lerpf(_ghoul_body_pivot.position.y, body_y, clampf(12.0 * delta, 0.0, 1.0))
	_ghoul_body_pivot.rotation.x = lerpf(_ghoul_body_pivot.rotation.x, body_pitch, clampf(12.0 * delta, 0.0, 1.0))
	_ghoul_body_pivot.rotation.z = sin(_ghoul_anim_phase * 0.7) * (0.05 if is_passive_idle else 0.10)

	if _ghoul_head_pivot != null:
		_ghoul_head_pivot.rotation.y = sin(_ghoul_anim_phase * 0.65) * (0.28 if is_passive_idle else 0.10)

	if _ghoul_arms.size() == 2:
		var a0 := 0.25 + sin(_ghoul_anim_phase) * 0.14
		var a1 := 0.25 - sin(_ghoul_anim_phase) * 0.14
		if _state == "windup":
			a0 = -1.65; a1 = -1.55
		elif _state == "strike":
			a0 = 0.95; a1 = 0.88
		elif horiz_spd > 0.4:
			a0 = sin(_ghoul_anim_phase) * 0.82
			a1 = -sin(_ghoul_anim_phase) * 0.82
		_ghoul_arms[0].rotation.x = lerpf(_ghoul_arms[0].rotation.x, a0, clampf(14.0 * delta, 0.0, 1.0))
		_ghoul_arms[1].rotation.x = lerpf(_ghoul_arms[1].rotation.x, a1, clampf(14.0 * delta, 0.0, 1.0))

	if _ghoul_legs.size() == 2:
		var l_sw := sin(_ghoul_anim_phase) * 0.68 if horiz_spd > 0.4 else 0.0
		_ghoul_legs[0].rotation.x = lerpf(_ghoul_legs[0].rotation.x, l_sw, clampf(12.0 * delta, 0.0, 1.0))
		_ghoul_legs[1].rotation.x = lerpf(_ghoul_legs[1].rotation.x, -l_sw, clampf(12.0 * delta, 0.0, 1.0))


func _spawn_wraith_smoke_puff(world_pos: Vector3) -> void:
	var parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	if parent == null:
		return
	var puff := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.68
	sm.height = 1.55
	sm.radial_segments = 6
	sm.rings = 3
	puff.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.26, 0.56, 0.44, 0.72)
	puff.material_override = mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(puff)
	puff.global_position = world_pos + Vector3(0.0, 1.1, 0.0)
	var tw := puff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector3(1.85, 1.45, 1.85), 0.32)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
	tw.chain().tween_callback(puff.queue_free)


func _build_vision_cone_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad := deg_to_rad(vision_half_angle_deg)
	var segs := 14
	var origin := Vector3(0.0, 0.04, 0.0)
	for i in range(segs):
		var a0 := lerpf(-half_rad, half_rad, float(i) / float(segs))
		var a1 := lerpf(-half_rad, half_rad, float(i + 1) / float(segs))
		var p0 := Vector3(sin(a0) * vision_range, 0.04, cos(a0) * vision_range)
		var p1 := Vector3(sin(a1) * vision_range, 0.04, cos(a1) * vision_range)
		st.set_normal(Vector3.UP)
		st.add_vertex(origin)
		st.set_normal(Vector3.UP)
		st.add_vertex(p1)
		st.set_normal(Vector3.UP)
		st.add_vertex(p0)
	_vision_cone_vis = MeshInstance3D.new()
	_vision_cone_vis.name = "VisionConeVis"
	_vision_cone_vis.mesh = st.commit()
	_vision_cone_mat = StandardMaterial3D.new()
	_vision_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vision_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vision_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vision_cone_mat.albedo_color = Color(0.90, 0.86, 0.48, 0.11)
	_vision_cone_vis.material_override = _vision_cone_mat
	_vision_cone_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_vision_cone_vis)


func _build_health_bar() -> void:
	_hp_bar_pivot = Node3D.new()
	_hp_bar_pivot.name = "HealthBarPivot"
	_hp_bar_pivot.position = Vector3(0.0, 2.15, 0.0)
	add_child(_hp_bar_pivot)

	# Razor-thin tarnished bronze-iron outer hairline frame
	var rim := MeshInstance3D.new()
	var rim_q := QuadMesh.new()
	rim_q.size = Vector2(BAR_WIDTH + 0.024, BAR_HEIGHT + 0.018)
	rim.mesh = rim_q
	rim.material_override = _make_bar_mat(Color(0.38, 0.345, 0.29, 0.88), 0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_pivot.add_child(rim)

	# Dark weathered soot inner trough
	var bg := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(BAR_WIDTH + 0.010, BAR_HEIGHT + 0.008)
	bg.mesh = bg_q
	bg.position.z = 0.002
	bg.material_override = _make_bar_mat(Color(0.038, 0.036, 0.033, 0.94), 1)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_pivot.add_child(bg)

	# Delayed pale bone-ochre damage trail bar (anchored left edge so scale.x drains right -> left)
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

	# Active battle-worn dried-blood crimson HP fill bar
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

	# Enemy Name above bar (crisp HD anti-aliased serif + subtle dark outline/shadow)
	var name_lbl := Label3D.new()
	name_lbl.position = Vector3(0.0, 0.072, 0.009)
	name_lbl.font = MedievalUIStyle.get_body_font()
	name_lbl.font_size = 34
	name_lbl.pixel_size = 0.0024
	name_lbl.outline_size = 6
	name_lbl.outline_modulate = Color(0.02, 0.018, 0.016, 0.78)
	name_lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_lbl.modulate = Color(0.84, 0.81, 0.75, 0.96)
	name_lbl.text = entity_name
	_hp_bar_pivot.add_child(name_lbl)

	# Damage delta text ("-14", "-32", etc.) directly underneath the health bar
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

	# Transient combat feedback tag above name ("TELEGRAPH!", "DODGED (i-frame!)", "PARRIED!")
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
			_damage_label.modulate = Color(0.84, 0.78, 0.68, _damage_alpha)
			if _damage_alpha <= 0.001:
				_damage_label.text = ""
				_damage_accum = 0.0


func _play_anim(anim_name: StringName, blend: float = 0.16, speed: float = 1.0, force: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if force or _current_anim != anim_name:
		_current_anim = anim_name
		_anim_player.play(anim_name, blend)
	_saved_anim_speed = speed
	_anim_player.speed_scale = 0.0 if _hit_stop_ticks > 0 else speed


func _set_status(text: String, col: Color, clear_after_ticks: int = 36) -> void:
	if _status_label:
		_status_label.text = text
		_status_label.modulate = col
	_status_clear_ticks = clear_after_ticks


func take_hit(damage: float, attacker: Node3D, impact: Dictionary = {}, hit_point: Vector3 = Vector3.INF, hit_dir: Vector3 = Vector3.ZERO) -> void:
	if _is_dead:
		return

	if _is_dormant:
		wake_from_dormant(true)

	# Heavy Iron Shield Knight frontal kite-shield block (light frontal attacks suffer 70% mitigation & no hitstun!)
	var shield_blocked := is_shield_blocking_from(attacker, impact)
	_last_hit_was_shield_blocked = shield_blocked

	# Flat customizable damage-type resistance multiplier (Slash / Blunt / Pierce / Arcane / True)
	var dmg_type := str(impact.get("damage_type", "true"))
	var type_mult := get_damage_multiplier(dmg_type)
	var stumble_bonus := 1.25 if _state == "stumbled" else 1.0
	_last_damage_mult = type_mult * stumble_bonus
	var effective_damage := (damage * 0.30 if shield_blocked else damage * _last_damage_mult)

	hp = maxf(0.0, hp - effective_damage)
	HitboxDebug.log("COMBAT", "%s %s -%.0f (type=%s x%.2f, HP %.0f/%.0f)" % [
		entity_name,
		"blocked" if shield_blocked else "hit",
		effective_damage, dmg_type, _last_damage_mult, hp, max_hp
	])
	if not shield_blocked and hp > 0.0 and not bool(impact.get("is_riposte", false)):
		if type_mult >= 1.20:
			_set_status("WEAK! %s" % dmg_type.to_upper(), Color(1.0, 0.86, 0.34), 26)
		elif type_mult <= 0.80:
			_set_status("RESIST %s" % dmg_type.to_upper(), Color(0.66, 0.78, 0.90), 24)
	_trail_hold_ticks = 12
	if _damage_hold_ticks > 0:
		_damage_accum += effective_damage
	else:
		_damage_accum = effective_damage
	_damage_hold_ticks = 48 # 1.6s at 30 TPS
	_damage_alpha = 1.0
	if _damage_label:
		_damage_label.text = "-%d" % int(roundf(_damage_accum))
		_damage_label.modulate = Color(0.60, 0.70, 0.78, 1.0) if shield_blocked else Color(0.84, 0.78, 0.68, 1.0)

	var strike_dir := hit_dir
	if attacker:
		var to_atk := attacker.global_position - global_position
		set_facing_world_yaw(atan2(to_atk.x, to_atk.z), 1.0)
		if strike_dir.length_squared() < 0.001:
			var away := global_position - attacker.global_position
			away.y = 0.0
			strike_dir = away.normalized() if away.length_squared() > 0.001 else Vector3.FORWARD
		# Physically striking a mob makes it immediately notice & retaliate against the player!
		if provoke_only and not _provoked:
			_provoked = true
			_is_alerted = true
			_detect_ticks = detect_time_ticks
			_lose_sight_ticks = 0
			_set_status("PROVOKED!", Color(0.96, 0.56, 0.24), 40)
		elif has_vision_cone:
			_is_alerted = true
			_detect_ticks = detect_time_ticks
			_lose_sight_ticks = 0

	if shield_blocked and hp > 0.0:
		_hit_stop_ticks = maxi(_hit_stop_ticks, 2)
		_last_impact_pushed = false
		_last_impact_mini_staggered = false
		_trigger_hit_flash(3)
		_set_status("SHIELD BLOCKED!", Color(0.68, 0.86, 1.0), 28)
		var blk_poise := float(impact.get("poise_damage", 18.0)) * 0.45
		poise = maxf(0.0, poise - blk_poise)
		_poise_regen_delay = 120
		if poise <= 0.0:
			poise = max_poise
			_state = "staggered"
			_state_ticks = 32
			_cooldown_ticks = maxi(_cooldown_ticks, post_hit_attack_delay_ticks + 12)
			_set_status("GUARD CRUSHED!", Color(1.0, 0.78, 0.34), 32)
			var gc_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
			_play_anim(gc_clip, 0.06, 1.0, true)
			return
		var blk_clip: StringName = &"UAL2/Sword_Block" if (_anim_player and _anim_player.has_animation(&"UAL2/Sword_Block")) else &"MeleeLib/GuardBlocked"
		_play_anim(blk_clip, 0.06, 1.15, true)
		return

	# Spawn cohesive stylized PSX blood-gush VFX + liquid streaks + floor splat
	var blood_pos := hit_point if hit_point.is_finite() else (global_position + Vector3(0.0, 1.08, 0.0))
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	var is_rip_vfx := bool(impact.get("is_riposte", false))
	var blood_intensity := clampf(0.85 + damage / 48.0 + (0.45 if is_rip_vfx else 0.0) + (0.25 if hp <= 0.0 else 0.0), 0.85, 1.70)
	PsxBloodBurstScript.spawn_at(vfx_parent, blood_pos, strike_dir, blood_intensity)

	# Dual-side Hit-Stop (1..5 frames @ 30 TPS) & Weight-Based Pushback Calculator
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

	if HitboxDebug.enabled and impact.has("attacker_weight"):
		var aw := float(impact["attacker_weight"])
		var dw := float(impact["defender_weight"])
		if _last_impact_pushed:
			_set_status("PUSH %.0f>%.0fkg (%df)" % [aw, dw, hs_frames], Color(1.0, 0.76, 0.34), 34)
		else:
			_set_status("FIRM %.0f<=%.0fkg (%df)" % [aw, dw, hs_frames], Color(0.68, 0.82, 0.94), 34)

	_telegraph_orb.visible = false
	_hurt_flash_ticks = 6 + hs_frames
	_trigger_hit_flash(4 + hs_frames)

	if hp <= 0.0:
		_is_dead = true
		_is_alerted = false
		_detect_ticks = 0
		_lose_sight_ticks = 0
		_state = "dead"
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
			_visual.visible = true
			_visual.position = Vector3.ZERO
		if _vision_cone_vis:
			_vision_cone_vis.visible = false
		if _riposte_orb:
			_riposte_orb.visible = false
		if _body_col and _pushback_ticks <= 0:
			_body_col.disabled = true
		if _hp_bar_pivot:
			_hp_bar_pivot.visible = false
		var shards_award := reward_withershards if is_sparring_ai else maxi(15, reward_withershards)
		var coins_award := reward_coins if is_sparring_ai else maxi(5, reward_coins)
		if attacker and attacker.has_method("grant_currency"):
			attacker.grant_currency(shards_award, coins_award, "+%d WITHERSHARDS  ·  +%d COINS" % [shards_award, coins_award])
		var drop_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
		var pool_id := LootTableScript.resolve_enemy_pool_id(self)
		var killer_node: Node = attacker if attacker != null else _player_ref
		if _active_corpse_loot != null and is_instance_valid(_active_corpse_loot):
			_active_corpse_loot.queue_free()
		_active_corpse_loot = LootTableScript.spawn_corpse_loot_for(pool_id, self, drop_parent, killer_node, entity_name)
		var quest_actor: Node = attacker if (attacker and attacker.has_method("on_enemy_defeated")) else _player_ref
		if quest_actor and is_instance_valid(quest_actor) and quest_actor.has_method("on_enemy_defeated"):
			quest_actor.on_enemy_defeated(self)
		enemy_defeated.emit(self)
		HitboxDebug.log("COMBAT", "%s defeated (+%d Shards, +%d Coins, pool=%s)" % [entity_name, shards_award, coins_award, pool_id])
		_play_anim(&"MeleeLib/Die1", 0.08, 1.0, true)
		return

	var is_mini_stagger := bool(impact.get("mini_stagger", false))
	var is_riposte_hit := bool(impact.get("is_riposte", false))
	_last_impact_mini_staggered = is_mini_stagger

	# Poise / Stance tracking: depleting poise staggers the enemy for combo follow-ups (NEVER opens Riposte — Parry ONLY!)
	var poise_dmg := float(impact.get("poise_damage", 18.0))
	if not is_riposte_hit and _riposte_open_ticks <= 0 and poise_dmg > 0.0:
		poise = maxf(0.0, poise - poise_dmg)
		_poise_regen_delay = 120 # 4.0s grace before poise recovers
		if poise <= 0.0:
			poise = max_poise
			_state = "staggered"
			_state_ticks = 30
			_cooldown_ticks = maxi(_cooldown_ticks, post_hit_attack_delay_ticks + 10)
			_set_status("STAGGERED!", Color(1.0, 0.84, 0.42), 30)
			var sb_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
			_play_anim(sb_clip, 0.06, 1.08, true)
			if _anim_player and _hit_stop_ticks > 0:
				_anim_player.speed_scale = 0.0
			return

	if is_riposte_hit:
		_state = "staggered"
		_state_ticks = 32
		_cooldown_ticks = maxi(_cooldown_ticks, post_hit_attack_delay_ticks + 14)
		# Heavy upright stagger (1.07s == 32 ticks) that recovers smoothly onto its feet
		var rip_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
		_play_anim(rip_clip, 0.06, 1.0, true)
	elif is_mini_stagger:
		_state = "staggered"
		_state_ticks = 28
		_cooldown_ticks = maxi(_cooldown_ticks, post_hit_attack_delay_ticks + 8)
		_set_status("MINI-STAGGER!", Color(1.0, 0.90, 0.44), 28)
		# Heavy upright recoil (1.07s / 1.15 == 28 ticks) — zero floor collapse or abrupt cut!
		var stag_clip: StringName = &"UAL2/Idle_Shield_Break" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
		_play_anim(stag_clip, 0.06, 1.15, true)
	else:
		_state = "hurt"
		_state_ticks = 18
		_cooldown_ticks = maxi(_cooldown_ticks, post_hit_attack_delay_ticks)
		# Crisp upright flinch (MeleeLib/Hurt1 0.50s / 0.88 == 17 ticks) — finishes upright before idle blend!
		var hurt_clip: StringName = &"MeleeLib/Hurt1" if (_anim_player and _anim_player.has_animation(&"MeleeLib/Hurt1")) else &"UAL/Hit_Chest"
		_play_anim(hurt_clip, 0.06, 0.88, true)
	if _anim_player and _hit_stop_ticks > 0:
		_anim_player.speed_scale = 0.0


func _physics_process(delta: float) -> void:
	if _hit_flash_ticks > 0:
		if _hit_stop_ticks <= 0:
			_hit_flash_ticks -= 1
		_sync_hit_flash()

	if _is_dead:
		if _hurtbox_vis:
			_hurtbox_vis.visible = false
		if _attack_hitbox_vis:
			_attack_hitbox_vis.visible = false
		if _pushback_ticks > 0:
			var dt_t := float(_pushback_ticks) / float(maxi(1, _pushback_total_ticks))
			velocity.x = _pushback_vel.x * dt_t
			velocity.z = _pushback_vel.z * dt_t
			velocity.y = 0.0 if is_on_floor() else velocity.y - 24.0 * delta
			_pushback_ticks -= 1
			move_and_slide()
			if _pushback_ticks <= 0 and _body_col:
				_body_col.disabled = true
		if enemy_archetype == "wither_hound":
			_animate_wither_hound(delta)
		elif enemy_archetype == "cave_spider":
			_animate_cave_spider(delta)
		elif enemy_archetype == "wraith":
			_animate_wraith(delta)
		elif enemy_archetype == "hollowed_ghoul":
			_animate_hollowed_ghoul(delta)
		return

	# Impact Hit-Stop freeze (1..5 frames @ 30 TPS): pause enemy animation/motion with crisp PSX vibration!
	if _hit_stop_ticks > 0:
		_hit_stop_ticks -= 1
		if _anim_player:
			_anim_player.speed_scale = 0.0
		if _visual:
			var j := 0.026 if (_hit_stop_ticks % 2 == 0) else -0.026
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
		_update_hitbox_visuals()
		return

	if not is_on_floor():
		velocity.y -= 24.0 * delta

	if _status_clear_ticks > 0:
		_status_clear_ticks -= 1
		if _status_clear_ticks == 0 and _status_label:
			_status_label.text = ""

	if _cooldown_ticks > 0 and _state != "hurt" and _state != "staggered" and _state != "riposte_open" and _state != "stumbled":
		_cooldown_ticks -= 1
	if _wraith_blink_cd > 0:
		_wraith_blink_cd -= 1
	if _hound_pounce_cd > 0:
		_hound_pounce_cd -= 1
	if _stumble_cd > 0:
		_stumble_cd -= 1
	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1
	if _poise_regen_delay > 0:
		_poise_regen_delay -= 1
	elif poise < max_poise and _riposte_open_ticks <= 0:
		poise = minf(max_poise, poise + 14.0 * delta)

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D

	_update_vision_and_alert()

	if _state == "riposte_locked":
		velocity.x = 0.0
		velocity.z = 0.0
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "idle"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		move_and_slide()
		_sync_health_bar(delta)
		_update_hitbox_visuals()
		return

	if _state == "riposte_open":
		if _pushback_ticks > 0:
			var pt := float(_pushback_ticks) / float(maxi(1, _pushback_total_ticks))
			velocity.x = _pushback_vel.x * pt
			velocity.z = _pushback_vel.z * pt
			_pushback_ticks -= 1
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_riposte_open_ticks -= 1
		if _riposte_orb:
			var sc := 0.85 + 0.30 * sin(float(_riposte_open_ticks) * 0.45)
			_riposte_orb.scale = Vector3(sc, sc, sc)
			_riposte_orb.visible = _riposte_open_ticks > 0
		if _riposte_open_ticks <= 0:
			_riposte_from_parry = false
			_state = "idle"
			if _riposte_orb:
				_riposte_orb.visible = false
			_play_anim(&"UAL/Idle", 0.20, 1.0)
		move_and_slide()
		_sync_health_bar(delta)
		_update_hitbox_visuals()
		return

	if _state == "hurt" or _state == "staggered" or _state == "stumbled":
		if _pushback_ticks > 0:
			# Crisp grounded knockback slide damped smoothly to 0 across _pushback_total_ticks
			var t := float(_pushback_ticks) / float(maxi(1, _pushback_total_ticks))
			velocity.x = _pushback_vel.x * t
			velocity.z = _pushback_vel.z * t
			_pushback_ticks -= 1
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "idle"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		move_and_slide()
		_sync_health_bar(delta)
		_update_hitbox_visuals()
		return

	if _is_dormant:
		velocity.x = 0.0
		velocity.z = 0.0
		if _player_ref != null and is_instance_valid(_player_ref):
			var to_p_dormant := _player_ref.global_position - global_position
			to_p_dormant.y = 0.0
			if to_p_dormant.length() <= dormant_watch_radius and to_p_dormant.length() > 0.1:
				# Eerie sudden head/body snap toward passing player!
				set_facing_world_yaw(atan2(to_p_dormant.x, to_p_dormant.z), clampf(18.0 * delta, 0.0, 1.0))
		_play_anim(&"UAL/Idle", 0.18, 0.25)
		move_and_slide()
		if enemy_archetype == "wither_hound":
			_animate_wither_hound(delta)
		elif enemy_archetype == "cave_spider":
			_animate_cave_spider(delta)
		elif enemy_archetype == "wraith":
			_animate_wraith(delta)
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
	if enemy_archetype == "wither_hound":
		_animate_wither_hound(delta)
	elif enemy_archetype == "cave_spider":
		_animate_cave_spider(delta)
	elif enemy_archetype == "wraith":
		_animate_wraith(delta)
	elif enemy_archetype == "hollowed_ghoul":
		_animate_hollowed_ghoul(delta)
	_sync_health_bar(delta)
	_update_hitbox_visuals()


func _fire_hostile_arcane_bolt() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	if parent == null:
		return
	var yaw := get_facing_yaw()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
	var spawn_p := global_position + fwd * 0.85 + Vector3(0.0, 1.38, 0.0)
	var target_p := _player_ref.global_position + Vector3(0.0, 1.05, 0.0)
	var aim_dir := (target_p - spawn_p).normalized()

	var bolt := Node3D.new()
	bolt.set_script(ArcaneBoltScript)
	bolt.set("direction", aim_dir)
	bolt.set("speed", 11.5)
	bolt.set("damage", attack_damage)
	bolt.set("poise_dmg", 14.0)
	bolt.set("tint_color", Color(0.42, 0.96, 0.72) if enemy_archetype == "wraith" else Color(0.64, 0.42, 1.0))
	bolt.set("shooter", self)
	bolt.set("is_hostile_to_player", true)
	bolt.set("max_ticks", 75)
	parent.add_child(bolt)
	bolt.global_position = spawn_p


func _step_sparring_ai(delta: float) -> void:
	# Passive Hollowed Ghouls stay idle/shambling peacefully unless provoked!
	if provoke_only and not _provoked:
		velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		_state = "idle"
		return

	var dist_player := INF
	var to_player := Vector3.ZERO
	if _player_ref:
		to_player = _player_ref.global_position - global_position
		to_player.y = 0.0
		dist_player = to_player.length()

	var is_caster := (enemy_archetype == "arcane_acolyte")
	var is_hound := (enemy_archetype == "wither_hound" or enemy_archetype == "cave_spider")
	var is_knight := (enemy_archetype == "shield_knight")
	var is_wraith := (enemy_archetype == "wraith")

	# 0. Wraith Phase-Vanish Backstab Ambush (Witcher 3 style: vanish -> appear behind player -> slash!)
	if is_wraith and _state == "wraith_vanish":
		velocity.x = 0.0
		velocity.z = 0.0
		_state_ticks -= 1
		if _state_ticks <= 0:
			if _visual:
				_visual.visible = true
			if _body_col:
				_body_col.disabled = false
			if _player_ref and is_instance_valid(_player_ref):
				var p_vis: Node3D = _player_ref.get_node_or_null("Visual") as Node3D
				var p_yaw: float = p_vis.rotation.y if p_vis else _player_ref.rotation.y
				var behind_dir := Vector3(-sin(p_yaw), 0.0, -cos(p_yaw)).normalized()
				var dest := _player_ref.global_position + behind_dir * 2.15
				var space := get_world_3d().direct_space_state if get_world_3d() else null
				if space:
					var ray_q := PhysicsRayQueryParameters3D.create(dest + Vector3(0.0, 4.0, 0.0), dest + Vector3(0.0, -6.0, 0.0), 1)
					var hit := space.intersect_ray(ray_q)
					if not hit.is_empty():
						dest.y = float(hit["position"].y) + 0.08
				global_position = dest
				var face_p := _player_ref.global_position - global_position
				face_p.y = 0.0
				if face_p.length_squared() > 0.001:
					set_facing_world_yaw(atan2(face_p.x, face_p.z), 1.0)
			_spawn_wraith_smoke_puff(global_position)
			_wraith_is_ranged_attack = false
			_state = "windup"
			_state_ticks = 14
			_wraith_blink_cd = 125
			_set_status("AMBUSH!", Color(0.44, 1.0, 0.76), 24)
		return

	# 1. Active combat attack timeline (30 TPS)
	if _state == "windup":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if dist_player > 0.1:
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(9.0 * delta, 0.0, 1.0))
		_telegraph_orb.visible = true
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "strike"
			_state_ticks = 7 if is_hound else (8 if is_knight else 6)
			_hit_applied = false
			if is_caster or (is_wraith and _wraith_is_ranged_attack):
				_fire_hostile_arcane_bolt()
				_hit_applied = true
				_set_status("WRAITH BOLT!" if is_wraith else "ARCANE BOLT!", Color(0.46, 0.96, 0.76) if is_wraith else Color(0.68, 0.52, 1.0), 26)
				var cast_clip: StringName = &"UAL2/Spell_Simple_Shoot" if (_anim_player and _anim_player.has_animation(&"UAL2/Spell_Simple_Shoot")) else &"UAL2/Melee_Hook_Full"
				_play_anim(cast_clip, 0.07, 1.12, true)
			elif is_knight:
				var sw_clip: StringName = &"UAL2/Sword_Regular_A_Full" if (_anim_player and _anim_player.has_animation(&"UAL2/Sword_Regular_A_Full")) else &"UAL2/Melee_Hook_Full"
				_play_anim(sw_clip, 0.07, 0.88, true)
			else:
				_play_anim(&"UAL2/Melee_Hook_Full", 0.07, 1.08, true)
		return

	if _state == "strike":
		_telegraph_orb.visible = false
		var is_ranged_strike := is_caster or (is_wraith and _wraith_is_ranged_attack)
		var strike_yaw := get_facing_yaw()
		var fwd := Vector3(sin(strike_yaw), 0.0, cos(strike_yaw))
		var hound_spd := 8.6 if _hound_is_pounce else 3.8
		var lunge_spd := 0.0 if is_ranged_strike else (hound_spd if is_hound else (4.2 if is_wraith else (2.2 if is_knight else 2.6)))
		velocity.x = fwd.x * lunge_spd
		velocity.z = fwd.z * lunge_spd
		var strike_center := global_position + fwd * (1.05 if is_hound else 1.25) + Vector3(0.0, 0.72 if is_hound else 1.10, 0.0)
		var strike_rad := 0.96 if is_hound else (1.22 if is_knight else 1.12)
		if not is_ranged_strike and not _hit_applied and _player_ref:
			var player_torso := _player_ref.global_position + Vector3(0.0, 0.95, 0.0)
			if strike_center.distance_to(player_torso) <= strike_rad + 0.36:
				_hit_applied = true
				if _player_ref.has_method("take_hit"):
					var outcome: String = str(_player_ref.take_hit(attack_damage, self))
					if outcome == "dodged":
						_set_status("DODGED (i-frame!)", Color(0.35, 1.0, 0.68), 42)
					elif outcome == "parried":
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
			if not is_ranged_strike and not _hit_applied and can_stumble_fodder and _stumble_cd <= 0 and randf() < stumble_chance:
				trigger_stumble(42)
				return
			_state = "recover"
			_state_ticks = 16 if is_hound else (24 if is_knight else 20)
			_cooldown_ticks = 58 if is_caster else (28 if is_hound else (44 if is_knight else 36))
		return

	if _state == "recover":
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_state_ticks -= 1
		if _state_ticks <= 0:
			_state = "idle"
			_play_anim(&"UAL/Idle", 0.18, 1.0)
		return

	# 2. Alerted Combat AI per Archetype
	var dist_home := Vector2(global_position.x - _spawn_pos.x, global_position.z - _spawn_pos.z).length()
	if _is_alerted and _player_ref and dist_home < 19.0:
		if not (is_caster and dist_player < 4.4):
			set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(9.0 * delta, 0.0, 1.0))
		if is_wraith:
			# Wraith alternates Phase-Vanish Backstab Ambush (close/mid) and Ranged Magic Projectile (mid/far)
			if dist_player <= 7.8 and _wraith_blink_cd <= 0 and _cooldown_ticks <= 0:
				_spawn_wraith_smoke_puff(global_position)
				if _visual:
					_visual.visible = false
				if _body_col:
					_body_col.disabled = true
				_telegraph_orb.visible = false
				_state = "wraith_vanish"
				_state_ticks = 16
				_set_status("PHASED...", Color(0.44, 0.92, 0.76), 18)
				return
			elif dist_player >= 5.2 and dist_player <= 13.5 and _cooldown_ticks <= 0:
				_wraith_is_ranged_attack = true
				_state = "windup"
				_state_ticks = 20
				_set_status("WRAITH CAST!", Color(0.44, 0.96, 0.76), 22)
				return
			elif dist_player <= 2.6 and _cooldown_ticks <= 0:
				_wraith_is_ranged_attack = false
				_state = "windup"
				_state_ticks = 16
				_set_status("CLAW SLASH!", Color(0.46, 1.0, 0.78), 18)
				return
			elif dist_player <= alert_radius + 3.0:
				var dir := to_player.normalized()
				var fy := get_facing_yaw()
				var align := Vector3(sin(fy), 0.0, cos(fy)).dot(dir)
				var move_scale := clampf((align - 0.50) / 0.50, 0.0, 1.0)
				velocity.x = dir.x * move_speed * move_scale
				velocity.z = dir.z * move_speed * move_scale
				return
			else:
				velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
				return

		if is_caster:
			# Arcane Acolyte kites cleanly: turns in retreat direction while backing off (zero moonwalk!), faces player to cast!
			if dist_player < 4.4:
				var away_dir := -to_player.normalized() if dist_player > 0.05 else Vector3.BACK
				set_facing_world_yaw(atan2(away_dir.x, away_dir.z), clampf(12.0 * delta, 0.0, 1.0))
				var fy := get_facing_yaw()
				var align := Vector3(sin(fy), 0.0, cos(fy)).dot(away_dir)
				var move_scale := clampf((align - 0.50) / 0.50, 0.0, 1.0)
				velocity.x = away_dir.x * move_speed * 0.92 * move_scale
				velocity.z = away_dir.z * move_speed * 0.92 * move_scale
				_play_anim(&"UAL/Walk_Relaxed" if move_scale > 0.2 else &"UAL/Idle", 0.16, 1.08)
				return
			elif dist_player <= attack_range and _cooldown_ticks <= 0:
				_state = "windup"
				_state_ticks = 22
				_set_status("CASTING!", Color(0.58, 0.78, 1.0), 24)
				var prep_clip: StringName = &"UAL2/Spell_Simple_Enter" if (_anim_player and _anim_player.has_animation(&"UAL2/Spell_Simple_Enter")) else &"MeleeLib/Guarding"
				_play_anim(prep_clip, 0.10, 1.0, true)
				return
			elif dist_player > attack_range * 0.92 and dist_player <= alert_radius + 3.0:
				var dir := to_player.normalized()
				velocity.x = dir.x * move_speed
				velocity.z = dir.z * move_speed
				_play_anim(&"UAL/Walk_Relaxed", 0.18, 1.0)
				return
			else:
				velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
				_play_anim(&"UAL/Idle", 0.18, 1.0)
				return

		if dist_player <= attack_range and _cooldown_ticks <= 0:
			_state = "windup"
			if is_hound:
				_hound_is_pounce = (_hound_pounce_cd <= 0)
				if _hound_is_pounce:
					_hound_pounce_cd = 90 # 3.0s cooldown so Hound alternates lunging pounces with bites
				_state_ticks = 14 if _hound_is_pounce else 11
				_set_status("POUNCE!" if _hound_is_pounce else "BITE!", Color(1.0, 0.45, 0.24), _state_ticks + 2)
			else:
				_state_ticks = 22 if is_knight else 18
				_set_status("HEAVY SWING!" if is_knight else "TELEGRAPH!", Color(1.0, 0.45, 0.24), _state_ticks + 2)
			var windup_clip: StringName = &"UAL2/Idle_Shield" if (_anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield")) else &"MeleeLib/Guarding"
			_play_anim(windup_clip, 0.12, 1.0, true)
			return
		elif dist_player > attack_range * 0.85 and dist_player <= alert_radius + 2.5:
			var dir := to_player.normalized()
			var fy := get_facing_yaw()
			var align := Vector3(sin(fy), 0.0, cos(fy)).dot(dir)
			var move_scale := clampf((align - 0.84) / 0.16, 0.0, 1.0)
			velocity.x = dir.x * move_speed * move_scale
			velocity.z = dir.z * move_speed * move_scale
			var chase_clip: StringName = &"UAL/Walk_Relaxed" if move_scale > 0.2 else &"UAL/Idle"
			_play_anim(chase_clip, 0.18, 1.05 if not is_knight else 0.88)
			return
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
			var guard_idle: StringName = &"UAL2/Idle_Shield" if (is_knight and _anim_player and _anim_player.has_animation(&"UAL2/Idle_Shield")) else &"UAL/Idle"
			_play_anim(guard_idle, 0.18, 1.0)
			return

	# While suspicious (? 0..100%), pause and turn steadily toward player so stealth & detection feel fair and crisp!
	if _detect_ticks > 0 and _player_ref and dist_player <= vision_range:
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		set_facing_world_yaw(atan2(to_player.x, to_player.z), clampf(6.5 * delta, 0.0, 1.0))
		_play_anim(&"UAL/Idle", 0.18, 1.0)
		return

	# 3. Calm patrol loop around spawn anchor (pivots cleanly before striding; reverses if blocked!)
	var target_x := _spawn_pos.x + _patrol_dir * patrol_radius
	var to_wp := Vector3(target_x - global_position.x, 0.0, _spawn_pos.z - global_position.z)
	var moved_xz := Vector2(global_position.x - _last_patrol_pos.x, global_position.z - _last_patrol_pos.z).length()
	_last_patrol_pos = global_position
	var cur_spd := Vector2(velocity.x, velocity.z).length()
	if is_on_wall() or (cur_spd > 0.35 and moved_xz < 0.012):
		_patrol_stuck_ticks += 1
	else:
		_patrol_stuck_ticks = 0

	if to_wp.length() < 0.45 or _patrol_stuck_ticks >= 14:
		_patrol_dir *= -1.0
		_patrol_stuck_ticks = 0
		velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
	else:
		var dir := to_wp.normalized()
		set_facing_world_yaw(atan2(dir.x, dir.z), clampf(13.5 * delta, 0.0, 1.0))
		var fy := get_facing_yaw()
		var align := Vector3(sin(fy), 0.0, cos(fy)).dot(dir)
		var move_scale := clampf((align - 0.86) / 0.14, 0.0, 1.0)
		velocity.x = dir.x * (move_speed * 0.65) * move_scale
		velocity.z = dir.z * (move_speed * 0.65) * move_scale
		_play_anim(&"UAL/Walk_Relaxed" if move_scale > 0.25 else &"UAL/Idle", 0.20, 0.78)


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
