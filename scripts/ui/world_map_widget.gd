extends Control
class_name WorldMapWidget

# Full-Canvas Interactive 2D Top-Down Cartographic Map for ETERNAFALL.
# - Matches tools/capture_wakeshore_top_view.gd orthographic projection 1:1 on Wakeshore
#   (ORTHO_W = 1560m, ORTHO_H = 1040m, CENTER = (0, -45), North = -Z, East = +X).
# - Controls:
#     * Gamepad Left Stick (JOY_AXIS_LEFT_X / Y) : Pan map
#     * Gamepad Right Stick (JOY_AXIS_RIGHT_Y)   : Zoom in (up) / Zoom out (down)
#     * Gamepad R3 / Space                       : Recenter on player
#     * Mouse Left-Drag / WASD / Arrow Keys      : Pan map
#     * Mouse Wheel / + / -                      : Zoom in / Zoom out

const MAP_TEX_PATH := "res://assets/ui/wakeshore_world_map.png"
const ORTHO_W: float = 1560.0
const ORTHO_H: float = 1040.0
const MAP_CENTER_X: float = 0.0
const MAP_CENTER_Z: float = -45.0
const MIN_X: float = MAP_CENTER_X - ORTHO_W * 0.5 # -780.0
const MIN_Z: float = MAP_CENTER_Z - ORTHO_H * 0.5 # -565.0

const MIN_ZOOM: float = 0.90
const MAX_ZOOM: float = 4.50
const DEFAULT_ZOOM: float = 1.35
const STICK_DEADZONE: float = 0.16

# Curated Wakeshore cartographic landmarks: [wx, wz, name, tier ("major" | "minor"), kind]
const WAKESHORE_POIS := [
	[-104.0, -14.0, "Awakening Overlook", "major", "critical"],
	[220.0, -66.0, "Village D · Crossroads", "major", "critical"],
	[198.0, -138.0, "Hilltop Abbey", "major", "critical"],
	[34.0, -400.0, "North Great Bridge", "major", "critical"],
	[-14.0, 195.0, "Ruined Gothic Chapel", "major", "landmark"],
	[266.0, -217.0, "Stormwatch Fort", "major", "landmark"],
	[-346.0, -12.0, "Village A · SW Hamlet", "major", "village"],
	[-133.0, -260.0, "Village B · NW Bay", "major", "village"],
	[-14.0, -374.0, "Village C · North Pen.", "major", "village"],
	[259.0, 138.0, "Village E · Grave Hamlet", "major", "village"],
	[262.0, 106.0, "Graveyard Iron Gate", "minor", "lock"],
	[-580.0, -339.0, "Lookout A · NW Islet", "minor", "lookout"],
	[572.0, -27.0, "Lookout C · East Cape", "minor", "lookout"],
	[176.0, 298.0, "Lookout D · South Islet", "minor", "lookout"],
	[-112.0, -145.0, "Mine A · NW Quarry", "minor", "mine"],
	[29.0, -378.0, "Mine B · North Quarry", "minor", "mine"],
	[266.0, 74.0, "Mine D · SE Quarry", "minor", "mine"],
	[38.0, -174.0, "Sea Cave Cove", "minor", "landmark"],
	[160.0, -40.0, "Cliff Shortcut", "minor", "landmark"],
]

var _map_tex: Texture2D = null
var _player: Node3D = null
var _map_active: bool = false
var _using_gamepad: bool = false

var zoom: float = DEFAULT_ZOOM
var pan_norm: Vector2 = Vector2(0.5, 0.5) # Normalized texture center (0..1, 0..1)
var _dragging: bool = false
var _drag_last_pos: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0
var _is_sandbox_map: bool = false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_tex = MedievalUIStyle.get_tex(MAP_TEX_PATH)


func set_map_active(active: bool, player: Node3D = null, using_gamepad: bool = false) -> void:
	_map_active = active
	_using_gamepad = using_gamepad
	if player != null and is_instance_valid(player):
		_player = player
	_detect_scene_map_mode()
	if active:
		recenter_on_player()
		queue_redraw()


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if _map_active:
		queue_redraw()


func _detect_scene_map_mode() -> void:
	_is_sandbox_map = false
	var sc := get_tree().current_scene if get_tree() else null
	if sc != null:
		var nm := sc.name.to_lower()
		if "sandbox" in nm or "gym" in nm:
			_is_sandbox_map = true


func recenter_on_player() -> void:
	if _player != null and is_instance_valid(_player):
		pan_norm = world_to_norm(_player.global_position.x, _player.global_position.z)
	else:
		pan_norm = Vector2(0.52, 0.50)
	_clamp_pan()
	queue_redraw()


func world_to_norm(wx: float, wz: float) -> Vector2:
	if _is_sandbox_map:
		return Vector2((wx + 75.0) / 150.0, (wz + 50.0) / 100.0)
	return Vector2((wx - MIN_X) / ORTHO_W, (wz - MIN_Z) / ORTHO_H)


func norm_to_world(n: Vector2) -> Vector2:
	if _is_sandbox_map:
		return Vector2(n.x * 150.0 - 75.0, n.y * 100.0 - 50.0)
	return Vector2(MIN_X + n.x * ORTHO_W, MIN_Z + n.y * ORTHO_H)


func apply_pan_input(stick_vec: Vector2, delta: float) -> void:
	if stick_vec.length() <= STICK_DEADZONE:
		return
	var norm_mag := clampf((stick_vec.length() - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	var dir := stick_vec.normalized() * norm_mag
	var pan_speed := 0.48 / maxf(0.5, zoom)
	pan_norm += dir * pan_speed * delta
	_clamp_pan()
	queue_redraw()


func apply_zoom_input(right_y_axis: float, delta: float) -> void:
	if absf(right_y_axis) <= STICK_DEADZONE:
		return
	var sign_v := signf(right_y_axis)
	var mag := clampf((absf(right_y_axis) - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	# Up on right stick (negative Y) zooms IN; down (positive Y) zooms OUT
	var zoom_rate := 1.45
	zoom = clampf(zoom * exp(-sign_v * mag * zoom_rate * delta), MIN_ZOOM, MAX_ZOOM)
	_clamp_pan()
	queue_redraw()


func adjust_zoom_step(factor: float) -> void:
	zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	_clamp_pan()
	queue_redraw()


func _clamp_pan() -> void:
	var margin_x := clampf(0.46 / maxf(1.0, zoom), 0.04, 0.42)
	var margin_y := clampf(0.46 / maxf(1.0, zoom), 0.04, 0.42)
	pan_norm.x = clampf(pan_norm.x, margin_x, 1.0 - margin_x)
	pan_norm.y = clampf(pan_norm.y, margin_y, 1.0 - margin_y)


func _process(delta: float) -> void:
	if not _map_active or not is_visible_in_tree():
		return
	_pulse_time += delta

	# 1. Read connected gamepads: Left Stick = Pan, Right Stick Y = Zoom In/Out
	var pan_vec := Vector2.ZERO
	var zoom_axis := 0.0
	for dev_id in Input.get_connected_joypads():
		var lx := Input.get_joy_axis(dev_id, JOY_AXIS_LEFT_X)
		var ly := Input.get_joy_axis(dev_id, JOY_AXIS_LEFT_Y)
		var ry := Input.get_joy_axis(dev_id, JOY_AXIS_RIGHT_Y)
		if Vector2(lx, ly).length() > pan_vec.length():
			pan_vec = Vector2(lx, ly)
		if absf(ry) > absf(zoom_axis):
			zoom_axis = ry

	# 2. Keyboard continuous Pan (WASD / Arrows) & Zoom (+ / -)
	var kb_pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb_pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb_pan.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb_pan.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb_pan.y += 1.0
	if kb_pan.length_squared() > 0.01:
		pan_vec = kb_pan.normalized()

	if Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD) or Input.is_key_pressed(KEY_PAGEUP):
		zoom_axis = -0.85
	elif Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT) or Input.is_key_pressed(KEY_PAGEDOWN):
		zoom_axis = 0.85

	if pan_vec.length() > STICK_DEADZONE:
		apply_pan_input(pan_vec, delta)
	if absf(zoom_axis) > STICK_DEADZONE:
		apply_zoom_input(zoom_axis, delta)

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not _map_active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_drag_last_pos = mb.position
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			adjust_zoom_step(1.16)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			adjust_zoom_step(1.0 / 1.16)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var dpx := mm.position - _drag_last_pos
		_drag_last_pos = mm.position
		var map_rect := _compute_map_draw_rect()
		if map_rect.size.x > 1.0 and map_rect.size.y > 1.0:
			pan_norm -= Vector2(dpx.x / map_rect.size.x, dpx.y / map_rect.size.y)
			_clamp_pan()
			queue_redraw()
		accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_SPACE:
			recenter_on_player()
			accept_event()
	elif event is InputEventJoypadButton and event.pressed:
		if (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_STICK:
			recenter_on_player()
			accept_event()


func _compute_map_draw_rect() -> Rect2:
	var sz := size
	var aspect := 1.5 # 1920 / 1280 = 3:2
	var base_w := sz.x
	var base_h := base_w / aspect
	if base_h < sz.y:
		base_h = sz.y
		base_w = base_h * aspect
	var draw_size := Vector2(base_w, base_h) * zoom
	var center_screen := sz * 0.5
	var top_left := center_screen - Vector2(pan_norm.x * draw_size.x, pan_norm.y * draw_size.y)
	return Rect2(top_left, draw_size)


func _norm_to_screen(n: Vector2, map_rect: Rect2) -> Vector2:
	return map_rect.position + Vector2(n.x * map_rect.size.x, n.y * map_rect.size.y)


func _world_to_screen(wx: float, wz: float, map_rect: Rect2) -> Vector2:
	return _norm_to_screen(world_to_norm(wx, wz), map_rect)


func _draw() -> void:
	var sz := size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return

	# Deep abyssal charcoal backdrop
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.055, 0.058, 0.056, 1.0), true)

	var map_rect := _compute_map_draw_rect()

	if not _is_sandbox_map and _map_tex != null:
		draw_texture_rect(_map_tex, map_rect, false)
	else:
		_draw_sandbox_grid(map_rect)

	var disp_font := MedievalUIStyle.get_display_font()
	var body_font := MedievalUIStyle.get_body_font()
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 3.4)

	# Draw curated Wakeshore POI landmarks & labels
	if not _is_sandbox_map:
		for poi_v in WAKESHORE_POIS:
			var poi: Array = poi_v
			var tier: String = str(poi[3])
			if tier == "minor" and zoom < 1.55:
				continue
			var pt := _world_to_screen(float(poi[0]), float(poi[1]), map_rect)
			if pt.x < -80.0 or pt.x > sz.x + 80.0 or pt.y < -40.0 or pt.y > sz.y + 40.0:
				continue
			var kind: String = str(poi[4])
			var dot_col := MedievalUIStyle.COL_GOLD_TITLE
			var r := 4.0
			match kind:
				"critical":
					dot_col = MedievalUIStyle.COL_GOLD_BRIGHT
					r = 5.0
				"village":
					dot_col = Color(0.68, 0.78, 0.62, 0.95)
					r = 4.2
				"lock":
					dot_col = MedievalUIStyle.COL_CRIMSON_TEXT
					r = 4.2
				"mine":
					dot_col = MedievalUIStyle.COL_AMBER_TEXT
					r = 3.8
				_:
					dot_col = Color(0.76, 0.73, 0.66, 0.92)
					r = 3.8
			_draw_diamond(pt, r, dot_col)
			var lbl := str(poi[2])
			var fsize := 13 if tier == "major" else 11
			var text_pos := pt + Vector2(8.0, 4.0)
			# Soft dark halo behind cartographic label for crisp readability
			draw_string(disp_font, text_pos + Vector2(1.0, 1.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.02, 0.02, 0.018, 0.88))
			draw_string(disp_font, text_pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, dot_col if tier == "major" else MedievalUIStyle.COL_PARCHMENT_DIM)

	# Live World Entities (Soul Shrines, Bosses, NPCs, Loot)
	if get_tree() != null:
		# Loot / Chests (revealed at closer zoom)
		if zoom >= 1.55:
			for node in get_tree().get_nodes_in_group("minimap_loot"):
				if not (node is Node3D) or not is_instance_valid(node):
					continue
				if node.has_method("can_interact") and not bool(node.can_interact(_player)):
					continue
				var p3 := (node as Node3D).global_position
				if p3.y < -80.0:
					continue
				var sp := _world_to_screen(p3.x, p3.z, map_rect)
				if Rect2(Vector2.ZERO, sz).has_point(sp):
					_draw_diamond(sp, 3.8, Color(0.78, 0.71, 0.52, 0.92))

		# NPCs
		for node in get_tree().get_nodes_in_group("npcs"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			var n3 := node as Node3D
			if not n3.visible or n3.global_position.y < -80.0:
				continue
			var sp := _world_to_screen(n3.global_position.x, n3.global_position.z, map_rect)
			if Rect2(Vector2.ZERO, sz).has_point(sp):
				_draw_dot(sp, 4.2, MedievalUIStyle.COL_PARCHMENT)

		# Soul Shrines (oxidized verdigris pulsing diamonds)
		for node in get_tree().get_nodes_in_group("soul_shrines"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var s3 := node as Node3D
			if s3.global_position.y < -80.0:
				continue
			var sp := _world_to_screen(s3.global_position.x, s3.global_position.z, map_rect)
			if Rect2(Vector2.ZERO, sz).has_point(sp):
				var s_col := Color(0.46, 0.68, 0.56, 1.0).lerp(Color(0.68, 0.88, 0.76, 1.0), pulse)
				draw_circle(sp, 9.0 + pulse * 3.0, Color(s_col.r, s_col.g, s_col.b, 0.18))
				_draw_diamond(sp, 6.2, s_col)

		# Bosses
		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.is_dead()):
				continue
			if not (node.has_method("is_boss") and bool(node.is_boss())):
				continue
			var b3 := node as Node3D
			var sp := _world_to_screen(b3.global_position.x, b3.global_position.z, map_rect)
			if Rect2(Vector2.ZERO, sz).has_point(sp):
				var b_col := Color(0.64, 0.24, 0.22, 1.0).lerp(Color(0.84, 0.36, 0.32, 1.0), pulse)
				_draw_diamond(sp, 7.2, b_col)
				draw_circle(sp, 2.2, MedievalUIStyle.COL_GOLD_BRIGHT)

	# Live Player Marker (directional bone-ivory chevron + subtle pulse halo)
	if _player != null and is_instance_valid(_player):
		var p_pos := _player.global_position
		var p_scr := _world_to_screen(p_pos.x, p_pos.z, map_rect)
		var yaw := PI
		var vis := _player.get_node_or_null("Visual") as Node3D
		if vis != null:
			yaw = vis.rotation.y
		var fwd := Vector2(sin(yaw), cos(yaw)).normalized()
		var right := Vector2(-fwd.y, fwd.x)
		draw_circle(p_scr, 13.0 + pulse * 3.5, Color(0.89, 0.85, 0.75, 0.16))
		var arrow := PackedVector2Array([
			p_scr + fwd * 11.5,
			p_scr - fwd * 6.5 + right * 7.2,
			p_scr - fwd * 3.0,
			p_scr - fwd * 6.5 - right * 7.2,
		])
		draw_colored_polygon(arrow, Color(0.94, 0.91, 0.84, 1.0))
		draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.03, 0.028, 0.026, 0.96), 1.6, true)

	# Subtle Inner Dark Vignette Frame + Etched Bronze Border
	draw_rect(Rect2(Vector2(1.0, 1.0), sz - Vector2(2.0, 2.0)), MedievalUIStyle.COL_BRASS_RULE, false, 1.5)

	# Top-Left Map Plate (Region Name + Coordinates)
	var plate_rect := Rect2(Vector2(14.0, 12.0), Vector2(274.0, 50.0))
	draw_rect(plate_rect, Color(0.055, 0.052, 0.048, 0.86), true)
	draw_rect(plate_rect, MedievalUIStyle.COL_BRASS_FAINT, false, 1.0)
	var region_title := "SANDBOX PROVING GROUNDS" if _is_sandbox_map else "WAKESHORE  ·  WITHERFELD"
	draw_string(disp_font, Vector2(26.0, 32.0), region_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MedievalUIStyle.COL_GOLD_TITLE)
	var focus_w := norm_to_world(pan_norm)
	var coord_txt := "View: X %+.0f  Z %+.0f   ·   Zoom %.1fx" % [focus_w.x, focus_w.y, zoom]
	draw_string(body_font, Vector2(26.0, 51.0), coord_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MedievalUIStyle.COL_PARCHMENT_DIM)

	# Top-Right Compact Compass Rose
	var c_ctr := Vector2(sz.x - 42.0, 48.0)
	draw_circle(c_ctr, 24.0, Color(0.055, 0.052, 0.048, 0.86))
	draw_arc(c_ctr, 24.0, 0.0, TAU, 32, MedievalUIStyle.COL_BRASS_RULE, 1.2, true)
	var n_tri := PackedVector2Array([c_ctr + Vector2(0, -17), c_ctr + Vector2(-4.5, -3), c_ctr + Vector2(4.5, -3)])
	draw_colored_polygon(n_tri, MedievalUIStyle.COL_GOLD_BRIGHT)
	draw_line(c_ctr + Vector2(0, -3), c_ctr + Vector2(0, 14), MedievalUIStyle.COL_BRASS_FAINT, 1.3, true)
	draw_line(c_ctr + Vector2(-13, 0), c_ctr + Vector2(13, 0), MedievalUIStyle.COL_BRASS_FAINT, 1.1, true)
	draw_string(disp_font, c_ctr + Vector2(-4.5, -28.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MedievalUIStyle.COL_GOLD_BRIGHT)

	# Bottom-Left Compact Legend Strip
	var leg_rect := Rect2(Vector2(14.0, sz.y - 36.0), Vector2(360.0, 24.0))
	draw_rect(leg_rect, Color(0.055, 0.052, 0.048, 0.84), true)
	draw_rect(leg_rect, MedievalUIStyle.COL_BRASS_FAINT, false, 1.0)
	var lx := 26.0
	var ly := sz.y - 24.0
	_draw_dot(Vector2(lx, ly), 3.6, Color(0.94, 0.91, 0.84, 1.0))
	draw_string(body_font, Vector2(lx + 9.0, ly + 4.5), "You", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MedievalUIStyle.COL_PARCHMENT)
	lx += 52.0
	_draw_diamond(Vector2(lx, ly), 4.2, MedievalUIStyle.COL_JADE_TEXT)
	draw_string(body_font, Vector2(lx + 9.0, ly + 4.5), "Soul Shrine", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MedievalUIStyle.COL_PARCHMENT)
	lx += 92.0
	_draw_diamond(Vector2(lx, ly), 3.8, MedievalUIStyle.COL_GOLD_BRIGHT)
	draw_string(body_font, Vector2(lx + 9.0, ly + 4.5), "Landmark", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MedievalUIStyle.COL_PARCHMENT)
	lx += 86.0
	_draw_diamond(Vector2(lx, ly), 4.2, MedievalUIStyle.COL_CRIMSON_TEXT)
	draw_string(body_font, Vector2(lx + 9.0, ly + 4.5), "Boss", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MedievalUIStyle.COL_PARCHMENT)
	lx += 54.0
	_draw_dot(Vector2(lx, ly), 3.4, MedievalUIStyle.COL_PARCHMENT)
	draw_string(body_font, Vector2(lx + 9.0, ly + 4.5), "NPC", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MedievalUIStyle.COL_PARCHMENT)


func _draw_sandbox_grid(map_rect: Rect2) -> void:
	draw_rect(map_rect, Color(0.082, 0.078, 0.072, 1.0), true)
	for gx in range(-60, 61, 15):
		var a := _world_to_screen(float(gx), -50.0, map_rect)
		var b := _world_to_screen(float(gx), 50.0, map_rect)
		draw_line(a, b, Color(0.45, 0.41, 0.34, 0.25 if gx == 0 else 0.14), 1.0)
	for gz in range(-45, 46, 15):
		var a := _world_to_screen(-75.0, float(gz), map_rect)
		var b := _world_to_screen(75.0, float(gz), map_rect)
		draw_line(a, b, Color(0.45, 0.41, 0.34, 0.25 if gz == 0 else 0.14), 1.0)


func _draw_dot(pos: Vector2, r: float, fill_col: Color) -> void:
	draw_circle(pos, r + 1.4, Color(0.025, 0.023, 0.021, 0.94))
	draw_circle(pos, r, fill_col)


func _draw_diamond(pos: Vector2, r: float, fill_col: Color) -> void:
	var out := PackedVector2Array([
		pos + Vector2(0.0, -(r + 1.5)),
		pos + Vector2(r + 1.5, 0.0),
		pos + Vector2(0.0, r + 1.5),
		pos + Vector2(-(r + 1.5), 0.0),
	])
	draw_colored_polygon(out, Color(0.025, 0.023, 0.021, 0.95))
	var inn := PackedVector2Array([
		pos + Vector2(0.0, -r),
		pos + Vector2(r, 0.0),
		pos + Vector2(0.0, r),
		pos + Vector2(-r, 0.0),
	])
	draw_colored_polygon(inn, fill_col)
