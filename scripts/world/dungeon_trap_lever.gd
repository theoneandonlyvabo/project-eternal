class_name DungeonTrapLever
extends StaticBody3D

# Wall-mounted disarm lever (inspired by Dungeons - Revisited TrapLever) that toggles
# one or more DungeonBladeTrap hazards so attentive explorers can clear a corridor safely.

signal traps_toggled(disarmed: bool, actor: Node3D)

@export var interact_range: float = 2.6
@export var lever_label: String = "Blade Trap Mechanism"

var is_disarmed: bool = false
var linked_traps: Array[DungeonBladeTrap] = []
var _handle_pivot: Node3D = null
var _status_gem: MeshInstance3D = null


func build_visuals(stone_mat: Material, iron_mat: Material, glow_mat: Material) -> void:
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.66, 0.85, 0.36)
	base.mesh = bm
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.85, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.68, 1.2, 0.42)
	col.shape = cs
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	var piv := Node3D.new()
	piv.name = "HandlePivot"
	piv.position = Vector3(0.0, 0.95, 0.16)
	piv.rotation.x = deg_to_rad(-36.0)
	add_child(piv)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.10, 0.72, 0.10)
	arm.mesh = am
	arm.material_override = iron_mat
	arm.position = Vector3(0.0, 0.32, 0.0)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(arm)

	var gem := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.20, 0.20, 0.20)
	gem.mesh = gm
	gem.material_override = glow_mat.duplicate()
	gem.position = Vector3(0.0, 0.70, 0.0)
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(gem)

	_handle_pivot = piv
	_status_gem = gem


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return true


func get_interact_prompt() -> String:
	return "Re-Arm %s" % lever_label if is_disarmed else "Disarm %s" % lever_label


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)


func interact(actor: Node3D) -> void:
	is_disarmed = not is_disarmed
	for trap in linked_traps:
		if trap != null and is_instance_valid(trap):
			trap.set_armed(not is_disarmed)
	if _status_gem != null and _status_gem.material_override is StandardMaterial3D:
		(_status_gem.material_override as StandardMaterial3D).albedo_color = Color(0.36, 0.98, 0.68) if is_disarmed else Color(1.0, 0.42, 0.24)
	if actor != null and actor.has_signal("banner_requested"):
		actor.banner_requested.emit(
			"PENDULUM BLADES LOCKED SAFE" if is_disarmed else "PENDULUM BLADES RE-ARMED",
			Color(0.56, 0.96, 0.74) if is_disarmed else Color(1.0, 0.56, 0.30),
			75
		)
	traps_toggled.emit(is_disarmed, actor)


func _physics_process(delta: float) -> void:
	if _handle_pivot != null:
		var target_x := deg_to_rad(40.0) if is_disarmed else deg_to_rad(-36.0)
		_handle_pivot.rotation.x = lerp_angle(_handle_pivot.rotation.x, target_x, clampf(8.5 * delta, 0.0, 1.0))
