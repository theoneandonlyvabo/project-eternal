extends Node3D
class_name PsxBloodBurst

# Cohesive ULTRAKILL-disciplined PSX/Souls Blood Impact VFX (locked 30 TPS — NOT flakey confetti):
#   1. Directional Blood-Gush Fan VFX: 2 crossed sculpted spray-fan sheets that snap outward
#      along the strike trajectory and dissolve via crisp PSX alpha-scissor erosion
#   2. Velocity-Aligned Liquid Blood Streaks: compact arc of 10..16 whipping crimson jets
#      (particle_flag_align_y = true) — reads as fluid arterial arcs, never floating flakes/cubes
#   3. Crisp 16x16 pixel-art jagged ULTRAKILL Impact Starburst (ALPHA_SCISSOR, unshaded) + brief crimson light
#   4. Persistent Floor + Vertical Wall PSX Blood Paint via PsxBloodDecalPool (vivid unshaded crimson,
#      stays on arena geometry across the fight until washed clean on Soul Shrine rest / Death respawn!)

static var _cached_fan_tex: ImageTexture = null
static var _cached_streak_tex: ImageTexture = null
static var _cached_starburst_tex: ImageTexture = null

var _life_ticks: int = 0
var _max_life_ticks: int = 18 # 0.60s temporary airborne burst; persistent splats live in PsxBloodDecalPool!
var _fan_pivot: Node3D = null
var _fan_mat: StandardMaterial3D = null
var _flash_pivot: Node3D = null
var _flash_mat: StandardMaterial3D = null
var _flash_light: OmniLight3D = null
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
	_fan_pivot.scale = Vector3(0.32, 0.22, 0.32) * intensity
	add_child(_fan_pivot)

	_fan_mat = StandardMaterial3D.new()
	_fan_mat.albedo_texture = _get_gush_fan_texture()
	_fan_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fan_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_fan_mat.alpha_scissor_threshold = 0.16
	_fan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fan_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fan_mat.albedo_color = Color(0.96, 0.05, 0.07, 1.0)

	var fan_w := 0.86 * intensity
	var fan_h := 1.24 * intensity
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

	# 2. Compact Velocity-Aligned Liquid Blood Streaks (10..16 whipping arcs — unshaded vivid crimson!)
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
	streaks.scale_amount_min = 0.78
	streaks.scale_amount_max = 1.38

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.06, 0.08, 1.0))
	grad.add_point(0.55, Color(0.76, 0.02, 0.03, 1.0))
	grad.set_color(1, Color(0.36, 0.01, 0.02, 0.0))
	streaks.color_ramp = grad

	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.070, 0.38)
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

	# 3. Crisp 16x16 Pixel-Art Jagged ULTRAKILL Impact Starburst (ALPHA_SCISSOR, unshaded) + Brief Crimson Light
	_flash_pivot = Node3D.new()
	_flash_pivot.name = "ImpactFlashVFX"
	_flash_pivot.basis = fan_basis
	add_child(_flash_pivot)

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_texture = _get_starburst_texture()
	_flash_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_flash_mat.alpha_scissor_threshold = 0.25
	_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_mat.albedo_color = Color(1.0, 0.42, 0.16, 1.0)

	var star_sz := 0.62 * intensity
	for angle_y in [0.0, 90.0]:
		var fquad := MeshInstance3D.new()
		var fqm := QuadMesh.new()
		fqm.size = Vector2(star_sz, star_sz)
		fquad.mesh = fqm
		fquad.material_override = _flash_mat
		fquad.rotation = Vector3(0.0, deg_to_rad(float(angle_y)), randf_range(-0.35, 0.35))
		fquad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash_pivot.add_child(fquad)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.18, 0.10)
	_flash_light.light_energy = 2.6 * clampf(intensity, 0.85, 1.55)
	_flash_light.omni_range = 3.0
	add_child(_flash_light)

	# 4. Persistent Floor & Vertical Wall ULTRAKILL Blood Paint via PsxBloodDecalPool
	_spawn_persistent_surface_splats(spray_dir, intensity)


func _spawn_persistent_surface_splats(spray_dir: Vector3, intensity: float) -> void:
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
	var tree := get_tree()

	# A. Floor & Ramp Splats along exit trajectory (1..3 splats depending on hit/kill/riposte intensity)
	var floor_count := 3 if intensity >= 1.45 else (2 if intensity >= 1.10 else 1)
	for i in range(floor_count):
		var forward_dist := (0.36 + float(i) * 0.68) * clampf(intensity * 0.88, 0.85, 1.35) + randf_range(-0.10, 0.18)
		var lateral_off := randf_range(-0.34, 0.34)
		var offset_xz := flat_dir * forward_dist + side_dir * lateral_off
		var from_p := global_position + offset_xz + Vector3(0.0, 0.70, 0.0)
		var to_p := global_position + offset_xz + Vector3(0.0, -3.4, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if n.y < 0.55:
			continue
		var sz := lerpf(0.60, 1.18, clampf((intensity - 0.75) / 1.0, 0.0, 1.0)) * (1.0 if i == 0 else (0.78 if i == 1 else 0.62))
		PsxBloodDecalPool.spawn_surface_splat(tree, hit["position"], n, sz, false, get_parent())

	# B. Vertical Wall & Pillar Splats projected forward along the strike exit arc (up to 3.8m)
	var wall_rays: Array[Vector3] = [
		(flat_dir + Vector3(0.0, 0.06, 0.0)).normalized(),
	]
	if intensity >= 1.15:
		wall_rays.append((flat_dir + side_dir * randf_range(-0.32, 0.32) + Vector3(0.0, -0.10, 0.0)).normalized())
	var wall_reach := lerpf(2.8, 4.0, clampf((intensity - 0.75) / 1.0, 0.0, 1.0))
	for wi in range(wall_rays.size()):
		var wdir: Vector3 = wall_rays[wi]
		var wfrom := global_position - flat_dir * 0.12
		var wto := global_position + wdir * wall_reach
		var wq := PhysicsRayQueryParameters3D.create(wfrom, wto, 1)
		var whit := space.intersect_ray(wq)
		if whit.is_empty():
			continue
		var wn: Vector3 = whit["normal"]
		if absf(wn.y) >= 0.55:
			continue
		var wsz := lerpf(0.62, 1.12, clampf((intensity - 0.75) / 1.0, 0.0, 1.0)) * (1.0 if wi == 0 else 0.76)
		PsxBloodDecalPool.spawn_surface_splat(tree, whit["position"], wn, wsz, true, get_parent())


func _physics_process(_delta: float) -> void:
	_life_ticks += 1

	# 1. Directional Blood-Gush Fan VFX: snap-expand ticks 1..4, then step-erode via PSX alpha-scissor ticks 5..10!
	if _fan_pivot != null and is_instance_valid(_fan_pivot) and _fan_mat != null:
		if _life_ticks <= 4:
			var t := float(_life_ticks) / 4.0
			var sx := lerpf(0.35, 1.16, t) * _vfx_scale
			var sy := lerpf(0.24, 1.32, sqrt(t)) * _vfx_scale
			_fan_pivot.scale = Vector3(sx, sy, sx)
			_fan_mat.alpha_scissor_threshold = lerpf(0.14, 0.24, t)
			_fan_mat.albedo_color = Color(1.0, 0.06, 0.08).lerp(Color(0.76, 0.02, 0.03), t * 0.60)
		elif _life_ticks <= 10:
			var t := float(_life_ticks - 4) / 6.0
			var sx := lerpf(1.16, 1.36, t) * _vfx_scale
			var sy := lerpf(1.32, 1.52, t) * _vfx_scale
			_fan_pivot.scale = Vector3(sx, sy, sx)
			_fan_mat.alpha_scissor_threshold = lerpf(0.24, 0.94, t)
			_fan_mat.albedo_color = Color(0.76, 0.02, 0.03).lerp(Color(0.32, 0.01, 0.02), t)
		else:
			_fan_pivot.queue_free()
			_fan_pivot = null

	# 2. Crisp 4-tick ULTRAKILL Jagged Starburst Flash & Crimson Light
	if _life_ticks <= 4:
		var ft := float(_life_ticks) / 4.0
		if _flash_pivot != null and is_instance_valid(_flash_pivot) and _flash_mat != null:
			var sc := lerpf(0.75, 1.75, ft)
			_flash_pivot.scale = Vector3(sc, sc, sc)
			_flash_mat.alpha_scissor_threshold = lerpf(0.20, 0.92, ft)
			_flash_mat.albedo_color = Color(1.0, 0.82, 0.36).lerp(Color(0.95, 0.14, 0.08), ft)
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.light_energy = lerpf(2.6, 0.0, ft)
	elif _flash_pivot != null and is_instance_valid(_flash_pivot):
		_flash_pivot.queue_free()
		_flash_pivot = null
		if _flash_light != null and is_instance_valid(_flash_light):
			_flash_light.queue_free()
			_flash_light = null

	if _life_ticks >= _max_life_ticks:
		queue_free()


static func _get_gush_fan_texture() -> ImageTexture:
	if _cached_fan_tex != null:
		return _cached_fan_tex
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var v := 1.0 - (float(y) / 31.0)
		for x in range(32):
			var u := (float(x) - 15.5) / 15.5
			var abs_u := absf(u)
			var half_width := lerpf(0.16, 0.92, pow(v, 0.68))
			var ang := atan2(u, maxf(0.08, v))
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
			var shade := 1.0 if alpha > 0.72 else (0.78 if alpha > 0.44 else 0.52)
			img.set_pixel(x, y, Color(shade, shade, shade, alpha))
	_cached_fan_tex = ImageTexture.create_from_image(img)
	return _cached_fan_tex


static func _get_streak_texture() -> ImageTexture:
	if _cached_streak_tex != null:
		return _cached_streak_tex
	var img := Image.create(8, 24, false, Image.FORMAT_RGBA8)
	for y in range(24):
		var v := 1.0 - (float(y) / 23.0)
		var w := sin(clampf(v, 0.0, 1.0) * PI) * lerpf(0.35, 1.0, v)
		for x in range(8):
			var u := absf((float(x) - 3.5) / 3.5)
			if u <= w and v >= 0.06:
				var shade := 1.0 if v > 0.55 else 0.72
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_streak_tex = ImageTexture.create_from_image(img)
	return _cached_streak_tex


static func _get_starburst_texture() -> ImageTexture:
	if _cached_starburst_tex != null:
		return _cached_starburst_tex
	# Crisp 16x16 jagged ULTRAKILL-style 4+4 point impact starburst with graduated core alpha for sharp alpha-scissor dissolve!
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var dx := (float(x) - 7.5) / 7.5
			var dy := (float(y) - 7.5) / 7.5
			var dist := sqrt(dx * dx + dy * dy)
			var ax := absf(dx)
			var ay := absf(dy)
			# Sharp orthogonal cross + shorter diagonal spikes
			var cross_hit := (ax < 0.16 and ay < 0.96) or (ay < 0.16 and ax < 0.96)
			var diag_hit := absf(ax - ay) < 0.14 and dist < 0.68
			var core_hit := dist < 0.34
			if cross_hit or diag_hit or core_hit:
				var alpha := clampf(1.05 - dist * 0.85, 0.25, 1.0)
				var shade := 1.0 if dist < 0.42 else 0.78
				img.set_pixel(x, y, Color(shade, shade, shade, alpha))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_starburst_tex = ImageTexture.create_from_image(img)
	return _cached_starburst_tex
