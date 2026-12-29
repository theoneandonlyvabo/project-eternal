extends Control
class_name MinimapWidget

# HD Battle-Worn Circular Cartographic Minimap:
# Smooth anti-aliased dark weathered-parchment compass disc + slim forged bronze bezel +
# pale war-toned entity markers (ZERO chunky pixel snapping or neon saturation).

@export var radar_range: float = 34.0

var _player: Node3D = null
var _player_yaw: float = PI
var _cam_fwd_2d: Vector2 = Vector2(0.0, -1.0)
var _pulse_tick: int = 0

var _parchment_tex: Texture2D = null
var _bezel_tex: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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


func _draw_marker_dot(pos: Vector2, r: float, fill_col: Color, border_col: Color = Color(0.03, 0.028, 0.026, 0.92)) -> void:
	draw_circle(pos, r + 1.2, border_col)
	draw_circle(pos, r, fill_col)


func _draw_marker_diamond(pos: Vector2, r: float, fill_col: Color, border_col: Color = Color(0.03, 0.028, 0.026, 0.94)) -> void:
	var out := PackedVector2Array([
		pos + Vector2(0.0, -(r + 1.2)),
		pos + Vector2(r + 1.2, 0.0),
		pos + Vector2(0.0, r + 1.2),
		pos + Vector2(-(r + 1.2), 0.0),
	])
	draw_colored_polygon(out, border_col)
	var inn := PackedVector2Array([
		pos + Vector2(0.0, -r),
		pos + Vector2(r, 0.0),
		pos + Vector2(0.0, r),
		pos + Vector2(-r, 0.0),
	])
	draw_colored_polygon(inn, fill_col)


func _draw() -> void:
	var sz := size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return
	var dim := minf(sz.x, sz.y)
	var center := sz * 0.5
	var map_radius := dim * 0.5 - 10.0

	# 1. Subtle soft drop shadow behind floating circular compass
	draw_circle(center + Vector2(1.0, 2.5), dim * 0.47, Color(0.015, 0.014, 0.013, 0.40))

	# 2. Crisp HD dark weathered-parchment cartographic disc
	var disc_size := dim - 14.0
	var disc_rect := Rect2(center - Vector2(disc_size * 0.5, disc_size * 0.5), Vector2(disc_size, disc_size))
	if _parchment_tex:
		draw_texture_rect(_parchment_tex, disc_rect, false)
	else:
		draw_circle(center, map_radius, Color(0.075, 0.070, 0.064, 0.88))

	# 3. Restrained translucent pale-ash camera view wedge
	var cone_angle := atan2(_cam_fwd_2d.y, _cam_fwd_2d.x)
	var half_fov := deg_to_rad(30.0)
	var cone_r := map_radius * 0.82
	var cone_pts := PackedVector2Array([
		center,
		center + Vector2(cos(cone_angle - half_fov), sin(cone_angle - half_fov)) * cone_r,
		center + Vector2(cos(cone_angle - half_fov * 0.5), sin(cone_angle - half_fov * 0.5)) * (cone_r + 1.5),
		center + Vector2(cos(cone_angle), sin(cone_angle)) * (cone_r + 2.0),
		center + Vector2(cos(cone_angle + half_fov * 0.5), sin(cone_angle + half_fov * 0.5)) * (cone_r + 1.5),
		center + Vector2(cos(cone_angle + half_fov), sin(cone_angle + half_fov)) * cone_r,
	])
	draw_colored_polygon(cone_pts, Color(0.76, 0.72, 0.62, 0.11))

	if _player != null and is_instance_valid(_player):
		var p_pos := _player.global_position
		var scale_px := (map_radius - 6.0) / maxf(1.0, radar_range)
		var inner_limit := map_radius - 8.0
		var pulse := 0.5 + 0.5 * sin(float(_pulse_tick) * 0.18)

		# 4. Loot / Chests ("minimap_loot") — pale tarnished brass diamonds
		for node in get_tree().get_nodes_in_group("minimap_loot"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("can_interact") and not bool(node.can_interact(_player)):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				_draw_marker_diamond(center + pt, 3.2, Color(0.76, 0.70, 0.56, 0.94))

		# 5. NPCs ("npcs") — pale bone dots (muted crimson if provoked)
		for node in get_tree().get_nodes_in_group("npcs"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				var is_hostile_npc := node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player())
				var npc_col := Color(0.68, 0.28, 0.26, 0.96) if is_hostile_npc else Color(0.84, 0.81, 0.75, 0.94)
				_draw_marker_dot(center + pt, 2.8, npc_col)

		# 6. Soul Shrines ("soul_shrines" — clamped to inner rim, pale oxidized verdigris diamond)
		for node in get_tree().get_nodes_in_group("soul_shrines"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var clamped := pt.normalized() * inner_limit if pt.length() > inner_limit else pt
			var s_col := Color(0.42, 0.56, 0.47, 1.0).lerp(Color(0.66, 0.78, 0.70, 1.0), pulse)
			_draw_marker_diamond(center + clamped, 4.4, s_col)

		# 7. Enemies & Bosses ("enemies" — dried arterial crimson markers + subtle vision cones)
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
				var b_pos := center + clamped_b
				var b_col := Color(0.48, 0.16, 0.15, 1.0).lerp(Color(0.70, 0.26, 0.24, 1.0), pulse)
				_draw_marker_diamond(b_pos, 5.5, b_col)
				draw_circle(b_pos, 1.8, Color(0.84, 0.78, 0.64, 0.94))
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
					var cone_col := Color(0.62, 0.22, 0.20, 0.22) if alerted else (Color(0.72, 0.62, 0.42, 0.18) if det > 0.01 else Color(0.68, 0.64, 0.54, 0.10))
					var clamped_r := minf(vrange, maxf(6.0, inner_limit - pt.length()))
					var cpts := PackedVector2Array([
						e_center,
						e_center + Vector2(cos(base_a - vhalf), sin(base_a - vhalf)) * clamped_r,
						e_center + Vector2(cos(base_a), sin(base_a)) * clamped_r,
						e_center + Vector2(cos(base_a + vhalf), sin(base_a + vhalf)) * clamped_r,
					])
					draw_colored_polygon(cpts, cone_col)
				_draw_marker_dot(e_center, 2.8, Color(0.66, 0.24, 0.22, 0.95))

	# 8. Crisp HD anti-aliased pale weathered-bone player chevron in center
	var fwd := Vector2(sin(_player_yaw), cos(_player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		center + fwd * 8.0,
		center - fwd * 4.2 + right * 4.8,
		center - fwd * 2.0,
		center - fwd * 4.2 - right * 4.8,
	])
	draw_colored_polygon(arrow, Color(0.88, 0.85, 0.78, 0.98))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.03, 0.028, 0.026, 0.92), 1.3, true)

	# 9. Crisp HD slim forged tarnished-bronze circular compass bezel overlaid on top
	var bezel_rect := Rect2(center - Vector2(dim * 0.5, dim * 0.5), Vector2(dim, dim))
	if _bezel_tex:
		draw_texture_rect(_bezel_tex, bezel_rect, false)
