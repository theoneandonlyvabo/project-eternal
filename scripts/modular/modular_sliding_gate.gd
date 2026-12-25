@tool
extends Node3D
class_name ModularSlidingGate

# Reusable iron portcullis / sliding gate with stone archway + optional attached lever!

const LEVER_SCRIPT: Script = preload("res://scripts/world/interactable_lever.gd")

@export var include_lever: bool = true:
	set(v):
		include_lever = v
		_rebuild()
@export var lever_offset: Vector3 = Vector3(-2.6, 0.0, 1.6):
	set(v):
		lever_offset = v
		_rebuild()
@export var frame_color: Color = Color(0.42, 0.45, 0.50):
	set(v):
		frame_color = v
		_rebuild()
@export var gate_color: Color = Color(0.14, 0.16, 0.18):
	set(v):
		gate_color = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_GateAssembly")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_GateAssembly"
	add_child(root)

	var frame_mat := PsxTexturePalette.make_psx_material(frame_color, "ashlar_stone", 0.42)
	var gate_mat := PsxTexturePalette.make_psx_prop_material(Color.WHITE, "gate_portcullis")
	var iron_mat := _mat(gate_color, 1.0, 0.0)
	var brass_mat := _mat(Color(0.72, 0.58, 0.26), 1.0, 0.0)

	_static_box(root, Vector3(-2.1, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), frame_mat)
	_static_box(root, Vector3(2.1, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), frame_mat)
	_static_box(root, Vector3(0.0, 4.2, 0.0), Vector3(5.0, 0.7, 0.9), frame_mat)

	var gate := StaticBody3D.new()
	gate.name = "SlidingGate"
	gate.position = Vector3(0.0, 1.85, 0.0)
	root.add_child(gate)
	_mesh_box(gate, Vector3.ZERO, Vector3(3.4, 3.7, 0.36), gate_mat)
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(3.4, 3.7, 0.36)
	gcol.shape = gbox
	gate.add_child(gcol)

	if include_lever:
		var lever := StaticBody3D.new()
		lever.name = "GateLever"
		lever.position = lever_offset
		lever.set_script(LEVER_SCRIPT)
		lever.set("linked_gate_path", NodePath("../SlidingGate"))
		root.add_child(lever)
		_mesh_box(lever, Vector3(0.0, 0.45, 0.0), Vector3(0.50, 0.90, 0.50), frame_mat)
		var lcol := CollisionShape3D.new()
		var lbox := BoxShape3D.new()
		lbox.size = Vector3(0.52, 0.92, 0.52)
		lcol.shape = lbox
		lcol.position.y = 0.46
		lever.add_child(lcol)
		var handle_pivot := Node3D.new()
		handle_pivot.name = "HandlePivot"
		handle_pivot.position = Vector3(0.0, 0.88, 0.0)
		handle_pivot.rotation.x = deg_to_rad(-42.0)
		lever.add_child(handle_pivot)
		_mesh_box(handle_pivot, Vector3(0.0, 0.32, 0.0), Vector3(0.08, 0.64, 0.08), iron_mat)
		_mesh_box(handle_pivot, Vector3(0.0, 0.66, 0.0), Vector3(0.18, 0.12, 0.12), brass_mat)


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


func _static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	_mesh_box(sb, Vector3.ZERO, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
