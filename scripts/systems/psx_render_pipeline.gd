extends CanvasLayer

# Global Crisp PSX Render Pipeline Autoload (CanvasLayer layer = 1)
# Sits directly above the 3D world and strictly beneath all native-res UI layers (PlayerHUD=8..DeathOverlay=24).
# Cycles live with F6: CRISP 360p (default) -> RETRO 270p -> RAW 240p -> NATIVE OFF.

signal preset_changed(preset_id: String, preset_label: String)

const PSX_POST_SHADER_PATH := "res://assets/shaders/psx_post_process.gdshader"

const PRESETS: Array[Dictionary] = [
	{
		"id": "crisp_360p",
		"label": "CRISP 360p (640x360)",
		"enabled": true,
		"virtual_height": 360.0,
		"color_levels": 28.0,
		"dither_strength": 0.55,
		"contrast": 1.08,
		"saturation": 1.06,
		"shadow_crush": 0.022,
	},
	{
		"id": "retro_270p",
		"label": "RETRO 270p (480x270)",
		"enabled": true,
		"virtual_height": 270.0,
		"color_levels": 20.0,
		"dither_strength": 0.72,
		"contrast": 1.10,
		"saturation": 1.08,
		"shadow_crush": 0.028,
	},
	{
		"id": "raw_240p",
		"label": "RAW 240p (15-BIT PSX)",
		"enabled": true,
		"virtual_height": 240.0,
		"color_levels": 16.0,
		"dither_strength": 0.85,
		"contrast": 1.12,
		"saturation": 1.08,
		"shadow_crush": 0.032,
	},
	{
		"id": "native",
		"label": "NATIVE (PSX PASS OFF)",
		"enabled": false,
		"virtual_height": 0.0,
		"color_levels": 256.0,
		"dither_strength": 0.0,
		"contrast": 1.0,
		"saturation": 1.0,
		"shadow_crush": 0.0,
	},
]

var _overlay: ColorRect = null
var _mat: ShaderMaterial = null
var _preset_index: int = 0


func _ready() -> void:
	layer = 1
	_enforce_crisp_viewport_aa()
	_build_overlay()
	apply_preset_index(0, false)


func _enforce_crisp_viewport_aa() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.name = "PsxPostOverlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.focus_mode = Control.FOCUS_NONE
	_overlay.color = Color.WHITE

	var sh := load(PSX_POST_SHADER_PATH) as Shader
	if sh != null:
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_overlay.material = _mat
	add_child(_overlay)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_F6:
			cycle_preset()
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()


func cycle_preset() -> String:
	var next_idx := (_preset_index + 1) % PRESETS.size()
	apply_preset_index(next_idx, true)
	return get_preset_id()


func set_preset(preset_id: String, emit_signal_flag: bool = true) -> bool:
	for i in range(PRESETS.size()):
		if str(PRESETS[i]["id"]) == preset_id:
			apply_preset_index(i, emit_signal_flag)
			return true
	return false


func apply_preset_index(idx: int, emit_signal_flag: bool = true) -> void:
	_preset_index = clampi(idx, 0, PRESETS.size() - 1)
	var p: Dictionary = PRESETS[_preset_index]
	var is_on := bool(p["enabled"])
	if _overlay != null:
		_overlay.visible = is_on
	if _mat != null:
		_mat.set_shader_parameter("enabled", is_on)
		_mat.set_shader_parameter("virtual_height", float(p["virtual_height"]))
		_mat.set_shader_parameter("color_levels", float(p["color_levels"]))
		_mat.set_shader_parameter("dither_strength", float(p["dither_strength"]))
		_mat.set_shader_parameter("contrast", float(p["contrast"]))
		_mat.set_shader_parameter("saturation", float(p["saturation"]))
		_mat.set_shader_parameter("shadow_crush", float(p["shadow_crush"]))
	if emit_signal_flag:
		preset_changed.emit(str(p["id"]), str(p["label"]))


func get_preset_id() -> String:
	return str(PRESETS[_preset_index]["id"])


func get_preset_label() -> String:
	return str(PRESETS[_preset_index]["label"])


func is_psx_pass_enabled() -> bool:
	return bool(PRESETS[_preset_index]["enabled"])


func get_shader_param(param_name: String) -> Variant:
	if _mat == null:
		return null
	return _mat.get_shader_parameter(param_name)
