extends Control
class_name MinimapWidget

# Vintage PS1 Witcher-Style Circular Cartographic Minimap:
# Crisp 2x Nearest pixel parchment disc + pixel-snapped map blips + carved brass compass bezel.

const PX: float = 2.0

@export var radar_range: float = 34.0

var _player: Node3D = null
var _player_yaw: float = PI
var _cam_fwd_2d: Vector2 = Vector2(0.0, -1.0)
var _pulse_tick: int = 0

var _parchment_tex: Texture2D = null
var _bezel_tex: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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


func _snap2(v: Vector2) -> Vector2:
	return Vector2(floorf(v.x / PX) * PX, floorf(v.y / PX) * PX)


func _draw_px_sq(pos: Vector2, half_sz: float, fill_col: Color, border_col: Color = Color(0.04, 0.035, 0.055, 1.0)) -> void:
	var p := _snap2(pos)
	var h := floorf(half_sz / PX) * PX
	draw_rect(Rect2(p.x - h - PX, p.y - h - PX, (h + PX) * 2.0, (h + PX) * 2.0), border_col)
	draw_rect(Rect2(p.x - h, p.y - h, h * 2.0, h * 2.0), fill_col)


func _draw_px_diamond(pos: Vector2, r_steps: int, fill_col: Color, border_col: Color = Color(0.04, 0.035, 0.055, 1.0)) -> void:
	var p := _snap2(pos)
	for dy in range(-r_steps - 1, r_steps + 2):
		for dx in range(-r_steps - 1, r_steps + 2):
			var m := absi(dx) + absi(dy)
			if m == r_steps + 1:
				draw_rect(Rect2(p.x + float(dx) * PX, p.y + float(dy) * PX, PX, PX), border_col)
			elif m <= r_steps:
				draw_rect(Rect2(p.x + float(dx) * PX, p.y + float(dy) * PX, PX, PX), fill_col)


func _draw() -> void:
	var sz := size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return
	var dim := floorf(minf(sz.x, sz.y) / PX) * PX
	var center := _snap2(sz * 0.5)
	var map_radius := dim * 0.5 - 12.0

	# 1. Crisp 2x Nearest vintage dark-parchment cartographic disc
	var disc_size := dim - 16.0
	var disc_rect := Rect2(center - Vector2(disc_size * 0.5, disc_size * 0.5), Vector2(disc_size, disc_size))
	if _parchment_tex:
		draw_texture_rect(_parchment_tex, disc_rect, false)
	else:
		draw_circle(center, map_radius, Color(0.11, 0.10, 0.09, 0.94))

	# 2. Clean translucent parchment camera view wedge
	var cone_angle := atan2(_cam_fwd_2d.y, _cam_fwd_2d.x)
	var half_fov := deg_to_rad(30.0)
	var cone_r := map_radius * 0.80
	var cone_pts := PackedVector2Array([
		center,
		center + Vector2(cos(cone_angle - half_fov), sin(cone_angle - half_fov)) * cone_r,
		center + Vector2(cos(cone_angle), sin(cone_angle)) * (cone_r + 2.0),
		center + Vector2(cos(cone_angle + half_fov), sin(cone_angle + half_fov)) * cone_r,
	])
	draw_colored_polygon(cone_pts, Color(0.92, 0.82, 0.52, 0.14))

	if _player != null and is_instance_valid(_player):
		var p_pos := _player.global_position
		var scale_px := (map_radius - 6.0) / maxf(1.0, radar_range)
		var inner_limit := map_radius - 8.0

		# 3. Loot / Chests ("minimap_loot") — gold pixel diamonds
		for node in get_tree().get_nodes_in_group("minimap_loot"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("can_interact") and not bool(node.can_interact(_player)):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				_draw_px_diamond(center + pt, 1, Color(0.92, 0.82, 0.50, 1.0))

		# 4. NPCs ("npcs") — ivory pixel squares (crimson if provoked, hidden when slain)
		for node in get_tree().get_nodes_in_group("npcs"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			if pt.length() <= inner_limit:
				var is_hostile_npc := node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player())
				var npc_col := Color(0.84, 0.20, 0.18, 1.0) if is_hostile_npc else Color(0.90, 0.90, 0.86, 1.0)
				_draw_px_sq(center + pt, 2.0, npc_col)

		# 5. Soul Shrines ("soul_shrines" — clamped to inner compass rim, jade pixel diamond)
		for node in get_tree().get_nodes_in_group("soul_shrines"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := (node as Node3D).global_position - p_pos
			var pt := Vector2(rel.x, rel.z) * scale_px
			var clamped := pt.normalized() * inner_limit if pt.length() > inner_limit else pt
			var blink := ((_pulse_tick / 12) % 2) == 0
			_draw_px_diamond(center + clamped, 2, Color(0.52, 0.84, 0.62, 1.0) if blink else Color(0.24, 0.58, 0.38, 1.0))

		# 6. Enemies & Bosses ("enemies" — ruby pixel squares + crisp alert wedges)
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
				var bblink := ((_pulse_tick / 10) % 2) == 0
				_draw_px_diamond(b_pos, 3, Color(0.86, 0.20, 0.18, 1.0) if bblink else Color(0.62, 0.10, 0.12, 1.0))
				_draw_px_sq(b_pos, 2.0, Color(0.94, 0.84, 0.50, 1.0), Color(0.86, 0.20, 0.18, 1.0))
			elif pt.length() <= inner_limit:
				var e_center := _snap2(center + pt)
				if "has_vision_cone" in node and bool(node.get("has_vision_cone")):
					var eyaw := float(node.get_facing_yaw()) if node.has_method("get_facing_yaw") else 0.0
					var vrange := float(node.get("vision_range")) * scale_px
					var vhalf := deg_to_rad(float(node.get("vision_half_angle_deg")))
					var efwd := Vector2(sin(eyaw), cos(eyaw)).normalized()
					var base_a := atan2(efwd.y, efwd.x)
					var alerted := node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player())
					var det := float(node.get_detection_ratio()) if node.has_method("get_detection_ratio") else 0.0
					var cone_col := Color(0.82, 0.18, 0.16, 0.30) if alerted else (Color(0.90, 0.72, 0.28, 0.24) if det > 0.01 else Color(0.82, 0.74, 0.50, 0.14))
					var clamped_r := minf(vrange, maxf(6.0, inner_limit - pt.length()))
					var cpts := PackedVector2Array([
						e_center,
						e_center + Vector2(cos(base_a - vhalf), sin(base_a - vhalf)) * clamped_r,
						e_center + Vector2(cos(base_a), sin(base_a)) * clamped_r,
						e_center + Vector2(cos(base_a + vhalf), sin(base_a + vhalf)) * clamped_r,
					])
					draw_colored_polygon(cpts, cone_col)
				_draw_px_sq(e_center, 2.0, Color(0.84, 0.20, 0.18, 1.0))

	# 7. Crisp vintage ivory player pointer arrow in center
	var fwd := Vector2(sin(_player_yaw), cos(_player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		_snap2(center + fwd * 8.0),
		_snap2(center - fwd * 4.0 + right * 5.0),
		_snap2(center - fwd * 2.0),
		_snap2(center - fwd * 4.0 - right * 5.0),
	])
	draw_colored_polygon(arrow, Color(0.96, 0.94, 0.84, 1.0))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.04, 0.035, 0.055, 1.0), 2.0)

	# 8. Crisp 2x Nearest pixel-art circular brass compass bezel overlaid on top
	var bezel_rect := Rect2(center - Vector2(dim * 0.5, dim * 0.5), Vector2(dim, dim))
	if _bezel_tex:
		draw_texture_rect(_bezel_tex, bezel_rect, false)
