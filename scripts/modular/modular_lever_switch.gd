@tool
extends StaticBody3D
class_name ModularLeverSwitch

# Standalone drag-and-drop iron/brass lever switch; link linked_gate_path to any Node3D gate.

signal lever_toggled(is_pulled: bool, actor: Node3D)

@export var linked_gate_path: NodePath
@export var gate_lift_height: float = 3.6
@export var interact_range: float = 2.5

var is_pulled: bool = false
var _handle_pivot: Node3D = null
var _gate_node: Node3D = null
var _gate_closed_y: float = 0.0


func _ready() -> void:
	_build_visual()
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		if not linked_gate_path.is_empty():
			_gate_node = get_node_or_null(linked_gate_path) as Node3D
			if _gate_node:
				_gate_closed_y = _gate_node.position.y


func _build_visual() -> void:
	var old := get_node_or_null("_LeverVisual")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_LeverVisual"
	add_child(root)

	var stone := PsxTexturePalette.make_psx_material(Color(0.55, 0.58, 0.62), "ashlar_stone", 0.55)
	var iron := _mat(Color(0.18, 0.20, 0.23), 1.0, 0.0)
	var brass := _mat(Color(0.72, 0.58, 0.26), 1.0, 0.0)

	_mesh_box(root, Vector3(0.0, 0.45, 0.0), Vector3(0.50, 0.90, 0.50), stone)
	if get_node_or_null("LeverCollision") == null:
		var col := CollisionShape3D.new()
		col.name = "LeverCollision"
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.52, 0.92, 0.52)
		col.shape = bs
		col.position.y = 0.46
		add_child(col)

	_handle_pivot = Node3D.new()
	_handle_pivot.name = "HandlePivot"
	_handle_pivot.position = Vector3(0.0, 0.88, 0.0)
	_handle_pivot.rotation.x = deg_to_rad(-42.0)
	root.add_child(_handle_pivot)
	_mesh_box(_handle_pivot, Vector3(0.0, 0.32, 0.0), Vector3(0.08, 0.64, 0.08), iron)
	_mesh_box(_handle_pivot, Vector3(0.0, 0.66, 0.0), Vector3(0.18, 0.12, 0.12), brass)


func get_interact_prompt() -> String:
	return "Reset Lever" if is_pulled else "Pull Lever"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.9, 0.0)


func interact(actor: Node3D) -> void:
	is_pulled = not is_pulled
	lever_toggled.emit(is_pulled, actor)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _handle_pivot:
		var target_x := deg_to_rad(42.0) if is_pulled else deg_to_rad(-42.0)
		_handle_pivot.rotation.x = lerp_angle(_handle_pivot.rotation.x, target_x, clampf(10.0 * delta, 0.0, 1.0))
	if _gate_node:
		var target_y := _gate_closed_y + (gate_lift_height if is_pulled else 0.0)
		_gate_node.position.y = lerpf(_gate_node.position.y, target_y, clampf(4.5 * delta, 0.0, 1.0))


func _mat(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
