@tool
extends Node3D
class_name PsxLightShaft

# Authentic PS1 / N64 Fake 3D Volumetric Light Shaft (3xiled4ever + Legend 64 + Ghibli warmth)
# Extrudes a low-poly cone or rectangular window frustum with linear UV alpha gradient
# (luminous at origin -> 0.0 transparent at far end), unshaded additive blend, ZERO modern volumetric
# raymarching or shadow maps. Optional 30 TPS pixel dust/spirit motes float gently inside the ray.

static var _cached_beam_tex: ImageTexture = null
static var _cached_mote_tex: ImageTexture = null

@export_enum("cone", "frustum") var shaft_shape: String = "cone":
	set(v):
		shaft_shape = v
		_rebuild()
@export var light_color: Color = Color(1.0, 0.84, 0.52, 1.0):
	set(v):
		light_color = v
		_rebuild()
@export_range(0.02, 0.75) var beam_alpha: float = 0.22:
	set(v):
		beam_alpha = v
		_rebuild()
@export var length: float = 3.4:
	set(v):
		length = maxf(0.3, v)
		_rebuild()
@export var top_size: Vector2 = Vector2(0.22, 0.22):
	set(v):
		top_size = Vector2(maxf(0.04, v.x), maxf(0.04, v.y))
		_rebuild()
@export var bottom_size: Vector2 = Vector2(1.65, 1.65):
	set(v):
		bottom_size = Vector2(maxf(0.08, v.x), maxf(0.08, v.y))
		_rebuild()
@export var radial_segments: int = 6:
	set(v):
		radial_segments = clampi(v, 4, 10)
		_rebuild()
@export var spawn_dust_motes: bool = true:
	set(v):
		spawn_dust_motes = v
		_rebuild()
@export var mote_count: int = 8:
	set(v):
		mote_count = clampi(v, 0, 20)
		_rebuild()

var _pulse_tick: int = 0
var _beam_mat: StandardMaterial3D = null


func _ready() -> void:
	_rebuild()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _beam_mat == null:
		return
	_pulse_tick += 1
	# Gentle breathing shimmer at 30 TPS (subtle mythical alive warmth)
	var breathe := 1.0 + 0.07 * sin(float(_pulse_tick) * 0.085)
	_beam_mat.albedo_color = Color(light_color.r, light_color.g, light_color.b, clampf(beam_alpha * breathe, 0.0, 0.85))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var mesh := _build_shaft_mesh()
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_texture = _get_beam_gradient_texture()
	_beam_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(light_color.r, light_color.g, light_color.b, beam_alpha)

	var mi := MeshInstance3D.new()
	mi.name = "LightShaftMesh"
	mi.mesh = mesh
	mi.material_override = _beam_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	if spawn_dust_motes and mote_count > 0:
		var motes := CPUParticles3D.new()
		motes.name = "ShaftDustMotes"
		motes.amount = mote_count
		motes.lifetime = 3.2
		motes.fixed_fps = 30
		motes.preprocess = 1.5
		motes.position = Vector3(0.0, -length * 0.45, 0.0)
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(bottom_size.x * 0.28, length * 0.38, bottom_size.y * 0.28)
		motes.direction = Vector3(0.0, 0.4, 0.0)
		motes.spread = 85.0
		motes.gravity = Vector3(0.0, 0.03, 0.0)
		motes.initial_velocity_min = 0.04
		motes.initial_velocity_max = 0.12

		var qm := QuadMesh.new()
		qm.size = Vector2(0.055, 0.055)
		var mmat := StandardMaterial3D.new()
		mmat.albedo_texture = _get_mote_texture()
		mmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mmat.albedo_color = Color(light_color.r, light_color.g, light_color.b, clampf(beam_alpha * 1.9, 0.25, 0.72))
		qm.material = mmat
		motes.mesh = qm
		add_child(motes)


func _build_shaft_mesh() -> ArrayMesh:
	# Extrudes cleanly from y = 0 (source origin, UV.y = 0 bright) down to y = -length (UV.y = 1 transparent)!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var top_ring: Array[Vector3] = []
	var bot_ring: Array[Vector3] = []

	if shaft_shape == "frustum":
		var tw := top_size.x * 0.5
		var td := top_size.y * 0.5
		var bw := bottom_size.x * 0.5
		var bd := bottom_size.y * 0.5
		top_ring = [
			Vector3(-tw, 0.0, -td),
			Vector3(tw, 0.0, -td),
			Vector3(tw, 0.0, td),
			Vector3(-tw, 0.0, td),
		]
		bot_ring = [
			Vector3(-bw, -length, -bd),
			Vector3(bw, -length, -bd),
			Vector3(bw, -length, bd),
			Vector3(-bw, -length, bd),
		]
	else:
		var segs := maxi(4, radial_segments)
		for i in range(segs):
			var ang := (TAU / float(segs)) * float(i)
			var ca := cos(ang)
			var sa := sin(ang)
			top_ring.append(Vector3(ca * top_size.x * 0.5, 0.0, sa * top_size.y * 0.5))
			bot_ring.append(Vector3(ca * bottom_size.x * 0.5, -length, sa * bottom_size.y * 0.5))

	var n_pts := top_ring.size()
	for i in range(n_pts):
		var ni := (i + 1) % n_pts
		var t0 := top_ring[i]
		var t1 := top_ring[ni]
		var b0 := bot_ring[i]
		var b1 := bot_ring[ni]
		var u0 := float(i) / float(n_pts)
		var u1 := float(i + 1) / float(n_pts)

		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(t0)
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(t1)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(b1)

		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(t0)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(b1)
		st.set_uv(Vector2(u0, 1.0))
		st.add_vertex(b0)

	return st.commit()


static func _get_beam_gradient_texture() -> ImageTexture:
	if _cached_beam_tex != null:
		return _cached_beam_tex
	# Crisp 16x32 Nearest PS1-style banded vertical fade gradient (subtle 4x4 Bayer dither transitions!)
	var bayer := [
		0, 8, 2, 10,
		12, 4, 14, 6,
		3, 11, 1, 9,
		15, 7, 13, 5,
	]
	var img := Image.create(16, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var v := float(y) / 31.0 # 0 at light source, 1 at floor/tip
		# Soft ramp right at source (v=0..0.08) so no razor cut on ceiling, smooth quadratic falloff to 0 at v=1
		var env := clampf(v / 0.08, 0.0, 1.0) * pow(1.0 - v, 1.65)
		for x in range(16):
			var d := (float(bayer[(y % 4) * 4 + (x % 4)]) / 16.0 - 0.5) * 0.09
			var q := clampf(floor((env + d) * 10.0 + 0.5) / 10.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, q))
	_cached_beam_tex = ImageTexture.create_from_image(img)
	return _cached_beam_tex


static func _get_mote_texture() -> ImageTexture:
	if _cached_mote_tex != null:
		return _cached_mote_tex
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(8):
			var dx := absf(float(x) - 3.5)
			var dy := absf(float(y) - 3.5)
			var a := 1.0 if (dx + dy <= 2.4) else (0.45 if (dx + dy <= 3.4) else 0.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_cached_mote_tex = ImageTexture.create_from_image(img)
	return _cached_mote_tex
