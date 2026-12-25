extends MeshInstance3D
class_name WeaponSlashTrail

# Bold, jagged retro PS1/PSX Weapon Slash Trail VFX (30 TPS locked — intentionally faceted, NOT smooth!).
# Features:
#   - Raw angular 30 TPS low-poly facets (no over-smoothed spline curves)
#   - Wide dramatic crescent flare (+24% outer reach; +36% on heavy/acuity)
#   - Nearest-neighbor 16x16 pixelated Bayer-dithered PSX slash streak texture (TEXTURE_FILTER_NEAREST)
#   - Crisp bright double-layer leading edge strip
#   - Hooked directly to Skeleton3D.skeleton_updated with global_transform = Transform3D.IDENTITY (0.000m lag/offset!)

const MAX_SAMPLES: int = 11

static var _cached_psx_trail_tex: ImageTexture = null

var _imm: ImmediateMesh = null
var _mat: StandardMaterial3D = null
var _emitting: bool = false
var _hit_stop_paused: bool = false
var _trail_color: Color = Color(0.98, 0.98, 1.0, 0.94)
var _trail_tail_color: Color = Color(0.62, 0.70, 0.84, 0.28)
var _sample_life_ticks: int = 8
var _flare_mult: float = 1.24

var _tracked_weapon: Node3D = null
var _tracked_skeleton: Skeleton3D = null
var _blade_start_local: Vector3 = Vector3(0.0, 0.24, 0.0)
var _blade_end_local: Vector3 = Vector3(0.0, 0.82, 0.0)
var _last_aged_pf: int = -1

# Each entry: {"base": Vector3, "tip": Vector3, "age": int, "pf": int}
var _samples: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	process_priority = 200
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_imm = ImmediateMesh.new()
	mesh = _imm

	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = _get_psx_trail_texture()
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_mat.alpha_scissor_threshold = 0.24
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	material_override = _mat


func set_tracked_blade(weapon_node: Node3D, start_local: Vector3, end_local: Vector3, skel: Skeleton3D = null) -> void:
	if _tracked_skeleton != null and is_instance_valid(_tracked_skeleton) and _tracked_skeleton.skeleton_updated.is_connected(_on_skeleton_updated):
		_tracked_skeleton.skeleton_updated.disconnect(_on_skeleton_updated)
	_tracked_weapon = weapon_node
	_tracked_skeleton = skel
	_blade_start_local = start_local
	_blade_end_local = end_local
	if _tracked_skeleton != null and is_instance_valid(_tracked_skeleton):
		if not _tracked_skeleton.skeleton_updated.is_connected(_on_skeleton_updated):
			_tracked_skeleton.skeleton_updated.connect(_on_skeleton_updated)
	if weapon_node == null:
		clear_immediately()


func set_hit_stop_paused(paused: bool) -> void:
	_hit_stop_paused = paused


func begin_swing(primary_color: Color = Color(0.98, 0.98, 1.0, 0.94), tail_color: Color = Color(0.60, 0.68, 0.82, 0.25), life_ticks: int = 8) -> void:
	_emitting = true
	_trail_color = Color(primary_color.r, primary_color.g, primary_color.b, maxf(0.90, primary_color.a))
	_trail_tail_color = Color(tail_color.r, tail_color.g, tail_color.b, maxf(0.24, tail_color.a))
	_sample_life_ticks = maxi(6, life_ticks + 1)
	_flare_mult = 1.36 if life_ticks >= 8 else 1.24
	_samples.clear()
	if _imm:
		_imm.clear_surfaces()


func end_swing() -> void:
	_emitting = false


func clear_immediately() -> void:
	_emitting = false
	_samples.clear()
	if _imm:
		_imm.clear_surfaces()


func is_emitting() -> bool:
	return _emitting


func get_sample_count() -> int:
	return _samples.size()


func _on_skeleton_updated() -> void:
	_sample_live_blade()


func _process(_delta: float) -> void:
	_sample_live_blade()


func _sample_live_blade() -> void:
	if _hit_stop_paused:
		return
	if _tracked_weapon != null and is_instance_valid(_tracked_weapon) and _tracked_weapon.is_inside_tree():
		var base_w := _tracked_weapon.to_global(_blade_start_local)
		var tip_w := _tracked_weapon.to_global(_blade_end_local)
		step_trail(base_w, tip_w)
	elif not _samples.is_empty():
		clear_immediately()


func step_trail(base_world: Vector3, tip_world: Vector3) -> void:
	var pf := Engine.get_physics_frames()
	if pf != _last_aged_pf:
		_last_aged_pf = pf
		var kept: Array[Dictionary] = []
		for s_v in _samples:
			var s: Dictionary = s_v
			var next_age: int = int(s["age"]) + 1
			if next_age < _sample_life_ticks:
				s["age"] = next_age
				kept.append(s)
		_samples = kept

	if _emitting:
		if not _samples.is_empty() and int(_samples[_samples.size() - 1].get("pf", -1)) == pf:
			_samples[_samples.size() - 1]["base"] = base_world
			_samples[_samples.size() - 1]["tip"] = tip_world
		else:
			var should_add := _samples.is_empty()
			if not should_add:
				var prev_tip: Vector3 = _samples[_samples.size() - 1]["tip"]
				should_add = prev_tip.distance_squared_to(tip_world) >= 0.0004
			if should_add:
				_samples.append({"base": base_world, "tip": tip_world, "age": 0, "pf": pf})
				while _samples.size() > MAX_SAMPLES:
					_samples.remove_at(0)

	_rebuild_ribbon()


func _rebuild_ribbon() -> void:
	if _imm == null:
		return
	global_transform = Transform3D.IDENTITY
	_imm.clear_surfaces()
	var n := _samples.size()
	if n < 2:
		return

	# Deliberately raw, faceted 30 TPS PSX geometry (ZERO smooth Catmull-Rom over-subdivision!)
	# Strip 1: Bold flared pixelated PSX slash body (alpha-scissor dithered streaks)
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	for k in range(n):
		var along := float(k) / float(n - 1) # 0 = tail, 1 = live blade edge
		var age_ratio := clampf(1.0 - (float(int(_samples[k]["age"])) / float(_sample_life_ticks)), 0.0, 1.0)
		var b_raw: Vector3 = _samples[k]["base"]
		var t_raw: Vector3 = _samples[k]["tip"]
		var blade_vec := t_raw - b_raw

		# Dramatic PSX crescent flare: expand outer arc by +24%..+36%, jaggedly pinch tail toward tip
		var outer_pt := b_raw + blade_vec * lerpf(1.06, _flare_mult, along)
		var inner_pt := b_raw.lerp(outer_pt, (1.0 - along) * 0.56)

		# Stepped 3-band PSX color quantization along arc (sharp retro tone breaks!)
		var step_along := floorf(along * 3.0 + 0.5) / 3.0
		var col_tip := _trail_tail_color.lerp(_trail_color, step_along)
		col_tip.a = clampf(age_ratio * lerpf(0.32, 1.0, along), 0.0, 1.0)
		var col_base := _trail_tail_color.lerp(_trail_color, step_along * 0.65)
		col_base.a = col_tip.a * 0.55

		_imm.surface_set_color(col_base)
		_imm.surface_set_uv(Vector2(along, 1.0))
		_imm.surface_add_vertex(inner_pt)

		_imm.surface_set_color(col_tip)
		_imm.surface_set_uv(Vector2(along, 0.0))
		_imm.surface_add_vertex(outer_pt)
	_imm.surface_end()

	# Strip 2: Razor-bright crisp leading edge highlight hugging the outer tip!
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	for k in range(n):
		var along := float(k) / float(n - 1)
		var age_ratio := clampf(1.0 - (float(int(_samples[k]["age"])) / float(_sample_life_ticks)), 0.0, 1.0)
		var b_raw: Vector3 = _samples[k]["base"]
		var t_raw: Vector3 = _samples[k]["tip"]
		var blade_vec := t_raw - b_raw

		var edge_outer := b_raw + blade_vec * lerpf(1.04, _flare_mult + 0.06, along)
		var edge_inner := b_raw + blade_vec * lerpf(0.92, _flare_mult - 0.16, along)
		var hot_col := _trail_color.lightened(0.32)
		hot_col.a = clampf(age_ratio * lerpf(0.20, 1.0, along), 0.0, 1.0)

		_imm.surface_set_color(hot_col)
		_imm.surface_set_uv(Vector2(along, 0.22))
		_imm.surface_add_vertex(edge_inner)

		_imm.surface_set_color(hot_col)
		_imm.surface_set_uv(Vector2(along, 0.02))
		_imm.surface_add_vertex(edge_outer)
	_imm.surface_end()


static func _get_psx_trail_texture() -> ImageTexture:
	if _cached_psx_trail_tex != null:
		return _cached_psx_trail_tex
	# Crisp 16x16 nearest-neighbor PSX pixel slash pattern:
	#   - Top rows (y=0..3, v near 1.0): bold solid jagged outer blade-edge slash streak
	#   - Mid rows (y=4..11): chunky stepped horizontal speed-lines + Bayer dither teeth
	#   - Bottom rows (y=12..15, v near 0.0): sparse pixel sparks near hilt
	#   - Left columns (x=0..4, u near 0.0): jagged tapered tail spikes!
	var pattern := [
		"....XXXXXXXXXXXX",
		"..XXXXXXXXXXXXXX",
		".XXXXXXXXXXXXXXX",
		"...XXXXXXXXXXXXX",
		".X.XX.XXXXXXXXXX",
		"....XXXX.XXXXXXX",
		"..XX..XXXXX.XXXX",
		".....XXXX.XXXXXX",
		"...X..XXX..XXXXX",
		".......XX.XX.XXX",
		".....X..X..XXXXX",
		".........X..XXXX",
		".......X...X.XX.",
		"...........X..X.",
		".............X..",
		"................",
	]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		var row: String = pattern[y]
		for x in range(16):
			if row[x] == "X":
				var bright := 1.0 if y <= 3 else (0.82 if y <= 8 else 0.62)
				img.set_pixel(x, y, Color(bright, bright, bright, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_psx_trail_tex = ImageTexture.create_from_image(img)
	return _cached_psx_trail_tex
