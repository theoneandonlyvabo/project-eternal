extends CharacterBody3D

@export_group("Movement")
@export var walk_speed: float = 2.6
@export var jog_speed: float = 5.4
@export var sprint_speed: float = 8.6
@export var jump_velocity: float = 6.8
@export var ground_accel: float = 12.0
@export var ground_decel: float = 14.0
@export var air_accel: float = 4.5
@export var turn_speed: float = 10.0

@export_group("Third-Person Camera")
@export var mouse_sensitivity: float = 0.0028
@export var camera_height: float = 1.55
@export var shoulder_offset: float = 0.35
@export var camera_follow_speed: float = 14.0
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 42.0
@export var default_zoom: float = 4.6
@export var min_zoom: float = 2.6
@export var max_zoom: float = 8.0
@export var zoom_step: float = 0.55
@export var base_fov: float = 68.0
@export var sprint_fov: float = 74.0

@onready var visual: Node3D = $Visual
@onready var body_pivot: Node3D = $Visual/BodyPivot
@onready var left_arm: Node3D = $Visual/BodyPivot/LeftArmPivot
@onready var right_arm: Node3D = $Visual/BodyPivot/RightArmPivot
@onready var left_leg: Node3D = $Visual/BodyPivot/LeftLegPivot
@onready var right_leg: Node3D = $Visual/BodyPivot/RightLegPivot
@onready var cape_pivot: Node3D = $Visual/BodyPivot/CapePivot

@onready var camera_yaw: Node3D = $CameraYaw
@onready var camera_pitch: Node3D = $CameraYaw/CameraPitch
@onready var spring_arm: SpringArm3D = $CameraYaw/CameraPitch/SpringArm3D
@onready var camera: Camera3D = $CameraYaw/CameraPitch/SpringArm3D/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _target_zoom: float = 4.6
var _anim_time: float = 0.0
var _base_body_y: float = 0.88


func _ready() -> void:
	_target_zoom = default_zoom
	_base_body_y = body_pivot.position.y
	camera_pitch.position.x = shoulder_offset
	spring_arm.spring_length = default_zoom
	spring_arm.add_excluded_object(get_rid())

	camera_yaw.top_level = true
	camera_yaw.global_position = _get_camera_anchor()

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		camera_yaw.rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pitch.rotation.x = clamp(
			camera_pitch.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)

	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE and event.button_index == MOUSE_BUTTON_LEFT:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = clamp(_target_zoom - zoom_step, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = clamp(_target_zoom + zoom_step, min_zoom, max_zoom)

	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var cam_basis := Basis(Vector3.UP, camera_yaw.rotation.y)
	var direction := (cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_walking := Input.is_key_pressed(KEY_ALT)
	var is_sprinting := Input.is_action_pressed("sprint") and direction != Vector3.ZERO and not is_walking
	var target_speed := walk_speed if is_walking else (sprint_speed if is_sprinting else jog_speed)

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	if direction != Vector3.ZERO:
		var accel := ground_accel if is_on_floor() else air_accel
		horiz_vel = horiz_vel.lerp(direction * target_speed, clampf(accel * delta, 0.0, 1.0))
		var target_yaw := atan2(direction.x, direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	else:
		var decel := ground_decel if is_on_floor() else air_accel * 0.4
		horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(decel * delta, 0.0, 1.0))

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	move_and_slide()
	_update_camera(delta, is_sprinting and horiz_vel.length() > jog_speed * 0.9)
	_update_procedural_anim(delta, horiz_vel.length())


func _get_camera_anchor() -> Vector3:
	return global_position + Vector3(0.0, camera_height, 0.0)


func _update_camera(delta: float, sprinting: bool) -> void:
	var target_pos := _get_camera_anchor()
	var follow_t := clampf(camera_follow_speed * delta, 0.0, 1.0)
	camera_yaw.global_position = camera_yaw.global_position.lerp(target_pos, follow_t)

	camera_pitch.position.x = lerpf(camera_pitch.position.x, shoulder_offset, clampf(10.0 * delta, 0.0, 1.0))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_zoom, clampf(10.0 * delta, 0.0, 1.0))

	var target_fov := sprint_fov if sprinting else base_fov
	camera.fov = lerpf(camera.fov, target_fov, clampf(6.0 * delta, 0.0, 1.0))


func _update_procedural_anim(delta: float, horiz_speed: float) -> void:
	var move_ratio := clampf(horiz_speed / sprint_speed, 0.0, 1.0)
	var blend_t := clampf(12.0 * delta, 0.0, 1.0)

	if not is_on_floor():
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.35, blend_t)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, -0.25, blend_t)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.45, blend_t)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.45, blend_t)
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, 0.08, blend_t)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.55, blend_t)
		return

	if horiz_speed > 0.25:
		var cadence := lerpf(6.0, 11.5, move_ratio)
		_anim_time += delta * cadence
		var swing := sin(_anim_time)
		var leg_amp := lerpf(0.32, 0.78, move_ratio)
		var arm_amp := lerpf(0.26, 0.68, move_ratio)

		left_leg.rotation.x = lerpf(left_leg.rotation.x, swing * leg_amp, blend_t)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, -swing * leg_amp, blend_t)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, -swing * arm_amp, blend_t)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, swing * arm_amp, blend_t)

		var bob := absf(sin(_anim_time)) * lerpf(0.025, 0.07, move_ratio)
		body_pivot.position.y = lerpf(body_pivot.position.y, _base_body_y + bob, blend_t)
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, lerpf(0.04, 0.14, move_ratio), blend_t)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, lerpf(0.18, 0.48, move_ratio) + absf(swing) * 0.08, blend_t)
	else:
		_anim_time += delta * 2.0
		var breath := sin(_anim_time) * 0.015
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, blend_t)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, blend_t)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, breath * 1.5, blend_t)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -breath * 1.5, blend_t)
		body_pivot.position.y = lerpf(body_pivot.position.y, _base_body_y + breath, blend_t)
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, 0.0, blend_t)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.12 + breath * 1.5, blend_t)
