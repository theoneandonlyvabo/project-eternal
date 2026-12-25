extends Control
class_name MinimapWidget

@export var radar_range: float = 34.0

var _player: Node3D = null
var _player_yaw: float = PI
var _cam_fwd_2d: Vector2 = Vector2(0.0, -1.0)
var _pulse_tick: int = 0


func set_tracking_target(player: Node3D, visual_yaw: float, cam_fwd_3d: Vector3) -> void:
	_player = player
	_player_yaw = visual_yaw
	var cf := Vector2(cam_fwd_3d.x, cam_fwd_3d.z)
	if cf.length_squared() > 0.001:
		_cam_fwd_2d = cf.normalized()


func _physics_process(_delta: float) -> void:
	_pulse_tick += 1
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var sz := size
	if sz.x <= 4.0 or sz.y <= 4.0:
		return
	var center := sz * 0.5
	var radius := minf(sz.x, sz.y) * 0.5 - 6.0

	# 1. Dark obsidian radar background & subtle brass concentric range rings
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.030, 0.040, 0.048, 0.90), true)
	draw_circle(center, radius, Color(0.048, 0.064, 0.074, 0.92))
	draw_arc(center, radius * 0.5, 0.0, TAU, 32, Color(0.46, 0.52, 0.48, 0.22), 1.0)
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.68, 0.60, 0.42, 0.55), 1.2)
	# Crosshair axes
	draw_line(center + Vector2(-radius, 0.0), center + Vector2(radius, 0.0), Color(0.46, 0.52, 0.48, 0.16), 1.0)
	draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, radius), Color(0.46, 0.52, 0.48, 0.16), 1.0)

	# 2. Subtle camera view cone from center
	var cone_angle := atan2(_cam_fwd_2d.y, _cam_fwd_2d.x)
	var half_fov := deg_to_rad(28.0)
	var cone_pts := PackedVector2Array([
		center,
		center + Vector2(cos(cone_angle - half_fov), sin(cone_angle - half_fov)) * (radius * 0.68),
		center + Vector2(cos(cone_angle), sin(cone_angle)) * (radius * 0.76),
		center + Vector2(cos(cone_angle + half_fov), sin(cone_angle + half_fov)) * (radius * 0.68),
	])
	draw_colored_polygon(cone_pts, Color(0.76, 0.84, 0.80, 0.09))

	if _player != null and is_instance_valid(_player):
		var p_pos := _player.global_position
		var scale_px := (radius - 6.0) / maxf(1.0, radar_range)

		# 3. Pickups / Chests / Weapons ("minimap_loot" group)
		for node in get_tree().get_nodes_in_group("minimap_loot"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("can_interact") and not bool(node.can_interact(_player)):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var is_boss_node := node.has_method("is_boss") and bool(node.is_boss())
			if is_boss_node:
				var clamped_b := pt
				if clamped_b.length() > radius - 5.0:
					clamped_b = clamped_b.normalized() * (radius - 5.0)
				var b_center := center + clamped_b
				var bpulse := 0.80 + 0.20 * sin(float(_pulse_tick) * 0.22)
				_draw_diamond(b_center, 6.2, Color(0.98, 0.22, 0.28, bpulse))
				_draw_diamond(b_center, 3.0, Color(0.32, 0.96, 0.78, 1.0))
			elif pt.length() <= radius - 5.0:
				_draw_diamond(center + pt, 3.4, Color(0.92, 0.82, 0.42, 0.90))

		# 4. NPCs ("npcs" group)
		for node in get_tree().get_nodes_in_group("npcs"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var is_boss_node := node.has_method("is_boss") and bool(node.is_boss())
			if is_boss_node:
				var clamped_b := pt
				if clamped_b.length() > radius - 5.0:
					clamped_b = clamped_b.normalized() * (radius - 5.0)
				var b_center := center + clamped_b
				var bpulse := 0.80 + 0.20 * sin(float(_pulse_tick) * 0.22)
				_draw_diamond(b_center, 6.2, Color(0.98, 0.22, 0.28, bpulse))
				_draw_diamond(b_center, 3.0, Color(0.32, 0.96, 0.78, 1.0))
			elif pt.length() <= radius - 5.0:
				draw_circle(center + pt, 3.6, Color(0.46, 0.78, 0.96, 0.96))
				draw_arc(center + pt, 3.8, 0.0, TAU, 12, Color(0.05, 0.08, 0.10, 0.9), 1.0)

		# 5. Soul Shrines ("soul_shrines" group — clamped to radar edge so always locatable!)
		for node in get_tree().get_nodes_in_group("soul_shrines"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var clamped := pt
			if clamped.length() > radius - 5.0:
				clamped = clamped.normalized() * (radius - 5.0)
			var pulse := 0.80 + 0.20 * sin(float(_pulse_tick) * 0.16)
			_draw_diamond(center + clamped, 5.2, Color(0.24, 0.96, 0.62, pulse))
			_draw_diamond(center + clamped, 2.4, Color(0.86, 1.0, 0.92, 1.0))

		# 6. Enemies ("enemies" group, alive only) + Vision Cone wedges
		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var is_boss_node := node.has_method("is_boss") and bool(node.is_boss())
			if is_boss_node:
				var clamped_b := pt
				if clamped_b.length() > radius - 5.0:
					clamped_b = clamped_b.normalized() * (radius - 5.0)
				var b_center := center + clamped_b
				var bpulse := 0.80 + 0.20 * sin(float(_pulse_tick) * 0.22)
				_draw_diamond(b_center, 6.2, Color(0.98, 0.22, 0.28, bpulse))
				_draw_diamond(b_center, 3.0, Color(0.32, 0.96, 0.78, 1.0))
			elif pt.length() <= radius - 5.0:
				var e_center := center + pt
				if "has_vision_cone" in node and bool(node.get("has_vision_cone")):
					var eyaw := float(node.get_facing_yaw()) if node.has_method("get_facing_yaw") else 0.0
					var vrange := float(node.get("vision_range")) * scale_px
					var vhalf := deg_to_rad(float(node.get("vision_half_angle_deg")))
					var efwd := Vector2(sin(eyaw), cos(eyaw)).normalized()
					var base_a := atan2(efwd.y, efwd.x)
					var alerted := node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player())
					var det := float(node.get_detection_ratio()) if node.has_method("get_detection_ratio") else 0.0
					var cone_col := Color(0.96, 0.24, 0.20, 0.26) if alerted else (Color(0.98, 0.80, 0.24, 0.24) if det > 0.01 else Color(0.92, 0.88, 0.50, 0.14))
					var clamped_r := minf(vrange, radius * 0.55)
					var cpts := PackedVector2Array([
						e_center,
						e_center + Vector2(cos(base_a - vhalf), sin(base_a - vhalf)) * clamped_r,
						e_center + Vector2(cos(base_a), sin(base_a)) * clamped_r,
						e_center + Vector2(cos(base_a + vhalf), sin(base_a + vhalf)) * clamped_r,
					])
					draw_colored_polygon(cpts, cone_col)
				draw_circle(e_center, 4.0, Color(0.94, 0.24, 0.22, 0.98))
				draw_arc(e_center, 4.2, 0.0, TAU, 12, Color(0.08, 0.02, 0.02, 0.92), 1.0)

	# 7. Player directional chevron in center
	var fwd := Vector2(sin(_player_yaw), cos(_player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		center + fwd * 7.5,
		center - fwd * 4.5 + right * 4.8,
		center - fwd * 2.2,
		center - fwd * 4.5 - right * 4.8,
	])
	draw_colored_polygon(arrow, Color(0.96, 0.92, 0.78, 1.0))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.10, 0.08, 0.06, 0.95), 1.2)

	# 8. Cardinal North indicator at top rim
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(center.x - 4.0, 13.0), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.94, 0.80, 0.44, 0.95))
		draw_string(font, Vector2(center.x - 3.5, sz.y - 4.0), "S", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.62, 0.66, 0.64, 0.65))
		draw_string(font, Vector2(sz.x - 11.0, center.y + 3.5), "E", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.62, 0.66, 0.64, 0.65))
		draw_string(font, Vector2(4.0, center.y + 3.5), "W", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.62, 0.66, 0.64, 0.65))


func _draw_diamond(pos: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -r),
		pos + Vector2(r, 0.0),
		pos + Vector2(0.0, r),
		pos + Vector2(-r, 0.0),
	])
	draw_colored_polygon(pts, col)
