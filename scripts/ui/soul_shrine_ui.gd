extends CanvasLayer

signal shrine_menu_closed
signal shrine_inventory_requested

const GREEN_FOG_SHADER_CODE := """
shader_type canvas_item;

uniform float fog_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float fog_time = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * noise2d(p);
	v += 0.30 * noise2d(p * 2.13 + vec2(3.1, 1.7));
	v += 0.15 * noise2d(p * 4.27 - vec2(1.4, 2.9));
	return v;
}

void fragment() {
	vec2 q_uv = floor(UV * vec2(320.0, 180.0)) / vec2(320.0, 180.0);
	float t = floor(fog_time * 30.0) / 30.0;
	vec2 swirl1 = q_uv * 3.4 + vec2(t * 0.18, -t * 0.11);
	vec2 swirl2 = q_uv * 5.2 + vec2(-t * 0.13, t * 0.09);
	float m = fbm(swirl1) * 0.65 + fbm(swirl2) * 0.35;

	float dist_c = length((q_uv - vec2(0.5)) * vec2(1.25, 1.0));
	float reveal = smoothstep(0.0, 0.92, fog_intensity * 1.38 + (m - 0.42) * 0.55 + dist_c * 0.32 - 0.25);
	float alpha = clamp(mix(reveal, 1.0, smoothstep(0.76, 0.96, fog_intensity)), 0.0, 1.0);
	alpha *= smoothstep(0.0, 0.08, fog_intensity);

	// Atmospheric verdigris spirit-jade mist (painterly dark-fantasy tone, zero neon)
	float band = clamp(floor(m * 7.0 + 0.5) / 6.0, 0.0, 1.0);
	vec3 deep_moss = vec3(0.025, 0.08, 0.06);
	vec3 mid_jade = vec3(0.08, 0.27, 0.19);
	vec3 pale_wisp = vec3(0.28, 0.56, 0.42);
	vec3 col = mix(deep_moss, mid_jade, clamp(band * 1.35, 0.0, 1.0));
	col = mix(col, pale_wisp, smoothstep(0.58, 1.0, band) * 0.68);
	col += vec3(0.08, 0.22, 0.15) * (1.0 - clamp(dist_c * 1.4, 0.0, 1.0)) * fog_intensity;

	COLOR = vec4(col, alpha);
}
"""

var root_control: Control = null
var _fog_overlay: ColorRect = null
var _fog_mat: ShaderMaterial = null
var _fog_intensity: float = 0.0
var _fog_time: float = 0.0

var _dim_bg: ColorRect = null
var _hub_container: Control = null
var _hub_status_label: Label = null
var _hub_buttons: Array[Button] = []
var _hub_hint_label: Label = null

var _sub_container: Control = null
var _title_label: Label = null
var _currency_label: Label = null
var _tab_level_btn: Button = null
var _tab_path_btn: Button = null
var _list_box: VBoxContainer = null
var _detail_label: RichTextLabel = null
var _back_btn: Button = null
var _hint_label: Label = null

var is_open: bool = false
var _inventory: InventorySystem = null
var _using_gamepad: bool = false
var _view_mode: String = "hub" # "hub" | "level" | "path"
var _active_tab: String = "level"
var _open_guard_ticks: int = 0
var _row_buttons: Array[Button] = []


func _ready() -> void:
	layer = 16
	_build_ui()
	root_control.visible = false


func _build_ui() -> void:
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	MedievalUIStyle.apply_hd_ui_filter(root_control)
	add_child(root_control)

	_dim_bg = ColorRect.new()
	_dim_bg.name = "DimBG"
	_dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = MedievalUIStyle.COL_BACKDROP
	_dim_bg.visible = false
	root_control.add_child(_dim_bg)

	# =========================================================================
	# 1. CLASSIC PS1 LEFT-DOCKED CARVED GOLD SHRINE COMMAND WINDOW
	# =========================================================================
	_hub_container = MarginContainer.new()
	_hub_container.name = "HubContainer"
	_hub_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hub_container.add_theme_constant_override("margin_left", 36)
	_hub_container.add_theme_constant_override("margin_right", 36)
	_hub_container.add_theme_constant_override("margin_top", 36)
	_hub_container.add_theme_constant_override("margin_bottom", 36)
	_hub_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(_hub_container)

	var hub_align := HBoxContainer.new()
	hub_align.alignment = BoxContainer.ALIGNMENT_BEGIN
	hub_align.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_align.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hub_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_container.add_child(hub_align)

	var hub_vcenter := CenterContainer.new()
	hub_vcenter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hub_vcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hub_align.add_child(hub_vcenter)

	var hub_win := PanelContainer.new()
	hub_win.custom_minimum_size = Vector2(336, 0)
	hub_win.theme_type_variation = &"ModalWindow"
	hub_vcenter.add_child(hub_win)

	var hub_v := VBoxContainer.new()
	hub_v.add_theme_constant_override("separation", 10)
	hub_win.add_child(hub_v)

	var hub_title := Label.new()
	hub_title.text = "SOUL SHRINE"
	hub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_title.theme_type_variation = &"TitleLabel"
	hub_title.add_theme_font_size_override("font_size", 24)
	hub_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
	hub_v.add_child(hub_title)

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 7)
	hub_v.add_child(status_row)

	var ws_ico := TextureRect.new()
	ws_ico.texture = MedievalUIStyle.get_icon("icon_withershard")
	MedievalUIStyle.apply_hd_icon_filter(ws_ico)
	ws_ico.custom_minimum_size = Vector2(22, 22)
	ws_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ws_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ws_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(ws_ico)

	_hub_status_label = Label.new()
	_hub_status_label.theme_type_variation = &"HintLabel"
	_hub_status_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	status_row.add_child(_hub_status_label)

	hub_v.add_child(MedievalUIStyle.make_filigree_divider(14.0))

	var hub_defs := [
		{"id": "level", "label": "Level Up", "col": MedievalUIStyle.COL_PARCHMENT},
		{"id": "path", "label": "Walk a Path", "col": MedievalUIStyle.COL_PARCHMENT},
		{"id": "inventory", "label": "Equipment & Inventory", "col": MedievalUIStyle.COL_PARCHMENT},
		{"id": "resume", "label": "Rise from Shrine", "col": MedievalUIStyle.COL_PARCHMENT_DIM},
	]
	_hub_buttons.clear()
	var hub_btn_box := VBoxContainer.new()
	hub_btn_box.add_theme_constant_override("separation", 5)
	hub_v.add_child(hub_btn_box)

	for hd_v in hub_defs:
		var hd: Dictionary = hd_v
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"MenuActionButton"
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(280, 38)
		btn.text = str(hd["label"])
		btn.add_theme_color_override("font_color", hd["col"])
		var action_id: String = str(hd["id"])
		btn.name = "HubBtn_" + action_id
		btn.set_meta("action_id", action_id)
		btn.mouse_entered.connect(func(): btn.grab_focus())
		btn.pressed.connect(func(): _on_hub_action(action_id))
		hub_btn_box.add_child(btn)
		_hub_buttons.append(btn)

	for i in range(_hub_buttons.size()):
		var prev_b := _hub_buttons[wrapi(i - 1, 0, _hub_buttons.size())]
		var next_b := _hub_buttons[wrapi(i + 1, 0, _hub_buttons.size())]
		_hub_buttons[i].focus_neighbor_top = prev_b.get_path()
		_hub_buttons[i].focus_neighbor_bottom = next_b.get_path()

	hub_v.add_child(MedievalUIStyle.make_hrule())

	_hub_hint_label = Label.new()
	_hub_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hub_hint_label.theme_type_variation = &"HintLabel"
	_hub_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hub_v.add_child(_hub_hint_label)

	# =========================================================================
	# 2. CLASSIC PS1 CARVED GOLD SUB-WINDOW (Level Up / Walk a Path)
	# =========================================================================
	_sub_container = MarginContainer.new()
	_sub_container.name = "SubContainer"
	_sub_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_container.add_theme_constant_override("margin_left", 44)
	_sub_container.add_theme_constant_override("margin_right", 44)
	_sub_container.add_theme_constant_override("margin_top", 28)
	_sub_container.add_theme_constant_override("margin_bottom", 26)
	_sub_container.visible = false
	root_control.add_child(_sub_container)

	var sub_win := PanelContainer.new()
	sub_win.theme_type_variation = &"ModalWindow"
	_sub_container.add_child(sub_win)

	var main_v := VBoxContainer.new()
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_theme_constant_override("separation", 10)
	sub_win.add_child(main_v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	main_v.add_child(header)

	_title_label = Label.new()
	_title_label.text = "SOUL SHRINE  —  ASCENSION"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.theme_type_variation = &"TitleLabel"
	_title_label.add_theme_font_size_override("font_size", 24)
	header.add_child(_title_label)

	var cur_row := HBoxContainer.new()
	cur_row.add_theme_constant_override("separation", 7)
	cur_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(cur_row)

	var ws_sub_ico := TextureRect.new()
	ws_sub_ico.texture = MedievalUIStyle.get_icon("icon_withershard")
	MedievalUIStyle.apply_hd_icon_filter(ws_sub_ico)
	ws_sub_ico.custom_minimum_size = Vector2(20, 20)
	ws_sub_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ws_sub_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cur_row.add_child(ws_sub_ico)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.theme_type_variation = &"CurrencyValueLabel"
	cur_row.add_child(_currency_label)

	main_v.add_child(MedievalUIStyle.make_filigree_divider(11.0))

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 12)
	main_v.add_child(tab_row)

	_tab_level_btn = Button.new()
	_tab_level_btn.text = "LEVEL UP"
	_tab_level_btn.theme_type_variation = &"TabButton"
	_tab_level_btn.focus_mode = Control.FOCUS_ALL
	_tab_level_btn.pressed.connect(func(): _switch_tab("level"))
	_tab_level_btn.mouse_entered.connect(func(): _tab_level_btn.grab_focus())
	tab_row.add_child(_tab_level_btn)

	_tab_path_btn = Button.new()
	_tab_path_btn.text = "WALK A PATH"
	_tab_path_btn.theme_type_variation = &"TabButton"
	_tab_path_btn.focus_mode = Control.FOCUS_ALL
	_tab_path_btn.pressed.connect(func(): _switch_tab("path"))
	_tab_path_btn.mouse_entered.connect(func(): _tab_path_btn.grab_focus())
	tab_row.add_child(_tab_path_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(spacer)

	_back_btn = Button.new()
	_back_btn.text = "Return to Shrine"
	_back_btn.theme_type_variation = &"TabButton"
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.pressed.connect(func(): _set_view_mode("hub"))
	_back_btn.mouse_entered.connect(func(): _back_btn.grab_focus())
	tab_row.add_child(_back_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 24)
	main_v.add_child(cols)

	var left_frame := PanelContainer.new()
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_stretch_ratio = 1.05
	left_frame.theme_type_variation = &"SubPanel"
	cols.add_child(left_frame)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	left_scroll.add_child(_list_box)

	var right_frame := PanelContainer.new()
	right_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_stretch_ratio = 0.95
	right_frame.theme_type_variation = &"SubPanel"
	cols.add_child(right_frame)

	_detail_label = RichTextLabel.new()
	_detail_label.bbcode_enabled = true
	_detail_label.fit_content = false
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.add_child(_detail_label)

	main_v.add_child(MedievalUIStyle.make_hrule())

	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_v.add_child(_hint_label)

	# =========================================================================
	# 3. EMERALD-JADE SWIRLING FOG OVERLAY (Independent of Root visibility!)
	# =========================================================================
	_fog_overlay = ColorRect.new()
	_fog_overlay.name = "GreenFogOverlay"
	_fog_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fog_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_overlay.color = Color.WHITE
	_fog_overlay.visible = false
	var sh := Shader.new()
	sh.code = GREEN_FOG_SHADER_CODE
	_fog_mat = ShaderMaterial.new()
	_fog_mat.shader = sh
	_fog_mat.set_shader_parameter("fog_intensity", 0.0)
	_fog_mat.set_shader_parameter("fog_time", 0.0)
	_fog_overlay.material = _fog_mat
	add_child(_fog_overlay)


func set_fog_intensity(intensity: float, delta: float = 0.0333) -> void:
	_fog_intensity = clampf(intensity, 0.0, 1.0)
	_fog_time += delta
	if _fog_mat:
		_fog_mat.set_shader_parameter("fog_intensity", _fog_intensity)
		_fog_mat.set_shader_parameter("fog_time", _fog_time)
	if _fog_overlay:
		_fog_overlay.visible = _fog_intensity > 0.005


func get_fog_intensity() -> float:
	return _fog_intensity


func open_menu(inv: InventorySystem, using_gamepad: bool, initial_mode: String = "hub") -> void:
	_inventory = inv
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_set_view_mode(initial_mode)


func hide_for_inventory() -> void:
	is_open = false
	if root_control:
		root_control.visible = false


func return_from_inventory() -> void:
	if _inventory == null:
		return
	is_open = true
	_open_guard_ticks = 5
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_set_view_mode("hub", 2)


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	root_control.visible = false
	shrine_menu_closed.emit()


func get_view_mode() -> String:
	return _view_mode


func get_default_focus_control() -> Control:
	if _view_mode == "hub":
		return _hub_buttons[0] if not _hub_buttons.is_empty() else null
	if not _row_buttons.is_empty():
		return _row_buttons[0]
	return _back_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _on_hub_action(action_id: String) -> void:
	match action_id:
		"level":
			_set_view_mode("level")
		"path":
			if _inventory != null and not _inventory.paths_unlocked:
				return
			_set_view_mode("path")
		"inventory":
			shrine_inventory_requested.emit()
		"resume":
			close_menu()


func _switch_tab(tab_name: String) -> void:
	if tab_name == "path" and _inventory != null and not _inventory.paths_unlocked:
		return
	_active_tab = tab_name
	_set_view_mode(tab_name)


func _set_view_mode(mode: String, hub_focus_idx: int = 0) -> void:
	if mode == "path" and _inventory != null and not _inventory.paths_unlocked:
		mode = "level"
	_view_mode = mode
	if mode == "level" or mode == "path":
		_active_tab = mode
	var in_hub := (_view_mode == "hub")
	if _dim_bg:
		_dim_bg.visible = not in_hub
	if _hub_container:
		_hub_container.visible = in_hub
	if _sub_container:
		_sub_container.visible = not in_hub
	if in_hub:
		_refresh_hub(hub_focus_idx)
	else:
		_refresh_all(0)


func _update_hint() -> void:
	if _hub_hint_label:
		_hub_hint_label.text = "A: Select   ·   B: Rise" if _using_gamepad else "Click / Enter: Select   ·   Esc: Rise"
	if _hint_label:
		_hint_label.text = "D-Pad: Navigate   ·   A: Confirm   ·   LB / RB: Tab   ·   B: Back" if _using_gamepad else "Click / Enter: Confirm   ·   Esc: Return to Shrine"


func _refresh_hub(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	var lvl := _inventory.get_character_level()
	var cost := _inventory.get_level_up_cost()
	if _hub_status_label:
		_hub_status_label.text = "Level %d   ·   %s Shards  (Next: %s)" % [
			lvl, MedievalUIStyle.format_number(_inventory.withershards), MedievalUIStyle.format_number(cost)
		]
	var visible_btns: Array[Button] = []
	for btn in _hub_buttons:
		var aid := str(btn.get_meta("action_id", ""))
		btn.visible = not (aid == "path" and not _inventory.paths_unlocked)
		if btn.visible:
			visible_btns.append(btn)
	for i in range(visible_btns.size()):
		var prev_b := visible_btns[wrapi(i - 1, 0, visible_btns.size())]
		var next_b := visible_btns[wrapi(i + 1, 0, visible_btns.size())]
		visible_btns[i].focus_neighbor_top = prev_b.get_path()
		visible_btns[i].focus_neighbor_bottom = next_b.get_path()
	if not visible_btns.is_empty():
		var target := visible_btns[clampi(focus_idx, 0, visible_btns.size() - 1)]
		if target and target.is_inside_tree():
			target.grab_focus()


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	var lvl := _inventory.get_character_level()
	var cost := _inventory.get_level_up_cost()
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	_currency_label.text = "Level %d   ·   %s   (Next: %s)" % [
		lvl, MedievalUIStyle.format_number(_inventory.withershards), MedievalUIStyle.format_number(cost)
	]

	if _tab_path_btn != null:
		_tab_path_btn.visible = _inventory.paths_unlocked
	if not _inventory.paths_unlocked and _active_tab == "path":
		_active_tab = "level"
	_tab_level_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "level" else &"TabButton"
	_tab_path_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "path" else &"TabButton"

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()

	if _active_tab == "level":
		var stats_rows := [
			{"key": "vitality", "label": "Vitality", "val": _inventory.vitality, "desc": "Raises Max HP (+2) and physical resilience."},
			{"key": "endurance", "label": "Endurance", "val": _inventory.endurance, "desc": "Raises Max Stamina (+4), Defense (+0.8), Poise (+1.5), and Carry Load."},
			{"key": "strength", "label": "Strength", "val": _inventory.strength, "desc": "Raises Physical Weapon Damage (+4% per point)."},
			{"key": "magicka", "label": "Magicka", "val": _inventory.magicka, "desc": "Raises Max Arcane (+4) and Spell Power (+5% per point)."},
		]
		var can_afford := _inventory.withershards >= cost
		for i in range(stats_rows.size()):
			var row: Dictionary = stats_rows[i]
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.custom_minimum_size = Vector2(0.0, 38.0)
			btn.text = "%s   (%d → %d)   ·   %d Shards" % [str(row["label"]), int(row["val"]), int(row["val"]) + 1, cost]
			btn.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT if can_afford else MedievalUIStyle.COL_PARCHMENT_FAINT)
			var skey: String = str(row["key"])
			var sdesc: String = str(row["desc"])
			var idx_cap: int = i
			btn.focus_entered.connect(func(): _show_level_detail(skey, sdesc))
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				if _inventory.level_up_stat(skey):
					_refresh_all(idx_cap)
			)
			_list_box.add_child(btn)
			_row_buttons.append(btn)
		_show_level_detail("vitality", str(stats_rows[0]["desc"]))
	else:
		for i in range(PathSystem.PATH_ORDER.size()):
			var pid: String = str(PathSystem.PATH_ORDER[i])
			var pd := PathSystem.get_path_def(pid)
			var is_active := _inventory.active_path_id == pid
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.custom_minimum_size = Vector2(0.0, 38.0)
			btn.icon = MedievalUIStyle.get_icon("icon_quest")
			btn.expand_icon = true
			btn.text = "  %s%s" % [str(pd["name"]), ("   ·   Sworn" if is_active else "")]
			btn.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT if is_active else MedievalUIStyle.COL_PARCHMENT)
			var cap_pid: String = pid
			var idx_cap: int = i
			btn.focus_entered.connect(func(): _show_path_detail(cap_pid))
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				_inventory.set_active_path(cap_pid)
				_refresh_all(idx_cap)
			)
			_list_box.add_child(btn)
			_row_buttons.append(btn)
		_show_path_detail(str(pdef["id"]))

	_wire_focus()
	var focus_target: Control = _row_buttons[clampi(focus_idx, 0, _row_buttons.size() - 1)] if not _row_buttons.is_empty() else _back_btn
	if focus_target and focus_target.is_inside_tree():
		focus_target.grab_focus()


func _show_level_detail(stat_key: String, stat_desc: String) -> void:
	if _inventory == null or _detail_label == null:
		return
	var st := _inventory.get_effective_stats(false, false)
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	var path_line := ("[color=#999286]Sworn Path[/color]    %s\n" % str(pdef["name"])) if _inventory.paths_unlocked else ""
	_detail_label.text = (
		"[color=#c7b896][b]%s[/b][/color]\n"
		+ "%s\n\n"
		+ "%s"
		+ "[color=#999286]Max HP[/color]          %d       [color=#999286]Max Arcane[/color]    %d\n"
		+ "[color=#999286]Max Stamina[/color]   %d       [color=#999286]Equip Load[/color]    %.1f / %.1f\n"
		+ "[color=#999286]Attack Power[/color]  %d%%    [color=#999286]Spell Power[/color]   %d%%\n"
		+ "[color=#999286]Defense[/color]          %.1f     [color=#999286]Poise[/color]             %.0f"
	) % [
		stat_key.to_upper(),
		stat_desc,
		path_line,
		int(roundf(float(st["max_hp"]))), int(roundf(float(st["max_arcane"]))),
		int(roundf(float(st.get("max_stamina", 120.0)))), float(st["equip_load"]), float(st["max_equip_load"]),
		int(roundf(float(st["phys_dmg_mult"]) * 100.0)), int(roundf(float(st["arcane_dmg_mult"]) * 100.0)),
		float(st["defense"]), float(st["poise"]),
	]


func _show_path_detail(path_id: String) -> void:
	if _detail_label == null:
		return
	var pd := PathSystem.get_path_def(path_id)
	var is_cur := _inventory != null and _inventory.active_path_id == path_id
	var tag := "\n\n[color=#91b09c][b]Currently Sworn Path[/b][/color]" if is_cur else "\n\n[color=#999286]Select to swear this Path (changeable at any Soul Shrine).[/color]"
	_detail_label.text = (
		"[color=#c7b896][b]%s[/b][/color]\n"
		+ "[color=#999286]%s[/color]\n\n"
		+ "%s\n\n"
		+ "[color=#c7b896][b]Combat Rules[/b][/color]\n%s%s"
	) % [str(pd["name"]), str(pd["faction_tie"]), str(pd["summary"]), str(pd["rule_note"]), tag]


func _wire_focus() -> void:
	var has_path := _inventory == null or _inventory.paths_unlocked
	if has_path:
		_tab_level_btn.focus_neighbor_right = _tab_path_btn.get_path()
		_tab_path_btn.focus_neighbor_left = _tab_level_btn.get_path()
		_tab_path_btn.focus_neighbor_right = _back_btn.get_path()
		_back_btn.focus_neighbor_left = _tab_path_btn.get_path()
	else:
		_tab_level_btn.focus_neighbor_right = _back_btn.get_path()
		_back_btn.focus_neighbor_left = _tab_level_btn.get_path()
	if not _row_buttons.is_empty():
		_tab_level_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_tab_path_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_back_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		var active_tab_btn := _tab_level_btn if _active_tab == "level" else _tab_path_btn
		for i in range(_row_buttons.size()):
			var b := _row_buttons[i]
			b.focus_neighbor_top = active_tab_btn.get_path() if i == 0 else _row_buttons[i - 1].get_path()
			b.focus_neighbor_bottom = _back_btn.get_path() if i == _row_buttons.size() - 1 else _row_buttons[i + 1].get_path()
			b.focus_neighbor_right = _back_btn.get_path()


func _physics_process(_delta: float) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1


func _input(event: InputEvent) -> void:
	if is_open and _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _open_guard_ticks > 0:
		return
	var cancel_pressed := event.is_action_pressed("ui_cancel") or event.is_action_pressed("sprint")
	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		cancel_pressed = true
	if cancel_pressed:
		if _view_mode == "hub":
			close_menu()
		else:
			_set_view_mode("hub")
		get_viewport().set_input_as_handled()
		return
	if _view_mode != "hub" and event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab("level")
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab("path")
			get_viewport().set_input_as_handled()
