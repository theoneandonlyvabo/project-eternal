extends CanvasLayer

signal blacksmith_closed

var root_control: Control = null
var _currency_label: Label = null
var _list_box: VBoxContainer = null
var _detail_label: RichTextLabel = null
var _close_btn: Button = null
var _hint_label: Label = null

var is_open: bool = false
var _inventory: InventorySystem = null
var _using_gamepad: bool = false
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
	dim.color = Color(0.03, 0.025, 0.02, 0.64)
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
	panel.custom_minimum_size = Vector2(780, 460)
	panel.theme_type_variation = &"HudPanel"
	center.add_child(panel)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	panel.add_child(main_v)

	var header := HBoxContainer.new()
	main_v.add_child(header)

	var title := Label.new()
	title.text = "⚒ BLACKSMITH FORGE  ·  UPGRADE ARMAMENTS (COINS)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = &"SectionLabel"
	title.add_theme_color_override("font_color", Color(0.98, 0.78, 0.42))
	header.add_child(title)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.theme_type_variation = &"HudHeaderLabel"
	header.add_child(_currency_label)

	var top_bar := HBoxContainer.new()
	main_v.add_child(top_bar)
	var sub := Label.new()
	sub.text = "Reinforce owned armaments (+14% damage per tier, max +10)"
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.theme_type_variation = &"HintLabel"
	top_bar.add_child(sub)

	_close_btn = Button.new()
	_close_btn.text = "Leave Forge"
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.pressed.connect(close_menu)
	_close_btn.mouse_entered.connect(func(): _close_btn.grab_focus())
	top_bar.add_child(_close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	main_v.add_child(cols)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(400, 310)
	cols.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_list_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.custom_minimum_size = Vector2(310, 310)
	right_panel.theme_type_variation = &"HudSlot"
	cols.add_child(right_panel)

	_detail_label = RichTextLabel.new()
	_detail_label.bbcode_enabled = true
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
	blacksmith_closed.emit()


func get_default_focus_control() -> Control:
	if not _row_buttons.is_empty():
		return _row_buttons[0]
	return _close_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _update_hint() -> void:
	if _using_gamepad:
		_hint_label.text = "[D-Pad / Stick] Select Armament   ·   [A] Forge Upgrade   ·   [B] Leave Forge"
	else:
		_hint_label.text = "[Arrows / Click] Select & Forge Upgrade   ·   [Esc / E] Leave Forge"


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	_currency_label.text = "● %d Coins" % _inventory.coins

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()

	var weapons := _inventory.get_owned_weapons()
	if weapons.is_empty():
		var lbl := Label.new()
		lbl.text = "No armaments owned to reinforce."
		lbl.theme_type_variation = &"HintLabel"
		_list_box.add_child(lbl)
		_detail_label.text = "Acquire a weapon from the Merchant or world pickups first."
		_close_btn.grab_focus()
		return

	for i in range(weapons.size()):
		var wid: String = weapons[i]
		var lvl := _inventory.get_weapon_upgrade_level(wid)
		var cost := _inventory.get_weapon_upgrade_cost(wid)
		var maxed := cost < 0
		var can_afford := not maxed and _inventory.coins >= cost
		var dname := _inventory.get_item_display_name(wid)
		var tag := "  [MAX]" if maxed else ("  [● %d → +%d]" % [cost, lvl + 1])

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "%s%s" % [dname, tag]
		var col: Color = _inventory.get_item_def(wid).get("color", Color.WHITE)
		btn.add_theme_color_override("font_color", col if (can_afford or maxed) else Color(0.56, 0.56, 0.56))
		var cap_wid: String = wid
		var cap_i: int = i
		btn.focus_entered.connect(func(): _show_weapon_detail(cap_wid))
		btn.mouse_entered.connect(func(): btn.grab_focus())
		btn.pressed.connect(func():
			if _inventory.upgrade_weapon(cap_wid):
				_refresh_all(cap_i)
		)
		_list_box.add_child(btn)
		_row_buttons.append(btn)

	for i in range(_row_buttons.size()):
		var b := _row_buttons[i]
		b.focus_neighbor_top = _close_btn.get_path() if i == 0 else _row_buttons[i - 1].get_path()
		b.focus_neighbor_bottom = _close_btn.get_path() if i == _row_buttons.size() - 1 else _row_buttons[i + 1].get_path()
		b.focus_neighbor_right = _close_btn.get_path()
	_close_btn.focus_neighbor_bottom = _row_buttons[0].get_path()

	var clamped := clampi(focus_idx, 0, _row_buttons.size() - 1)
	_show_weapon_detail(weapons[clamped])
	if _row_buttons[clamped].is_inside_tree():
		_row_buttons[clamped].grab_focus()


func _show_weapon_detail(wid: String) -> void:
	if _inventory == null:
		return
	var def := _inventory.get_item_def(wid)
	var lvl := _inventory.get_weapon_upgrade_level(wid)
	var cost := _inventory.get_weapon_upgrade_cost(wid)
	var cur_mult := _inventory.get_weapon_damage_mult(wid)
	var next_mult := 1.0 + float(lvl + 1) * 0.14
	var base_dmg := float(def.get("stats", {}).get("damage", 20.0))
	var cost_line := "[color=#88f0b0]Maximum Forging Reached (+10)[/color]" if cost < 0 else (
		"Forge Cost: [color=#fae078][b]● %d Coins[/b][/color]\nDamage: [b]%.0f → %.0f[/b]  (%d%% → %d%%)" % [
			cost, base_dmg * cur_mult, base_dmg * next_mult, int(roundf(cur_mult * 100.0)), int(roundf(next_mult * 100.0))
		]
	)
	_detail_label.text = (
		"[color=#f8dc94][b]%s[/b][/color]\n"
		+ "[color=#8fa4a8]%s  ·  Weight %.1fkg  ·  Value ● %d[/color]\n\n"
		+ "%s\n\n"
		+ "%s"
	) % [
		_inventory.get_item_display_name(wid),
		str(def.get("weapon_class", "Weapon")),
		float(def.get("weight", 0.0)),
		_inventory.get_item_value(wid),
		str(def.get("desc", "")),
		cost_line,
	]


func _physics_process(_delta: float) -> void:
	if is_open and _open_guard_ticks > 0:
		_open_guard_ticks -= 1


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _open_guard_ticks > 0:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("sprint"):
		close_menu()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		close_menu()
		get_viewport().set_input_as_handled()
