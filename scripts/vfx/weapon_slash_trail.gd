extends MeshInstance3D
class_name WeaponSlashTrail

# Curved PSX/Souls Weapon Slash Trail Ribbon VFX (30 TPS locked with Catmull-Rom arc subdivision).
# Hooks directly into Skeleton3D.skeleton_updated (AFTER AnimationTree, TwoHandGripIK, and BoneAttachment3D)
# with global_transform = Transform3D.IDENTITY so the ribbon leading edge stays dead-on the live
# world-space blade with ZERO spawn offset and ZERO animation lag!

const MAX_SAMPLES: int = 10
const SUBDIVISIONS_PER_SPAN: int = 4

var _imm: ImmediateMesh = null
var _mat: StandardMaterial3D = null
var _emitting: bool = false
var _hit_stop_paused: bool = false
var _trail_color: Color = Color(0.95, 0.96, 1.0, 0.84)
var _trail_tail_color: Color = Color(0.56, 0.64, 0.76, 0.0)
var _sample_life_ticks: int = 7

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
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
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


func _on_skeleton_updated() -> void:
	_sample_live_blade()


func _process(_delta: float) -> void:
	# Fallback & tail fade driver (runs strictly AFTER physics + AnimationTree + Skeleton3D + BoneAttachment3D!)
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
	# Age existing samples strictly ONCE per 30 TPS physics tick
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
			# Same tick post-bone update: snap leading edge directly to the final live blade position!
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
	# Always enforce world-origin identity transform since vertices are written directly in world space!
	global_transform = Transform3D.IDENTITY
	_imm.clear_surfaces()
	var n := _samples.size()
	if n < 2:
		return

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

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	for k in range(total):
		var along := float(k) / float(total - 1)
		var life_a: float = alphas[k]
		var edge_a := pow(along, 1.35) * life_a * _trail_color.a
		var root_a := edge_a * 0.14
		var tip_col := _trail_tail_color.lerp(_trail_color, along)
		tip_col.a = edge_a
		var base_col := Color(_trail_tail_color.r, _trail_tail_color.g, _trail_tail_color.b, root_a)

		var b_pt: Vector3 = bases[k].lerp(tips[k], (1.0 - along) * 0.42)
		var t_pt: Vector3 = tips[k]
		_imm.surface_set_color(base_col)
		_imm.surface_add_vertex(b_pt)
		_imm.surface_set_color(tip_col)
		_imm.surface_add_vertex(t_pt)
	_imm.surface_end()
