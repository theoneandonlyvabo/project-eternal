extends Node3D

var direction: Vector3 = Vector3.FORWARD
var speed: float = 16.0
var damage: float = 26.0
var poise_dmg: float = 14.0
var tint_color: Color = Color(0.32, 0.88, 0.98)
var acuity_gain: float = 4.0
var shooter: Node3D = null
var max_ticks: int = 54 # 1.8s at 30 TPS

var _ticks: int = 0
var _orb: MeshInstance3D = null


func _ready() -> void:
	_orb = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 4
	_orb.mesh = sm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint_color.lightened(0.25)
	mat.emission_enabled = true
	mat.emission = tint_color
	mat.emission_energy_multiplier = 3.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_orb.material_override = mat
	add_child(_orb)

	var light := OmniLight3D.new()
	light.light_color = tint_color
	light.light_energy = 1.8
	light.omni_range = 4.2
	add_child(light)


func _physics_process(delta: float) -> void:
	_ticks += 1
	if _ticks > max_ticks:
		queue_free()
		return

	var prev_pos := global_position
	var next_pos := prev_pos + direction * speed * delta

	# Check enemy collision first
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var enemy_node := node as Node3D
		var enemy_chest: Vector3 = enemy_node.get_lock_on_position() if enemy_node.has_method("get_lock_on_position") else (enemy_node.global_position + Vector3(0.0, 1.32, 0.0))
		var enemy_rad: float = float(enemy_node.get_hurtbox_radius()) if enemy_node.has_method("get_hurtbox_radius") else 0.42
		var hit_dist := next_pos.distance_to(enemy_chest)
		var horiz_dist := Vector2(next_pos.x - enemy_node.global_position.x, next_pos.z - enemy_node.global_position.z).length()
		var within_boss_cyl := enemy_rad > 0.8 and horiz_dist <= enemy_rad + 0.35 and next_pos.y >= enemy_node.global_position.y and next_pos.y <= enemy_node.global_position.y + 5.6
		if hit_dist <= enemy_rad + 0.35 or within_boss_cyl:
			if node.has_method("take_hit"):
				var attacker_w: float = float(shooter.get_total_weight()) if (shooter and is_instance_valid(shooter) and shooter.has_method("get_total_weight")) else 65.0
				var defender_w: float = float(node.get_total_weight()) if node.has_method("get_total_weight") else 78.0
				var acuity_on: bool = bool(shooter.is_acuity_active()) if (shooter and is_instance_valid(shooter) and shooter.has_method("is_acuity_active")) else false
				var impact := CombatImpactCalculator.compute_hit_impact(attacker_w, defender_w, direction, "arcane", false, acuity_on, false, poise_dmg, false)
				node.take_hit(damage, shooter, impact, next_pos, direction)
			if shooter and is_instance_valid(shooter) and shooter.has_method("add_acuity") and acuity_gain > 0.0:
				shooter.add_acuity(acuity_gain)
			queue_free()
			return

	# Check world obstacle collision
	var space := get_world_3d().direct_space_state
	if space:
		var exclude: Array[RID] = []
		if shooter is CollisionObject3D:
			exclude.append((shooter as CollisionObject3D).get_rid())
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 1, exclude))
		if not hit.is_empty():
			queue_free()
			return

	global_position = next_pos
	if _orb:
		_orb.rotation.y += 8.0 * delta
		_orb.rotation.x += 6.0 * delta
