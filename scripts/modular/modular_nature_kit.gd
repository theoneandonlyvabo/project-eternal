@tool
extends Object
class_name ModularNatureKit

# Reusable PS1/N64 low-poly nature asset library modeled on open-world best practices:
#   - 4 Distinct Tree Archetypes: Tall Coastal Pine, Broadleaf Valley Oak, Pale Wind Birch, Ancient Giant Hero Tree
#   - 3-Tier Tree LOD Meshes: Full 3D (LOD0), Low-Poly Silhouette (LOD1), Single-Texture 2D Crossed Billboard (LOD2)
#   - Understory & Sightlines: Bushes, Ferns, Angular Coastal Boulders, Standing Rock Crowns, Sea Spires, Shallow Rivers

static var _cached_billboard_tex: ImageTexture = null


# ---------------------------------------------------------------------------
# SPECIES 1: TALL COASTAL PINE (LOD0 Full 3D)
# ---------------------------------------------------------------------------

static func build_pine_trunk_mesh(bark_mat: Material = null) -> ArrayMesh:
	var mat: Material = bark_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_uv_material(Color(1.18, 1.08, 0.96), "ds_dark_bark", Vector2(2.0, 3.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, -0.35, 6.2, 0.40, 0.12, 6)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_pine_crown_mesh(foliage_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = foliage_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE if use_instance_colors else Color(0.28, 0.42, 0.30), "leaves", Vector2(2.2, 2.0))
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, 2.2, 5.0, 2.55, 0.14, 6)
	_append_cone_frustum(st, 3.8, 6.4, 2.00, 0.12, 6)
	_append_cone_frustum(st, 5.3, 7.6, 1.45, 0.08, 6)
	_append_cone_frustum(st, 6.6, 8.5, 0.90, 0.04, 5)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# ---------------------------------------------------------------------------
# SPECIES 2: BROADLEAF VALLEY OAK (LOD0 Full 3D — Lush Irregular Multi-Lobe Canopy!)
# ---------------------------------------------------------------------------

static func build_oak_trunk_mesh(bark_mat: Material = null) -> ArrayMesh:
	var mat: Material = bark_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_uv_material(Color(1.12, 1.02, 0.90), "ds_dark_bark", Vector2(2.0, 2.6))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flared root base + sturdy trunk + 3 crooked diverging main limbs
	_append_cone_frustum(st, -0.40, 3.6, 0.56, 0.30, 6)
	_append_limb(st, Vector3(0.0, 2.9, 0.0), Vector3(1.55, 4.9, 0.65), 0.24, 0.11, 5)
	_append_limb(st, Vector3(0.0, 3.1, 0.0), Vector3(-1.45, 5.1, 0.85), 0.22, 0.10, 5)
	_append_limb(st, Vector3(0.0, 3.0, 0.0), Vector3(0.15, 5.2, -1.50), 0.22, 0.10, 5)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_oak_crown_mesh(foliage_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = foliage_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE if use_instance_colors else Color(0.36, 0.50, 0.28), "leaves", Vector2(2.0, 1.8))
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Asymmetric layered leafy foliage lobes
	_append_faceted_dome(st, Vector3(0.0, 5.9, 0.0), Vector3(2.45, 1.85, 2.35), 6)
	_append_faceted_dome(st, Vector3(1.65, 5.0, 0.65), Vector3(1.85, 1.40, 1.75), 5)
	_append_faceted_dome(st, Vector3(-1.55, 5.1, 0.80), Vector3(1.75, 1.45, 1.80), 5)
	_append_faceted_dome(st, Vector3(0.15, 5.2, -1.55), Vector3(1.80, 1.38, 1.70), 5)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# ---------------------------------------------------------------------------
# SPECIES 3: PALE WIND BIRCH (LOD0 Full 3D — Slender Pale Bark + Airy Forest-Edge Crown!)
# ---------------------------------------------------------------------------

static func build_birch_trunk_mesh(bark_mat: Material = null) -> ArrayMesh:
	var mat: Material = bark_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_uv_material(Color(0.84, 0.83, 0.78), "wood", Vector2(1.8, 3.6))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_limb(st, Vector3(0.0, -0.35, 0.0), Vector3(0.18, 5.8, -0.10), 0.22, 0.08, 5)
	_append_limb(st, Vector3(0.10, 3.2, -0.05), Vector3(-0.75, 4.9, 0.45), 0.09, 0.04, 4)
	_append_limb(st, Vector3(0.12, 3.8, -0.06), Vector3(0.85, 5.5, -0.38), 0.08, 0.04, 4)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_birch_crown_mesh(foliage_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = foliage_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE if use_instance_colors else Color(0.56, 0.58, 0.30), "leaves", Vector2(2.0, 2.0))
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_faceted_dome(st, Vector3(0.20, 6.2, -0.10), Vector3(1.55, 1.65, 1.50), 5)
	_append_faceted_dome(st, Vector3(-0.75, 5.0, 0.45), Vector3(1.25, 1.15, 1.20), 5)
	_append_faceted_dome(st, Vector3(0.85, 5.4, -0.40), Vector3(1.20, 1.10, 1.25), 5)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# ---------------------------------------------------------------------------
# TREE LOD1 (Ultra-Simple 3D Silhouette: 155m-430m) & LOD2 (2D Crossed Billboard Impostor: 420m+!)
# ---------------------------------------------------------------------------

static func build_tree_lod1_mesh() -> ArrayMesh:
	# Single ultra-low-poly 4-sided simplified tree silhouette (~16 triangles total) tinted via instance color!
	var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE, "leaves", Vector2(1.5, 1.5))
	sm.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cone_frustum(st, 0.0, 2.4, 0.34, 0.24, 4)
	_append_cone_frustum(st, 2.0, 8.2, 2.35, 0.14, 4)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, sm)
	return mesh


static func build_tree_lod2_billboard_mesh() -> ArrayMesh:
	# Coding Quests 12:12 trick: distant trees (420m+) swap to 2 crossed 2D flat tree silhouette quads
	# (ONLY 4 triangles per tree!) sharing ONE single procedural PSX tree cutout texture!
	if _cached_billboard_tex == null:
		_cached_billboard_tex = _generate_tree_billboard_texture()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = _cached_billboard_tex
	mat.roughness = 1.0

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 2.75
	var h := 8.6
	# Quad A along X
	st.set_normal(Vector3(0.0, 0.4, 0.916))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(-hw, -0.2, 0.0))
	st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(hw, -0.2, 0.0))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(hw, h, 0.0))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(-hw, -0.2, 0.0))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(hw, h, 0.0))
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(-hw, h, 0.0))
	# Quad B along Z (crossed 90 deg so readable from any angle, including top-down!)
	st.set_normal(Vector3(0.916, 0.4, 0.0))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(0.0, -0.2, -hw))
	st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(0.0, -0.2, hw))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(0.0, h, hw))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(0.0, -0.2, -hw))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(0.0, h, hw))
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(0.0, h, -hw))

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _generate_tree_billboard_texture() -> ImageTexture:
	var w := 32
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4049
	for y in range(h):
		var yn := float(y) / float(h - 1) # 0 = top, 1 = bottom
		for x in range(w):
			var xn := (float(x) / float(w - 1)) * 2.0 - 1.0
			# Trunk along bottom 28%
			if yn > 0.72 and absf(xn) < 0.12:
				var shade := 0.48 + (0.12 - absf(xn)) * 1.4
				img.set_pixel(x, y, Color(shade * 0.62, shade * 0.50, shade * 0.38, 1.0))
				continue
			# Layered asymmetric organic tree silhouette for top 80%
			if yn >= 0.06 and yn <= 0.80:
				var t := (yn - 0.06) / 0.74
				var base_r := sin(pow(t, 0.78) * PI) * 0.86 + 0.08 * sin(t * 17.0)
				var jitter := rng.randf_range(-0.12, 0.12)
				if absf(xn) < base_r + jitter:
					# Lit top-left, shaded underside (matches Coding Quests sky-bounce foliage depth!)
					var lit := clampf(1.06 - t * 0.38 - xn * 0.18 + rng.randf_range(-0.08, 0.08), 0.45, 1.15)
					img.set_pixel(x, y, Color(lit, lit, lit, 1.0))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
# NATURAL HORIZON SIGHTLINE LANDMARKS ("Somewhere to Go": Giant Lone Tree & Crown of Rocks!)
# ---------------------------------------------------------------------------

static func build_giant_hero_tree(parent: Node3D, pos: Vector3, scale_val: float = 2.6, seed_val: int = 77, node_name: String = "AncientGiantTree") -> StaticBody3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation.y = rng.randf_range(0.0, TAU)
	parent.add_child(body)

	var st_bark := SurfaceTool.new()
	st_bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_leaf := SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Massive buttress trunk + sweeping gnarled roots + 5 dramatic spreading upper boughs!
	_append_cone_frustum(st_bark, -1.2, 5.4, 1.15, 0.62, 7)
	for r_i in range(5):
		var ang := (float(r_i) / 5.0) * TAU + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_append_limb(st_bark, Vector3(0.0, 1.6, 0.0), dir * 2.6 + Vector3(0.0, -1.1, 0.0), 0.36, 0.14, 5)
		var limb_tip := dir * rng.randf_range(3.2, 4.4) + Vector3(0.0, rng.randf_range(6.6, 8.2), 0.0)
		_append_limb(st_bark, Vector3(0.0, 4.6, 0.0), limb_tip, 0.38, 0.15, 5)
		_append_faceted_dome(st_leaf, limb_tip + Vector3(0.0, 0.6, 0.0), Vector3(2.8, 1.9, 2.7), 6)
	# Huge crowning central canopy
	_append_faceted_dome(st_leaf, Vector3(0.0, 9.2, 0.0), Vector3(3.8, 2.4, 3.6), 7)

	st_bark.generate_normals()
	var m_bark := st_bark.commit()
	m_bark.surface_set_material(0, PsxTexturePalette.make_psx_uv_material(Color(1.15, 1.05, 0.92), "ds_dark_bark", Vector2(2.4, 3.2)))
	var mi_bark := MeshInstance3D.new()
	mi_bark.name = "HeroTrunk"
	mi_bark.mesh = m_bark
	mi_bark.scale = Vector3.ONE * scale_val
	mi_bark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi_bark)

	st_leaf.generate_normals()
	var m_leaf := st_leaf.commit()
	m_leaf.surface_set_material(0, PsxTexturePalette.make_psx_uv_material(Color(0.76, 0.56, 0.20), "leaves", Vector2(3.0, 2.5)))
	var mi_leaf := MeshInstance3D.new()
	mi_leaf.name = "HeroCanopy"
	mi_leaf.mesh = m_leaf
	mi_leaf.scale = Vector3.ONE * scale_val
	mi_leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi_leaf)

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 1.05 * scale_val
	cs.height = 6.0 * scale_val
	col.shape = cs
	col.position.y = 3.0 * scale_val
	body.add_child(col)
	return body


static func build_rock_crown_landmark(parent: Node3D, pos: Vector3, radius: float = 9.5, seed_val: int = 99, node_name: String = "CrownOfRocks") -> StaticBody3D:
	# Natural ring of dramatic slanted slate monoliths capping a vantage hilltop (horizon sightline pull!)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	parent.add_child(body)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pillar_count := 7
	for i in range(pillar_count):
		var ang := (float(i) / float(pillar_count)) * TAU + rng.randf_range(-0.22, 0.22)
		var r := radius * rng.randf_range(0.76, 1.10)
		var base := Vector3(cos(ang) * r, -2.5, sin(ang) * r)
		var h := rng.randf_range(8.5, 16.5)
		var lean := Vector3(cos(ang) * rng.randf_range(1.2, 2.8), h, sin(ang) * rng.randf_range(1.2, 2.8))
		var r_bot := rng.randf_range(1.6, 2.8)
		var r_top := rng.randf_range(0.28, 0.65)
		_append_limb(st, base, base + lean, r_bot, r_top, 5)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = r_bot * 0.78
		cs.height = h
		col.shape = cs
		col.position = base + lean * 0.45
		body.add_child(col)

	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, PsxTexturePalette.make_psx_material(Color(1.42, 1.44, 1.38), "ds_mossy_cliff", 0.32))
	var mi := MeshInstance3D.new()
	mi.name = "RockCrownMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return body


# ---------------------------------------------------------------------------
# UNDERSTORY PROPS: BUSHES, FERNS, BOULDERS, SEA SPIRES & SHALLOW RIVERS
# ---------------------------------------------------------------------------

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


static func build_fern_cluster_mesh() -> ArrayMesh:
	var sm := PsxTexturePalette.make_psx_uv_material(Color.WHITE, "leaves", Vector2(1.4, 1.4))
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 5 radiating arched low-poly fern fronds
	for i in range(5):
		var ang := (float(i) / 5.0) * TAU + 0.3
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var p := Vector3(-d.z, 0.0, d.x)
		var v0 := Vector3(0.0, 0.04, 0.0)
		var v1 := d * 0.55 + p * 0.28 + Vector3(0.0, 0.52, 0.0)
		var v2 := d * 0.55 - p * 0.28 + Vector3(0.0, 0.52, 0.0)
		var tip := d * 1.18 + Vector3(0.0, 0.26, 0.0)
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(v1)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(v2)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(v1)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(tip)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(v2)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, sm)
	return mesh


static func build_boulder_mesh(rock_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	var mat: Material = rock_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_material(Color(1.38, 1.40, 1.36) if use_instance_colors else Color(1.28, 1.30, 1.26), "ds_mossy_cliff", 0.36)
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
		mat = PsxTexturePalette.make_psx_material(Color(1.32, 1.36, 1.34), "ds_cliff_strata", 0.28)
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for poly_var in river_polylines:
		var poly: Array = poly_var
		if poly.size() < 2:
			continue
		var pts: Array[Vector2] = []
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
			tangent = Vector2(1.0, 0.0) if tangent.length_squared() < 0.0001 else tangent.normalized()
			var perp := Vector2(-tangent.y, tangent.x)
			var t_prog := float(i) / float(maxi(1, pts.size() - 1))
			var w := half_width * lerpf(0.72, 1.42, t_prog)

			var p_l := p - perp * w
			var p_r := p + perp * w
			var hc: float = float(height_fn.call(p.x, p.y))
			var hl: float = float(height_fn.call(p_l.x, p_l.y))
			var hr: float = float(height_fn.call(p_r.x, p_r.y))
			var wy := maxf(sea_level_y + 0.06, minf(hc + water_surface_lift, minf(hl, hr) + 0.65))
			left_ring.append(Vector3(p_l.x, wy, p_l.y))
			right_ring.append(Vector3(p_r.x, wy, p_r.y))
			v_coords.append(accum_len * 0.12)

		for i in range(pts.size() - 1):
			var l0 := left_ring[i]; var r0 := right_ring[i]
			var l1 := left_ring[i + 1]; var r1 := right_ring[i + 1]
			var v0 := v_coords[i]; var v1 := v_coords[i + 1]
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
	node_name: String,
	vis_begin: float = 0.0,
	vis_end: float = 0.0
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
	if vis_end > 0.0:
		mmi.visibility_range_begin = vis_begin
		mmi.visibility_range_end = vis_end
	parent.add_child(mmi)
	return mmi


# ---------------------------------------------------------------------------
# GEOMETRY PRIMITIVE HELPERS
# ---------------------------------------------------------------------------

static func _append_cone_frustum(st: SurfaceTool, y_bot: float, y_top: float, r_bot: float, r_top: float, segs: int, offset: Vector3 = Vector3.ZERO) -> void:
	var ring_b: Array[Vector3] = []
	var ring_t: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var ca := cos(ang); var sa := sin(ang)
		ring_b.append(offset + Vector3(ca * r_bot, y_bot, sa * r_bot))
		ring_t.append(offset + Vector3(ca * r_top, y_top, sa * r_top))
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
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


static func _append_limb(st: SurfaceTool, a: Vector3, b: Vector3, r_a: float, r_b: float, segs: int = 5) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.01:
		return
	var up := axis / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var dir := right * cos(ang) + fwd * sin(ang)
		ring_a.append(a + dir * r_a)
		ring_b.append(b + dir * r_b)
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_a[s])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ring_a[ns])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_b[ns])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_a[s])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_b[ns])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ring_b[s])


static func _append_faceted_dome(st: SurfaceTool, center: Vector3, radii: Vector3, segs: int = 6) -> void:
	# Low-poly PSX rounded leafy canopy lobe (bottom ring -> mid ring -> top cap)
	var bot_c := center + Vector3(0.0, -radii.y * 0.72, 0.0)
	var top_c := center + Vector3(0.0, radii.y, 0.0)
	var ring_low: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var ca := cos(ang); var sa := sin(ang)
		ring_low.append(center + Vector3(ca * radii.x * 0.95, -radii.y * 0.22, sa * radii.z * 0.95))
		ring_hi.append(center + Vector3(ca * radii.x * 0.68, radii.y * 0.56, sa * radii.z * 0.68))
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
		# Underside fan
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bot_c)
		st.set_uv(Vector2(u1, 0.3)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		# Mid band
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.3)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u1, 0.8)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.8)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.8)); st.add_vertex(ring_hi[s])
		# Top crown cap
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top_c)
		st.set_uv(Vector2(u0, 0.8)); st.add_vertex(ring_hi[s])
		st.set_uv(Vector2(u1, 0.8)); st.add_vertex(ring_hi[ns])
