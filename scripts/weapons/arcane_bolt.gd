extends Node3D

var direction: Vector3 = Vector3.FORWARD
var speed: float = 16.0
var damage: float = 26.0
var poise_dmg: float = 14.0
var tint_color: Color = Color(0.32, 0.88, 0.98)
var acuity_gain: float = 1.8
var shooter: Node3D = null
var is_hostile_to_player: bool = false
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

	# Check target collision first (Hostile enemy bolts target Player and can be Parried back!)
	if is_hostile_to_player:
		var player_node := get_tree().root.find_child("Player", true, false) as Node3D
		if player_node != null and is_instance_valid(player_node) and not ("_is_dead" in player_node and bool(player_node.get("_is_dead"))):
			var player_torso := player_node.global_position + Vector3(0.0, 1.05, 0.0)
			if next_pos.distance_to(player_torso) <= 0.62:
				if player_node.has_method("take_hit"):
					var outcome: String = str(player_node.take_hit(damage, self))
					if outcome == "dodged":
						# Roll i-frames cleanly pass right through the bolt!
						global_position = next_pos
						return
					elif outcome == "parried":
						# ULTRAKILL-style Parry Deflection: reflect bolt back at the caster!
						is_hostile_to_player = false
						shooter = player_node
						damage *= 1.55
						poise_dmg = maxf(poise_dmg, 28.0)
						speed *= 1.38
						_ticks = 0
						direction = -direction
						var caster_node := _find_nearest_enemy(next_pos)
						if caster_node != null:
							var aim_p: Vector3 = caster_node.get_lock_on_position() if caster_node.has_method("get_lock_on_position") else (caster_node.global_position + Vector3(0.0, 1.25, 0.0))
							direction = (aim_p - next_pos).normalized()
						if _orb and _orb.material_override is StandardMaterial3D:
							var sm := _orb.material_override as StandardMaterial3D
							sm.albedo_color = Color(1.0, 0.96, 0.64)
							sm.emission = Color(1.0, 0.84, 0.28)
						global_position = next_pos + direction * 0.45
						return
				queue_free()
				return
	else:
		for node in get_tree().get_nodes_in_group("damageable"):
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


func _find_nearest_enemy(from_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 26.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		if n.has_method("is_dead") and bool(n.is_dead()):
			continue
		var d := from_pos.distance_to((n as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = n as Node3D
	return best
