extends Node3D
class_name PsxBloodBurst

# Retro PS1/PSX-style blood particle burst:
#   - Nearest-neighbor 8x8 pixel-art crimson spray billboards (no smooth blur/bloom)
#   - Chunky low-poly spinning blood droplet cubes
#   - Temporary nearest-neighbor 16x16 pixel floor blood splat quad underneath the impact
# Deterministic lifetime cleanup at 30 TPS.

static var _cached_spray_tex: ImageTexture = null
static var _cached_splat_tex: ImageTexture = null

var _life_ticks: int = 0
var _max_life_ticks: int = 195 # 6.5s total (particles finish in ~0.5s, floor splat fades smoothly)
var _splat_mesh: MeshInstance3D = null
var _splat_mat: StandardMaterial3D = null


static func spawn_at(parent: Node, world_pos: Vector3, hit_dir: Vector3, intensity: float = 1.0) -> PsxBloodBurst:
	if parent == null:
		return null
	var vfx := PsxBloodBurst.new()
	parent.add_child(vfx)
	vfx.global_position = world_pos
	vfx._build_burst(hit_dir, clampf(intensity, 0.55, 2.0))
	return vfx


func _build_burst(hit_dir: Vector3, intensity: float) -> void:
	var spray_dir := Vector3(hit_dir.x, 0.35, hit_dir.z)
	if spray_dir.length_squared() < 0.001:
		spray_dir = Vector3(0.0, 0.45, 1.0)
	spray_dir = spray_dir.normalized()

	var spray_tex := _get_spray_texture()

	# Layer 1: Chunky PSX nearest-neighbor pixelated crimson spray quads
	var spray := CPUParticles3D.new()
	spray.name = "PsxPixelSpray"
	spray.one_shot = true
	spray.explosiveness = 0.92
	spray.amount = int(roundf(14.0 * intensity))
	spray.lifetime = 0.44
	spray.randomness = 0.35
	spray.direction = spray_dir
	spray.spread = 46.0
	spray.initial_velocity_min = 2.4 * intensity
	spray.initial_velocity_max = 5.4 * intensity
	spray.gravity = Vector3(0.0, -14.5, 0.0)
	spray.damping_min = 1.6
	spray.damping_max = 3.2
	spray.scale_amount_min = 0.75
	spray.scale_amount_max = 1.45

	var grad := Gradient.new()
	grad.set_color(0, Color(0.92, 0.08, 0.09, 1.0))
	grad.add_point(0.45, Color(0.62, 0.04, 0.05, 1.0))
	grad.set_color(1, Color(0.24, 0.02, 0.03, 0.0))
	spray.color_ramp = grad

	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_texture = spray_tex
	qmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	qmat.alpha_scissor_threshold = 0.35
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qmat.vertex_color_use_as_albedo = true
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = qmat
	spray.mesh = qm
	add_child(spray)
	spray.emitting = true

	# Layer 2: Low-poly tumbling dark-crimson droplet chunks (iconic PS1 blocky impact feel)
	var chunks := CPUParticles3D.new()
	chunks.name = "PsxBloodChunks"
	chunks.one_shot = true
	chunks.explosiveness = 0.94
	chunks.amount = int(roundf(8.0 * intensity))
	chunks.lifetime = 0.52
	chunks.direction = (spray_dir + Vector3(0.0, 0.35, 0.0)).normalized()
	chunks.spread = 58.0
	chunks.initial_velocity_min = 1.9 * intensity
	chunks.initial_velocity_max = 4.4 * intensity
	chunks.gravity = Vector3(0.0, -16.0, 0.0)
	chunks.angular_velocity_min = -320.0
	chunks.angular_velocity_max = 320.0
	chunks.scale_amount_min = 0.65
	chunks.scale_amount_max = 1.35

	var bm := BoxMesh.new()
	bm.size = Vector3(0.036, 0.036, 0.036)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.58, 0.04, 0.05)
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = bmat
	chunks.mesh = bm
	add_child(chunks)
	chunks.emitting = true

	# Layer 3: Ground pixel blood splatter quad underneath impact
	_spawn_floor_splat(spray_dir, intensity)


func _spawn_floor_splat(spray_dir: Vector3, intensity: float) -> void:
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	if space == null:
		return
	var offset_xz := Vector3(spray_dir.x, 0.0, spray_dir.z) * (0.28 + randf() * 0.25)
	var from_p := global_position + offset_xz + Vector3(0.0, 0.45, 0.0)
	var to_p := global_position + offset_xz + Vector3(0.0, -2.2, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var n: Vector3 = hit["normal"]
	if n.y < 0.75:
		return

	var hit_p: Vector3 = hit["position"]
	var splat := MeshInstance3D.new()
	splat.name = "PsxFloorSplat"
	var quad := QuadMesh.new()
	var sz := lerpf(0.36, 0.64, clampf((intensity - 0.5) / 1.2, 0.0, 1.0)) * randf_range(0.85, 1.18)
	quad.size = Vector2(sz, sz)
	splat.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_splat_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.03, 0.04, 0.88)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	splat.material_override = mat
	splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splat)
	splat.global_position = hit_p + Vector3(0.0, 0.016, 0.0)
	splat.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
	_splat_mesh = splat
	_splat_mat = mat


func _physics_process(_delta: float) -> void:
	_life_ticks += 1
	if _splat_mat != null and _life_ticks > 135:
		var fade_t := clampf(float(_life_ticks - 135) / float(maxi(1, _max_life_ticks - 135)), 0.0, 1.0)
		_splat_mat.albedo_color.a = lerpf(0.88, 0.0, fade_t)
	if _life_ticks >= _max_life_ticks:
		queue_free()


static func _get_spray_texture() -> ImageTexture:
	if _cached_spray_tex != null:
		return _cached_spray_tex
	# Crisp 8x8 PSX pixel blood cluster mask
	var pattern := [
		"........",
		"..XX....",
		".XXXX...",
		".XXXXX..",
		"..XXXX..",
		"...XX.X.",
		"....X...",
		"........",
	]
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		var row: String = pattern[y]
		for x in range(8):
			if row[x] == "X":
				var shade := 1.0 if ((x + y) % 3 != 0) else 0.72
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_spray_tex = ImageTexture.create_from_image(img)
	return _cached_spray_tex


static func _get_splat_texture() -> ImageTexture:
	if _cached_splat_tex != null:
		return _cached_splat_tex
	# Jagged 16x16 retro PSX blood pool splatter
	var pattern := [
		"................",
		"......XX........",
		".....XXXX...X...",
		"...XXXXXXXX.....",
		"..XXXXXXXXXX....",
		".XXXXXXXXXXXX...",
		"..XXXXXXXXXXX.X.",
		"..XXXXXXXXXXXX..",
		"...XXXXXXXXXXX..",
		"....XXXXXXXXXX..",
		"..X..XXXXXXXX...",
		"......XXXXXX....",
		".......XXXX..X..",
		"....X...XX......",
		"................",
		"................",
	]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		var row: String = pattern[y]
		for x in range(16):
			if row[x] == "X":
				var shade := 1.0 if ((x * 3 + y * 5) % 4 != 0) else 0.65
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_splat_tex = ImageTexture.create_from_image(img)
	return _cached_splat_tex
