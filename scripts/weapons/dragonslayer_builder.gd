extends RefCounted

# Builds the iconic low-poly Dragonslayer Greatsword (~140 tris, zero textures needed yet).
# Coordinate convention matches RightHand -> HandPivot:
#   Origin (0, 0, 0) = Right-hand upper grip (just below semicircular guard)
#   -Y = lower handle (left-hand grip at y=-0.22) & pommel (-0.44)
#   +Y = colossal iron slab blade (+0.10 to +2.04, total length ~2.48m)
#   Z  = blade width (-0.175 .. +0.175 -> 0.35m wide)
#   X  = blade thickness (-0.036 .. +0.036 -> 0.072m thick spine)


static func build_sword_node() -> Node3D:
	var root := Node3D.new()
	root.name = "DragonslayerGreatsword"

	var iron_dark := _make_mat(Color(0.10, 0.11, 0.13), 0.78, 0.44)
	var steel_edge := _make_mat(Color(0.74, 0.77, 0.80), 0.30, 0.74)
	var guard_metal := _make_mat(Color(0.28, 0.30, 0.33), 0.46, 0.68)
	var grip_cloth := _make_mat(Color(0.52, 0.42, 0.28), 0.90, 0.0)
	var grip_band := _make_mat(Color(0.40, 0.31, 0.20), 0.92, 0.0)

	# 1. Colossal two-tone beveled iron slab blade (blackened iron core + bright steel beveled edges)
	var blade_mi := MeshInstance3D.new()
	blade_mi.name = "BladeSlab"
	blade_mi.mesh = _build_blade_mesh(iron_dark, steel_edge)
	root.add_child(blade_mi)

	# 2. Iconic D-shaped semicircular forged-iron guard collar + central shackle ring (refs #1-#3)
	var guard_root := Node3D.new()
	guard_root.name = "GuardCollar"
	guard_root.position = Vector3(0.0, 0.10, 0.0)
	root.add_child(guard_root)

	# Straight base bolster clamping the blade root
	_add_box(guard_root, Vector3(0.0, 0.025, 0.0), Vector3(0.092, 0.055, 0.23), guard_metal)
	# Semicircular outer rim (built from 5 faceted segments forming a crisp low-poly half-circle arch)
	var arch_r := 0.105
	var segs := 6
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * PI
		var a1 := (float(i + 1) / float(segs)) * PI
		var am := (a0 + a1) * 0.5
		var seg_len := 2.0 * arch_r * sin((a1 - a0) * 0.5) + 0.012
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.094, 0.028, seg_len)
		seg.mesh = bm
		seg.material_override = guard_metal
		seg.position = Vector3(0.0, sin(am) * arch_r + 0.03, cos(am) * arch_r)
		seg.rotation.x = am - PI * 0.5
		guard_root.add_child(seg)
	# Inner recessed semicircular plate + signature central shackle loop
	var inner_disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.088
	cm.bottom_radius = 0.088
	cm.height = 0.082
	cm.radial_segments = 10
	cm.rings = 1
	inner_disc.mesh = cm
	inner_disc.material_override = iron_dark
	inner_disc.rotation.z = PI * 0.5
	inner_disc.position = Vector3(0.0, 0.055, 0.0)
	guard_root.add_child(inner_disc)
	# Central iron pin/link on both faces of guard
	_add_box(guard_root, Vector3(0.0, 0.075, 0.0), Vector3(0.110, 0.048, 0.028), guard_metal)

	# 3. Long Two-Handed Cloth-Wrapped Handle (y = -0.34 .. +0.10 -> 0.44m grip for both hands!)
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.025
	hm.bottom_radius = 0.023
	hm.height = 0.44
	hm.radial_segments = 8
	hm.rings = 1
	handle.mesh = hm
	handle.material_override = grip_cloth
	handle.position = Vector3(0.0, -0.12, 0.0)
	root.add_child(handle)

	# Subtle cloth wrap bands along the hilt
	for wy in [-0.28, -0.20, -0.12, -0.04, 0.04]:
		var band := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.0275
		b_cyl.bottom_radius = 0.0275
		b_cyl.height = 0.024
		b_cyl.radial_segments = 8
		b_cyl.rings = 1
		band.mesh = b_cyl
		band.material_override = grip_band
		band.position = Vector3(0.0, wy, 0.0)
		band.rotation.x = 0.14
		root.add_child(band)

	# Iconic loose trailing cloth ribbon dangling from the pommel collar (refs #1 & #2)
	_add_box(root, Vector3(0.0, -0.30, 0.14), Vector3(0.012, 0.026, 0.28), grip_cloth, Vector3(-0.32, 0.0, 0.08))
	_add_box(root, Vector3(0.02, -0.22, 0.34), Vector3(0.010, 0.024, 0.22), grip_cloth, Vector3(-0.55, 0.0, 0.14))

	# 4. Chunky Faceted Steel Pommel Block (y = -0.44 .. -0.34)
	var pommel := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.032
	pm.bottom_radius = 0.044
	pm.height = 0.105
	pm.radial_segments = 4
	pm.rings = 1
	pommel.mesh = pm
	pommel.material_override = guard_metal
	pommel.position = Vector3(0.0, -0.39, 0.0)
	pm.cap_top = true
	pm.cap_bottom = true
	pommel.rotation.y = PI * 0.25
	root.add_child(pommel)

	return root


static func _build_blade_mesh(core_mat: Material, edge_mat: Material) -> ArrayMesh:
	# Dimensions along local axes:
	#   Y: base=0.10, shoulder_tip=1.74, tip=2.04
	#   Z: core half-width=0.105, edge half-width=0.175
	#   X: half-thickness=0.034 (core flats), 0.0 (sharp beveled edges)
	var y0 := 0.10
	var y1 := 1.74
	var y_core_tip := 1.93
	var y_tip := 2.04
	var zc := 0.105
	var ze := 0.175
	var t := 0.034

	var mesh := ArrayMesh.new()

	# --- SURFACE 0: Dark matte blackened iron central slab (both +X and -X faces) ---
	var st_core := SurfaceTool.new()
	st_core.begin(Mesh.PRIMITIVE_TRIANGLES)

	# +X face (outward normal = +X)
	var p_bl := Vector3(t, y0, -zc)
	var p_br := Vector3(t, y0, zc)
	var p_tl := Vector3(t, y1, -zc)
	var p_tr := Vector3(t, y1, zc)
	var p_ct := Vector3(t * 0.65, y_core_tip, 0.0)
	_tri(st_core, p_bl, p_br, p_tr)
	_tri(st_core, p_bl, p_tr, p_tl)
	_tri(st_core, p_tr, p_ct, p_tl)

	# -X face (outward normal = -X)
	var n_bl := Vector3(-t, y0, -zc)
	var n_br := Vector3(-t, y0, zc)
	var n_tl := Vector3(-t, y1, -zc)
	var n_tr := Vector3(-t, y1, zc)
	var n_ct := Vector3(-t * 0.65, y_core_tip, 0.0)
	_tri(st_core, n_br, n_bl, n_tl)
	_tri(st_core, n_br, n_tl, n_tr)
	_tri(st_core, n_tl, n_ct, n_tr)

	st_core.commit(mesh)
	mesh.surface_set_material(0, core_mat)

	# --- SURFACE 1: Bright brushed steel beveled cutting edges, chisel tip & flat base ---
	var st_edge := SurfaceTool.new()
	st_edge.begin(Mesh.PRIMITIVE_TRIANGLES)

	var e_bl := Vector3(0.0, y0, -ze)
	var e_br := Vector3(0.0, y0, ze)
	var e_tl := Vector3(0.0, y1, -ze)
	var e_tr := Vector3(0.0, y1, ze)
	var tip := Vector3(0.0, y_tip, 0.0)

	# +Z beveled edge (+X/+Z outward & -X/+Z outward)
	_tri(st_edge, p_br, e_br, e_tr)
	_tri(st_edge, p_br, e_tr, p_tr)
	_tri(st_edge, e_br, n_br, n_tr)
	_tri(st_edge, e_br, n_tr, e_tr)

	# -Z beveled edge (+X/-Z outward & -X/-Z outward)
	_tri(st_edge, e_bl, p_bl, p_tl)
	_tri(st_edge, e_bl, p_tl, e_tl)
	_tri(st_edge, n_bl, e_bl, e_tl)
	_tri(st_edge, n_bl, e_tl, n_tl)

	# Broad brutal diamond/chisel tip bevels (+X side)
	_tri(st_edge, p_tr, e_tr, tip)
	_tri(st_edge, p_tr, tip, p_ct)
	_tri(st_edge, p_ct, tip, e_tl)
	_tri(st_edge, p_ct, e_tl, p_tl)

	# Tip bevels (-X side)
	_tri(st_edge, e_tr, n_tr, tip)
	_tri(st_edge, n_tr, n_ct, tip)
	_tri(st_edge, tip, n_ct, e_tl)
	_tri(st_edge, n_ct, n_tl, e_tl)

	# Flat bottom shoulder cap at y = y0 (outward normal = -Y)
	_tri(st_edge, p_br, p_bl, n_bl)
	_tri(st_edge, p_br, n_bl, n_br)
	_tri(st_edge, e_br, p_br, n_br)
	_tri(st_edge, p_bl, e_bl, n_bl)

	st_edge.commit(mesh)
	mesh.surface_set_material(1, edge_mat)
	return mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Outward normal for clockwise front-face winding in Godot
	var n := (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


static func _make_mat(col: Color, _rough: float, metal: float) -> StandardMaterial3D:
	var pat := "blade_steel" if metal >= 0.45 else "hilt_wrapped"
	var sc := 1.6 if metal >= 0.45 else 3.8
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
