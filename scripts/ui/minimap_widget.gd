extends Control
class_name MinimapWidget

# The Witcher 3-inspired Circular Medieval Cartographic Minimap:
# Aged dark parchment disc framed by an engraved tarnished-brass & wrought-iron compass bezel,
# warm parchment camera view cone, muted dark-fantasy markers, and prominent North pointer.

@export var radar_range: float = 34.0

var _player: Node3D = null
var _player_yaw: float = PI
var _cam_fwd_2d: Vector2 = Vector2(0.0, -1.0)
var _pulse_tick: int = 0

var _parchment_tex: Texture2D = null
var _bezel_tex: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parchment_tex = MedievalUIStyle.get_tex("res://assets/ui/minimap_parchment.png")
	_bezel_tex = MedievalUIStyle.get_tex("res://assets/ui/minimap_bezel.png")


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
	if sz.x <= 8.0 or sz.y <= 8.0:
		return
	var dim := minf(sz.x, sz.y)
	var center := sz * 0.5
	var map_radius := dim * 0.5 - 12.0

	# 1. Aged dark cartographic parchment circular disc (NO square outer box!)
	var disc_size := dim - 14.0
	var disc_rect := Rect2(center - Vector2(disc_size * 0.5, disc_size * 0.5), Vector2(disc_size, disc_size))
	if _parchment_tex:
		draw_texture_rect(_parchment_tex, disc_rect, false)
	else:
		draw_circle(center, map_radius, Color(0.10, 0.09, 0.075, 0.88))

	# 2. Warm Witcher-style parchment camera FOV cone
	var cone_angle := atan2(_cam_fwd_2d.y, _cam_fwd_2d.x)
	var half_fov := deg_to_rad(30.0)
	var cone_r := map_radius * 0.82
	var cone_pts := PackedVector2Array([center])
	for i in range(7):
		var a := cone_angle - half_fov + (float(i) / 6.0) * (half_fov * 2.0)
		cone_pts.append(center + Vector2(cos(a), sin(a)) * cone_r)
	draw_colored_polygon(cone_pts, Color(0.84, 0.75, 0.56, 0.13))

	if _player != null and is_instance_valid(_player):
		var p_pos := _player.global_position
		var scale_px := (map_radius - 6.0) / maxf(1.0, radar_range)
		var inner_limit := map_radius - 6.0

		# 3. Pickups / Chests / Loot ("minimap_loot") — subtle antique gold diamonds
		for node in get_tree().get_nodes_in_group("minimap_loot"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("can_interact") and not bool(node.can_interact(_player)):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				_draw_diamond(center + pt, 3.8, Color(0.08, 0.06, 0.04, 0.90))
				_draw_diamond(center + pt, 2.7, Color(0.84, 0.72, 0.42, 0.94))

		# 4. NPCs ("npcs") — understated weathered parchment-silver markers
		for node in get_tree().get_nodes_in_group("npcs"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				draw_circle(center + pt, 4.1, Color(0.06, 0.05, 0.04, 0.90))
				draw_circle(center + pt, 2.9, Color(0.84, 0.82, 0.76, 0.95))

		# 5. Soul Shrines ("soul_shrines" — clamped to inner rim, muted spirit-jade rune)
		for node in get_tree().get_nodes_in_group("soul_shrines"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var clamped := pt.normalized() * inner_limit if pt.length() > inner_limit else pt
			var pulse := 0.84 + 0.16 * sin(float(_pulse_tick) * 0.14)
			_draw_diamond(center + clamped, 5.6, Color(0.06, 0.08, 0.06, 0.92))
			_draw_diamond(center + clamped, 4.4, Color(0.38, 0.68, 0.52, pulse))
			_draw_diamond(center + clamped, 2.0, Color(0.84, 0.92, 0.84, 0.96))

		# 6. Enemies & Bosses ("enemies" — oxblood markers + muted awareness cones)
		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var is_boss_node := node.has_method("is_boss") and bool(node.is_boss())
			if is_boss_node:
				var clamped_b := pt.normalized() * inner_limit if pt.length() > inner_limit else pt
				var b_center := center + clamped_b
				var bpulse := 0.82 + 0.18 * sin(float(_pulse_tick) * 0.18)
				_draw_diamond(b_center, 6.4, Color(0.08, 0.04, 0.03, 0.94))
				_draw_diamond(b_center, 5.1, Color(0.74, 0.18, 0.16, bpulse))
				_draw_diamond(b_center, 2.3, Color(0.88, 0.76, 0.48, 0.98))
			elif pt.length() <= inner_limit:
				var e_center := center + pt
				if "has_vision_cone" in node and bool(node.get("has_vision_cone")):
					var eyaw := float(node.get_facing_yaw()) if node.has_method("get_facing_yaw") else 0.0
					var vrange := float(node.get("vision_range")) * scale_px
					var vhalf := deg_to_rad(float(node.get("vision_half_angle_deg")))
					var efwd := Vector2(sin(eyaw), cos(eyaw)).normalized()
					var base_a := atan2(efwd.y, efwd.x)
					var alerted := node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player())
					var det := float(node.get_detection_ratio()) if node.has_method("get_detection_ratio") else 0.0
					var cone_col := Color(0.76, 0.20, 0.16, 0.26) if alerted else (Color(0.82, 0.64, 0.28, 0.22) if det > 0.01 else Color(0.74, 0.66, 0.48, 0.12))
					var clamped_r := minf(vrange, maxf(6.0, inner_limit - pt.length()))
					var cpts := PackedVector2Array([
						e_center,
						e_center + Vector2(cos(base_a - vhalf), sin(base_a - vhalf)) * clamped_r,
						e_center + Vector2(cos(base_a), sin(base_a)) * clamped_r,
						e_center + Vector2(cos(base_a + vhalf), sin(base_a + vhalf)) * clamped_r,
					])
					draw_colored_polygon(cpts, cone_col)
				draw_circle(e_center, 4.1, Color(0.08, 0.03, 0.02, 0.92))
				draw_circle(e_center, 2.9, Color(0.76, 0.20, 0.18, 0.96))

	# 7. Crisp medieval player arrow in center
	var fwd := Vector2(sin(_player_yaw), cos(_player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		center + fwd * 7.2,
		center - fwd * 4.2 + right * 4.5,
		center - fwd * 2.0,
		center - fwd * 4.2 - right * 4.5,
	])
	draw_colored_polygon(arrow, Color(0.92, 0.88, 0.78, 0.98))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.08, 0.06, 0.04, 0.96), 1.3)

	# 8. Ornate circular tarnished-brass compass bezel overlaid cleanly on top
	var bezel_rect := Rect2(center - Vector2(dim * 0.5, dim * 0.5), Vector2(dim, dim))
	if _bezel_tex:
		draw_texture_rect(_bezel_tex, bezel_rect, false)


func _draw_diamond(pos: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -r),
		pos + Vector2(r, 0.0),
		pos + Vector2(0.0, r),
		pos + Vector2(-r, 0.0),
	])
	draw_colored_polygon(pts, col)
