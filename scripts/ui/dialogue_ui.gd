extends CanvasLayer

signal dialogue_closed
signal dialogue_action_triggered(action_id: String)
signal dialogue_node_entered(node_id: String, node_data: Dictionary)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@onready var root_control: Control = $Root
@onready var name_label: Label = $Root/BottomMargin/Centerer/DialogueColumn/NamePlaque/NameLabel
@onready var speech_panel: PanelContainer = $Root/BottomMargin/Centerer/DialogueColumn/SpeechPanel
@onready var speech_label: RichTextLabel = $Root/BottomMargin/Centerer/DialogueColumn/SpeechPanel/SpeechLabel
@onready var choices_panel: PanelContainer = $Root/BottomMargin/Centerer/DialogueColumn/ChoicesPanel
@onready var choices_list: VBoxContainer = $Root/BottomMargin/Centerer/DialogueColumn/ChoicesPanel/ChoicesList
@onready var hint_label: Label = $Root/BottomMargin/Centerer/DialogueColumn/HintLabel

var is_open: bool = false
var _using_gamepad: bool = false
var _current_npc_key: String = ""
var _tree: Dictionary = {}
var _current_node_id: String = "start"
var _current_node_data: Dictionary = {}
var _visited_choices: Dictionary = {}

var _full_speech_text: String = ""
var _visible_chars: float = 0.0
var _speech_finished: bool = true

var _choice_buttons: Array[Button] = []
var _choice_data: Array = []
var _selected_idx: int = 0
var _open_guard_ticks: int = 0
var _stick_nav_cooldown: int = 0


func _ready() -> void:
	if root_control:
		root_control.visible = false
		MedievalUIStyle.apply_hd_ui_filter(root_control)
	if hint_label:
		MedievalUIStyle.apply_floating_shadow(hint_label)


func open_dialogue(npc_name: String, dialogue_tree: Dictionary, using_gamepad: bool) -> void:
	_tree = dialogue_tree
	_using_gamepad = using_gamepad
	_current_npc_key = npc_name.strip_edges().to_lower()
	is_open = true
	_open_guard_ticks = 5
	_stick_nav_cooldown = 0
	if name_label:
		name_label.text = npc_name.to_upper()
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_update_hint()
	_enter_node("start")


func get_current_node_id() -> String:
	return _current_node_id


func get_current_node_data() -> Dictionary:
	return _current_node_data


func close_dialogue() -> void:
	if not is_open:
		return
	is_open = false
	if root_control:
		root_control.visible = false
	dialogue_closed.emit()


func get_default_focus_control() -> Control:
	if not _choice_buttons.is_empty():
		return _choice_buttons[clampi(_selected_idx, 0, _choice_buttons.size() - 1)]
	return null


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _update_hint() -> void:
	if hint_label == null:
		return
	if _using_gamepad:
		hint_label.text = "Stick / D-Pad: Select   ·   A / Y: Confirm   ·   B: Leave"
	else:
		hint_label.text = "W / S / Arrows: Select   ·   E / Enter / Click: Confirm   ·   Esc: Leave"


func _apply_world_state_mutations(data: Dictionary) -> void:
	if data.has("set_event"):
		var ev: Variant = data["set_event"]
		if ev is String and not (ev as String).is_empty():
			WorldStateBankRef.set_world_event(ev as String, 1)
		elif ev is Dictionary:
			var ed := ev as Dictionary
			WorldStateBankRef.set_world_event(str(ed.get("id", "")), ed.get("value", 1))
	if data.has("unlock_topic"):
		var ut: Variant = data["unlock_topic"]
		if ut is String and not (ut as String).is_empty():
			WorldStateBankRef.unlock_npc_topic(_current_npc_key, ut as String)
		elif ut is Array:
			for t in (ut as Array):
				WorldStateBankRef.unlock_npc_topic(_current_npc_key, str(t))


func _choice_passes_conditions(choice: Dictionary) -> bool:
	var req_ev := str(choice.get("requires_event", ""))
	if not req_ev.is_empty() and not WorldStateBankRef.has_world_event(req_ev):
		return false
	var hide_ev := str(choice.get("hide_if_event", ""))
	if not hide_ev.is_empty() and WorldStateBankRef.has_world_event(hide_ev):
		return false
	var req_topic := str(choice.get("requires_topic", ""))
	if not req_topic.is_empty() and not WorldStateBankRef.has_npc_topic(_current_npc_key, req_topic):
		return false
	return true


func _enter_node(node_id: String) -> void:
	if not _tree.has(node_id):
		close_dialogue()
		return
	_current_node_id = node_id
	var node_data: Dictionary = _tree[node_id]
	_current_node_data = node_data
	_apply_world_state_mutations(node_data)

	_full_speech_text = str(node_data.get("text", ""))
	_visible_chars = 0.0
	_speech_finished = _full_speech_text.is_empty()
	if speech_label:
		speech_label.text = _full_speech_text
		speech_label.visible_characters = 0

	var raw_choices: Array = node_data.get("choices", [])
	var filtered_choices: Array = []
	for cv in raw_choices:
		if cv is Dictionary and _choice_passes_conditions(cv as Dictionary):
			filtered_choices.append(cv)
	_choice_data = filtered_choices
	_rebuild_choice_buttons()

	dialogue_node_entered.emit(node_id, node_data)
	var node_action := str(node_data.get("action", ""))
	if not node_action.is_empty():
		dialogue_action_triggered.emit(node_action)


func _rebuild_choice_buttons() -> void:
	for child in choices_list.get_children():
		choices_list.remove_child(child)
		child.queue_free()
	_choice_buttons.clear()
	_selected_idx = 0

	if _choice_data.is_empty():
		_choice_data = [{"text": "Leave.", "next": ""}]

	for i in range(_choice_data.size()):
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.focus_mode = Control.FOCUS_ALL
		btn.theme_type_variation = &"ChoiceButton"
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var idx: int = i
		btn.focus_entered.connect(func(): _on_choice_focused(idx))
		btn.mouse_entered.connect(func(): btn.grab_focus())
		btn.pressed.connect(func(): _confirm_choice(idx))

		choices_list.add_child(btn)
		_choice_buttons.append(btn)

	for i in range(_choice_buttons.size()):
		var b := _choice_buttons[i]
		b.focus_neighbor_top = _choice_buttons[wrapi(i - 1, 0, _choice_buttons.size())].get_path()
		b.focus_neighbor_bottom = _choice_buttons[wrapi(i + 1, 0, _choice_buttons.size())].get_path()

	_refresh_choice_labels()
	if not _choice_buttons.is_empty() and is_open:
		_choice_buttons[0].grab_focus()


func _on_choice_focused(idx: int) -> void:
	_selected_idx = clampi(idx, 0, maxi(0, _choice_buttons.size() - 1))
	_refresh_choice_labels()


func _select_index(idx: int) -> void:
	if _choice_buttons.is_empty():
		return
	_selected_idx = wrapi(idx, 0, _choice_buttons.size())
	_choice_buttons[_selected_idx].grab_focus()
	_refresh_choice_labels()


func _refresh_choice_labels() -> void:
	for i in range(_choice_buttons.size()):
		var btn := _choice_buttons[i]
		var c: Dictionary = _choice_data[i]
		var is_sel := (i == _selected_idx)
		var visit_key := "%s:%d" % [_current_node_id, i]
		var visited := _visited_choices.has(visit_key) and str(c.get("next", "")) != ""

		var tag := str(c.get("tag", ""))
		var label_txt := str(c.get("text", c.get("label", "...")))
		btn.text = "%s%s" % [(tag + " " if not tag.is_empty() else ""), label_txt]

		var col := MedievalUIStyle.COL_GOLD_BRIGHT if is_sel else (MedievalUIStyle.COL_PARCHMENT_FAINT if visited else MedievalUIStyle.COL_PARCHMENT)
		if bool(c.get("failed", false)):
			col = MedievalUIStyle.COL_CRIMSON_TEXT if is_sel else Color(0.64, 0.34, 0.30, 0.80)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_color_override("font_focus_color", col)
		btn.add_theme_color_override("font_hover_color", col)


func _confirm_choice(idx: int) -> void:
	if _open_guard_ticks > 0:
		return
	if not _speech_finished:
		_finish_speech_reveal()
		return
	if idx < 0 or idx >= _choice_data.size():
		return

	var c: Dictionary = _choice_data[idx]
	_apply_world_state_mutations(c)
	var choice_action := str(c.get("action", ""))
	if not choice_action.is_empty():
		dialogue_action_triggered.emit(choice_action)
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
	if _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()
		elif kc == KEY_W:
			_select_index(_selected_idx - 1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_S:
			_select_index(_selected_idx + 1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_E:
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
		elif btn == JOY_BUTTON_Y:
			_confirm_choice(_selected_idx)
			get_viewport().set_input_as_handled()
		elif btn == JOY_BUTTON_A:
			var fo := get_viewport().gui_get_focus_owner()
			if fo == null or not _choice_buttons.has(fo):
				_confirm_choice(_selected_idx)
				get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_open:
		return

	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1

	if not _speech_finished and speech_label:
		_visible_chars += 60.0 * delta
		if int(_visible_chars) >= _full_speech_text.length():
			_finish_speech_reveal()
		else:
			speech_label.visible_characters = int(_visible_chars)

	if _stick_nav_cooldown > 0:
		_stick_nav_cooldown -= 1
	else:
		var joy_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) if Input.get_connected_joypads().size() > 0 else 0.0
		if absf(joy_y) > 0.55:
			_select_index(_selected_idx + (1 if joy_y > 0.0 else -1))
			_stick_nav_cooldown = 7
