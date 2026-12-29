extends Node3D
class_name ConjuredWisp

# Autonomous Conjured Arcane Familiar (30 TPS):
# Orbits the caster for duration_ticks and fires violet arcane bolts at nearby hostile/locked enemies!

const ArcaneBoltScript := preload("res://scripts/weapons/arcane_bolt.gd")

var owner_player: Node3D = null
var bolt_damage: float = 15.0
var bolt_poise: float = 8.0
var remaining_ticks: int = 600 # 20s @ 30 TPS
var fire_interval_ticks: int = 48 # 1.6s @ 30 TPS
var detect_range: float = 16.0

var _fire_cd: int = 18
var _phase: float = 0.0
var _core: MeshInstance3D = null
var _ring: MeshInstance3D = null


func _ready() -> void:
	add_to_group("conjured_summons")
	_build_visual()


func _build_visual() -> void:
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.76, 0.62, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.58, 0.42, 0.98)
	core_mat.emission_energy_multiplier = 3.2
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_core = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.12
	cm.height = 0.30
	cm.radial_segments = 5
	_core.mesh = cm
	_core.material_override = core_mat
	add_child(_core)

	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.16
	tm.outer_radius = 0.21
	tm.rings = 8
	tm.ring_segments = 6
	_ring.mesh = tm
	_ring.material_override = core_mat
	add_child(_ring)

	var light := OmniLight3D.new()
	light.light_color = Color(0.68, 0.50, 1.0)
	light.light_energy = 1.6
	light.omni_range = 4.5
	add_child(light)


func _physics_process(delta: float) -> void:
	remaining_ticks -= 1
	if remaining_ticks <= 0 or owner_player == null or not is_instance_valid(owner_player):
		queue_free()
		return
	if "_is_dead" in owner_player and bool(owner_player.get("_is_dead")):
		queue_free()
		return

	_phase += delta * 2.6
	var orbit_off := Vector3(cos(_phase) * 1.15, 1.72 + sin(_phase * 1.8) * 0.16, sin(_phase) * 1.15)
	var desired_pos := owner_player.global_position + orbit_off
	global_position = global_position.lerp(desired_pos, clampf(7.5 * delta, 0.0, 1.0))

	if _core:
		_core.rotation.y += 3.2 * delta
	if _ring:
		_ring.rotation.x += 2.4 * delta
		_ring.rotation.z -= 1.8 * delta

	if _fire_cd > 0:
		_fire_cd -= 1
	else:
		var target := _find_target()
		if target != null:
			_fire_at(target)
			_fire_cd = fire_interval_ticks


func _find_target() -> Node3D:
	# Coding Quests "Which thief would you go after?" — Tactical Threat Priority:
	# 1) Player's current lock-on target (if alive & in range)
	# 2) Enemies actively attacking/engaged with the player (mid-attack prioritized first!)
	# 3) Nearest awake hostile within clear line of sight (avoids pulling passive mobs while under attack!)
	if "_lock_target" in owner_player:
		var lt: Node3D = owner_player.get("_lock_target") as Node3D
		if lt != null and is_instance_valid(lt) and lt.is_visible_in_tree() and not (lt.has_method("is_dead") and bool(lt.is_dead())):
			if global_position.distance_to(lt.global_position) <= detect_range:
				return lt

	var best: Node3D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var en := node as Node3D
		if not en.is_visible_in_tree():
			continue
		if en.has_method("is_dead") and bool(en.is_dead()):
			continue
		if en.has_method("is_sleep_frozen") and bool(en.is_sleep_frozen()):
			continue
		var engaged := en.has_method("is_engaged_with_player") and bool(en.is_engaged_with_player())
		# Auto-attack enemies, and only attack NPCs that have been provoked into hostility
		if en.is_in_group("npcs") and not engaged:
			continue
		var d := global_position.distance_to(en.global_position)
		if d > detect_range:
			continue
		var mid_attack := ("_state" in en and (str(en.get("_state")) == "windup" or str(en.get("_state")) == "strike"))
		var priority_bias := -18.0 if mid_attack else (-10.0 if engaged else 0.0)
		var score := d + priority_bias
		if score < best_score:
			best_score = score
			best = en
	return best


func _fire_at(target: Node3D) -> void:
	var parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	if parent == null:
		return
	var target_chest: Vector3 = target.get_lock_on_position() if target.has_method("get_lock_on_position") else (target.global_position + Vector3(0.0, 1.25, 0.0))
	var dir := (target_chest - global_position).normalized()
	var bolt := Node3D.new()
	bolt.set_script(ArcaneBoltScript)
	bolt.set("direction", dir)
	bolt.set("speed", 18.0)
	bolt.set("damage", bolt_damage)
	bolt.set("poise_dmg", bolt_poise)
	bolt.set("tint_color", Color(0.72, 0.50, 1.0))
	bolt.set("acuity_gain", 2.0)
	bolt.set("shooter", owner_player)
	parent.add_child(bolt)
	bolt.global_position = global_position
