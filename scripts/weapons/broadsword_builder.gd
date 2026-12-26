extends RefCounted

# Builds a classic dark-fantasy low-poly PSX Medium Broadsword (~110 tris).
# Coordinate convention matches RightHand -> HandPivot:
#   Origin (0, 0, 0) = Right-hand upper grip center
#   -Y = two-handed bastard grip & faceted pommel (-0.21 .. +0.075, left hand grips at y=-0.11)
#   +Y = double-edged straight steel blade (+0.08 .. +0.98, total length ~1.20m)
#   Z  = blade cutting edge width (-0.042 .. +0.042 -> 0.084m wide)
#   X  = blade thickness (-0.012 .. +0.012 -> 0.024m spine)


static func build_sword_node() -> Node3D:
	var root := Node3D.new()
	root.name = "RegularBroadsword"

	var steel_blade := _make_mat(Color(0.76, 0.79, 0.83), 0.28, 0.78)
	var steel_fuller := _make_mat(Color(0.30, 0.33, 0.37), 0.62, 0.58)
	var guard_iron := _make_mat(Color(0.24, 0.25, 0.28), 0.52, 0.72)
	var grip_leather := _make_mat(Color(0.24, 0.16, 0.11), 0.90, 0.0)
	var grip_ring := _make_mat(Color(0.36, 0.25, 0.17), 0.88, 0.0)

	# 1. Double-edged beveled straight blade with central fuller groove
	var blade_mi := MeshInstance3D.new()
	blade_mi.name = "BladeMesh"
	blade_mi.mesh = _build_blade_mesh(steel_fuller, steel_blade)
	root.add_child(blade_mi)

	# 2. Classic knightly cruciform iron crossguard (spans Z = +-0.125m)
	_add_box(root, Vector3(0.0, 0.085, 0.0), Vector3(0.036, 0.028, 0.25), guard_iron)
	# Tapered flared quillon tips at +Z and -Z
	_add_box(root, Vector3(0.0, 0.088, 0.132), Vector3(0.028, 0.036, 0.026), guard_iron)
	_add_box(root, Vector3(0.0, 0.088, -0.132), Vector3(0.028, 0.036, 0.026), guard_iron)
	# Central ricasso rain-guard collar
	_add_box(root, Vector3(0.0, 0.105, 0.0), Vector3(0.042, 0.026, 0.095), guard_iron)

	# 3. Leather-wrapped two-handed bastard-sword grip (y = -0.185 .. +0.075 -> fits both hands cleanly!)
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.019
	hm.bottom_radius = 0.016
	hm.height = 0.26
	hm.radial_segments = 8
	hm.rings = 1
	handle.mesh = hm
	handle.material_override = grip_leather
	handle.position = Vector3(0.0, -0.055, 0.0)
	root.add_child(handle)

	for wy in [-0.145, -0.085, -0.025, 0.035]:
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.021
		rm.bottom_radius = 0.021
		rm.height = 0.015
		rm.radial_segments = 8
		rm.rings = 1
		ring.mesh = rm
		ring.material_override = grip_ring
		ring.position = Vector3(0.0, wy, 0.0)
		root.add_child(ring)

	# 4. Faceted octagonal wheel pommel (y = -0.212)
	var pommel := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.032
	pm.bottom_radius = 0.032
	pm.height = 0.026
	pm.radial_segments = 8
	pm.rings = 1
	pommel.mesh = pm
	pommel.material_override = guard_iron
	pommel.rotation.z = PI * 0.5
	pommel.position = Vector3(0.0, -0.212, 0.0)
	root.add_child(pommel)

	return root


static func _build_blade_mesh(fuller_mat: Material, edge_mat: Material) -> ArrayMesh:
	# Straight broadsword dimensions:
	#   Y: base=0.10, fuller_end=0.72, shoulder_taper=0.84, tip=0.98
	#   Z: fuller half-width=0.015, edge half-width=0.042 (tapering gently to 0.032 at y=0.84)
	#   X: ridge half-thickness=0.012, 0.0 at sharp edges
	var y0 := 0.10
	var y1 := 0.84
	var y_mid_tip := 0.91
	var y_tip := 0.98
	var zf0 := 0.016
	var zf1 := 0.011
	var ze0 := 0.042
	var ze1 := 0.032
	var t0 := 0.012
	var t1 := 0.009

	var mesh := ArrayMesh.new()

	# Surface 0: Dark fuller spine strip on both +X and -X faces
	var st_core := SurfaceTool.new()
	st_core.begin(Mesh.PRIMITIVE_TRIANGLES)

	var p_bl := Vector3(t0, y0, -zf0)
	var p_br := Vector3(t0, y0, zf0)
	var p_tl := Vector3(t1, y1, -zf1)
	var p_tr := Vector3(t1, y1, zf1)
	var p_ct := Vector3(t1 * 0.5, y_mid_tip, 0.0)
	_tri(st_core, p_bl, p_br, p_tr)
	_tri(st_core, p_bl, p_tr, p_tl)
	_tri(st_core, p_tr, p_ct, p_tl)

	var n_bl := Vector3(-t0, y0, -zf0)
	var n_br := Vector3(-t0, y0, zf0)
	var n_tl := Vector3(-t1, y1, -zf1)
	var n_tr := Vector3(-t1, y1, zf1)
	var n_ct := Vector3(-t1 * 0.5, y_mid_tip, 0.0)
	_tri(st_core, n_br, n_bl, n_tl)
	_tri(st_core, n_br, n_tl, n_tr)
	_tri(st_core, n_tl, n_ct, n_tr)

	st_core.commit(mesh)
	mesh.surface_set_material(0, fuller_mat)

	# Surface 1: Bright double-edged steel bevels & diamond thrust point
	var st_edge := SurfaceTool.new()
	st_edge.begin(Mesh.PRIMITIVE_TRIANGLES)

	var e_bl := Vector3(0.0, y0, -ze0)
	var e_br := Vector3(0.0, y0, ze0)
	var e_tl := Vector3(0.0, y1, -ze1)
	var e_tr := Vector3(0.0, y1, ze1)
	var tip := Vector3(0.0, y_tip, 0.0)

	# +Z edge bevels
	_tri(st_edge, p_br, e_br, e_tr)
	_tri(st_edge, p_br, e_tr, p_tr)
	_tri(st_edge, e_br, n_br, n_tr)
	_tri(st_edge, e_br, n_tr, e_tr)

	# -Z edge bevels
	_tri(st_edge, e_bl, p_bl, p_tl)
	_tri(st_edge, e_bl, p_tl, e_tl)
	_tri(st_edge, n_bl, e_bl, e_tl)
	_tri(st_edge, n_bl, e_tl, n_tl)

	# Tapered thrust point (+X side)
	_tri(st_edge, p_tr, e_tr, tip)
	_tri(st_edge, p_tr, tip, p_ct)
	_tri(st_edge, p_ct, tip, e_tl)
	_tri(st_edge, p_ct, e_tl, p_tl)

	# Tapered thrust point (-X side)
	_tri(st_edge, e_tr, n_tr, tip)
	_tri(st_edge, n_tr, n_ct, tip)
	_tri(st_edge, tip, n_ct, e_tl)
	_tri(st_edge, n_ct, n_tl, e_tl)

	st_edge.commit(mesh)
	mesh.surface_set_material(1, edge_mat)
	return mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


static func _make_mat(col: Color, _rough: float, metal: float) -> StandardMaterial3D:
	var pat := "blade_steel" if metal >= 0.45 else "hilt_wrapped"
	var sc := 2.0 if metal >= 0.45 else 4.2
	return PsxTexturePalette.make_psx_material(col, pat, sc)


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
