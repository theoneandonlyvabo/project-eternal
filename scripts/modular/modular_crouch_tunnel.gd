@tool
extends Node3D
class_name ModularCrouchTunnel

# Reusable modular crouch-clearance tunnel (default 1.44m opening: blocks 1.78m standing, allows 1.24m crouched).

@export var clearance_height: float = 1.44:
	set(v):
		clearance_height = maxf(0.9, v)
		_rebuild()
@export var opening_width: float = 2.5:
	set(v):
		opening_width = maxf(1.0, v)
		_rebuild()
@export var tunnel_length: float = 5.5:
	set(v):
		tunnel_length = maxf(0.8, v)
		_rebuild()
@export var total_height: float = 2.8:
	set(v):
		total_height = maxf(clearance_height + 0.3, v)
		_rebuild()
@export var wall_color: Color = Color(0.42, 0.45, 0.50):
	set(v):
		wall_color = v
		_rebuild()
@export var lintel_color: Color = Color(0.84, 0.48, 0.22):
	set(v):
		lintel_color = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_TunnelParts")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_TunnelParts"
	add_child(root)

	var wall_t := 0.70
	var side_x := (opening_width + wall_t) * 0.5
	var lintel_h := maxf(0.30, total_height - clearance_height)
	var wall_mat := _mat(wall_color)
	var lintel_mat := _mat(lintel_color)

	_add_box(root, Vector3(-side_x, total_height * 0.5, 0.0), Vector3(wall_t, total_height, tunnel_length), wall_mat)
	_add_box(root, Vector3(side_x, total_height * 0.5, 0.0), Vector3(wall_t, total_height, tunnel_length), wall_mat)
	_add_box(root, Vector3(0.0, clearance_height + lintel_h * 0.5, 0.0), Vector3(opening_width + wall_t * 2.0, lintel_h, tunnel_length), lintel_mat)


func _mat(col: Color) -> StandardMaterial3D:
	return PsxTexturePalette.make_psx_material(col, "ashlar_stone", 0.46)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
