extends CanvasLayer

signal pause_resumed
signal open_inventory_requested(initial_tab: String)
signal respawn_at_shrine_requested
signal settings_changed

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

# Elden Ring-inspired Left-Anchored System Menu Strip:
# Lets Witherfeld remain visible on the right behind a subtle dark wash,
# framed only by a hairline antique-brass vertical edge and Cinzel serif commands.

var root_control: Control = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _button_box: VBoxContainer = null
var _hint_label: Label = null

var is_open: bool = false
var _player: Node = null
var _using_gamepad: bool = false
var _view: String = "main" # "main" | "settings"
var _open_guard_ticks: int = 0
var _buttons: Array[Button] = []


func _ready() -> void:
	layer = 18
	_build_ui()
	root_control.visible = false


func _build_ui() -> void:
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	MedievalUIStyle.apply_hd_ui_filter(root_control)
	add_child(root_control)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.023, 0.021, 0.50)
	root_control.add_child(dim)

	# Classic PS1 left-docked carved gold-bevel RPG command window
	var safe := MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 36)
	safe.add_theme_constant_override("margin_right", 36)
	safe.add_theme_constant_override("margin_top", 36)
	safe.add_theme_constant_override("margin_bottom", 36)
	root_control.add_child(safe)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(hbox)

	var vcenter := CenterContainer.new()
	vcenter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_child(vcenter)

	var win := PanelContainer.new()
	win.name = "PausePortraitWindow"
	win.custom_minimum_size = Vector2(360, 460)
	win.theme_type_variation = &"ModalWindow"
	vcenter.add_child(win)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	win.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "ETERNAFALL"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.theme_type_variation = &"TitleLabel"
	_title_label.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "SYSTEM"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.theme_type_variation = &"SectionLabel"
	_subtitle_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	vbox.add_child(_subtitle_label)

	vbox.add_child(MedievalUIStyle.make_filigree_divider(14.0))

	_button_box = VBoxContainer.new()
	_button_box.add_theme_constant_override("separation", 5)
	vbox.add_child(_button_box)

	vbox.add_child(MedievalUIStyle.make_hrule())

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_hint_label)


func open_menu(player: Node, using_gamepad: bool, initial_view: String = "main") -> void:
	_player = player
	_using_gamepad = using_gamepad
	_view = initial_view
	is_open = true
	_open_guard_ticks = 4
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_rebuild_view(0)


func close_menu(emit_resume: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	root_control.visible = false
	if emit_resume:
		pause_resumed.emit()


func get_default_focus_control() -> Control:
	if not _buttons.is_empty():
		return _buttons[0]
	return null


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _update_hint() -> void:
	if _hint_label == null:
		return
	if _view == "settings":
		_hint_label.text = "D-Pad / A: Adjust   ·   B: Back" if _using_gamepad else "Click / Arrows: Adjust   ·   Esc: Back"
	else:
		_hint_label.text = "A: Select   ·   B / Start: Resume" if _using_gamepad else "Click / Enter: Select   ·   Esc: Resume"


func _rebuild_view(focus_idx: int = 0) -> void:
	for c in _button_box.get_children():
		_button_box.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_update_hint()

	if _view == "main":
		_subtitle_label.text = "SYSTEM"
		_add_action_button("Resume", MedievalUIStyle.COL_PARCHMENT, func():
			close_menu(true)
		)
		_add_action_button("Map", MedievalUIStyle.COL_PARCHMENT, func():
			close_menu(false)
			open_inventory_requested.emit("map")
		)
		_add_action_button("Inventory", MedievalUIStyle.COL_PARCHMENT, func():
			close_menu(false)
			open_inventory_requested.emit("inventory")
		)
		_add_action_button("Journal", MedievalUIStyle.COL_PARCHMENT, func():
			close_menu(false)
			open_inventory_requested.emit("journal")
		)
		_add_action_button("Settings", MedievalUIStyle.COL_PARCHMENT, func():
			_view = "settings"
			_rebuild_view(0)
		)
		_add_action_button("Return to Soul Shrine", MedievalUIStyle.COL_JADE_TEXT, func():
			close_menu(false)
			respawn_at_shrine_requested.emit()
		)
		_add_action_button("Quit Game", MedievalUIStyle.COL_CRIMSON_TEXT, func():
			if get_tree():
				get_tree().quit()
		)
	else:
		_subtitle_label.text = "SETTINGS"
		_add_action_button("", MedievalUIStyle.COL_PARCHMENT, func():
			_step_camera_sensitivity(0.2)
			_refresh_settings_labels(0)
		)
		_add_action_button("", MedievalUIStyle.COL_PARCHMENT, func():
			_toggle_invert_y()
			_refresh_settings_labels(1)
		)
		_add_action_button("", MedievalUIStyle.COL_JADE_TEXT, func():
			_cycle_graphics_preset(1)
			_refresh_settings_labels(2)
		)
		_add_action_button("", MedievalUIStyle.COL_GOLD_TITLE, func():
			_toggle_psx_shader()
			_refresh_settings_labels(3)
		)
		_add_action_button("", MedievalUIStyle.COL_PARCHMENT, func():
			_cycle_psx_preset(1)
			_refresh_settings_labels(4)
		)
		_add_action_button("", MedievalUIStyle.COL_PARCHMENT_DIM, func():
			HitboxDebug.toggle_debug_mode()
			settings_changed.emit()
			_refresh_settings_labels(5)
		)
		_add_action_button("Back", MedievalUIStyle.COL_PARCHMENT_DIM, func():
			_view = "main"
			_rebuild_view(4)
		)
		_refresh_settings_labels(-1)

	_wire_focus()
	if not _buttons.is_empty():
		var idx := clampi(focus_idx, 0, _buttons.size() - 1)
		if _buttons[idx].is_inside_tree():
			_buttons[idx].grab_focus()


func _refresh_settings_labels(keep_focus_idx: int = -1) -> void:
	if _view != "settings" or _buttons.size() < 6:
		return
	var sens := _get_cam_sens()
	var inv_y := _get_invert_y()
	var fog_lbl := _get_graphics_preset_label()
	var psx_on := _get_psx_enabled()
	var psx_lbl := _get_psx_preset_label()
	var dbg_on := HitboxDebug.is_debug_mode()
	_buttons[0].text = "Camera Speed:  %.1fx" % sens
	_buttons[1].text = "Invert Y-Axis:  %s" % ("On" if inv_y else "Off")
	_buttons[2].text = "Fog & Render:  %s" % fog_lbl
	_buttons[3].text = "PSX Shader (F6):  %s" % ("On" if psx_on else "Off")
	_buttons[4].text = "PSX Preset:  %s" % MedievalUIStyle.format_title_case(psx_lbl)
	_buttons[5].text = "Debug Mode (`):  %s" % ("On" if dbg_on else "Off")
	if keep_focus_idx >= 0 and keep_focus_idx < _buttons.size() and _buttons[keep_focus_idx].is_inside_tree():
		_buttons[keep_focus_idx].grab_focus()


func _add_action_button(label_text: String, tint: Color, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.theme_type_variation = &"MenuActionButton"
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(280, 40)
	btn.add_theme_color_override("font_color", tint)
	btn.mouse_entered.connect(func(): btn.grab_focus())
	btn.pressed.connect(on_pressed)
	_button_box.add_child(btn)
	_buttons.append(btn)
	return btn


func _wire_focus() -> void:
	for i in range(_buttons.size()):
		var b := _buttons[i]
		b.focus_neighbor_top = _buttons[wrapi(i - 1, 0, _buttons.size())].get_path()
		b.focus_neighbor_bottom = _buttons[wrapi(i + 1, 0, _buttons.size())].get_path()


func _get_cam_sens() -> float:
	if _player != null and is_instance_valid(_player) and "camera_sensitivity_mult" in _player:
		return float(_player.get("camera_sensitivity_mult"))
	return 1.0


func _step_camera_sensitivity(delta_step: float) -> void:
	var cur := _get_cam_sens()
	var next := snappedf(cur + delta_step, 0.1)
	if next > 2.21:
		next = 0.4
	elif next < 0.39:
		next = 2.2
	if _player != null and is_instance_valid(_player) and "camera_sensitivity_mult" in _player:
		_player.set("camera_sensitivity_mult", next)
	settings_changed.emit()


func _get_invert_y() -> bool:
	if _player != null and is_instance_valid(_player) and "invert_camera_y" in _player:
		return bool(_player.get("invert_camera_y"))
	return false


func _toggle_invert_y() -> void:
	if _player != null and is_instance_valid(_player) and "invert_camera_y" in _player:
		_player.set("invert_camera_y", not bool(_player.get("invert_camera_y")))
	settings_changed.emit()


func _get_psx_enabled() -> bool:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("is_psx_pass_enabled"):
		return bool(pipe.is_psx_pass_enabled())
	return false


func _toggle_psx_shader() -> void:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("toggle_psx_pass"):
		pipe.toggle_psx_pass()
	settings_changed.emit()


func _get_psx_preset_label() -> String:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("get_preset_label"):
		return str(pipe.get_preset_label())
	return "Native · No Filter"


func _cycle_psx_preset(step: int = 1) -> void:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null:
		if step < 0 and pipe.has_method("apply_preset_index"):
			var presets_count := 4
			var cur_idx := int(pipe.get("_preset_index"))
			pipe.call("apply_preset_index", wrapi(cur_idx + step, 0, presets_count), true)
		elif pipe.has_method("cycle_preset"):
			pipe.cycle_preset()
	settings_changed.emit()


func _get_graphics_preset_label() -> String:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("get_graphics_preset_label"):
		return str(pipe.get_graphics_preset_label())
	return "Low · Close Fog"


func _cycle_graphics_preset(step: int = 1) -> void:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("cycle_graphics_preset"):
		pipe.cycle_graphics_preset(step)
	settings_changed.emit()


func _physics_process(_delta: float) -> void:
	if is_open and _open_guard_ticks > 0:
		_open_guard_ticks -= 1


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _view == "settings":
			_view = "main"
			_rebuild_view(4)
		else:
			close_menu(true)
		get_viewport().set_input_as_handled()
		return
	if not _buttons.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_W or kc == KEY_S:
			var cur_idx := _buttons.find(get_viewport().gui_get_focus_owner())
			if cur_idx < 0:
				cur_idx = 0
			var next_idx := wrapi(cur_idx + (-1 if kc == KEY_W else 1), 0, _buttons.size())
			_buttons[next_idx].grab_focus()
			get_viewport().set_input_as_handled()
			return
	if _view == "settings" and _buttons.size() >= 6:
		var focused := get_viewport().gui_get_focus_owner()
		var dir := -1 if event.is_action_pressed("ui_left") else (1 if event.is_action_pressed("ui_right") else 0)
		if dir == 0 and event is InputEventKey and event.pressed and not event.echo:
			var skc := (event as InputEventKey).keycode
			if skc == KEY_A:
				dir = -1
			elif skc == KEY_D:
				dir = 1
		if dir != 0:
			if focused == _buttons[0]:
				_step_camera_sensitivity(0.2 * float(dir))
				_refresh_settings_labels(0)
				get_viewport().set_input_as_handled()
				return
			elif focused == _buttons[1]:
				_toggle_invert_y()
				_refresh_settings_labels(1)
				get_viewport().set_input_as_handled()
				return
			elif focused == _buttons[2]:
				_cycle_graphics_preset(dir)
				_refresh_settings_labels(2)
				get_viewport().set_input_as_handled()
				return
			elif focused == _buttons[3]:
				_toggle_psx_shader()
				_refresh_settings_labels(3)
				get_viewport().set_input_as_handled()
				return
			elif focused == _buttons[4]:
				_cycle_psx_preset(dir)
				_refresh_settings_labels(4)
				get_viewport().set_input_as_handled()
				return
			elif focused == _buttons[5]:
				HitboxDebug.toggle_debug_mode()
				settings_changed.emit()
				_refresh_settings_labels(5)
				get_viewport().set_input_as_handled()
				return
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			if _view == "settings":
				_view = "main"
				_rebuild_view(4)
			else:
				close_menu(true)
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_START:
			close_menu(true)
			get_viewport().set_input_as_handled()
