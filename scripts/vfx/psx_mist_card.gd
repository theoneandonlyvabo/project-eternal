@tool
extends Node3D
class_name PsxMistCard

# Layered Low-Lying PS1 / N64 Mythical Mist Cards (Legend 64 + Spirited Away / Liurnia twilight mist)
# Renders 2..3 crossed translucent PSX-dithered mist planes that drift gently at 30 TPS,
# hugging cliff bases, ancient ruins, lakes, and Soul Shrines with zero modern volumetric cost.

static var _cached_mist_tex: ImageTexture = null

@export var mist_color: Color = Color(0.46, 0.68, 0.72, 1.0):
	set(v):
		mist_color = v
		_rebuild()
@export_range(0.02, 0.65) var mist_alpha: float = 0.24:
	set(v):
		mist_alpha = v
		_rebuild()
@export var card_size: Vector2 = Vector2(9.0, 3.2):
	set(v):
		card_size = Vector2(maxf(0.5, v.x), maxf(0.3, v.y))
		_rebuild()
@export var layer_count: int = 2:
	set(v):
		layer_count = clampi(v, 1, 3)
		_rebuild()
@export var drift_speed: float = 0.018
@export var additive_glow: bool = false:
	set(v):
		additive_glow = v
		_rebuild()

var _mats: Array[StandardMaterial3D] = []
var _drift_phase: float = 0.0


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _mats.is_empty():
		return
	_drift_phase += delta * drift_speed
	for i in range(_mats.size()):
		var dir := 1.0 if (i % 2 == 0) else -0.78
		_mats[i].uv1_offset = Vector3(fmod(_drift_phase * dir + float(i) * 0.37, 1.0), 0.0, 0.0)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_mats.clear()

	var tex := _get_mist_texture()
	for i in range(layer_count):
		var mi := MeshInstance3D.new()
		mi.name = "MistRibbon_%d" % i
		var qm := QuadMesh.new()
		qm.size = card_size
		mi.mesh = qm

		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive_glow else BaseMaterial3D.BLEND_MODE_MIX
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(mist_color.r, mist_color.g, mist_color.b, mist_alpha)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Crossed ribbon angles so mist reads softly from every 360-degree camera angle!
		var angle := (PI / float(maxi(1, layer_count))) * float(i)
		mi.position = Vector3(0.0, card_size.y * 0.44, 0.0)
		mi.rotation = Vector3(0.0, angle, 0.0)
		add_child(mi)
		_mats.append(mat)


static func _get_mist_texture() -> ImageTexture:
	if _cached_mist_tex != null:
		return _cached_mist_tex
	# 64x32 Nearest seamless-X PSX dithered cloud/mist wisp band (fades smoothly to 0 at top & bottom)
	var bayer := [
		0, 8, 2, 10,
		12, 4, 14, 6,
		3, 11, 1, 9,
		15, 7, 13, 5,
	]
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var v := float(y) / 31.0 # 0 top, 1 bottom
		# Billowing lower mist bell curve: denser in lower-mid, fading gently to 0 at top & bottom edge
		var vert_env := sin(clampf(v, 0.0, 1.0) * PI) * lerpf(0.55, 1.0, v)
		for x in range(64):
			var u := float(x) / 64.0
			# Periodic seamless-X multi-wave cloud wisps
			var w1 := 0.5 + 0.5 * sin(u * TAU * 2.0 + v * 2.4)
			var w2 := 0.5 + 0.5 * cos(u * TAU * 3.0 - v * 3.8 + 1.1)
			var w3 := 0.5 + 0.5 * sin(u * TAU * 5.0 + v * 1.7 + 2.3)
			var cloud := w1 * 0.52 + w2 * 0.32 + w3 * 0.16
			var raw_a := clampf(vert_env * (0.28 + cloud * 0.85) - 0.16, 0.0, 1.0)
			var d := (float(bayer[(y % 4) * 4 + (x % 4)]) / 16.0 - 0.5) * 0.11
			var q := clampf(floor((raw_a + d) * 6.0 + 0.5) / 6.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, q))
	_cached_mist_tex = ImageTexture.create_from_image(img)
	return _cached_mist_tex
