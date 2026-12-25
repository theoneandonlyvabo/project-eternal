extends CanvasLayer

signal dialogue_closed

@onready var root_control: Control = $Root
@onready var name_label: Label = $Root/TopRightMargin/NameLabel
@onready var speech_panel: PanelContainer = $Root/BottomMargin/Centerer/DialogueColumn/SpeechPanel
@onready var speech_label: RichTextLabel = $Root/BottomMargin/Centerer/DialogueColumn/SpeechPanel/SpeechLabel
@onready var choices_panel: PanelContainer = $Root/BottomMargin/Centerer/DialogueColumn/ChoicesPanel
@onready var choices_list: VBoxContainer = $Root/BottomMargin/Centerer/DialogueColumn/ChoicesPanel/ChoicesList
@onready var hint_label: Label = $Root/BottomMargin/Centerer/DialogueColumn/HintLabel

var is_open: bool = false
var _using_gamepad: bool = false
var _tree: Dictionary = {}
var _current_node_id: String = "start"
var _visited_choices: Dictionary = {} # key: "node_id:choice_idx" -> true

var _full_speech_text: String = ""
var _visible_chars: float = 0.0
var _speech_finished: bool = true

var _choice_buttons: Array[Button] = []
var _choice_data: Array = []
var _selected_idx: int = 0
var _open_guard_ticks: int = 0
var _stick_nav_cooldown: int = 0

var _style_choice_normal: StyleBoxFlat
var _style_choice_hover: StyleBoxFlat


func _ready() -> void:
	_build_styles()
	if root_control:
		root_control.visible = false


func _build_styles() -> void:
	# Dark obsidian-parchment speech panel (FNV / Skyrim readable translucent plate)
	var speech_style := StyleBoxFlat.new()
	speech_style.bg_color = Color(0.035, 0.048, 0.056, 0.84)
	speech_style.border_color = Color(0.66, 0.60, 0.44, 0.45)
	speech_style.set_border_width_all(1)
	speech_style.set_corner_radius_all(2)
	speech_style.content_margin_left = 20.0
	speech_style.content_margin_right = 20.0
	speech_style.content_margin_top = 13.0
	speech_style.content_margin_bottom = 13.0
	if speech_panel:
		speech_panel.add_theme_stylebox_override("panel", speech_style)

	# Framed choices box (Fallout: New Vegas bottom-center dialogue frame)
	var choices_style := StyleBoxFlat.new()
	choices_style.bg_color = Color(0.03, 0.042, 0.05, 0.88)
	choices_style.border_color = Color(0.76, 0.64, 0.38, 0.65)
	choices_style.set_border_width_all(1)
	choices_style.set_corner_radius_all(2)
	choices_style.content_margin_left = 12.0
	choices_style.content_margin_right = 12.0
	choices_style.content_margin_top = 10.0
	choices_style.content_margin_bottom = 10.0
	if choices_panel:
		choices_panel.add_theme_stylebox_override("panel", choices_style)

	_style_choice_normal = StyleBoxFlat.new()
	_style_choice_normal.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_style_choice_normal.content_margin_left = 12.0
	_style_choice_normal.content_margin_right = 12.0
	_style_choice_normal.content_margin_top = 6.0
	_style_choice_normal.content_margin_bottom = 6.0

	_style_choice_hover = StyleBoxFlat.new()
	_style_choice_hover.bg_color = Color(0.46, 0.34, 0.14, 0.34)
	_style_choice_hover.border_color = Color(0.88, 0.72, 0.38, 0.88)
	_style_choice_hover.set_border_width_all(1)
	_style_choice_hover.set_corner_radius_all(2)
	_style_choice_hover.content_margin_left = 11.0
	_style_choice_hover.content_margin_right = 11.0
	_style_choice_hover.content_margin_top = 5.0
	_style_choice_hover.content_margin_bottom = 5.0


func open_dialogue(npc_name: String, dialogue_tree: Dictionary, using_gamepad: bool) -> void:
	_tree = dialogue_tree
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	_stick_nav_cooldown = 0
	if name_label:
		name_label.text = npc_name
	if root_control:
		root_control.visible = true
	_update_hint()
	_enter_node("start")


func close_dialogue() -> void:
	if not is_open:
		return
	is_open = false
	if root_control:
		root_control.visible = false
	dialogue_closed.emit()


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _update_hint() -> void:
	if hint_label == null:
		return
	if _using_gamepad:
		hint_label.text = "[Stick / D-Pad] Select   ·   [A / Y] Confirm   ·   [B] Leave"
	else:
		hint_label.text = "[W / S] Select   ·   [E / Click] Confirm   ·   [Esc] Leave"


func _enter_node(node_id: String) -> void:
	if not _tree.has(node_id):
		close_dialogue()
		return
	_current_node_id = node_id
	var node_data: Dictionary = _tree[node_id]
	_full_speech_text = str(node_data.get("text", ""))
	_visible_chars = 0.0
	_speech_finished = _full_speech_text.is_empty()
	if speech_label:
		speech_label.text = _full_speech_text
		speech_label.visible_characters = 0

	_choice_data = node_data.get("choices", [])
	_rebuild_choice_buttons()


func _rebuild_choice_buttons() -> void:
	for child in choices_list.get_children():
		child.queue_free()
	_choice_buttons.clear()
	_selected_idx = 0

	if _choice_data.is_empty():
		_choice_data = [{"text": "Leave.", "next": ""}]

	for i in range(_choice_data.size()):
		var c: Dictionary = _choice_data[i]
		var btn := Button.new()
		btn.flat = false
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 17)

		var idx := i
		btn.mouse_entered.connect(func(): _select_index(idx))
		btn.pressed.connect(func(): _confirm_choice(idx))

		choices_list.add_child(btn)
		_choice_buttons.append(btn)

	_refresh_choice_styles()


func _select_index(idx: int) -> void:
	if _choice_buttons.is_empty():
		return
	_selected_idx = wrapi(idx, 0, _choice_buttons.size())
	_refresh_choice_styles()


func _refresh_choice_styles() -> void:
	for i in range(_choice_buttons.size()):
		var btn := _choice_buttons[i]
		var c: Dictionary = _choice_data[i]
		var is_sel := (i == _selected_idx)
		var visit_key := "%s:%d" % [_current_node_id, i]
		var visited := _visited_choices.has(visit_key) and str(c.get("next", "")) != ""

		var prefix := "◆  " if is_sel else "    "
		var tag := str(c.get("tag", ""))
		var label_txt := str(c.get("text", "..."))
		btn.text = "%s%s%s" % [prefix, (tag + " " if not tag.is_empty() else ""), label_txt]

		var col := Color(0.96, 0.88, 0.64) if is_sel else (Color(0.56, 0.60, 0.58, 0.62) if visited else Color(0.88, 0.86, 0.78))
		if bool(c.get("failed", false)):
			col = Color(0.88, 0.42, 0.36) if is_sel else Color(0.68, 0.38, 0.34, 0.80)

		btn.add_theme_color_override("font_color", col)
		btn.add_theme_color_override("font_hover_color", col)
		btn.add_theme_color_override("font_pressed_color", col)
		var sb := _style_choice_hover if is_sel else _style_choice_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)


func _confirm_choice(idx: int) -> void:
	if _open_guard_ticks > 0:
		return
	# First tap while typewriter is mid-line completes the NPC's sentence cleanly
	if not _speech_finished:
		_finish_speech_reveal()
		return
	if idx < 0 or idx >= _choice_data.size():
		return

	var c: Dictionary = _choice_data[idx]
	var next_id := str(c.get("next", ""))
	if not next_id.is_empty():
		_visited_choices["%s:%d" % [_current_node_id, idx]] = true
		_enter_node(next_id)
	else:
		close_dialogue()


func _finish_speech_reveal() -> void:
	_speech_finished = true
	_visible_chars = float(_full_speech_text.length())
	if speech_label:
		speech_label.visible_characters = -1


func _input(event: InputEvent) -> void:
	if not is_open:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()
		elif kc == KEY_W or kc == KEY_UP:
			_select_index(_selected_idx - 1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_S or kc == KEY_DOWN:
			_select_index(_selected_idx + 1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_E or kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_confirm_choice(_selected_idx)
			get_viewport().set_input_as_handled()
		elif kc >= KEY_1 and kc <= KEY_5:
			var num_idx := kc - KEY_1
			if num_idx < _choice_buttons.size():
				_select_index(num_idx)
				_confirm_choice(num_idx)
				get_viewport().set_input_as_handled()

	elif event is InputEventJoypadButton and event.pressed:
		var btn := (event as InputEventJoypadButton).button_index
		if btn == JOY_BUTTON_B:
			close_dialogue()
			get_viewport().set_input_as_handled()
		elif btn == JOY_BUTTON_DPAD_UP:
			_select_index(_selected_idx - 1)
			get_viewport().set_input_as_handled()
		elif btn == JOY_BUTTON_DPAD_DOWN:
			_select_index(_selected_idx + 1)
			get_viewport().set_input_as_handled()
		elif btn == JOY_BUTTON_A or btn == JOY_BUTTON_Y:
			_confirm_choice(_selected_idx)
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_open:
		return

	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1

	# 30 TPS typewriter text reveal (~60 chars/sec = 2 chars per 30 TPS tick)
	if not _speech_finished and speech_label:
		_visible_chars += 60.0 * delta
		if int(_visible_chars) >= _full_speech_text.length():
			_finish_speech_reveal()
		else:
			speech_label.visible_characters = int(_visible_chars)

	# Controller Left Stick vertical navigation at 30 TPS
	if _stick_nav_cooldown > 0:
		_stick_nav_cooldown -= 1
	else:
		var stick_y := Input.get_axis("move_forward", "move_backward")
		# Only read analog stick here (keyboard W/S handled cleanly in _input)
		var joy_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) if Input.get_connected_joypads().size() > 0 else 0.0
		if absf(joy_y) > 0.55 and absf(stick_y) > 0.55:
			_select_index(_selected_idx + (1 if joy_y > 0.0 else -1))
			_stick_nav_cooldown = 7
