extends Node3D
class_name PsxBloodBurst

# Cohesive stylized PSX/Souls Blood Impact VFX (locked 30 TPS — NOT flakey confetti):
#   1. Directional Blood-Gush Fan VFX: 2 crossed sculpted spray-fan sheets that snap outward
#      along the strike trajectory and dissolve via crisp PSX alpha-scissor erosion
#   2. Velocity-Aligned Liquid Blood Streaks: compact arc of 10..16 whipping crimson jets
#      (particle_flag_align_y = true) — reads as fluid arterial arcs, never floating flakes/cubes
#   3. Crisp 4-tick impact wound flash + brief red contact light
#   4. 1..2 clean nearest-neighbor 16x16 floor blood splats along the exit vector
# Deterministic lifetime cleanup at 30 TPS.

static var _cached_fan_tex: ImageTexture = null
static var _cached_streak_tex: ImageTexture = null
static var _cached_splat_tex: ImageTexture = null

var _life_ticks: int = 0
var _max_life_ticks: int = 210 # 7.0s (impact VFX finishes in 10 ticks = 0.33s, floor pool fades cleanly)
var _fan_pivot: Node3D = null
var _fan_mat: StandardMaterial3D = null
var _flash_pivot: Node3D = null
var _flash_mat: StandardMaterial3D = null
var _flash_light: OmniLight3D = null
var _splat_mats: Array[StandardMaterial3D] = []
var _vfx_scale: float = 1.0


static func spawn_at(parent: Node, world_pos: Vector3, hit_dir: Vector3, intensity: float = 1.0) -> PsxBloodBurst:
	if parent == null:
		return null
	var vfx := PsxBloodBurst.new()
	parent.add_child(vfx)
	vfx.global_position = world_pos
	vfx._build_burst(hit_dir, clampf(intensity, 0.75, 1.75))
	return vfx


func _build_burst(hit_dir: Vector3, intensity: float) -> void:
	_vfx_scale = intensity
	var spray_dir := Vector3(hit_dir.x, 0.28, hit_dir.z)
	if spray_dir.length_squared() < 0.001:
		spray_dir = Vector3(0.0, 0.32, 1.0)
	spray_dir = spray_dir.normalized()

	# Build orthonormal basis aligned with spray_dir (+Y of fan points along spray_dir!)
	var ref_up := Vector3.UP if absf(spray_dir.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var side_x := ref_up.cross(spray_dir).normalized()
	var up_z := spray_dir.cross(side_x).normalized()
	var fan_basis := Basis(side_x, spray_dir, up_z)

	# 1. Cohesive Directional Blood-Gush Fan VFX (2 crossed sculpted spray-fan sheets with PSX alpha-scissor erosion)
	_fan_pivot = Node3D.new()
	_fan_pivot.name = "BloodGushVFX"
	_fan_pivot.basis = fan_basis
	_fan_pivot.scale = Vector3(0.30, 0.20, 0.30) * intensity
	add_child(_fan_pivot)

	_fan_mat = StandardMaterial3D.new()
	_fan_mat.albedo_texture = _get_gush_fan_texture()
	_fan_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fan_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_fan_mat.alpha_scissor_threshold = 0.16
	_fan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fan_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fan_mat.albedo_color = Color(0.92, 0.06, 0.07, 1.0)

	var fan_w := 0.82 * intensity
	var fan_h := 1.18 * intensity
	for angle_deg in [-24.0, 56.0]:
		var sheet := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(fan_w, fan_h)
		sheet.mesh = qm
		sheet.material_override = _fan_mat
		sheet.position = Vector3(0.0, fan_h * 0.44, 0.0)
		sheet.rotation = Vector3(0.0, deg_to_rad(float(angle_deg)), 0.0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fan_pivot.add_child(sheet)

	# 2. Compact Velocity-Aligned Liquid Blood Streaks (10..16 whipping arcs — ZERO confetti squares or cubes!)
	var streaks := CPUParticles3D.new()
	streaks.name = "BloodLiquidStreaks"
	streaks.one_shot = true
	streaks.fixed_fps = 30
	streaks.explosiveness = 0.90
	streaks.amount = clampi(int(roundf(10.0 * intensity)), 8, 16)
	streaks.lifetime = 0.36
	streaks.randomness = 0.30
	streaks.direction = (spray_dir + Vector3(0.0, 0.22, 0.0)).normalized()
	streaks.spread = 34.0
	streaks.initial_velocity_min = 4.6 * intensity
	streaks.initial_velocity_max = 8.4 * intensity
	streaks.gravity = Vector3(0.0, -19.5, 0.0)
	streaks.damping_min = 1.4
	streaks.damping_max = 2.8
	streaks.particle_flag_align_y = true
	streaks.scale_amount_min = 0.75
	streaks.scale_amount_max = 1.35

	var grad := Gradient.new()
	grad.set_color(0, Color(0.98, 0.07, 0.08, 1.0))
	grad.add_point(0.55, Color(0.62, 0.02, 0.03, 1.0))
	grad.set_color(1, Color(0.26, 0.01, 0.02, 0.0))
	streaks.color_ramp = grad

	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.065, 0.36)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = _get_streak_texture()
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	smat.alpha_scissor_threshold = 0.32
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sqm.material = smat
	streaks.mesh = sqm
	add_child(streaks)
	streaks.emitting = true

	# 3. Sharp 4-tick Contact Slash-Core Flash + Brief Crimson Light
	_flash_pivot = Node3D.new()
	_flash_pivot.name = "ImpactFlashVFX"
	_flash_pivot.basis = fan_basis
	add_child(_flash_pivot)

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_mat.albedo_color = Color(1.0, 0.24, 0.20, 0.92)

	for rot_z in [0.0, 90.0]:
		var fquad := MeshInstance3D.new()
		var fqm := QuadMesh.new()
		fqm.size = Vector2(0.55 * intensity, 0.14 * intensity)
		fquad.mesh = fqm
		fquad.material_override = _flash_mat
		fquad.rotation = Vector3(0.0, 0.0, deg_to_rad(float(rot_z) + randf_range(-20.0, 20.0)))
		fquad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash_pivot.add_child(fquad)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.16, 0.12)
	_flash_light.light_energy = 2.4 * clampf(intensity, 0.85, 1.5)
	_flash_light.omni_range = 2.6
	add_child(_flash_light)

	# 4. Clean 1..2 Ground Pixel Blood Pools along the exit arc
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

	var count := 2 if intensity >= 1.25 else 1
	for i in range(count):
		var forward_dist := (0.42 + float(i) * 0.72) * clampf(intensity * 0.85, 0.85, 1.30) + randf_range(-0.10, 0.16)
		var lateral_off := randf_range(-0.28, 0.28)
		var offset_xz := flat_dir * forward_dist + side_dir * lateral_off
		var from_p := global_position + offset_xz + Vector3(0.0, 0.65, 0.0)
		var to_p := global_position + offset_xz + Vector3(0.0, -3.0, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if n.y < 0.75:
			continue

		var hit_p: Vector3 = hit["position"]
		var splat := MeshInstance3D.new()
		splat.name = "PsxFloorSplat_%d" % i
		var quad := QuadMesh.new()
		var sz := lerpf(0.50, 0.92, clampf((intensity - 0.75) / 1.0, 0.0, 1.0)) * (1.0 if i == 0 else 0.72)
		quad.size = Vector2(sz, sz)
		splat.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _get_splat_texture()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.52, 0.02, 0.03, 0.88)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		splat.material_override = mat
		splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(splat)
		splat.global_position = hit_p + Vector3(0.0, 0.015 + float(i) * 0.002, 0.0)
		splat.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
		_splat_mats.append(mat)


func _physics_process(_delta: float) -> void:
	_life_ticks += 1

	# 1. Directional Blood-Gush Fan VFX: snap-expand ticks 1..4, then step-erode via PSX alpha-scissor ticks 5..10!
	if _fan_pivot != null and is_instance_valid(_fan_pivot) and _fan_mat != null:
		if _life_ticks <= 4:
			var t := float(_life_ticks) / 4.0
			var sx := lerpf(0.35, 1.12, t) * _vfx_scale
			var sy := lerpf(0.24, 1.28, sqrt(t)) * _vfx_scale
			_fan_pivot.scale = Vector3(sx, sy, sx)
			_fan_mat.alpha_scissor_threshold = lerpf(0.14, 0.24, t)
			_fan_mat.albedo_color = Color(0.96, 0.07, 0.08).lerp(Color(0.68, 0.02, 0.03), t * 0.65)
		elif _life_ticks <= 10:
			var t := float(_life_ticks - 4) / 6.0
			var sx := lerpf(1.12, 1.32, t) * _vfx_scale
			var sy := lerpf(1.28, 1.48, t) * _vfx_scale
			_fan_pivot.scale = Vector3(sx, sy, sx)
			_fan_mat.alpha_scissor_threshold = lerpf(0.24, 0.94, t)
			_fan_mat.albedo_color = Color(0.68, 0.02, 0.03).lerp(Color(0.28, 0.01, 0.02), t)
		else:
			_fan_pivot.queue_free()
			_fan_pivot = null

	# 2. Razor-sharp 4-tick Contact Impact Flash & Red Light
	if _life_ticks <= 4:
		var ft := float(_life_ticks) / 4.0
		if _flash_pivot != null and is_instance_valid(_flash_pivot) and _flash_mat != null:
			_flash_pivot.scale = Vector3(lerpf(0.8, 1.85, ft), lerpf(0.8, 1.85, ft), 1.0)
			_flash_mat.albedo_color.a = lerpf(0.92, 0.0, ft)
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.light_energy = lerpf(2.4, 0.0, ft)
	elif _flash_pivot != null and is_instance_valid(_flash_pivot):
		_flash_pivot.queue_free()
		_flash_pivot = null
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.queue_free()
			_flash_light = null

	# 3. Fade floor splats cleanly at end of lifetime
	if not _splat_mats.is_empty() and _life_ticks > 150:
		var fade_t := clampf(float(_life_ticks - 150) / float(maxi(1, _max_life_ticks - 150)), 0.0, 1.0)
		var a := lerpf(0.88, 0.0, fade_t)
		for m in _splat_mats:
			if m != null:
				m.albedo_color.a = a

	if _life_ticks >= _max_life_ticks:
		queue_free()


static func _get_gush_fan_texture() -> ImageTexture:
	if _cached_fan_tex != null:
		return _cached_fan_tex
	# Cohesive 32x32 PSX directional blood-spray fan VFX texture with graduated density
	# so alpha_scissor_threshold animates a clean organic splash-dissolve from edges inward!
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		# v = 0 at wound origin (bottom y=31), v = 1 at outer tip (top y=0)
		var v := 1.0 - (float(y) / 31.0)
		for x in range(32):
			var u := (float(x) - 15.5) / 15.5 # -1..+1 horizontally
			var abs_u := absf(u)
			# Sculpted sweeping arterial fan envelope (narrow neck at wound, flares smoothly outward)
			var half_width := lerpf(0.16, 0.92, pow(v, 0.68))
			var ang := atan2(u, maxf(0.08, v))
			# 5 sculpted liquid rib-tendrils radiating from the wound (cohesive sheet, not dots!)
			var ribs := 0.5 + 0.5 * cos(ang * 9.5 + v * 1.4)
			var tip_cut := 0.62 + 0.36 * ribs
			var edge_dist := half_width - abs_u
			if v < 0.04 or v > tip_cut or edge_dist <= 0.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var core_density := clampf(edge_dist / maxf(0.12, half_width), 0.0, 1.0)
			var tip_density := clampf((tip_cut - v) / 0.42, 0.0, 1.0)
			var rib_boost := lerpf(0.58, 1.0, ribs)
			var alpha := clampf(core_density * tip_density * rib_boost * 1.45, 0.0, 1.0)
			# Quantize to crisp PSX 4-step shade bands
			var shade := 1.0 if alpha > 0.72 else (0.78 if alpha > 0.44 else 0.52)
			img.set_pixel(x, y, Color(shade, shade, shade, alpha))
	_cached_fan_tex = ImageTexture.create_from_image(img)
	return _cached_fan_tex


static func _get_streak_texture() -> ImageTexture:
	if _cached_streak_tex != null:
		return _cached_streak_tex
	# Sleek 8x24 tapered liquid crimson streak aligned to velocity arc!
	var img := Image.create(8, 24, false, Image.FORMAT_RGBA8)
	for y in range(24):
		var v := 1.0 - (float(y) / 23.0) # 0 = tail, 1 = leading droplet tip
		# Bulbous head near v=0.82, long sharp tail down to v=0.05
		var w := sin(clampf(v, 0.0, 1.0) * PI) * lerpf(0.35, 1.0, v)
		for x in range(8):
			var u := absf((float(x) - 3.5) / 3.5)
			if u <= w and v >= 0.06:
				var shade := 1.0 if v > 0.55 else 0.70
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_streak_tex = ImageTexture.create_from_image(img)
	return _cached_streak_tex


static func _get_splat_texture() -> ImageTexture:
	if _cached_splat_tex != null:
		return _cached_splat_tex
	# Crisp jagged 16x16 retro PSX blood pool splatter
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
