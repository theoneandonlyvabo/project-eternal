extends CanvasLayer

signal pause_resumed
signal open_inventory_requested(initial_tab: String)
signal respawn_at_shrine_requested
signal settings_changed

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")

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
	add_child(root_control)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.020, 0.026, 0.72)
	root_control.add_child(dim)

	var safe := MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 48)
	safe.add_theme_constant_override("margin_right", 48)
	safe.add_theme_constant_override("margin_top", 36)
	safe.add_theme_constant_override("margin_bottom", 36)
	root_control.add_child(safe)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	panel.theme_type_variation = &"ModalWindow"
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "ETERNAFALL"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.theme_type_variation = &"TitleLabel"
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "PAUSED"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.theme_type_variation = &"SectionLabel"
	_subtitle_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.80))
	vbox.add_child(_subtitle_label)

	_button_box = VBoxContainer.new()
	_button_box.add_theme_constant_override("separation", 7)
	vbox.add_child(_button_box)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.theme_type_variation = &"HintLabel"
	vbox.add_child(_hint_label)


func open_menu(player: Node, using_gamepad: bool, initial_view: String = "main") -> void:
	_player = player
	_using_gamepad = using_gamepad
	_view = initial_view
	is_open = true
	_open_guard_ticks = 4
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
		_hint_label.text = "[D-Pad / A] Adjust Setting   ·   [B] Back" if _using_gamepad else "[Click / Left-Right / Enter] Adjust   ·   [Esc] Back"
	else:
		_hint_label.text = "[D-Pad / Stick] Navigate   ·   [A] Select   ·   [B / Start] Resume" if _using_gamepad else "[Arrows / Click] Select   ·   [Esc] Resume"


func _rebuild_view(focus_idx: int = 0) -> void:
	for c in _button_box.get_children():
		_button_box.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_update_hint()

	if _view == "main":
		_subtitle_label.text = "PAUSED"
		_add_action_button("Resume Game", Color(0.94, 0.96, 0.90), func():
			close_menu(true)
		)
		_add_action_button("Equipment & Inventory", Color(0.90, 0.86, 0.72), func():
			close_menu(false)
			open_inventory_requested.emit("gear")
		)
		_add_action_button("Quests & Factions", Color(0.56, 0.92, 0.80), func():
			close_menu(false)
			open_inventory_requested.emit("journal")
		)
		_add_action_button("Settings", Color(0.76, 0.86, 0.96), func():
			_view = "settings"
			_rebuild_view(0)
		)
		_add_action_button("Return to Soul Shrine", Color(0.46, 0.92, 0.68), func():
			close_menu(false)
			respawn_at_shrine_requested.emit()
		)
		_add_action_button("Quit Game", Color(0.92, 0.44, 0.40), func():
			if get_tree():
				get_tree().quit()
		)
	else:
		_subtitle_label.text = "SETTINGS  (LIVE)"
		var sens := _get_cam_sens()
		var inv_y := _get_invert_y()
		var psx_lbl := _get_psx_preset_label()
		var dbg_on := HitboxDebug.enabled

		_add_action_button("Camera Sensitivity:  %.1fx" % sens, Color(0.92, 0.92, 0.86), func():
			_step_camera_sensitivity(0.2)
			_rebuild_view(0)
		)
		_add_action_button("Invert Camera Y:  %s" % ("ON" if inv_y else "OFF"), Color(0.92, 0.92, 0.86), func():
			_toggle_invert_y()
			_rebuild_view(1)
		)
		_add_action_button("PSX Display:  %s" % psx_lbl, Color(0.94, 0.86, 0.56), func():
			_cycle_psx_preset()
			_rebuild_view(2)
		)
		_add_action_button("Hitbox Debug Overlay:  %s" % ("ON" if dbg_on else "OFF"), Color(0.68, 0.90, 0.96), func():
			HitboxDebug.enabled = not HitboxDebug.enabled
			settings_changed.emit()
			_rebuild_view(3)
		)
		_add_action_button("Back", Color(0.82, 0.84, 0.82), func():
			_view = "main"
			_rebuild_view(3)
		)

	_wire_focus()
	if not _buttons.is_empty():
		var idx := clampi(focus_idx, 0, _buttons.size() - 1)
		if _buttons[idx].is_inside_tree():
			_buttons[idx].grab_focus()


func _add_action_button(label_text: String, tint: Color, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(360, 38)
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


func _get_psx_preset_label() -> String:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("get_preset_label"):
		return str(pipe.get_preset_label())
	return "NATIVE · PURE PSX"


func _cycle_psx_preset() -> void:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("cycle_preset"):
		pipe.cycle_preset()
	settings_changed.emit()


func _physics_process(_delta: float) -> void:
	if is_open and _open_guard_ticks > 0:
		_open_guard_ticks -= 1


func _input(event: InputEvent) -> void:
	if not is_open or _open_guard_ticks > 0:
		return
	if event.is_action_pressed("ui_cancel"):
		if _view == "settings":
			_view = "main"
			_rebuild_view(3)
		else:
			close_menu(true)
		get_viewport().set_input_as_handled()
		return
	if _view == "settings" and not _buttons.is_empty():
		var focused := get_viewport().gui_get_focus_owner()
		if focused == _buttons[0]:
			if event.is_action_pressed("ui_left"):
				_step_camera_sensitivity(-0.2)
				_rebuild_view(0)
				get_viewport().set_input_as_handled()
				return
			elif event.is_action_pressed("ui_right"):
				_step_camera_sensitivity(0.2)
				_rebuild_view(0)
				get_viewport().set_input_as_handled()
				return
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			if _view == "settings":
				_view = "main"
				_rebuild_view(3)
			else:
				close_menu(true)
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_START:
			close_menu(true)
			get_viewport().set_input_as_handled()
