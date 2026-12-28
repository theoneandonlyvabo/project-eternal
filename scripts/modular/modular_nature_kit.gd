@tool
extends Object
class_name ModularNatureKit

# Reusable PS1/N64 low-poly nature asset library (Pine Trees, Coastal Bushes, Angular Boulders,
# Sea Spires, and Sloped Shallow Wadeable Streams).
# Provides BOTH individual mesh builders AND ultra-fast batched MultiMeshInstance3D helpers so massive
# open-world islands (1.4km+) render thousands of trees, shrubs, and rocks in just a handful of draw calls!


static func build_pine_trunk_mesh(bark_mat: Material = null) -> ArrayMesh:
	var mat: Material = bark_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_uv_material(Color(0.56, 0.48, 0.40), "wood", Vector2(2.0, 3.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, 0.0, 5.6, 0.40, 0.14, 6)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_pine_crown_mesh(foliage_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = foliage_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE if use_instance_colors else Color(0.32, 0.44, 0.32), "leaves", Vector2(2.2, 2.0))
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 3 stacked overlapping PSX pine bough tiers baked into ONE single draw-call mesh!
	_append_cone_frustum(st, 2.1, 4.7, 2.45, 0.12, 6)
	_append_cone_frustum(st, 3.6, 6.0, 1.90, 0.10, 6)
	_append_cone_frustum(st, 5.0, 7.2, 1.35, 0.06, 6)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_bush_mesh(foliage_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = foliage_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE if use_instance_colors else Color(0.36, 0.48, 0.32), "leaves", Vector2(2.0, 1.6))
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, -0.1, 0.85, 0.85, 0.24, 6)
	_append_cone_frustum(st, 0.15, 0.95, 0.58, 0.16, 5, Vector3(0.36, 0.0, 0.22))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_boulder_mesh(rock_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = rock_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_material(Color.WHITE if use_instance_colors else Color(0.76, 0.80, 0.78), "bedrock", 0.30)
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var smesh := SphereMesh.new()
	smesh.radius = 1.0
	smesh.height = 1.35
	smesh.radial_segments = 5
	smesh.rings = 2
	var st := SurfaceTool.new()
	st.create_from(smesh, 0)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_sea_spire_mesh(rock_mat: Material = null) -> ArrayMesh:
	var mat: Material = rock_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_material(Color(0.72, 0.78, 0.78), "bedrock", 0.26)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, -0.3, 1.0, 0.95, 0.14, 6)
	_append_cone_frustum(st, -0.3, 0.62, 0.62, 0.18, 5, Vector3(0.55, 0.0, 0.24))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_shallow_rivers_node(
	parent: Node3D,
	river_polylines: Array,
	height_fn: Callable,
	half_width: float = 5.5,
	water_surface_lift: float = 0.42,
	sea_level_y: float = 0.0,
	node_name: String = "ShallowMountainRivers"
) -> MeshInstance3D:
	# Builds a single batched sloped shallow-water surface mesh hugging any terrain heightfield
	# along all mountain stream polylines. Ankle-to-knee deep and safely wadeable (NOT instant-death ocean!).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for poly_var in river_polylines:
		var poly: Array = poly_var
		if poly.size() < 2:
			continue
		var pts: Array[Vector2] = []
		# Subdivide polyline segments into smooth ~7m steps so stream water follows valley slopes tightly!
		for i in range(poly.size() - 1):
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[i + 1]
			var steps := maxi(1, int(ceilf(a.distance_to(b) / 7.0)))
			for s in range(steps):
				pts.append(a.lerp(b, float(s) / float(steps)))
		pts.append(poly[poly.size() - 1])

		var left_ring: Array[Vector3] = []
		var right_ring: Array[Vector3] = []
		var v_coords: Array[float] = []
		var accum_len := 0.0

		for i in range(pts.size()):
			var p: Vector2 = pts[i]
			if i > 0:
				accum_len += p.distance_to(pts[i - 1])
			var p_prev: Vector2 = pts[maxi(0, i - 1)]
			var p_next: Vector2 = pts[mini(pts.size() - 1, i + 1)]
			var tangent := (p_next - p_prev)
			if tangent.length_squared() < 0.0001:
				tangent = Vector2(1.0, 0.0)
			else:
				tangent = tangent.normalized()
			var perp := Vector2(-tangent.y, tangent.x)
			# Widen slightly near river mouth (end of polyline)
			var t_prog := float(i) / float(maxi(1, pts.size() - 1))
			var w := half_width * lerpf(0.72, 1.38, t_prog)

			var p_l := p - perp * w
			var p_r := p + perp * w
			var hc: float = float(height_fn.call(p.x, p.y))
			var hl: float = float(height_fn.call(p_l.x, p_l.y))
			var hr: float = float(height_fn.call(p_r.x, p_r.y))
			# Keep water surface neatly tucked inside banks, always >= sea_level_y + 0.06 so it never Z-fights ocean!
			var wy := maxf(sea_level_y + 0.06, minf(hc + water_surface_lift, minf(hl, hr) + 0.65))
			left_ring.append(Vector3(p_l.x, wy, p_l.y))
			right_ring.append(Vector3(p_r.x, wy, p_r.y))
			v_coords.append(accum_len * 0.12)

		for i in range(pts.size() - 1):
			var l0 := left_ring[i]
			var r0 := right_ring[i]
			var l1 := left_ring[i + 1]
			var r1 := right_ring[i + 1]
			var v0 := v_coords[i]
			var v1 := v_coords[i + 1]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
			st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)
			st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
			st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
			st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
			st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)

	var mesh := st.commit()
	var water_mat := StandardMaterial3D.new()
	water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	water_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mat.albedo_color = Color(0.18, 0.42, 0.46, 0.76)
	water_mat.roughness = 1.0

	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func create_multimesh_layer(
	parent: Node3D,
	mesh: Mesh,
	transforms: Array[Transform3D],
	colors: Array[Color],
	node_name: String
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors and i < colors.size():
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


static func _append_cone_frustum(
	st: SurfaceTool,
	y_bot: float,
	y_top: float,
	r_bot: float,
	r_top: float,
	segs: int,
	offset: Vector3 = Vector3.ZERO
) -> void:
	var ring_b: Array[Vector3] = []
	var ring_t: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var ca := cos(ang)
		var sa := sin(ang)
		ring_b.append(offset + Vector3(ca * r_bot, y_bot, sa * r_bot))
		ring_t.append(offset + Vector3(ca * r_top, y_top, sa * r_top))

	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs)
		var u1 := float(s + 1) / float(segs)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_b[s])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ring_b[ns])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_t[ns])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_b[s])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_t[ns])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ring_t[s])

	var top_c := offset + Vector3(0.0, y_top, 0.0)
	for s in range(segs):
		var ns := (s + 1) % segs
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_c)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(ring_t[s])
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(ring_t[ns])
