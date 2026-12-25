extends CanvasLayer

signal shrine_menu_closed

var root_control: Control = null
var _title_label: Label = null
var _currency_label: Label = null
var _tab_level_btn: Button = null
var _tab_path_btn: Button = null
var _list_box: VBoxContainer = null
var _detail_label: RichTextLabel = null
var _leave_btn: Button = null
var _hint_label: Label = null

var is_open: bool = false
var _inventory: InventorySystem = null
var _using_gamepad: bool = false
var _active_tab: String = "level" # "level" | "path"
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
	add_child(root_control)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.035, 0.62)
	root_control.add_child(dim)

	var safe := MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 42)
	safe.add_theme_constant_override("margin_right", 42)
	safe.add_theme_constant_override("margin_top", 34)
	safe.add_theme_constant_override("margin_bottom", 34)
	root_control.add_child(safe)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 470)
	panel.theme_type_variation = &"HudPanel"
	center.add_child(panel)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	panel.add_child(main_v)

	var header := HBoxContainer.new()
	main_v.add_child(header)

	_title_label = Label.new()
	_title_label.text = "◈ SOUL SHRINE  ·  COMMUNE & ASCEND"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.theme_type_variation = &"SectionLabel"
	_title_label.add_theme_color_override("font_color", Color(0.46, 0.96, 0.74))
	header.add_child(_title_label)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.theme_type_variation = &"HudHeaderLabel"
	header.add_child(_currency_label)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	main_v.add_child(tab_row)

	_tab_level_btn = Button.new()
	_tab_level_btn.text = "LEVEL UP (WITHERSHARDS)"
	_tab_level_btn.focus_mode = Control.FOCUS_ALL
	_tab_level_btn.pressed.connect(func(): _switch_tab("level"))
	_tab_level_btn.mouse_entered.connect(func(): _tab_level_btn.grab_focus())
	tab_row.add_child(_tab_level_btn)

	_tab_path_btn = Button.new()
	_tab_path_btn.text = "WALK A PATH"
	_tab_path_btn.focus_mode = Control.FOCUS_ALL
	_tab_path_btn.pressed.connect(func(): _switch_tab("path"))
	_tab_path_btn.mouse_entered.connect(func(): _tab_path_btn.grab_focus())
	tab_row.add_child(_tab_path_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(spacer)

	_leave_btn = Button.new()
	_leave_btn.text = "Stand Up & Leave"
	_leave_btn.focus_mode = Control.FOCUS_ALL
	_leave_btn.pressed.connect(close_menu)
	_leave_btn.mouse_entered.connect(func(): _leave_btn.grab_focus())
	tab_row.add_child(_leave_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	main_v.add_child(cols)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(390, 310)
	cols.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_list_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.custom_minimum_size = Vector2(320, 310)
	right_panel.theme_type_variation = &"HudSlot"
	cols.add_child(right_panel)

	_detail_label = RichTextLabel.new()
	_detail_label.bbcode_enabled = true
	_detail_label.fit_content = false
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(_detail_label)

	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"HintLabel"
	main_v.add_child(_hint_label)


func open_menu(inv: InventorySystem, using_gamepad: bool) -> void:
	_inventory = inv
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	root_control.visible = true
	_refresh_all(0)


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	root_control.visible = false
	shrine_menu_closed.emit()


func get_default_focus_control() -> Control:
	if not _row_buttons.is_empty():
		return _row_buttons[0]
	return _leave_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_refresh_all(0)


func _update_hint() -> void:
	if _using_gamepad:
		_hint_label.text = "[D-Pad / Stick] Navigate   ·   [A] Confirm Upgrade / Swear Path   ·   [LB / RB] Switch Tab   ·   [B] Stand Up"
	else:
		_hint_label.text = "[Arrows / Click] Select & Confirm   ·   [Esc / E] Stand Up"


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	var lvl := _inventory.get_character_level()
	var cost := _inventory.get_level_up_cost()
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	_currency_label.text = "LV.%d  ·  ◆ %d Withershards  ·  Next: ◆ %d" % [lvl, _inventory.withershards, cost]

	_tab_level_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "level" else &""
	_tab_path_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "path" else &""

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()

	if _active_tab == "level":
		var stats_rows := [
			{"key": "vitality", "label": "Vitality", "val": _inventory.vitality, "desc": "Raises Max HP (+2) & resilience.", "col": Color(0.94, 0.44, 0.44)},
			{"key": "endurance", "label": "Endurance", "val": _inventory.endurance, "desc": "Raises Defense (+0.8), Poise (+1.5), Guard Stability (+3) & Carry Load.", "col": Color(0.44, 0.88, 0.56)},
			{"key": "strength", "label": "Strength", "val": _inventory.strength, "desc": "Raises Physical Weapon Damage (+4% per point).", "col": Color(0.96, 0.78, 0.42)},
			{"key": "magicka", "label": "Magicka", "val": _inventory.magicka, "desc": "Raises Max Arcane (+4) & Spell Power (+5% per point).", "col": Color(0.42, 0.86, 0.98)},
		]
		var can_afford := _inventory.withershards >= cost
		for i in range(stats_rows.size()):
			var row: Dictionary = stats_rows[i]
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var affordable_tag := "  [◆ %d]" % cost if can_afford else "  [NEED ◆ %d]" % cost
			btn.text = "+1  %-11s  (%d → %d)%s" % [str(row["label"]), int(row["val"]), int(row["val"]) + 1, affordable_tag]
			btn.add_theme_color_override("font_color", row["col"] if can_afford else Color(0.54, 0.54, 0.54))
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
			btn.text = "%s%s" % [str(pd["name"]), ("  ◆ ACTIVE" if is_active else "")]
			btn.add_theme_color_override("font_color", pd.get("color", Color.WHITE))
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
	var focus_target: Control = _row_buttons[clampi(focus_idx, 0, _row_buttons.size() - 1)] if not _row_buttons.is_empty() else _leave_btn
	if focus_target and focus_target.is_inside_tree():
		focus_target.grab_focus()


func _show_level_detail(stat_key: String, stat_desc: String) -> void:
	if _inventory == null or _detail_label == null:
		return
	var st := _inventory.get_effective_stats(false, false)
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	_detail_label.text = (
		"[color=#72f0b8][b]ASCENSION PREVIEW (%s)[/b][/color]\n"
		+ "%s\n"
		+ "[color=#66787a]─────────────────────────[/color]\n"
		+ "Path: [b]%s[/b]\n"
		+ "Max HP: [b]%d[/b]   Max Arcane: [b]%d[/b]\n"
		+ "Guard Stability: [b]%d[/b]   Equip Load: [b]%.1f / %.1f[/b]\n"
		+ "Attack Power: [b]%d%%[/b]   Spell Power: [b]%d%%[/b]\n"
		+ "Defense: [b]%.1f[/b]   Poise: [b]%.0f[/b]"
	) % [
		stat_key.to_upper(),
		stat_desc,
		str(pdef["name"]),
		int(roundf(float(st["max_hp"]))), int(roundf(float(st["max_arcane"]))),
		int(roundf(float(st.get("max_guard_posture", 85.0)))), float(st["equip_load"]), float(st["max_equip_load"]),
		int(roundf(float(st["phys_dmg_mult"]) * 100.0)), int(roundf(float(st["arcane_dmg_mult"]) * 100.0)),
		float(st["defense"]), float(st["poise"]),
	]


func _show_path_detail(path_id: String) -> void:
	if _detail_label == null:
		return
	var pd := PathSystem.get_path_def(path_id)
	var is_cur := _inventory != null and _inventory.active_path_id == path_id
	var tag := "\n\n[color=#80f2b0][b]Currently Sworn Path[/b][/color]" if is_cur else "\n\n[color=#d8c88a]Select to swear this Path (switch freely at any Soul Shrine).[/color]"
	_detail_label.text = (
		"[color=#f2dfa0][b]%s[/b][/color]\n"
		+ "[color=#8fa4a8]%s[/color]\n\n"
		+ "%s\n\n"
		+ "[color=#f6a86a][b]Combat Rules:[/b][/color]\n%s%s"
	) % [str(pd["name"]), str(pd["faction_tie"]), str(pd["summary"]), str(pd["rule_note"]), tag]


func _wire_focus() -> void:
	_tab_level_btn.focus_neighbor_right = _tab_path_btn.get_path()
	_tab_path_btn.focus_neighbor_left = _tab_level_btn.get_path()
	_tab_path_btn.focus_neighbor_right = _leave_btn.get_path()
	_leave_btn.focus_neighbor_left = _tab_path_btn.get_path()
	if not _row_buttons.is_empty():
		_tab_level_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_tab_path_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_leave_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		var active_tab_btn := _tab_level_btn if _active_tab == "level" else _tab_path_btn
		for i in range(_row_buttons.size()):
			var b := _row_buttons[i]
			b.focus_neighbor_top = active_tab_btn.get_path() if i == 0 else _row_buttons[i - 1].get_path()
			b.focus_neighbor_bottom = _leave_btn.get_path() if i == _row_buttons.size() - 1 else _row_buttons[i + 1].get_path()
			b.focus_neighbor_right = _leave_btn.get_path()


func _physics_process(_delta: float) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _open_guard_ticks > 0:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("sprint"):
		close_menu()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			close_menu()
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab("level")
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab("path")
			get_viewport().set_input_as_handled()
