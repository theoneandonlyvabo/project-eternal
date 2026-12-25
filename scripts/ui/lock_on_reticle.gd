extends Control
class_name LockOnReticle

# Spatial world-space lock-on indicator: crisp white circle projected onto the locked enemy's torso.
var _target: Node3D = null
var _camera: Camera3D = null
var _pulse_tick: int = 0
var _pop_ticks: int = 0
var _screen_pos: Vector2 = Vector2.ZERO
var _visible_on_screen: bool = false


func set_lock_target(target: Node3D, cam: Camera3D) -> void:
	var changed := _target != target
	_target = target
	_camera = cam
	if changed and _target != null:
		_pop_ticks = 6
	_update_projection()
	queue_redraw()


func _physics_process(_delta: float) -> void:
	_pulse_tick += 1
	if _pop_ticks > 0:
		_pop_ticks -= 1
	if _target != null:
		_update_projection()
		queue_redraw()
	elif _visible_on_screen:
		_visible_on_screen = false
		queue_redraw()


func _update_projection() -> void:
	if _target == null or not is_instance_valid(_target) or _camera == null or not is_instance_valid(_camera):
		_visible_on_screen = false
		return
	if _target.has_method("is_dead") and bool(_target.is_dead()):
		_visible_on_screen = false
		return
	var chest_world: Vector3 = _target.get_lock_on_position() if _target.has_method("get_lock_on_position") else (_target.global_position + Vector3(0.0, 1.32, 0.0))
	if _camera.is_position_behind(chest_world):
		_visible_on_screen = false
		return
	_screen_pos = _camera.unproject_position(chest_world)
	_visible_on_screen = true


func _draw() -> void:
	if not _visible_on_screen:
		return
	var pop := 1.0 + (float(_pop_ticks) / 6.0) * 0.45
	var pulse := 1.0 + 0.08 * sin(float(_pulse_tick) * 0.28)
	var ring_r := 11.5 * pop * pulse
	var dot_r := 4.8 * pop

	# Soft dark halo behind white reticle so it stays readable over bright greybox or sky
	draw_circle(_screen_pos, dot_r + 2.2, Color(0.0, 0.0, 0.0, 0.58))
	draw_arc(_screen_pos, ring_r + 1.0, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, 0.45), 2.4)

	# Crisp white torso dot ("bulet putih") + delicate outer white ring
	draw_circle(_screen_pos, dot_r, Color(1.0, 1.0, 1.0, 0.98))
	draw_arc(_screen_pos, ring_r, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.78), 1.5)
