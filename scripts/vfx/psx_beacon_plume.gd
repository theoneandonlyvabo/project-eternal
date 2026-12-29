@tool
extends Node3D
class_name PsxBeaconPlume

# Ultra-lightweight 1-draw-call rising PSX environmental landmark cue (hearth chimney smoke,
# emerald Soul Shrine wisp column, or haunted chapel/abbey spire vapor).
# Designed to guide player curiosity organically through PS1 depth fog without GPS clutter:
#   - 1 MultiMeshInstance3D (opaque/unshaded boxy PSX puffs tapering to 0 -> zero alpha overdraw!)
#   - Deterministic 30 TPS animation; automatically freezes when parent POI is culled outside radius!

@export var plume_height: float = 16.0
@export var puff_count: int = 9
@export var base_radius: float = 0.52
@export var top_radius: float = 1.65
@export var rise_speed: float = 0.14
@export var wind_drift: Vector2 = Vector2(2.6, 1.4)
@export var base_color: Color = Color(0.84, 0.82, 0.74, 1.0)
@export var tip_color: Color = Color(0.66, 0.69, 0.58, 1.0)
@export var seed_offset: float = 0.0

var _mmi: MultiMeshInstance3D = null
var _mm: MultiMesh = null
var _phase: float = 0.0


func _ready() -> void:
	_build_plume()


static func create_plume(
	parent: Node3D,
	local_pos: Vector3,
	node_name: String,
	height_m: float,
	col_base: Color,
	col_tip: Color,
	b_rad: float = 0.48,
	t_rad: float = 1.55,
	drift: Vector2 = Vector2(2.4, 1.2),
	count: int = 9,
	speed: float = 0.13
) -> PsxBeaconPlume:
	var pl := PsxBeaconPlume.new()
	pl.name = node_name
	pl.position = local_pos
	pl.plume_height = height_m
	pl.base_color = col_base
	pl.tip_color = col_tip
	pl.base_radius = b_rad
	pl.top_radius = t_rad
	pl.wind_drift = drift
	pl.puff_count = clampi(count, 4, 16)
	pl.rise_speed = speed
	pl.seed_offset = float(abs(node_name.hash()) % 97) * 0.13
	parent.add_child(pl)
	return pl


func _build_plume() -> void:
	if _mmi != null and is_instance_valid(_mmi):
		_mmi.queue_free()

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.instance_count = puff_count

	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.85, 1.0)
	_mm.mesh = bm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color.WHITE

	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "BeaconPlumeMMI"
	_mmi.multimesh = _mm
	_mmi.material_override = mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mmi)

	_update_instances()


func _physics_process(delta: float) -> void:
	if _mm == null:
		return
	_phase = fposmod(_phase + delta * rise_speed, 1.0)
	_update_instances()


func _update_instances() -> void:
	if _mm == null or puff_count <= 0:
		return
	var inv_n := 1.0 / float(puff_count)
	for i in range(puff_count):
		var t := fposmod(_phase + float(i) * inv_n, 1.0)
		var y := t * plume_height
		var sway_ang := t * TAU * 1.4 + seed_offset + float(i) * 0.85
		var sway_r := 0.25 + t * 0.95
		var x := wind_drift.x * (t * t) + cos(sway_ang) * sway_r
		var z := wind_drift.y * (t * t) + sin(sway_ang * 0.83) * sway_r
		# Crisp fade-in at chimney lip (0..0.12) and taper smoothly to 0 at top (0.72..1.0)
		var env := 1.0
		if t < 0.12:
			env = t / 0.12
		elif t > 0.72:
			env = (1.0 - t) / 0.28
		var r := lerpf(base_radius, top_radius, t) * maxf(0.01, env)
		var b := Basis(Vector3.UP, sway_ang * 0.5).rotated(Vector3.RIGHT, sin(sway_ang) * 0.28).scaled(Vector3(r, r * 0.82, r))
		_mm.set_instance_transform(i, Transform3D(b, Vector3(x, y, z)))
		_mm.set_instance_color(i, base_color.lerp(tip_color, t))
