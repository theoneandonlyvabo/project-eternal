extends RefCounted
class_name PsxBloodDecalPool

# Persistent ULTRAKILL-Style Floor & Wall PSX Blood Paint Ring-Buffer Pool
# Paints unshaded vivid crimson nearest-neighbor ALPHA_SCISSOR decals onto both
# floors (including ramps/stairs) AND vertical walls/pillars, capped cleanly at MAX_SPLATS
# per scene, and wiped silently on Soul Shrine rest or Death respawn.

const CONTAINER_NAME := "_PsxBloodDecalPool"
const MAX_SPLATS: int = 140

static var _cached_textures: Array[ImageTexture] = []
static var _ring_cursor: int = 0


static func _ensure_container(tree: SceneTree, fallback_parent: Node = null) -> Node3D:
	var host: Node = tree.current_scene if (tree != null and tree.current_scene != null) else fallback_parent
	if host == null:
		return null
	var existing := host.get_node_or_null(CONTAINER_NAME) as Node3D
	if existing != null and is_instance_valid(existing):
		return existing
	var cont := Node3D.new()
	cont.name = CONTAINER_NAME
	host.add_child(cont)
	return cont


static func spawn_surface_splat(
	tree: SceneTree,
	world_pos: Vector3,
	surface_normal: Vector3,
	size_m: float,
	is_wall: bool = false,
	fallback_parent: Node = null
) -> MeshInstance3D:
	var cont := _ensure_container(tree, fallback_parent)
	if cont == null:
		return null

	# Enforce strict FIFO ring-buffer cap so combat marathons never drop below 30 TPS!
	while cont.get_child_count() >= MAX_SPLATS:
		var oldest := cont.get_child(0)
		cont.remove_child(oldest)
		oldest.queue_free()

	var n := surface_normal.normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP

	var tex_list := _get_splat_textures()
	var tex := tex_list[randi() % tex_list.size()]
	var slot_bias := float(_ring_cursor % 16) * 0.00055
	_ring_cursor += 1

	var splat := MeshInstance3D.new()
	splat.name = "BloodWall_%d" % _ring_cursor if is_wall else "BloodFloor_%d" % _ring_cursor
	var quad := QuadMesh.new()
	# Slight vertical smear stretch on walls (blood dripping down!)
	var w := clampf(size_m, 0.36, 1.45)
	var h := w * (randf_range(1.12, 1.38) if is_wall else randf_range(0.92, 1.12))
	quad.size = Vector2(w, h)
	splat.mesh = quad

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Unshaded vivid ULTRAKILL crimson so blood pops sharply off shadowed stone/dirt/walls!
	var crimson_var := randf_range(0.0, 1.0)
	mat.albedo_color = Color(
		lerpf(0.76, 0.90, crimson_var),
		lerpf(0.02, 0.04, crimson_var),
		lerpf(0.03, 0.05, crimson_var),
		1.0
	)
	splat.material_override = mat
	splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Orthonormal basis with QuadMesh local +Z aligned cleanly to surface_normal!
	var ref_up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.92 else Vector3.FORWARD
	var right_x := ref_up.cross(n).normalized()
	var up_y := n.cross(right_x).normalized()
	var surf_basis := Basis(right_x, up_y, n)
	# Random spin on floors; gentle angle tilt on walls so drip direction stays mostly vertical
	var spin := randf_range(-0.42, 0.42) if is_wall else randf_range(0.0, TAU)
	surf_basis = surf_basis.rotated(n, spin)

	cont.add_child(splat)
	splat.global_transform = Transform3D(surf_basis, world_pos + n * (0.014 + slot_bias))
	return splat


static func clear_all(tree: SceneTree) -> void:
	if tree == null or tree.current_scene == null:
		return
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont != null and is_instance_valid(cont):
		for c in cont.get_children():
			cont.remove_child(c)
			c.queue_free()


static func get_active_splat_count(tree: SceneTree) -> int:
	if tree == null or tree.current_scene == null:
		return 0
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont == null or not is_instance_valid(cont):
		return 0
	return cont.get_child_count()


static func get_wall_splat_count(tree: SceneTree) -> int:
	if tree == null or tree.current_scene == null:
		return 0
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont == null or not is_instance_valid(cont):
		return 0
	var count := 0
	for c in cont.get_children():
		if c.name.begins_with("BloodWall_"):
			count += 1
	return count


static func _get_splat_textures() -> Array[ImageTexture]:
	if not _cached_textures.is_empty():
		return _cached_textures

	var patterns := [
		# Variant 0: Broad jagged splatter pool
		[
			".....X..........",
			"....XXXX...X....",
			"..XXXXXXXX......",
			".XXXXXXXXXXX..X.",
			".XXXXXXXXXXXX...",
			"XXXXXXXXXXXXXX..",
			".XXXXXXXXXXXXXX.",
			".XXXXXXXXXXXXX..",
			"..XXXXXXXXXXXX..",
			".X.XXXXXXXXXXX..",
			"....XXXXXXXXXX..",
			"..X..XXXXXXXX.X.",
			"......XXXXXX....",
			"....X..XXXX..X..",
			"........XX......",
			"..........X.....",
		],
		# Variant 1: Directional arterial spray streak + side drops
		[
			"......XX........",
			".....XXXX.......",
			"....XXXXXX..X...",
			"...XXXXXXXX.....",
			"..XXXXXXXXX.....",
			".XXXXXXXXXX..X..",
			"..XXXXXXXXXX....",
			"...XXXXXXXXXX...",
			"....XXXXXXXXX...",
			".....XXXXXXXX...",
			"...X..XXXXXXX...",
			".......XXXXXX...",
			".......XXXXX..X.",
			"........XXXX....",
			"........XX......",
			".........X......",
		],
		# Variant 2: Heavy forked burst blotch
		[
			"..X.......X.....",
			"..XX.....XXX....",
			"...XXX..XXXX....",
			"....XXXXXXXX..X.",
			"..XXXXXXXXXXX...",
			".XXXXXXXXXXXXX..",
			"XXXXXXXXXXXXXX..",
			"XXXXXXXXXXXXXXX.",
			".XXXXXXXXXXXXX..",
			"..XXXXXXXXXXX...",
			"...XXXXXXXXX.X..",
			"..XXXX..XXXX....",
			".XXX.....XXX....",
			".X........XX....",
			"...........X....",
			"................",
		],
		# Variant 3: Dripping wall-friendly heavy splash
		[
			".....XXXXX......",
			"...XXXXXXXXX....",
			"..XXXXXXXXXXX...",
			".XXXXXXXXXXXXX..",
			".XXXXXXXXXXXXX..",
			"..XXXXXXXXXXXX..",
			"..XXXXXXXXXXX...",
			"...XXXXXXXXX....",
			"....XXXXXXX.....",
			"....XX.XXXX.....",
			"....XX..XXX.....",
			"....X...XX......",
			"........XX......",
			"........XX......",
			"........X.......",
			"................",
		],
	]

	for p_idx in range(patterns.size()):
		var pat: Array = patterns[p_idx]
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in range(16):
			var row: String = pat[y]
			for x in range(16):
				if row[x] == "X":
					# Inner bright arterial core + crisp dark-crimson clot pixels (PSX 2-band shading!)
					var edge_check := (x == 0 or x == 15 or y == 0 or y == 15)
					var shade := 0.70 if (edge_check or ((x * 5 + y * 3 + p_idx) % 5 == 0)) else 1.0
					img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
				else:
					img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
		_cached_textures.append(ImageTexture.create_from_image(img))
	return _cached_textures
