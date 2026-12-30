class_name ConjuredDog
extends CharacterBody3D

# Spectral Low-Poly Anatolian Kangal Companion summoned by the Old Shepherd's `Conjure Dog` spell!
# Follows Eterna, rushes & leaps at hostile enemies with high-stagger bites, and dissolves cleanly on expiry.

const KangalMeshRef := preload("res://scripts/entities/kangal_dog_mesh.gd")

var owner_player: Node3D = null
var damage: float = 22.0
var poise_dmg: float = 26.0
var lifetime_ticks: int = 840 # 28s @ 30 TPS

var _rig: Dictionary = {}
var _visual: Node3D = null
var _phase: float = 0.0
var _bite_cd: int = 0
var _attack_anim_ticks: int = 0


func _ready() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_rig = KangalMeshRef.build_rig(_visual, true)

	var light := OmniLight3D.new()
	light.light_color = Color(0.46, 0.98, 0.72)
	light.light_energy = 1.4
	light.omni_range = 5.5
	light.shadow_enabled = false
	light.position = Vector3(0.0, 0.85, 0.0)
	add_child(light)


func _find_hostile_target() -> Node3D:
	if owner_player == null or not is_instance_valid(owner_player):
		return null
	var best: Node3D = null
	var best_d := 16.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		if n.has_method("is_dead") and bool(n.call("is_dead")):
			continue
		# Respect passive unprovoked Hollowed Ghouls so the dog never starts unwanted fights!
		if "provoke_only" in n and bool(n.get("provoke_only")) and not bool(n.get("_provoked")):
			continue
		var en := n as Node3D
		var d := en.global_position.distance_to(owner_player.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best


func _physics_process(delta: float) -> void:
	lifetime_ticks -= 1
	if lifetime_ticks <= 0 or owner_player == null or not is_instance_valid(owner_player):
		queue_free()
		return
	if _bite_cd > 0:
		_bite_cd -= 1
	if _attack_anim_ticks > 0:
		_attack_anim_ticks -= 1

	var target := _find_hostile_target()
	var goal_pos := owner_player.global_position + Vector3(1.8, 0.0, 1.4)
	var spd := 6.6
	var anim_state := "waiting"

	if target != null:
		goal_pos = target.global_position
		var to_t := goal_pos - global_position
		var dist_t := Vector2(to_t.x, to_t.z).length()
		if dist_t <= 2.0:
			if _bite_cd <= 0 and target.has_method("take_hit"):
				_bite_cd = 32
				_attack_anim_ticks = 12
				var dir := Vector3(to_t.x, 0.0, to_t.z).normalized() if dist_t > 0.01 else Vector3.FORWARD
				var impact := CombatImpactCalculator.compute_hit_impact(62.0, 72.0, dir, "arcane", false, false, false, poise_dmg, false)
				target.take_hit(damage, owner_player, impact, target.global_position + Vector3(0.0, 0.9, 0.0), dir)
			anim_state = "attacking" if _attack_anim_ticks > 0 else "confused"
		else:
			var move_dir := Vector3(to_t.x, 0.0, to_t.z).normalized()
			global_position += move_dir * spd * delta
			global_position.y = lerpf(global_position.y, target.global_position.y, clampf(8.0 * delta, 0.0, 1.0))
			if _visual:
				_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(move_dir.x, move_dir.z), clampf(12.0 * delta, 0.0, 1.0))
			anim_state = "running"
	else:
		var to_o := goal_pos - global_position
		var dist_o := Vector2(to_o.x, to_o.z).length()
		if dist_o > 22.0:
			global_position = owner_player.global_position + Vector3(1.5, 0.0, 1.5)
		elif dist_o > 2.2:
			var dir_o := Vector3(to_o.x, 0.0, to_o.z).normalized()
			global_position += dir_o * 5.8 * delta
			global_position.y = lerpf(global_position.y, owner_player.global_position.y, clampf(8.0 * delta, 0.0, 1.0))
			if _visual:
				_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir_o.x, dir_o.z), clampf(10.0 * delta, 0.0, 1.0))
			anim_state = "running"
		else:
			global_position.y = lerpf(global_position.y, owner_player.global_position.y, clampf(8.0 * delta, 0.0, 1.0))
			anim_state = "waiting"

	_phase += delta * (10.5 if anim_state == "running" else 3.2)
	KangalMeshRef.animate_rig(_rig, anim_state, _phase, delta)
