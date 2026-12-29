extends Node3D
class_name PsxTraversalDust

# Ultra-lightweight 1-draw-call pooled 30 TPS PSX footstep, jump, landing & roll dust VFX.
# Built for low-spec / potato GPUs: zero dynamic lights, zero alpha-blend overdraw, zero
# per-frame allocations — a single recycled 18-slot MultiMeshInstance3D with opaque PS1 cubes
# that expand briefly and shrink cleanly to zero in world space.

const POOL_SIZE: int = 18

var _mmi: MultiMeshInstance3D = null
var _mm: MultiMesh = null
var _cursor: int = 0
var _active_count: int = 0

var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _age: PackedInt32Array = PackedInt32Array()
var _life: PackedInt32Array = PackedInt32Array()
var _base_scale: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _col: PackedColorArray = PackedColorArray()


func _ready() -> void:
	top_level = true
	_pos.resize(POOL_SIZE)
	_vel.resize(POOL_SIZE)
	_age.resize(POOL_SIZE)
	_life.resize(POOL_SIZE)
	_base_scale.resize(POOL_SIZE)
	_spin.resize(POOL_SIZE)
	_col.resize(POOL_SIZE)
	for i in range(POOL_SIZE):
		_life[i] = 0
		_age[i] = 0

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.instance_count = POOL_SIZE

	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.20, 0.24)
	_mm.mesh = bm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color.WHITE

	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "TraversalDustMMI"
	_mmi.multimesh = _mm
	_mmi.material_override = mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.visible = false
	add_child(_mmi)

	var zero_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in range(POOL_SIZE):
		_mm.set_instance_transform(i, zero_xf)
		_mm.set_instance_color(i, Color(0.76, 0.72, 0.62, 1.0))


func emit_step_puff(world_pos: Vector3, move_dir: Vector3, tint: Color = Color(0.72, 0.68, 0.56)) -> void:
	var back := -move_dir.normalized() if move_dir.length_squared() > 0.01 else Vector3.ZERO
	var side := Vector3(-back.z, 0.0, back.x)
	var sign_f := 1.0 if (_cursor % 2 == 0) else -1.0
	_spawn_slot(
		world_pos + Vector3(0.0, 0.08, 0.0) + side * (0.14 * sign_f),
		back * 0.65 + side * (0.28 * sign_f) + Vector3(0.0, 0.75, 0.0),
		9,
		0.72,
		tint
	)


func emit_jump_burst(world_pos: Vector3, tint: Color = Color(0.74, 0.70, 0.58)) -> void:
	for i in range(3):
		var ang := (float(i) / 3.0) * TAU + float(_cursor) * 0.5
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_spawn_slot(
			world_pos + dir * 0.20 + Vector3(0.0, 0.08, 0.0),
			dir * 1.15 + Vector3(0.0, 0.55, 0.0),
			10,
			0.88,
			tint
		)


func emit_land_burst(world_pos: Vector3, intensity: float = 1.0, tint: Color = Color(0.72, 0.67, 0.54)) -> void:
	var count := clampi(int(roundf(3.0 + intensity * 3.0)), 3, 6)
	var spd := lerpf(1.1, 2.2, clampf(intensity, 0.0, 1.5))
	var sc := lerpf(0.82, 1.35, clampf(intensity, 0.0, 1.5))
	for i in range(count):
		var ang := (float(i) / float(count)) * TAU + 0.35
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_spawn_slot(
			world_pos + dir * 0.24 + Vector3(0.0, 0.09, 0.0),
			dir * spd + Vector3(0.0, 0.45 + intensity * 0.35, 0.0),
			11 + (i % 3),
			sc,
			tint
		)


func emit_roll_burst(world_pos: Vector3, roll_dir: Vector3, tint: Color = Color(0.74, 0.69, 0.56)) -> void:
	var back := -roll_dir.normalized() if roll_dir.length_squared() > 0.01 else Vector3.BACK
	var side := Vector3(-back.z, 0.0, back.x)
	for i in range(4):
		var s := (float(i) - 1.5) * 0.48
		_spawn_slot(
			world_pos + Vector3(0.0, 0.10, 0.0) + side * (s * 0.32),
			back * (1.25 + float(i % 2) * 0.4) + side * s + Vector3(0.0, 0.65, 0.0),
			11,
			0.95,
			tint
		)


func _spawn_slot(p: Vector3, v: Vector3, life_ticks: int, sc: float, tint: Color) -> void:
	if _mm == null:
		return
	var idx := _cursor
	_cursor = (_cursor + 1) % POOL_SIZE
	if _life[idx] <= 0:
		_active_count += 1
	_pos[idx] = p
	_vel[idx] = v
	_age[idx] = 0
	_life[idx] = life_ticks
	_base_scale[idx] = sc
	_spin[idx] = float(idx) * 0.7
	_col[idx] = tint
	if _mmi and not _mmi.visible:
		_mmi.visible = true


func _physics_process(delta: float) -> void:
	if _active_count <= 0 or _mm == null:
		return
	var alive := 0
	for i in range(POOL_SIZE):
		var lf := _life[i]
		if lf <= 0:
			continue
		var a := _age[i] + 1
		_age[i] = a
		if a >= lf:
			_life[i] = 0
			_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		alive += 1
		var v := _vel[i]
		v.x *= 0.86
		v.z *= 0.86
		v.y = lerpf(v.y, 0.22, 0.18)
		_vel[i] = v
		var p := _pos[i] + v * delta
		_pos[i] = p

		var t := float(a) / float(lf)
		# Quick pop-in over first 20%, smooth taper to 0 over remaining 80%
		var env := (t / 0.20) if t < 0.20 else (1.0 - (t - 0.20) / 0.80)
		var s := maxf(0.01, _base_scale[i] * env)
		var rot := _spin[i] + t * 1.4
		var b := Basis(Vector3.UP, rot).scaled(Vector3(s, s * 0.85, s))
		_mm.set_instance_transform(i, Transform3D(b, p))
		var fade_col := _col[i].lerp(Color(0.56, 0.58, 0.50), t * 0.45)
		_mm.set_instance_color(i, fade_col)

	_active_count = alive
	if _active_count == 0 and _mmi:
		_mmi.visible = false
