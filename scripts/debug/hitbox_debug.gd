extends RefCounted

# Shared debug visualization state & lightweight static bridge to the DebugConsole autoload.
# Default OFF during normal gameplay; activated together with Console Log & FPS/Clock overlay via backtick (`).
static var enabled: bool = false
static var console_active: bool = false
static var console_typing: bool = false
static var _console_node: Node = null

const COL_HURTBOX_PLAYER := Color(0.18, 0.92, 0.45, 0.24)
const COL_HURTBOX_IFRAME := Color(0.12, 0.86, 1.0, 0.36)
const COL_HURTBOX_RECOVERY := Color(1.0, 0.68, 0.14, 0.30)
const COL_HURTBOX_PARRY := Color(1.0, 0.92, 0.24, 0.42)
const COL_HURTBOX_ENEMY := Color(1.0, 0.58, 0.16, 0.22)
const COL_HURTBOX_HIT_FLASH := Color(1.0, 1.0, 1.0, 0.46)
const COL_HITBOX_WINDUP := Color(1.0, 0.55, 0.15, 0.14)
const COL_HITBOX_ACTIVE := Color(1.0, 0.12, 0.16, 0.42)


static func register_console(node: Node) -> void:
	_console_node = node


static func unregister_console(node: Node) -> void:
	if _console_node == node:
		_console_node = null
		console_active = false
		console_typing = false


static func is_debug_mode() -> bool:
	return console_active


static func is_typing_command() -> bool:
	return console_active and console_typing


static func set_debug_mode(active: bool) -> void:
	if _console_node != null and is_instance_valid(_console_node) and _console_node.has_method("set_debug_mode"):
		_console_node.call("set_debug_mode", active)
	else:
		console_active = active
		enabled = active
		if not active:
			console_typing = false


static func toggle_debug_mode() -> bool:
	if _console_node != null and is_instance_valid(_console_node) and _console_node.has_method("toggle_debug_mode"):
		return bool(_console_node.call("toggle_debug_mode"))
	set_debug_mode(not console_active)
	return console_active


static func log(tag: String, message: String) -> void:
	if _console_node != null and is_instance_valid(_console_node) and _console_node.has_method("log_event"):
		_console_node.call("log_event", tag, message)


static func make_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mat.albedo_color = col
	return mat


static func create_capsule_mesh(radius: float, height: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius + 0.02
	cm.height = height + 0.02
	cm.radial_segments = 14
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = make_mat(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func create_sphere_mesh(radius: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = make_mat(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
