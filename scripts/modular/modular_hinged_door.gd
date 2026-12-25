@tool
extends Node3D
class_name ModularHingedDoor

# Reusable framed hinged wooden door (interactable via E / Y using interactable_door.gd).

const DOOR_SCRIPT: Script = preload("res://scripts/world/interactable_door.gd")

@export var include_wall_frame: bool = true:
	set(v):
		include_wall_frame = v
		_rebuild()
@export var open_angle_deg: float = 96.0
@export var wood_color: Color = Color(0.32, 0.22, 0.14):
	set(v):
		wood_color = v
		_rebuild()
@export var wall_color: Color = Color(0.60, 0.63, 0.68):
	set(v):
		wall_color = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_DoorAssembly")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_DoorAssembly"
	add_child(root)

	var wall_mat := PsxTexturePalette.make_psx_material(wall_color, "ashlar_stone", 0.45)
	var jamb_mat := PsxTexturePalette.make_psx_material(Color(0.55, 0.46, 0.38), "wood_planks", 0.65)
	var door_mat := PsxTexturePalette.make_psx_prop_material(Color.WHITE, "door_medieval")
	var brass_mat := _mat(Color(0.72, 0.58, 0.26), 1.0, 0.0)

	if include_wall_frame:
		_static_box(root, Vector3(-1.9, 1.6, 0.0), Vector3(2.4, 3.2, 0.45), wall_mat)
		_static_box(root, Vector3(1.9, 1.6, 0.0), Vector3(2.4, 3.2, 0.45), wall_mat)
		_static_box(root, Vector3(0.0, 2.82, 0.0), Vector3(1.5, 0.76, 0.45), wall_mat)
		# Heavy medieval timber jamb trim framing the recessed doorway
		_mesh_box(root, Vector3(-0.72, 1.22, 0.0), Vector3(0.12, 2.44, 0.50), jamb_mat)
		_mesh_box(root, Vector3(0.72, 1.22, 0.0), Vector3(0.12, 2.44, 0.50), jamb_mat)
		_mesh_box(root, Vector3(0.0, 2.44, 0.0), Vector3(1.56, 0.14, 0.50), jamb_mat)

	var pivot := Node3D.new()
	pivot.name = "DoorPivot"
	pivot.position = Vector3(-0.66, 0.0, 0.0)
	pivot.set_script(DOOR_SCRIPT)
	pivot.set("open_angle_deg", open_angle_deg)
	root.add_child(pivot)

	var body := StaticBody3D.new()
	body.position = Vector3(0.66, 1.20, 0.0)
	pivot.add_child(body)
	_mesh_box(body, Vector3.ZERO, Vector3(1.30, 2.38, 0.12), door_mat)
	_mesh_box(body, Vector3(0.36, -0.05, 0.09), Vector3(0.09, 0.12, 0.08), brass_mat)
	_mesh_box(body, Vector3(0.36, -0.05, -0.09), Vector3(0.09, 0.12, 0.08), brass_mat)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.30, 2.38, 0.14)
	col.shape = box
	body.add_child(col)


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
