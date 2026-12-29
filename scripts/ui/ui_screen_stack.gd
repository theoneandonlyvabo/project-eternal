extends Node
class_name UIScreenStack

# Screen/menu stack following awesome-gamedev-agent-skills (game-ui-ux).
# Only the top modal screen is interactive; background screens have focus & mouse
# disabled via Godot 4.5–4.8 focus_behavior_recursive / mouse_behavior_recursive.

signal stack_changed(depth: int)

var _stack: Array[Dictionary] = [] # [{ "id": String, "root": Control, "prev_focus": Control, "capture_mouse": bool }]


func is_empty() -> bool:
	return _stack.is_empty()


func depth() -> int:
	return _stack.size()


func has_screen(screen_id: String) -> bool:
	for entry in _stack:
		if str(entry["id"]) == screen_id:
			return true
	return false


func top_screen_id() -> String:
	if _stack.is_empty():
		return ""
	return str(_stack.back()["id"])


func push_screen(screen_id: String, root_ctrl: Control, default_focus: Control = null) -> void:
	if root_ctrl == null:
		return
	if has_screen(screen_id):
		# Re-promote & ensure interactivity is restored if the screen was already registered
		for i in range(_stack.size() - 1, -1, -1):
			if str(_stack[i]["id"]) == screen_id:
				var existing: Dictionary = _stack[i]
				_stack.remove_at(i)
				if not _stack.is_empty():
					_set_interactive(_stack.back()["root"], false)
				existing["root"] = root_ctrl
				existing["default_focus"] = default_focus
				_stack.append(existing)
				break
		_set_interactive(root_ctrl, true)
		root_ctrl.visible = true
		if default_focus != null and is_instance_valid(default_focus) and default_focus.is_visible_in_tree():
			default_focus.grab_focus()
		return
	var prev_focus: Control = null
	if get_viewport():
		prev_focus = get_viewport().gui_get_focus_owner()
	if not _stack.is_empty():
		var below: Control = _stack.back()["root"]
		_set_interactive(below, false)

	_stack.append({
		"id": screen_id,
		"root": root_ctrl,
		"default_focus": default_focus,
		"prev_focus": prev_focus,
	})
	_set_interactive(root_ctrl, true)
	root_ctrl.visible = true

	if default_focus != null and is_instance_valid(default_focus) and default_focus.is_visible_in_tree():
		default_focus.grab_focus()
	stack_changed.emit(_stack.size())


func pop_screen(screen_id: String = "") -> void:
	if _stack.is_empty():
		return
	var idx := _stack.size() - 1
	if not screen_id.is_empty():
		idx = -1
		for i in range(_stack.size() - 1, -1, -1):
			if str(_stack[i]["id"]) == screen_id:
				idx = i
				break
		if idx < 0:
			return

	var popped: Dictionary = _stack[idx]
	_stack.remove_at(idx)
	var popped_root: Control = popped["root"]
	if is_instance_valid(popped_root):
		_set_interactive(popped_root, false)
		popped_root.visible = false

	if not _stack.is_empty():
		var top: Control = _stack.back()["root"]
		if is_instance_valid(top):
			_set_interactive(top, true)
		var prev_focus: Control = popped.get("prev_focus", null)
		if is_instance_valid(prev_focus) and prev_focus.is_visible_in_tree() and prev_focus.get_focus_mode_with_override() != Control.FOCUS_NONE:
			prev_focus.grab_focus()

	stack_changed.emit(_stack.size())


func clear_all() -> void:
	while not _stack.is_empty():
		pop_screen()


func _set_interactive(ctrl: Control, enabled: bool) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED


func _input(event: InputEvent) -> void:
	if _stack.is_empty():
		return
	var is_joy_a: bool = (event is InputEventJoypadButton) and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	var is_nav_or_confirm: bool = (
		event.is_action_pressed("ui_accept")
		or event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
		or is_joy_a
	)
	if not is_nav_or_confirm:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var top: Dictionary = _stack.back()
	var top_root: Control = top.get("root", null)
	if top_root == null or not is_instance_valid(top_root) or not top_root.is_visible_in_tree():
		return
	var owner := vp.gui_get_focus_owner()
	if owner != null and is_instance_valid(owner) and (owner == top_root or top_root.is_ancestor_of(owner)):
		return
	# Recover focus onto the active modal so Gamepad A / D-Pad is NEVER stranded after clicking backdrop
	var def_ctrl: Control = top.get("default_focus", null)
	if def_ctrl != null and is_instance_valid(def_ctrl) and def_ctrl.is_visible_in_tree() and def_ctrl.get_focus_mode_with_override() != Control.FOCUS_NONE:
		def_ctrl.grab_focus()
		return
	for ch in top_root.find_children("*", "BaseButton", true, false):
		var btn := ch as BaseButton
		if btn != null and btn.is_visible_in_tree() and not btn.disabled and btn.get_focus_mode_with_override() != Control.FOCUS_NONE:
			btn.grab_focus()
			return
