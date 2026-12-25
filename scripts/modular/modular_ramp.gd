@tool
extends StaticBody3D
class_name ModularRamp

# Reusable modular slope/ramp climbing along -Z (low edge at +length/2, top edge at -length/2).

@export var width: float = 3.6:
	set(v):
		width = maxf(0.2, v)
		_rebuild()
@export var height: float = 2.4:
	set(v):
		height = maxf(0.1, v)
		_rebuild()
@export var length: float = 9.0:
	set(v):
		length = maxf(0.2, v)
		_rebuild()
@export var albedo_color: Color = Color(0.32, 0.62, 0.48):
	set(v):
		albedo_color = v
		_rebuild()
@export_range(0.0, 1.0) var roughness: float = 0.82:
	set(v):
		roughness = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var mesh_node := get_node_or_null("Mesh") as MeshInstance3D
	if mesh_node == null:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = "Mesh"
		add_child(mesh_node)
	var col_node := get_node_or_null("Collision") as CollisionShape3D
	if col_node == null:
		col_node = CollisionShape3D.new()
		col_node.name = "Collision"
		add_child(col_node)

	var hw := width * 0.5
	var hl := length * 0.5
	var fl := Vector3(-hw, 0.0, hl)
	var fr := Vector3(hw, 0.0, hl)
	var bl := Vector3(-hw, 0.0, -hl)
	var br := Vector3(hw, 0.0, -hl)
	var tl := Vector3(-hw, height, -hl)
	var tr := Vector3(hw, height, -hl)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := [
		[fl, tl, tr], [fl, tr, fr],
		[br, tr, tl], [br, tl, bl],
		[bl, tl, fl],
		[fr, tr, br],
		[bl, fl, fr], [bl, fr, br],
	]
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var n := (c - a).cross(b - a).normalized()
		for v in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)

	var mesh := st.commit()
	mesh.surface_set_material(0, PsxTexturePalette.make_psx_material(albedo_color, "ribbed_tread", 0.50))

	mesh_node.mesh = mesh
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col_node.shape = mesh.create_trimesh_shape()
