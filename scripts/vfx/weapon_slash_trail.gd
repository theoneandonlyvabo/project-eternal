extends MeshInstance3D
class_name WeaponSlashTrail

# Curved PSX/Souls Weapon Slash Trail Ribbon VFX (30 TPS locked with Catmull-Rom arc subdivision).
# Samples (blade_base_world, blade_tip_world) during active attack frames and renders a razor-sharp
# crescent slash arc with crisp leading edge and rapid alpha fade-out (never blocks vision).

const MAX_SAMPLES: int = 10
const SUBDIVISIONS_PER_SPAN: int = 4

var _imm: ImmediateMesh = null
var _mat: StandardMaterial3D = null
var _emitting: bool = false
var _trail_color: Color = Color(0.95, 0.96, 1.0, 0.84)
var _trail_tail_color: Color = Color(0.56, 0.64, 0.76, 0.0)
var _sample_life_ticks: int = 7

# Each entry: {"base": Vector3, "tip": Vector3, "age": int}
var _samples: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_imm = ImmediateMesh.new()
	mesh = _imm

	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	material_override = _mat


func begin_swing(primary_color: Color = Color(0.95, 0.96, 1.0, 0.84), tail_color: Color = Color(0.52, 0.60, 0.72, 0.0), life_ticks: int = 7) -> void:
	_emitting = true
	_trail_color = primary_color
	_trail_tail_color = tail_color
	_sample_life_ticks = maxi(4, life_ticks)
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


func step_trail(base_world: Vector3, tip_world: Vector3) -> void:
	# Age existing samples and prune expired tail points
	var kept: Array[Dictionary] = []
	for s_v in _samples:
		var s: Dictionary = s_v
		var next_age: int = int(s["age"]) + 1
		if next_age < _sample_life_ticks:
			s["age"] = next_age
			kept.append(s)
	_samples = kept

	if _emitting:
		var should_add := _samples.is_empty()
		if not should_add:
			var prev_tip: Vector3 = _samples[_samples.size() - 1]["tip"]
			should_add = prev_tip.distance_squared_to(tip_world) >= 0.0004
		if should_add:
			_samples.append({"base": base_world, "tip": tip_world, "age": 0})
			while _samples.size() > MAX_SAMPLES:
				_samples.remove_at(0)

	_rebuild_ribbon()


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _rebuild_ribbon() -> void:
	if _imm == null:
		return
	_imm.clear_surfaces()
	var n := _samples.size()
	if n < 2:
		return

	# Subdivide into smooth curved crescent ribs across 30 TPS samples
	var bases: Array[Vector3] = []
	var tips: Array[Vector3] = []
	var alphas: Array[float] = []

	for i in range(n - 1):
		var i0 := maxi(0, i - 1)
		var i1 := i
		var i2 := i + 1
		var i3 := mini(n - 1, i + 2)

		var b0: Vector3 = _samples[i0]["base"]
		var b1: Vector3 = _samples[i1]["base"]
		var b2: Vector3 = _samples[i2]["base"]
		var b3: Vector3 = _samples[i3]["base"]
		var t0: Vector3 = _samples[i0]["tip"]
		var t1: Vector3 = _samples[i1]["tip"]
		var t2: Vector3 = _samples[i2]["tip"]
		var t3: Vector3 = _samples[i3]["tip"]
		var a1: float = 1.0 - (float(int(_samples[i1]["age"])) / float(_sample_life_ticks))
		var a2: float = 1.0 - (float(int(_samples[i2]["age"])) / float(_sample_life_ticks))

		var steps := SUBDIVISIONS_PER_SPAN
		var start_s := 0 if i == 0 else 1
		for s in range(start_s, steps + 1):
			var u := float(s) / float(steps)
			bases.append(_catmull_rom(b0, b1, b2, b3, u))
			tips.append(_catmull_rom(t0, t1, t2, t3, u))
			alphas.append(clampf(lerpf(a1, a2, u), 0.0, 1.0))

	var total := bases.size()
	if total < 2:
		return

	# Two-tier slash crescent:
	#   1. Outer luminous blade edge strip (sharp crisp leading arc)
	#   2. Inner soft sweep ribbon (fading toward the hilt)
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	for k in range(total):
		var along := float(k) / float(total - 1) # 0 = oldest tail, 1 = live blade edge
		var life_a: float = alphas[k]
		var edge_a := pow(along, 1.35) * life_a * _trail_color.a
		var root_a := edge_a * 0.14
		var tip_col := _trail_tail_color.lerp(_trail_color, along)
		tip_col.a = edge_a
		var base_col := Color(_trail_tail_color.r, _trail_tail_color.g, _trail_tail_color.b, root_a)

		# Taper tail slightly toward blade tip so trailing end forms a razor crescent point!
		var b_pt: Vector3 = bases[k].lerp(tips[k], (1.0 - along) * 0.42)
		var t_pt: Vector3 = tips[k]
		_imm.surface_set_color(base_col)
		_imm.surface_add_vertex(b_pt)
		_imm.surface_set_color(tip_col)
		_imm.surface_add_vertex(t_pt)
	_imm.surface_end()
