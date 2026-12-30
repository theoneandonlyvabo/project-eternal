@tool
extends Object
class_name ModularNatureKit

# Reusable PS1/N64 low-poly nature asset library modeled on open-world best practices:
#   - 4 Distinct Tree Archetypes: Tall Coastal Pine, Broadleaf Valley Oak, Pale Wind Birch, Ancient Giant Hero Tree
#   - 3-Tier Tree LOD Meshes: Full 3D (LOD0), Low-Poly Silhouette (LOD1), Single-Texture 2D Crossed Billboard (LOD2)
#   - Understory & Sightlines: Bushes, Ferns, Angular Coastal Boulders, Standing Rock Crowns, Sea Spires, Shallow Rivers

static var _cached_billboard_tex: ImageTexture = null
static var _doom_billboard_shader: Shader = null
static var _doom_sprite_tex_cache: Dictionary = {}
static var _doom_mesh_cache: Dictionary = {}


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
	# Deku-Tree / Legend 64 angular star-shaped foliage clusters (crisp jagged silhouettes instead of round spheres!)
	_append_star_canopy_cluster(st, Vector3(0.0, 5.9, 0.0), Vector3(2.65, 1.95, 2.55), 6, 31)
	_append_star_canopy_cluster(st, Vector3(1.65, 5.0, 0.65), Vector3(2.00, 1.48, 1.90), 5, 47)
	_append_star_canopy_cluster(st, Vector3(-1.55, 5.1, 0.80), Vector3(1.92, 1.52, 1.95), 5, 63)
	_append_star_canopy_cluster(st, Vector3(0.15, 5.2, -1.55), Vector3(1.96, 1.44, 1.86), 5, 79)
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
	# Airy star-shaped forest-edge foliage clusters
	_append_star_canopy_cluster(st, Vector3(0.20, 6.2, -0.10), Vector3(1.75, 1.72, 1.68), 5, 97)
	_append_star_canopy_cluster(st, Vector3(-0.75, 5.0, 0.45), Vector3(1.40, 1.22, 1.35), 5, 113)
	_append_star_canopy_cluster(st, Vector3(0.85, 5.4, -0.40), Vector3(1.36, 1.18, 1.40), 5, 131)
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
	return build_doom_billboard_mesh("oak", 2.75, 8.6, -0.20)


static func build_doom_billboard_mesh(sprite_kind: String, half_width: float, height: float, y_offset: float = -0.15) -> ArrayMesh:
	# Authentic DOOM-style Y-axis cylindrical 2D foliage billboard (ONLY 2 triangles per instance!).
	# Species-accurate PSX Nearest pixel cutout sprites so distant pines, oaks, dead trees, bushes,
	# and ferns read unmistakably as classic 2D sprites before vanishing into depth fog.
	var cache_key := "%s_%.2f_%.2f_%.2f" % [sprite_kind, half_width, height, y_offset]
	if _doom_mesh_cache.has(cache_key):
		return _doom_mesh_cache[cache_key] as ArrayMesh

	if _doom_billboard_shader == null:
		_doom_billboard_shader = load("res://assets/shaders/psx_doom_billboard.gdshader") as Shader

	var tex := _get_doom_sprite_texture(sprite_kind)
	var mat: Material
	if _doom_billboard_shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = _doom_billboard_shader
		sm.set_shader_parameter("sprite_texture", tex)
		sm.set_shader_parameter("alpha_scissor", 0.45)
		sm.set_shader_parameter("tint_color", Color(1.36, 1.36, 1.36, 1.0))
		mat = sm
	else:
		var fb := StandardMaterial3D.new()
		fb.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		fb.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		fb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fb.alpha_scissor_threshold = 0.45
		fb.cull_mode = BaseMaterial3D.CULL_DISABLED
		fb.vertex_color_use_as_albedo = true
		fb.albedo_texture = tex
		fb.roughness = 1.0
		mat = fb

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Upward-biased sunlit crown normal so 2D sprites stay evenly lit from all 360° camera angles (no black cutouts into sun!)
	var nrm := Vector3(0.0, 0.88, 0.475)
	st.set_normal(nrm)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(-half_width, y_offset, 0.0))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(half_width, y_offset, 0.0))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(half_width, height, 0.0))
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(-half_width, y_offset, 0.0))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(half_width, height, 0.0))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-half_width, height, 0.0))

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	_doom_mesh_cache[cache_key] = mesh
	return mesh


static func _get_doom_sprite_texture(sprite_kind: String) -> ImageTexture:
	if _doom_sprite_tex_cache.has(sprite_kind):
		return _doom_sprite_tex_cache[sprite_kind] as ImageTexture
	var tex: ImageTexture
	match sprite_kind:
		"pine":
			tex = _generate_pine_billboard_texture()
		"dead":
			tex = _generate_dead_tree_billboard_texture()
		"bush":
			tex = _generate_bush_billboard_texture()
		"fern":
			tex = _generate_fern_billboard_texture()
		_:
			tex = _generate_tree_billboard_texture()
	_doom_sprite_tex_cache[sprite_kind] = tex
	return tex


static func _generate_tree_billboard_texture() -> ImageTexture:
	# Broadleaf Oak / Birch 2D PSX cutout sprite (32x48 Nearest, crisp multi-lobe crown + dark gnarled trunk)
	var w := 32
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4049
	var lobes := [
		Vector3(0.0, 0.24, 0.54),
		Vector3(-0.36, 0.44, 0.46),
		Vector3(0.38, 0.46, 0.44),
		Vector3(-0.18, 0.58, 0.42),
		Vector3(0.22, 0.59, 0.40),
		Vector3(0.02, 0.40, 0.56),
	]
	for y in range(h):
		var yn := float(y) / float(h - 1)
		for x in range(w):
			var xn := (float(x) / float(w - 1)) * 2.0 - 1.0
			# Check canopy lobes first (so canopy overlaps upper trunk cleanly)
			var in_canopy := false
			var shade := 0.0
			for lb: Vector3 in lobes:
				var dx := (xn - lb.x) / lb.z
				var dy := ((yn - lb.y) * 1.48) / lb.z
				var d := sqrt(dx * dx + dy * dy) + rng.randf_range(-0.12, 0.12)
				if d < 1.0:
					in_canopy = true
					var local_l := clampf(1.04 - dy * 0.26 - dx * 0.14 - (yn - 0.18) * 0.36, 0.42, 1.15)
					shade = maxf(shade, local_l)
			if in_canopy:
				var q: float = floorf(shade * 7.0) / 7.0
				img.set_pixel(x, y, Color(q, q, q, 1.0))
				continue
			# Flared sturdy dark trunk along lower 36%
			if yn > 0.62:
				var t_bot := clampf((yn - 0.62) / 0.38, 0.0, 1.0)
				var half_t := lerpf(0.11, 0.22, t_bot * t_bot)
				if absf(xn) <= half_t:
					var tsh := clampf(0.42 + (half_t - absf(xn)) * 1.6 - t_bot * 0.10, 0.26, 0.66)
					img.set_pixel(x, y, Color(tsh * 0.78, tsh * 0.64, tsh * 0.50, 0.72))
	return ImageTexture.create_from_image(img)


static func _generate_pine_billboard_texture() -> ImageTexture:
	# Multi-tiered Conical Coastal Pine 2D PSX sprite (32x48 Nearest, 4 serrated evergreen tiers + trunk)
	var w := 32
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4117
	for y in range(h):
		var yn := float(y) / float(h - 1)
		for x in range(w):
			var xn := (float(x) / float(w - 1)) * 2.0 - 1.0
			if yn >= 0.04 and yn <= 0.82:
				var t := (yn - 0.04) / 0.78
				# 4 crisp sawtooth bough tiers widening toward bottom
				var tier_phase := fposmod(t * 4.0, 1.0)
				var base_cone := lerpf(0.08, 0.86, pow(t, 0.92))
				var tier_flare := lerpf(0.54, 1.08, tier_phase)
				var r := base_cone * tier_flare + rng.randf_range(-0.07, 0.07)
				if absf(xn) <= r:
					var lit := clampf(1.06 - tier_phase * 0.30 - t * 0.22 - xn * 0.16 + rng.randf_range(-0.06, 0.06), 0.38, 1.12)
					var q: float = floorf(lit * 7.0) / 7.0
					img.set_pixel(x, y, Color(q, q, q, 1.0))
					continue
			if yn > 0.76 and absf(xn) <= lerpf(0.11, 0.17, (yn - 0.76) / 0.24):
				var sh := 0.44 - absf(xn) * 0.9
				img.set_pixel(x, y, Color(sh * 0.80, sh * 0.64, sh * 0.48, 0.72))
	return ImageTexture.create_from_image(img)


static func _generate_dead_tree_billboard_texture() -> ImageTexture:
	# Storm-blasted leafless skeletal tree 2D PSX sprite (32x48 Nearest)
	var w := 32
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var segs := [
		[Vector2(16, 47), Vector2(15, 28), 2.3, 1.4],
		[Vector2(15, 28), Vector2(17, 10), 1.4, 0.6],
		[Vector2(15, 30), Vector2(6, 18),  1.2, 0.5],
		[Vector2(9, 22),  Vector2(4, 12),  0.8, 0.4],
		[Vector2(16, 26), Vector2(26, 16), 1.2, 0.5],
		[Vector2(22, 20), Vector2(27, 9),  0.8, 0.4],
		[Vector2(16, 18), Vector2(9, 6),   0.9, 0.4],
		[Vector2(17, 14), Vector2(23, 5),  0.8, 0.4],
	]
	for y in range(h):
		for x in range(w):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var hit := false
			var shade := 0.55
			for s in segs:
				var a: Vector2 = s[0]; var b: Vector2 = s[1]
				var ra: float = float(s[2]); var rb: float = float(s[3])
				var ab := b - a
				var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				var r := lerpf(ra, rb, t)
				if d <= r:
					hit = true
					shade = maxf(shade, clampf(0.95 - (d / maxf(0.1, r)) * 0.35 - (float(y) / float(h)) * 0.25, 0.42, 1.0))
			if hit:
				var q: float = floorf(shade * 6.0) / 6.0
				img.set_pixel(x, y, Color(q, q * 0.92, q * 0.84, 1.0))
	return ImageTexture.create_from_image(img)


static func _generate_bush_billboard_texture() -> ImageTexture:
	# Chunky irregular multi-lobe low-poly bush 2D PSX sprite (32x24 Nearest)
	var w := 32
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4231
	var lobes := [
		Vector3(0.0, 0.46, 0.56),
		Vector3(-0.44, 0.62, 0.46),
		Vector3(0.46, 0.60, 0.46),
		Vector3(-0.20, 0.34, 0.42),
		Vector3(0.24, 0.36, 0.40),
	]
	for y in range(h):
		var yn := float(y) / float(h - 1)
		for x in range(w):
			var xn := (float(x) / float(w - 1)) * 2.0 - 1.0
			var hit := false
			var shade := 0.0
			for lb: Vector3 in lobes:
				var dx := (xn - lb.x) / lb.z
				var dy := ((yn - lb.y) * 1.25) / lb.z
				var d := sqrt(dx * dx + dy * dy) + rng.randf_range(-0.14, 0.14)
				if d < 1.0 and yn < 0.96:
					hit = true
					var lit := clampf(1.08 - yn * 0.48 - xn * 0.14, 0.40, 1.12)
					shade = maxf(shade, lit)
			if hit:
				var q: float = floorf(shade * 6.0) / 6.0
				img.set_pixel(x, y, Color(q, q, q, 1.0))
	return ImageTexture.create_from_image(img)


static func _generate_fern_billboard_texture() -> ImageTexture:
	# Radiating arching woodland fern 2D PSX sprite (32x20 Nearest)
	var w := 32
	var h := 20
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fronds := [
		[Vector2(16, 19), Vector2(4, 11),  2.4],
		[Vector2(16, 19), Vector2(9, 4),   2.3],
		[Vector2(16, 19), Vector2(16, 2),  2.3],
		[Vector2(16, 19), Vector2(23, 4),  2.3],
		[Vector2(16, 19), Vector2(28, 11), 2.4],
	]
	for y in range(h):
		for x in range(w):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var hit := false
			var shade := 0.0
			for fr in fronds:
				var a: Vector2 = fr[0]; var b: Vector2 = fr[1]; var bw: float = float(fr[2])
				var ab := b - a
				var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
				# Arch slightly upward mid-frond and taper to pointed tip
				var arch := Vector2(0.0, -sin(t * PI) * 2.2)
				var spine := a + ab * t + arch
				var half_w := bw * sin(pow(t, 0.72) * PI) * (0.75 + 0.25 * sin(t * 18.0))
				if p.distance_to(spine) <= maxf(0.65, half_w):
					hit = true
					shade = maxf(shade, clampf(0.62 + t * 0.46, 0.48, 1.12))
			if hit:
				var q: float = floorf(shade * 6.0) / 6.0
				img.set_pixel(x, y, Color(q, q, q, 1.0))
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

	# Massive buttress trunk + sweeping gnarled roots anchored deep underground (-2.8 = -7.5m scaled)
	# so Hero Trees NEVER expose hanging roots even on plateau ridge crests!
	_append_cone_frustum(st_bark, -2.8, 5.4, 1.32, 0.62, 7)
	for r_i in range(5):
		var ang := (float(r_i) / 5.0) * TAU + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_append_limb(st_bark, Vector3(0.0, 1.6, 0.0), dir * 2.5 + Vector3(0.0, -2.4, 0.0), 0.38, 0.18, 5)
		var limb_tip := dir * rng.randf_range(3.2, 4.4) + Vector3(0.0, rng.randf_range(6.6, 8.2), 0.0)
		_append_limb(st_bark, Vector3(0.0, 4.6, 0.0), limb_tip, 0.38, 0.15, 5)
		_append_star_canopy_cluster(st_leaf, limb_tip + Vector3(0.0, 0.6, 0.0), Vector3(3.1, 2.05, 3.0), 6, seed_val + r_i * 23)
	# Huge crowning central star-cluster canopy
	_append_star_canopy_cluster(st_leaf, Vector3(0.0, 9.2, 0.0), Vector3(4.1, 2.6, 3.9), 7, seed_val + 149)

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
	m_leaf.surface_set_material(0, PsxTexturePalette.make_psx_uv_material(Color(0.95, 0.78, 0.32), "leaves", Vector2(3.0, 2.5)))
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
	# Natural ring of dramatic angular slate monoliths sunk -14m deep into summit bedrock (NEVER floats!)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	parent.add_child(body)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pillar_count := 6
	for i in range(pillar_count):
		var ang := (float(i) / float(pillar_count)) * TAU + rng.randf_range(-0.22, 0.22)
		var r := radius * rng.randf_range(0.55, 0.88)
		var base := Vector3(cos(ang) * r, -14.0, sin(ang) * r)
		var top_h := rng.randf_range(5.5, 11.0)
		var r_bot := rng.randf_range(2.3, 3.4)
		var r_mid := r_bot * 0.84
		var r_top := rng.randf_range(1.25, 1.95)
		_append_planar_jagged_column(st, base, top_h + 14.0, r_bot, r_mid, r_top, 6, seed_val + i * 29, 0.26, 1.02)

	var mesh := st.commit()
	mesh.surface_set_material(0, PsxTexturePalette.make_psx_material(Color(0.68, 0.74, 0.73), "bedrock", 0.28, true))
	var mi := MeshInstance3D.new()
	mi.name = "RockCrownMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.name = "RockCrownCollision"
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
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
	_append_star_canopy_cluster(st, Vector3(0.0, 0.45, 0.0), Vector3(0.95, 0.62, 0.92), 5, 19)
	_append_star_canopy_cluster(st, Vector3(0.42, 0.42, 0.24), Vector3(0.68, 0.54, 0.66), 5, 53)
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
		var sm := PsxTexturePalette.make_psx_material(Color.WHITE if use_instance_colors else Color(0.84, 0.88, 0.90), "bedrock", 0.34)
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	# Chiseled angular PSX rock boulder (irregular flat cleavage facets instead of generic uniform sphere)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_craggy_rock_prism(st, Vector3.ZERO, Vector3(1.05, 0.72, 0.94), 6, 17)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_cliff_buttress_mesh(rock_mat: Material = null, use_instance_colors: bool = true) -> ArrayMesh:
	# Chunky 6-sided flat-topped stepped PS1 slate cliff ledge / strata block (NO sharp pyramids!).
	# World-space triplanar bedrock -> ZERO seams & exact terrain texel match at any scale!
	var mat: Material = rock_mat
	if mat == null:
		var sm := PsxTexturePalette.make_psx_material(Color.WHITE if use_instance_colors else Color(0.68, 0.74, 0.73), "bedrock", 0.28, true)
		sm.vertex_color_use_as_albedo = use_instance_colors
		mat = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_planar_jagged_column(st, Vector3(0.0, -0.85, 0.0), 1.55, 1.32, 1.18, 1.02, 6, 41, 0.58, 1.01)
	_append_planar_jagged_column(st, Vector3(0.72, -0.85, 0.24), 1.06, 0.98, 0.88, 0.76, 6, 83, 0.58, 1.01)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func build_megalith_boulder_mesh(mossy: bool = false, seed_val: int = 313, use_instance_colors: bool = true) -> ArrayMesh:
	# Monumental Limgrave geological bedrock boulder / stepped outcrop (scaled 4.5m..11m in world!).
	# Broad flat-beveled blocky multi-mass silhouette, deep -0.85 underground skirt, world-space triplanar
	# bedrock or single-surface PS1 organic moss-blend shader (zero hard Minecraft grass-top slabs!).
	var st_rock := SurfaceTool.new()
	st_rock.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Primary massive flat-topped boulder mass + 2 embedded stepped shoulder ledges (broad monumental scale!)
	PsxNaturePrimitives.append_rock_polyhedron(st_rock, null, Vector3(0.0, 0.0, 0.0), Vector3(1.48, 1.14, 1.24), 7, seed_val, 0.0, 0.08, true)
	PsxNaturePrimitives.append_rock_polyhedron(st_rock, null, Vector3(0.92, -0.06, 0.44), Vector3(0.90, 0.68, 0.82), 6, seed_val + 37, 0.0, 0.06, true)
	PsxNaturePrimitives.append_rock_polyhedron(st_rock, null, Vector3(-0.82, -0.08, -0.40), Vector3(0.80, 0.60, 0.74), 6, seed_val + 79, 0.0, 0.05, true)

	var mesh := ArrayMesh.new()
	var r_arr := st_rock.commit_to_arrays()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r_arr)
	if mossy:
		mesh.surface_set_material(0, PsxNaturePrimitives.get_mossy_rock_material(Color.WHITE, 0.44))
	else:
		var rock_mat := PsxTexturePalette.make_psx_material(Color.WHITE if use_instance_colors else Color(0.70, 0.76, 0.75), "bedrock", 0.28, true)
		rock_mat.vertex_color_use_as_albedo = use_instance_colors
		mesh.surface_set_material(0, rock_mat)
	return mesh


static func _append_planar_jagged_column(
	st: SurfaceTool,
	base_pos: Vector3,
	height: float,
	r_bot: float,
	r_mid: float,
	r_top: float,
	segs: int,
	seed_val: int,
	uv_density: float,
	top_apex_mult: float = 1.02
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean_x := rng.randf_range(-0.10, 0.10) * r_bot
	var lean_z := rng.randf_range(-0.10, 0.10) * r_bot
	var ring_0: Array[Vector3] = []
	var ring_1: Array[Vector3] = []
	var ring_2: Array[Vector3] = []
	var y1 := height * rng.randf_range(0.48, 0.58)
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU + rng.randf_range(-0.14, 0.14)
		var ca := cos(ang); var sa := sin(ang)
		var j0 := rng.randf_range(0.88, 1.14)
		var j1 := j0 * rng.randf_range(0.88, 1.10)
		var j2 := rng.randf_range(0.84, 1.12)
		ring_0.append(base_pos + Vector3(ca * r_bot * j0, 0.0, sa * r_bot * j0))
		ring_1.append(base_pos + Vector3(lean_x * 0.55 + ca * r_mid * j1, y1 + rng.randf_range(-0.04, 0.04) * height, lean_z * 0.55 + sa * r_mid * j1))
		ring_2.append(base_pos + Vector3(lean_x + ca * r_top * j2, height * rng.randf_range(0.96, 1.02), lean_z + sa * r_top * j2))
	var top_c := base_pos + Vector3(lean_x * 1.04, height * top_apex_mult, lean_z * 1.04)
	var bot_c := base_pos
	for s in range(segs):
		var ns := (s + 1) % segs
		var out_mid := ((ring_0[s] + ring_0[ns]) * 0.5 - base_pos).normalized()
		PsxNaturePrimitives.add_tri_planar(st, bot_c, ring_0[ns], ring_0[s], uv_density, Vector3.DOWN)
		PsxNaturePrimitives.add_quad_planar(st, ring_0[s], ring_0[ns], ring_1[ns], ring_1[s], uv_density, out_mid)
		PsxNaturePrimitives.add_quad_planar(st, ring_1[s], ring_1[ns], ring_2[ns], ring_2[s], uv_density, out_mid + Vector3.UP * 0.3)
		PsxNaturePrimitives.add_tri_planar(st, top_c, ring_2[s], ring_2[ns], uv_density, Vector3.UP)


static func build_coastal_sea_arch(
	parent: Node3D,
	pos: Vector3,
	yaw: float = 0.0,
	span_width: float = 44.0,
	arch_height: float = 30.0,
	seed_val: int = 123,
	node_name: String = "CoastalSeaArch"
) -> StaticBody3D:
	# Monumental jagged PSX coastal sea arch (twin gnarled rock piers + irregular stepped arch lintel +
	# grassy moss shoulder caps + tumbled base rubble — grounded deep below seabed so it never floats!).
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation.y = yaw
	parent.add_child(body)

	var st_rock := SurfaceTool.new()
	st_rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_moss := SurfaceTool.new()
	st_moss.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_span := span_width * 0.5
	var base_y := -18.0
	var pier_r_bot := clampf(span_width * 0.22, 6.5, 13.5)
	var pier_r_top := pier_r_bot * 0.56

	# 1. Twin chunky 5-sided angular PS1 sea-stack piers (bold faceted silhouette!)
	var left_h := arch_height * rng.randf_range(1.06, 1.24)
	var right_h := arch_height * rng.randf_range(0.92, 1.12)
	_append_jagged_column(st_rock, Vector3(-half_span, base_y, 0.0), left_h - base_y, pier_r_bot, pier_r_bot * 0.74, pier_r_top * 0.78, 5, seed_val + 11)
	_append_jagged_column(st_rock, Vector3(half_span, base_y, 0.0), right_h - base_y, pier_r_bot * 0.94, pier_r_bot * 0.70, pier_r_top * 0.80, 5, seed_val + 23)

	# Flanking blocky spurs & waterline boulders
	for side: float in [-1.0, 1.0]:
		var sx: float = side * half_span
		for k in range(2):
			var ang := rng.randf_range(0.0, TAU)
			var dist := pier_r_bot * rng.randf_range(0.55, 1.05)
			var spur_h := rng.randf_range(arch_height * 0.34, arch_height * 0.68)
			var spur_r := pier_r_bot * rng.randf_range(0.34, 0.54)
			_append_jagged_column(
				st_rock,
				Vector3(sx + cos(ang) * dist, base_y + 2.0, sin(ang) * dist),
				spur_h - base_y,
				spur_r,
				spur_r * 0.68,
				spur_r * 0.34,
				4,
				seed_val + int(side * 37.0) + k * 19
			)
		for b_i in range(2):
			var bang := rng.randf_range(0.0, TAU)
			var bdist := pier_r_bot * rng.randf_range(0.95, 1.50)
			var bsc := Vector3(rng.randf_range(2.8, 5.6), rng.randf_range(1.8, 3.6), rng.randf_range(2.6, 5.2))
			_append_craggy_rock_prism(
				st_rock,
				Vector3(sx + cos(bang) * bdist, rng.randf_range(-1.2, 1.8), sin(bang) * bdist),
				bsc,
				4,
				seed_val + b_i * 43 + int(side * 13.0)
			)

	# 2. Chunky 5-segment angular PS1 stone arch lintel bridging both piers
	var segs := 5
	var arch_pts: Array[Vector3] = []
	var arch_radii: Array[float] = []
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var x := lerpf(-half_span * 0.92, half_span * 0.92, t)
		var curve := sin(t * PI)
		var y := arch_height * (0.58 + 0.38 * pow(curve, 0.78)) + rng.randf_range(-1.1, 1.1) * curve
		var z := sin(t * PI * 2.0) * 1.4 + rng.randf_range(-0.8, 0.8) * curve
		arch_pts.append(Vector3(x, y, z))
		arch_radii.append(lerpf(pier_r_top * 0.95, pier_r_top * 0.58, curve) * rng.randf_range(0.90, 1.12))
	for i in range(segs):
		_append_limb(st_rock, arch_pts[i], arch_pts[i + 1], arch_radii[i], arch_radii[i + 1], 5)

	# 3. Mossy coastal turf caps crowning the twin sea-stack tops and arch keystone
	_append_faceted_dome(st_moss, Vector3(-half_span, left_h - 0.6, 0.0), Vector3(pier_r_top * 0.92, 2.2, pier_r_top * 0.88), 5)
	_append_faceted_dome(st_moss, Vector3(half_span, right_h - 0.6, 0.0), Vector3(pier_r_top * 0.88, 2.0, pier_r_top * 0.84), 5)
	_append_faceted_dome(st_moss, arch_pts[segs / 2] + Vector3(0.0, arch_radii[segs / 2] * 0.72, 0.0), Vector3(pier_r_top * 0.95, 1.6, pier_r_top * 0.78), 5)

	st_rock.generate_normals()
	var rock_mesh := st_rock.commit()
	rock_mesh.surface_set_material(0, PsxTexturePalette.make_psx_material(Color(0.66, 0.73, 0.72), "bedrock", 0.26, true))
	var mi_rock := MeshInstance3D.new()
	mi_rock.name = "SeaArchRockMesh"
	mi_rock.mesh = rock_mesh
	mi_rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_rock.visibility_range_end = 1750.0
	body.add_child(mi_rock)

	st_moss.generate_normals()
	var moss_mesh := st_moss.commit()
	moss_mesh.surface_set_material(0, PsxTexturePalette.make_psx_material(Color(0.78, 0.84, 0.48), "grass", 0.30, true))
	var mi_moss := MeshInstance3D.new()
	mi_moss.name = "SeaArchMossCap"
	mi_moss.mesh = moss_mesh
	mi_moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_moss.visibility_range_end = 1350.0
	body.add_child(mi_moss)

	# Simple lightweight collision for both piers
	for side_i in range(2):
		var sx := -half_span if side_i == 0 else half_span
		var ph := left_h if side_i == 0 else right_h
		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = pier_r_bot * 0.75
		cyl.height = ph - base_y
		col.shape = cyl
		col.position = Vector3(sx, (ph + base_y) * 0.5, 0.0)
		body.add_child(col)

	return body


static func build_sea_spire_mesh(rock_mat: Material = null) -> ArrayMesh:
	var mat: Material = rock_mat
	if mat == null:
		mat = PsxTexturePalette.make_psx_material(Color(0.64, 0.72, 0.71), "bedrock", 0.22, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_planar_jagged_column(st, Vector3(0.0, -0.35, 0.0), 1.25, 1.00, 0.82, 0.58, 6, 71, 2.2, 1.01)
	_append_planar_jagged_column(st, Vector3(0.55, -0.35, 0.24), 0.88, 0.70, 0.56, 0.44, 5, 97, 2.2, 1.01)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _catmull_rom_2d(poly: Array, steps_per_seg: int = 3) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if poly.size() < 2:
		for p in poly:
			out.append(p)
		return out
	var ext: Array[Vector2] = []
	ext.append(poly[0])
	for p in poly:
		ext.append(p)
	ext.append(poly[poly.size() - 1])
	for i in range(1, ext.size() - 2):
		var p0: Vector2 = ext[i - 1]
		var p1: Vector2 = ext[i]
		var p2: Vector2 = ext[i + 1]
		var p3: Vector2 = ext[i + 2]
		for s in range(steps_per_seg):
			var t := float(s) / float(steps_per_seg)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	out.append(poly[poly.size() - 1])
	return out


static func build_shallow_rivers_node(
	parent: Node3D,
	river_polylines: Array,
	height_fn: Callable,
	half_width: float = 9.5,
	water_surface_lift: float = 1.05,
	sea_level_y: float = 0.0,
	node_name: String = "ShallowMountainRivers",
	land_fn: Callable = Callable()
) -> MeshInstance3D:
	# Builds 8m-faceted-terrain-hugging PS1 mountain rivers:
	#   1. Dense 4.5m sampling hugs the exact 8m faceted triangles cleanly (zero buried terrain wedges!).
	#   2. Water height stays strictly [0.24m..1.55m] above actual riverbed triangles (zero high-floating bridges!).
	#   3. Rivers terminate cleanly at the dry shoreline mouth, tucking smoothly beneath sea_level_y
	#      so NO bright cyan rectangle ever protrudes out into the open dark ocean!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for poly_var in river_polylines:
		var poly: Array = poly_var
		if poly.size() < 2:
			continue
		var smooth_poly := _catmull_rom_2d(poly, 2)
		var raw_pts: Array[Vector2] = []
		for i in range(smooth_poly.size() - 1):
			var a: Vector2 = smooth_poly[i]
			var b: Vector2 = smooth_poly[i + 1]
			var steps := maxi(1, int(ceilf(a.distance_to(b) / 4.5)))
			for s in range(steps):
				raw_pts.append(a.lerp(b, float(s) / float(steps)))
		raw_pts.append(smooth_poly[smooth_poly.size() - 1])

		# Orient strictly downhill (headwaters -> mouth)
		var h_first: float = float(height_fn.call(raw_pts[0].x, raw_pts[0].y))
		var h_last: float = float(height_fn.call(raw_pts[raw_pts.size() - 1].x, raw_pts[raw_pts.size() - 1].y))
		if h_last > h_first:
			raw_pts.reverse()

		# Trim trailing ocean/fjord points beyond the dry shoreline so rivers NEVER float over open ocean!
		var pts: Array[Vector2] = []
		for i in range(raw_pts.size()):
			var p: Vector2 = raw_pts[i]
			var hp: float = float(height_fn.call(p.x, p.y))
			var lp: float = 1.0 if not land_fn.is_valid() else float(land_fn.call(p.x, p.y))
			if pts.is_empty():
				if hp < sea_level_y + 0.15 or lp < 0.60:
					continue
				pts.append(p)
			else:
				if hp < sea_level_y - 0.10 or lp < 0.55:
					# Add ONE clean shoreline-mouth anchor right where water meets sea, then stop!
					pts.append(p)
					break
				pts.append(p)
		if pts.size() < 2:
			continue

		var n_pts := pts.size()
		var perps: Array[Vector2] = []
		var wy_arr: PackedFloat32Array = PackedFloat32Array()
		var hc_arr: PackedFloat32Array = PackedFloat32Array()
		var floor_arr: PackedFloat32Array = PackedFloat32Array()
		wy_arr.resize(n_pts)
		hc_arr.resize(n_pts)
		floor_arr.resize(n_pts)

		for i in range(n_pts):
			var p: Vector2 = pts[i]
			var p_prev: Vector2 = pts[maxi(0, i - 1)]
			var p_next: Vector2 = pts[mini(n_pts - 1, i + 1)]
			var tangent := p_next - p_prev
			tangent = Vector2(1.0, 0.0) if tangent.length_squared() < 0.0001 else tangent.normalized()
			var perp := Vector2(-tangent.y, tangent.x)
			perps.append(perp)

			var hc: float = float(height_fn.call(p.x, p.y))
			var hl_in: float = float(height_fn.call(p.x - perp.x * 2.8, p.y - perp.y * 2.8))
			var hr_in: float = float(height_fn.call(p.x + perp.x * 2.8, p.y + perp.y * 2.8))
			var h_floor := maxf(hc, maxf(hl_in, hr_in) - 0.15)
			hc_arr[i] = hc
			floor_arr[i] = h_floor

			var hl_mid: float = float(height_fn.call(p.x - perp.x * 9.5, p.y - perp.y * 9.5))
			var hr_mid: float = float(height_fn.call(p.x + perp.x * 9.5, p.y + perp.y * 9.5))
			var hl_out: float = float(height_fn.call(p.x - perp.x * 15.0, p.y - perp.y * 15.0))
			var hr_out: float = float(height_fn.call(p.x + perp.x * 15.0, p.y + perp.y * 15.0))
			var lower_bank := minf(maxf(hl_mid, hl_out), maxf(hr_mid, hr_out))

			var lp: float = 1.0 if not land_fn.is_valid() else float(land_fn.call(p.x, p.y))
			if hc < sea_level_y - 0.10 or lp < 0.55:
				# Shoreline mouth: tuck smoothly slightly under sea_level_y for seamless ocean merge!
				wy_arr[i] = sea_level_y - 0.04
			else:
				var desired_y := hc + water_surface_lift
				var contained_y := minf(desired_y, lower_bank - 0.30)
				# Stay cleanly above the actual 8m faceted riverbed AND never float >1.45m above bed!
				var min_clear := maxf(hc + 0.34, h_floor + 0.24)
				var max_clear := hc + 1.45
				wy_arr[i] = maxf(sea_level_y + 0.06, clampf(maxf(min_clear, contained_y), min_clear, maxf(min_clear, max_clear)))

		# Gentle smoothing WITHOUT ever letting water dip beneath terrain OR float >1.55m above terrain!
		for _sm in range(2):
			var nxt_w := wy_arr.duplicate()
			for i in range(1, n_pts - 1):
				var avg := (wy_arr[i - 1] + 2.0 * wy_arr[i] + wy_arr[i + 1]) * 0.25
				var lo := maxf(sea_level_y + 0.05, maxf(hc_arr[i] + 0.32, floor_arr[i] + 0.22))
				var hi := maxf(lo, hc_arr[i] + 1.50)
				nxt_w[i] = clampf(avg, lo, hi)
			wy_arr = nxt_w

		# STRICT MONOTONIC DOWNHILL HYDROLOGY PASS (Y_high -> Y_low, NEVER rises back uphill!):
		# First pull upstream segments up slightly if a downstream terrain bump protrudes, then
		# clamp every downstream vertex strictly <= its upstream neighbor so water ONLY flows downhill!
		for i in range(n_pts - 2, -1, -1):
			var mid_p := (pts[i] + pts[i + 1]) * 0.5
			var h_mid: float = float(height_fn.call(mid_p.x, mid_p.y))
			var wy_mid := (wy_arr[i] + wy_arr[i + 1]) * 0.5
			if h_mid > sea_level_y and wy_mid < h_mid + 0.22:
				var lift := (h_mid + 0.26) - wy_mid
				if wy_arr[i] > sea_level_y:
					wy_arr[i] += lift
			if wy_arr[i] < wy_arr[i + 1]:
				wy_arr[i] = wy_arr[i + 1]
		for i in range(1, n_pts):
			if wy_arr[i] > wy_arr[i - 1]:
				wy_arr[i] = wy_arr[i - 1]

		var left_ring: Array[Vector3] = []
		var right_ring: Array[Vector3] = []
		var v_coords: Array[float] = []
		var accum_len := 0.0

		for i in range(n_pts):
			var p: Vector2 = pts[i]
			if i > 0:
				accum_len += p.distance_to(pts[i - 1])
			var perp: Vector2 = perps[i]
			var t_prog := float(i) / float(maxi(1, n_pts - 1))
			var wy: float = wy_arr[i]
			var max_reach := half_width * lerpf(0.75, 1.05, t_prog)

			# Find exact left & right bank intersections and tuck 0.9m into the rising U-wall (zero spill!)
			var wl := 3.2
			var step_w := 1.2
			var d_l := 3.2
			while d_l <= max_reach:
				var probe := p - perp * d_l
				if float(height_fn.call(probe.x, probe.y)) >= wy + 0.22:
					wl = minf(max_reach, d_l + 0.85)
					break
				wl = d_l
				d_l += step_w

			var wr := 3.2
			var d_r := 3.2
			while d_r <= max_reach:
				var probe := p + perp * d_r
				if float(height_fn.call(probe.x, probe.y)) >= wy + 0.22:
					wr = minf(max_reach, d_r + 0.85)
					break
				wr = d_r
				d_r += step_w

			# Pinch outer width tightly near shoreline mouth so no rectangular water flaps stick out!
			if wy <= sea_level_y + 0.02:
				wl = minf(wl, 4.2)
				wr = minf(wr, 4.2)

			var p_l := p - perp * wl
			var p_r := p + perp * wr
			left_ring.append(Vector3(p_l.x, wy, p_l.y))
			right_ring.append(Vector3(p_r.x, wy, p_r.y))
			v_coords.append(accum_len * 0.12)

		for i in range(n_pts - 1):
			var l0 := left_ring[i]; var r0 := right_ring[i]
			var l1 := left_ring[i + 1]; var r1 := right_ring[i + 1]
			var v0 := v_coords[i]; var v1 := v_coords[i + 1]
			# Skip quads whose terrain midpoint is already deep ocean water
			var mid_p := (pts[i] + pts[i + 1]) * 0.5
			var h_m: float = float(height_fn.call(mid_p.x, mid_p.y))
			if h_m < sea_level_y - 0.45:
				continue
			# Guard per-triangle centroids so NO river triangle ever floats >2.1m above bed or gets buried!
			var c1 := (l0 + r0 + r1) / 3.0
			var c2 := (l0 + r1 + l1) / 3.0
			var t1_y: float = float(height_fn.call(c1.x, c1.z))
			var t2_y: float = float(height_fn.call(c2.x, c2.z))
			if (c1.y - t1_y) <= 2.15 and (c1.y - t1_y) >= -0.05:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
				st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)
				st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
			if (c2.y - t2_y) <= 2.15 and (c2.y - t2_y) >= -0.05:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
				st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
				st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)

	var mesh := st.commit()
	var water_mat := StandardMaterial3D.new()
	water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	water_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mat.albedo_color = Color(0.29, 0.41, 0.38, 0.82)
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
	# Wide cull margin prevents flat Z=0 cylindrical billboard quads from popping at frustum edges when rotated toward camera
	mmi.extra_cull_margin = 6.0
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


static func _append_craggy_rock_prism(st: SurfaceTool, center: Vector3, radii: Vector3, segs: int = 6, seed_val: int = 17) -> void:
	# Irregular faceted angular boulder/rock slab with chiseled cleavage planes (zero smooth-sphere look).
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var bot_c := center + Vector3(rng.randf_range(-0.12, 0.12) * radii.x, -radii.y * 0.78, rng.randf_range(-0.12, 0.12) * radii.z)
	var top_c := center + Vector3(rng.randf_range(-0.22, 0.22) * radii.x, radii.y * 0.96, rng.randf_range(-0.22, 0.22) * radii.z)
	var ring_low: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU + rng.randf_range(-0.22, 0.22)
		var r_lo := rng.randf_range(0.76, 1.18)
		var r_hi := r_lo * rng.randf_range(0.58, 0.86)
		var ca := cos(ang); var sa := sin(ang)
		ring_low.append(center + Vector3(ca * radii.x * r_lo, -radii.y * rng.randf_range(0.16, 0.36), sa * radii.z * r_lo))
		ring_hi.append(center + Vector3(ca * radii.x * r_hi, radii.y * rng.randf_range(0.38, 0.68), sa * radii.z * r_hi))
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
		# Underside fan
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bot_c)
		st.set_uv(Vector2(u1, 0.3)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		# Chiseled side face
		st.set_uv(Vector2(u0, 0.25)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.25)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u1, 0.80)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.25)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.80)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.80)); st.add_vertex(ring_hi[s])
		# Angular crown cap
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top_c)
		st.set_uv(Vector2(u0, 0.80)); st.add_vertex(ring_hi[s])
		st.set_uv(Vector2(u1, 0.80)); st.add_vertex(ring_hi[ns])


static func _append_jagged_column(
	st: SurfaceTool,
	base_pos: Vector3,
	height: float,
	r_bot: float,
	r_mid: float,
	r_top: float,
	segs: int = 6,
	seed_val: int = 41
) -> void:
	# Stepped 3-tier irregular jagged slate cliff pillar / buttress rib (base -> stepped mid ledge -> craggy top).
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean_x := rng.randf_range(-0.18, 0.18) * r_bot
	var lean_z := rng.randf_range(-0.18, 0.18) * r_bot
	var ring_0: Array[Vector3] = []
	var ring_1: Array[Vector3] = []
	var ring_2: Array[Vector3] = []
	var y1 := height * rng.randf_range(0.46, 0.62)
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU + rng.randf_range(-0.18, 0.18)
		var ca := cos(ang); var sa := sin(ang)
		var j0 := rng.randf_range(0.78, 1.22)
		var j1 := j0 * rng.randf_range(0.80, 1.15)
		var j2 := rng.randf_range(0.72, 1.24)
		ring_0.append(base_pos + Vector3(ca * r_bot * j0, 0.0, sa * r_bot * j0))
		ring_1.append(base_pos + Vector3(lean_x * 0.55 + ca * r_mid * j1, y1 + rng.randf_range(-0.08, 0.08) * height, lean_z * 0.55 + sa * r_mid * j1))
		ring_2.append(base_pos + Vector3(lean_x + ca * r_top * j2, height * rng.randf_range(0.90, 1.04), lean_z + sa * r_top * j2))
	var top_c := base_pos + Vector3(lean_x * 1.15, height * 1.08, lean_z * 1.15)
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
		# Lower sheer band
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_0[s])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ring_0[ns])
		st.set_uv(Vector2(u1, 0.55)); st.add_vertex(ring_1[ns])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_0[s])
		st.set_uv(Vector2(u1, 0.55)); st.add_vertex(ring_1[ns])
		st.set_uv(Vector2(u0, 0.55)); st.add_vertex(ring_1[s])
		# Upper stepped crag band
		st.set_uv(Vector2(u0, 0.55)); st.add_vertex(ring_1[s])
		st.set_uv(Vector2(u1, 0.55)); st.add_vertex(ring_1[ns])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_2[ns])
		st.set_uv(Vector2(u0, 0.55)); st.add_vertex(ring_1[s])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_2[ns])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ring_2[s])
		# Jagged crown peak
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top_c)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ring_2[s])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ring_2[ns])


static func _append_star_canopy_cluster(st: SurfaceTool, center: Vector3, radii: Vector3, star_points: int = 5, seed_val: int = 31) -> void:
	# N64/PS1 Deku-Tree / Legend 64 angular star-shaped foliage cluster:
	# Alternating outward leaf-frond tips and recessed inner clefts break spherical blobbiness cleanly!
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var verts_per_ring := star_points * 2
	var bot_c := center + Vector3(0.0, -radii.y * 0.58, 0.0)
	var top_c := center + Vector3(rng.randf_range(-0.10, 0.10) * radii.x, radii.y * 1.04, rng.randf_range(-0.10, 0.10) * radii.z)
	var ring_low: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	var phase := rng.randf_range(0.0, TAU)
	for s in range(verts_per_ring):
		var ang := phase + (float(s) / float(verts_per_ring)) * TAU
		var is_tip := (s % 2 == 0)
		var r_lo := rng.randf_range(1.06, 1.24) if is_tip else rng.randf_range(0.54, 0.68)
		var r_hi := rng.randf_range(0.68, 0.84) if is_tip else rng.randf_range(0.38, 0.50)
		var y_lo := (-0.30 if is_tip else -0.14) * radii.y
		var y_hi := (0.44 if is_tip else 0.58) * radii.y
		var ca := cos(ang); var sa := sin(ang)
		ring_low.append(center + Vector3(ca * radii.x * r_lo, y_lo, sa * radii.z * r_lo))
		# Twist upper star tier slightly so tips stagger organically
		var ang_hi := ang + (0.18 if is_tip else -0.06)
		ring_hi.append(center + Vector3(cos(ang_hi) * radii.x * r_hi, y_hi, sin(ang_hi) * radii.z * r_hi))
	for s in range(verts_per_ring):
		var ns := (s + 1) % verts_per_ring
		var u0 := float(s) / float(verts_per_ring); var u1 := float(s + 1) / float(verts_per_ring)
		# Shaded underside star fan
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bot_c)
		st.set_uv(Vector2(u1, 0.3)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		# Angular lower-to-upper frond skirt
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.3)); st.add_vertex(ring_low[ns])
		st.set_uv(Vector2(u1, 0.82)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.3)); st.add_vertex(ring_low[s])
		st.set_uv(Vector2(u1, 0.82)); st.add_vertex(ring_hi[ns])
		st.set_uv(Vector2(u0, 0.82)); st.add_vertex(ring_hi[s])
		# Pointed crown cap
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top_c)
		st.set_uv(Vector2(u0, 0.82)); st.add_vertex(ring_hi[s])
		st.set_uv(Vector2(u1, 0.82)); st.add_vertex(ring_hi[ns])


static func build_psx_lightning_bolt_texture() -> ImageTexture:
	# Crisp 32x64 jagged forked PSX emerald-white lightning bolt cutout for horizon lightning planes!
	var w := 32
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6464
	var cx := 16.0
	var branch_x := 16.0
	var branch_active := false
	for y in range(h):
		if y % 3 == 0:
			cx = clampf(cx + rng.randf_range(-2.6, 2.6), 6.0, 25.0)
		if y == 22:
			branch_active = true
			branch_x = cx
		if branch_active and y % 2 == 0:
			branch_x = clampf(branch_x + rng.randf_range(0.6, 2.4), 4.0, 29.0)
		var fade_y := 1.0 - smoothstep(0.78, 1.0, float(y) / float(h - 1))
		for x in range(w):
			var d := absf(float(x) - cx)
			var alpha := 0.0
			var core := 0.0
			if d <= 1.25:
				alpha = 1.0
				core = 1.0
			elif d <= 3.6:
				alpha = maxf(alpha, (1.0 - (d - 1.25) / 2.35) * 0.68)
			if branch_active and y < 50:
				var db := absf(float(x) - branch_x)
				if db <= 0.9:
					alpha = 1.0
					core = maxf(core, 0.88)
				elif db <= 2.4:
					alpha = maxf(alpha, (1.0 - (db - 0.9) / 1.5) * 0.55)
			alpha *= fade_y
			if alpha > 0.04:
				var col := Color(0.28, 1.0, 0.56).lerp(Color(0.95, 1.0, 0.96), core)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, alpha))
	return ImageTexture.create_from_image(img)
