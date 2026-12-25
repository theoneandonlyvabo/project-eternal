extends Node3D
class_name PsxBloodBurst

# Brutal, over-the-top retro PS1/PSX-style blood explosion VFX (30 TPS locked):
#   1. Violent high-velocity directional arterial spray jet (nearest-neighbor pixel quads)
#   2. Thick hanging crimson blood-mist impact cloud
#   3. Heavy shower of chunky low-poly tumbling gore droplets & stretched streaks
#   4. Brief crimson impact flash light & slash burst
#   5. 3..5 large overlapping 16x16 nearest-neighbor floor blood pools sprayed along hit trajectory
# Deterministic lifetime cleanup at 30 TPS.

static var _cached_spray_tex: ImageTexture = null
static var _cached_splat_tex: ImageTexture = null

var _life_ticks: int = 0
var _max_life_ticks: int = 270 # 9.0s total (brutal burst + drenched floor pools fading cleanly)
var _splat_mats: Array[StandardMaterial3D] = []
var _flash_light: OmniLight3D = null
var _slash_burst: MeshInstance3D = null
var _slash_mat: StandardMaterial3D = null


static func spawn_at(parent: Node, world_pos: Vector3, hit_dir: Vector3, intensity: float = 1.0) -> PsxBloodBurst:
	if parent == null:
		return null
	var vfx := PsxBloodBurst.new()
	parent.add_child(vfx)
	vfx.global_position = world_pos
	vfx._build_burst(hit_dir, clampf(intensity, 0.85, 2.6))
	return vfx


func _build_burst(hit_dir: Vector3, intensity: float) -> void:
	var spray_dir := Vector3(hit_dir.x, 0.42, hit_dir.z)
	if spray_dir.length_squared() < 0.001:
		spray_dir = Vector3(0.0, 0.48, 1.0)
	spray_dir = spray_dir.normalized()

	var spray_tex := _get_spray_texture()

	# Layer 1: Violent High-Velocity Arterial Gush (blasts far out the exit wound!)
	var gush := CPUParticles3D.new()
	gush.name = "PsxArterialGush"
	gush.one_shot = true
	gush.fixed_fps = 30
	gush.explosiveness = 0.88
	gush.amount = int(roundf(34.0 * intensity))
	gush.lifetime = 0.62
	gush.randomness = 0.42
	gush.direction = spray_dir
	gush.spread = 38.0
	gush.initial_velocity_min = 4.8 * intensity
	gush.initial_velocity_max = 11.2 * intensity
	gush.gravity = Vector3(0.0, -17.5, 0.0)
	gush.damping_min = 0.9
	gush.damping_max = 2.4
	gush.scale_amount_min = 0.90
	gush.scale_amount_max = 2.15

	var gush_grad := Gradient.new()
	gush_grad.set_color(0, Color(1.0, 0.06, 0.07, 1.0))
	gush_grad.add_point(0.38, Color(0.76, 0.02, 0.04, 1.0))
	gush_grad.add_point(0.78, Color(0.36, 0.01, 0.02, 0.92))
	gush_grad.set_color(1, Color(0.18, 0.01, 0.01, 0.0))
	gush.color_ramp = gush_grad

	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.24)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_texture = spray_tex
	qmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	qmat.alpha_scissor_threshold = 0.30
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qmat.vertex_color_use_as_albedo = true
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = qmat
	gush.mesh = qm
	add_child(gush)
	gush.emitting = true

	# Layer 2: Thick Dramatic Crimson Mist Cloud bursting all around the wound!
	var mist := CPUParticles3D.new()
	mist.name = "PsxBloodMist"
	mist.one_shot = true
	mist.fixed_fps = 30
	mist.explosiveness = 0.95
	mist.amount = int(roundf(20.0 * intensity))
	mist.lifetime = 0.56
	mist.randomness = 0.45
	mist.direction = (spray_dir + Vector3(0.0, 0.30, 0.0)).normalized()
	mist.spread = 115.0
	mist.initial_velocity_min = 1.6 * intensity
	mist.initial_velocity_max = 5.4 * intensity
	mist.gravity = Vector3(0.0, -5.2, 0.0)
	mist.damping_min = 4.5
	mist.damping_max = 7.5
	mist.scale_amount_min = 1.10
	mist.scale_amount_max = 2.40

	var mist_grad := Gradient.new()
	mist_grad.set_color(0, Color(0.88, 0.04, 0.06, 0.95))
	mist_grad.add_point(0.55, Color(0.48, 0.01, 0.03, 0.78))
	mist_grad.set_color(1, Color(0.16, 0.0, 0.01, 0.0))
	mist.color_ramp = mist_grad

	var mqm := QuadMesh.new()
	mqm.size = Vector2(0.32, 0.32)
	var mmat := StandardMaterial3D.new()
	mmat.albedo_texture = spray_tex
	mmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mmat.vertex_color_use_as_albedo = true
	mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mqm.material = mmat
	mist.mesh = mqm
	add_child(mist)
	mist.emitting = true

	# Layer 3: Heavy Shower of Chunky Low-Poly Tumbling Gore Droplets & Clots!
	var chunks := CPUParticles3D.new()
	chunks.name = "PsxBloodChunks"
	chunks.one_shot = true
	chunks.fixed_fps = 30
	chunks.explosiveness = 0.92
	chunks.amount = int(roundf(24.0 * intensity))
	chunks.lifetime = 0.76
	chunks.randomness = 0.38
	chunks.direction = (spray_dir + Vector3(0.0, 0.55, 0.0)).normalized()
	chunks.spread = 68.0
	chunks.initial_velocity_min = 3.6 * intensity
	chunks.initial_velocity_max = 9.4 * intensity
	chunks.gravity = Vector3(0.0, -18.5, 0.0)
	chunks.angular_velocity_min = -540.0
	chunks.angular_velocity_max = 540.0
	chunks.scale_amount_min = 0.75
	chunks.scale_amount_max = 1.95

	var bm := BoxMesh.new()
	bm.size = Vector3(0.062, 0.044, 0.095)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.68, 0.02, 0.03)
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = bmat
	chunks.mesh = bm
	add_child(chunks)
	chunks.emitting = true

	# Layer 4: Brief Over-the-Top Crimson Impact Slash Burst & Red Flash Light
	_slash_burst = MeshInstance3D.new()
	_slash_burst.name = "PsxImpactBurst"
	var sm := SphereMesh.new()
	sm.radius = 0.24 * clampf(intensity, 0.9, 1.8)
	sm.height = 0.48 * clampf(intensity, 0.9, 1.8)
	sm.radial_segments = 6
	sm.rings = 3
	_slash_burst.mesh = sm
	_slash_mat = StandardMaterial3D.new()
	_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_mat.albedo_color = Color(1.0, 0.14, 0.14, 0.90)
	_slash_burst.material_override = _slash_mat
	_slash_burst.scale = Vector3(1.5, 0.55, 1.5)
	_slash_burst.rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0.0, TAU), randf_range(-0.6, 0.6))
	add_child(_slash_burst)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.12, 0.10)
	_flash_light.light_energy = 3.2 * clampf(intensity, 0.9, 2.0)
	_flash_light.omni_range = 3.4 * clampf(intensity, 0.9, 1.6)
	add_child(_flash_light)

	# Layer 5: 3..5 Heavy Overlapping Floor Blood Pools sprayed across the ground!
	_spawn_floor_splats(spray_dir, intensity)


func _spawn_floor_splats(spray_dir: Vector3, intensity: float) -> void:
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	if space == null:
		return
	var flat_dir := Vector3(spray_dir.x, 0.0, spray_dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()
	var side_dir := flat_dir.cross(Vector3.UP).normalized()

	var count := clampi(int(roundf(2.6 + intensity * 1.4)), 3, 5)
	for i in range(count):
		var forward_dist := lerpf(0.25, 2.15 * clampf(intensity * 0.72, 0.85, 1.45), float(i) / float(maxi(1, count - 1))) + randf_range(-0.18, 0.25)
		var lateral_off := randf_range(-0.65, 0.65) * (0.5 + float(i) * 0.25)
		var offset_xz := flat_dir * forward_dist + side_dir * lateral_off
		var from_p := global_position + offset_xz + Vector3(0.0, 0.65, 0.0)
		var to_p := global_position + offset_xz + Vector3(0.0, -3.2, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if n.y < 0.72:
			continue

		var hit_p: Vector3 = hit["position"]
		var splat := MeshInstance3D.new()
		splat.name = "PsxFloorSplat_%d" % i
		var quad := QuadMesh.new()
		var base_sz := lerpf(0.62, 1.38, clampf((intensity - 0.7) / 1.5, 0.0, 1.0))
		var sz := base_sz * (1.12 if i == 0 else randf_range(0.58, 1.05))
		quad.size = Vector2(sz, sz)
		splat.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _get_splat_texture()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var shade := randf_range(0.42, 0.68)
		mat.albedo_color = Color(shade, 0.015, 0.025, 0.92)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		splat.material_override = mat
		splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(splat)
		splat.global_position = hit_p + Vector3(0.0, 0.014 + float(i) * 0.002, 0.0)
		splat.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
		_splat_mats.append(mat)


func _physics_process(_delta: float) -> void:
	_life_ticks += 1

	# Rapid 5-tick explosive impact slash burst & red flash light decay
	if _life_ticks <= 6:
		var t := float(_life_ticks) / 6.0
		if _slash_burst != null and is_instance_valid(_slash_burst) and _slash_mat != null:
			_slash_burst.scale = Vector3(lerpf(1.4, 3.2, t), lerpf(0.6, 0.14, t), lerpf(1.4, 3.2, t))
			_slash_mat.albedo_color.a = lerpf(0.90, 0.0, t)
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.light_energy = lerpf(3.2, 0.0, t)
	elif _slash_burst != null and is_instance_valid(_slash_burst):
		_slash_burst.queue_free()
		_slash_burst = null
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.queue_free()
			_flash_light = null

	if not _splat_mats.is_empty() and _life_ticks > 195:
		var fade_t := clampf(float(_life_ticks - 195) / float(maxi(1, _max_life_ticks - 195)), 0.0, 1.0)
		var a := lerpf(0.92, 0.0, fade_t)
		for m in _splat_mats:
			if m != null:
				m.albedo_color.a = a
	if _life_ticks >= _max_life_ticks:
		queue_free()


static func _get_spray_texture() -> ImageTexture:
	if _cached_spray_tex != null:
		return _cached_spray_tex
	# Jagged chunky 8x8 PSX pixel gore splat mask
	var pattern := [
		"..X.....",
		".XXXX.X.",
		"XXXXXXX.",
		".XXXXXX.",
		"XXXXXXX.",
		".XXXX.X.",
		"..XX..X.",
		"....X...",
	]
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		var row: String = pattern[y]
		for x in range(8):
			if row[x] == "X":
				var shade := 1.0 if ((x + y) % 3 != 0) else 0.68
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_spray_tex = ImageTexture.create_from_image(img)
	return _cached_spray_tex


static func _get_splat_texture() -> ImageTexture:
	if _cached_splat_tex != null:
		return _cached_splat_tex
	# Heavy jagged 16x16 retro PSX blood pool splatter
	var pattern := [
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
	]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		var row: String = pattern[y]
		for x in range(16):
			if row[x] == "X":
				var shade := 1.0 if ((x * 3 + y * 5) % 4 != 0) else 0.62
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_splat_tex = ImageTexture.create_from_image(img)
	return _cached_splat_tex
