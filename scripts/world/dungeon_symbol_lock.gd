class_name DungeonSymbolLock
extends StaticBody3D

# Puzzle B Seal Activator (Pattern-Match Door Lock — Bleak Falls Barrow pillar mechanism).
# Validates 3 linked DungeonRunePillars against solution [STORM, SERPENT, SPIRE] = [0, 1, 2].
# On match: locks pillars glowing emerald and smoothly raises the massive Sanctum Boss Gate.

signal lock_solved(actor: Node3D)
signal lock_rejected(actor: Node3D)

@export var solution: PackedInt32Array = PackedInt32Array([0, 1, 2])
@export var gate_lift_height: float = 5.4
@export var interact_range: float = 3.0

var is_solved: bool = false
var pillars: Array[DungeonRunePillar] = []
var linked_gate: Node3D = null
var _gate_closed_y: float = 0.0
var _handle_pivot: Node3D = null
var _seal_crystal: MeshInstance3D = null


func build_visuals(stone_mat: Material, iron_mat: Material, crystal_mat: Material) -> void:
	var ped := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.1, 1.25, 0.85)
	ped.mesh = pm
	ped.material_override = stone_mat
	ped.position = Vector3(0.0, 0.625, 0.0)
	ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ped)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.1, 1.35, 0.90)
	col.shape = cs
	col.position = Vector3(0.0, 0.675, 0.0)
	add_child(col)

	var piv := Node3D.new()
	piv.name = "SealHandlePivot"
	piv.position = Vector3(0.0, 1.22, 0.0)
	piv.rotation.x = deg_to_rad(-34.0)
	add_child(piv)

	var rod := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.14, 0.82, 0.14)
	rod.mesh = rm
	rod.material_override = iron_mat
	rod.position = Vector3(0.0, 0.36, 0.0)
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(rod)

	var cry := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.28, 0.34, 0.28)
	cry.mesh = cm
	cry.material_override = crystal_mat.duplicate()
	cry.position = Vector3(0.0, 0.84, 0.0)
	cry.rotation = Vector3(0.45, 0.78, 0.45)
	cry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(cry)

	_handle_pivot = piv
	_seal_crystal = cry


func link_gate(gate_node: Node3D) -> void:
	linked_gate = gate_node
	if linked_gate != null:
		_gate_closed_y = linked_gate.position.y


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return not is_solved


func get_interact_prompt() -> String:
	return "Pull Sanctum Glyph Lever" if not is_solved else ""


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.35, 0.0)


func is_pattern_matched() -> bool:
	if pillars.size() != solution.size():
		return false
	for i in range(solution.size()):
		if pillars[i] == null or pillars[i].current_symbol != solution[i]:
			return false
	return true


func interact(actor: Node3D) -> void:
	if is_solved:
		return
	if is_pattern_matched():
		is_solved = true
		for p in pillars:
			if p != null:
				p.is_locked = true
		if _seal_crystal != null and _seal_crystal.material_override is StandardMaterial3D:
			(_seal_crystal.material_override as StandardMaterial3D).albedo_color = Color(0.40, 1.0, 0.72)
		if actor != null and actor.has_signal("banner_requested"):
			actor.banner_requested.emit(
				"ANCIENT GLYPHS ALIGNED  ·  SANCTUM GATE TO THE SHATTERED DOME OPEN",
				Color(0.46, 1.0, 0.74),
				130
			)
		lock_solved.emit(actor)
	else:
		if actor != null:
			if actor.has_signal("banner_requested"):
				actor.banner_requested.emit(
					"THE SEAL REJECTS THE PATTERN  ·  FIND THE 3 CARVED TABLETS IN THE BARROW",
					Color(1.0, 0.54, 0.28),
					105
				)
			if "hp" in actor and float(actor.hp) > 22.0 and actor.has_method("take_hit"):
				actor.take_hit(8.0, self)
		lock_rejected.emit(actor)


func _physics_process(delta: float) -> void:
	if _handle_pivot != null:
		var target_x := deg_to_rad(42.0) if is_solved else deg_to_rad(-34.0)
		_handle_pivot.rotation.x = lerp_angle(_handle_pivot.rotation.x, target_x, clampf(8.0 * delta, 0.0, 1.0))
	if is_solved and linked_gate != null and is_instance_valid(linked_gate):
		linked_gate.position.y = move_toward(linked_gate.position.y, _gate_closed_y + gate_lift_height, 2.8 * delta)
