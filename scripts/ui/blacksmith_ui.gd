extends CanvasLayer

signal blacksmith_closed

var root_control: Control = null
var _currency_label: Label = null
var _list_box: VBoxContainer = null
var _detail_icon: TextureRect = null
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
	MedievalUIStyle.apply_hd_ui_filter(root_control)
	add_child(root_control)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = MedievalUIStyle.COL_BACKDROP
	root_control.add_child(dim)

	var safe := MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 44)
	safe.add_theme_constant_override("margin_right", 44)
	safe.add_theme_constant_override("margin_top", 28)
	safe.add_theme_constant_override("margin_bottom", 26)
	root_control.add_child(safe)

	var win := PanelContainer.new()
	win.theme_type_variation = &"ModalWindow"
	safe.add_child(win)

	var main_v := VBoxContainer.new()
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_theme_constant_override("separation", 10)
	win.add_child(main_v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	main_v.add_child(header)

	var title := Label.new()
	title.text = "BLACKSMITH FORGE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 24)
	header.add_child(title)

	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 7)
	coin_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(coin_row)

	var coin_ico := TextureRect.new()
	coin_ico.texture = MedievalUIStyle.get_icon("icon_coin")
	MedievalUIStyle.apply_hd_icon_filter(coin_ico)
	coin_ico.custom_minimum_size = Vector2(20, 20)
	coin_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_row.add_child(coin_ico)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.theme_type_variation = &"CurrencyValueLabel"
	coin_row.add_child(_currency_label)

	main_v.add_child(MedievalUIStyle.make_filigree_divider(11.0))

	var top_bar := HBoxContainer.new()
	main_v.add_child(top_bar)
	var sub := Label.new()
	sub.text = "Reinforce owned armaments (+14% damage per tier, maximum +10)"
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.theme_type_variation = &"HintLabel"
	top_bar.add_child(sub)

	_close_btn = Button.new()
	_close_btn.text = "Leave Forge"
	_close_btn.theme_type_variation = &"TabButton"
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.pressed.connect(close_menu)
	_close_btn.mouse_entered.connect(func(): _close_btn.grab_focus())
	top_bar.add_child(_close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 24)
	main_v.add_child(cols)

	var left_frame := PanelContainer.new()
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_stretch_ratio = 1.10
	left_frame.theme_type_variation = &"SubPanel"
	cols.add_child(left_frame)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	left_scroll.add_child(_list_box)

	var right_frame := PanelContainer.new()
	right_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_stretch_ratio = 0.90
	right_frame.theme_type_variation = &"SubPanel"
	cols.add_child(right_frame)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 12)
	right_frame.add_child(right_v)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(68, 68)
	icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon_frame.theme_type_variation = &"HudSlot"
	right_v.add_child(icon_frame)

	_detail_icon = TextureRect.new()
	MedievalUIStyle.apply_hd_icon_filter(_detail_icon)
	_detail_icon.custom_minimum_size = Vector2(46, 46)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(_detail_icon)

	_detail_label = RichTextLabel.new()
	_detail_label.bbcode_enabled = true
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(_detail_label)

	main_v.add_child(MedievalUIStyle.make_hrule())

	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_v.add_child(_hint_label)


func open_menu(inv: InventorySystem, using_gamepad: bool) -> void:
	_inventory = inv
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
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
	_hint_label.text = "D-Pad: Select Armament   ·   A: Reinforce   ·   B: Leave" if _using_gamepad else "Click / Enter: Reinforce Armament   ·   Esc / E: Leave Forge"


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	_currency_label.text = MedievalUIStyle.format_number(_inventory.coins)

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
		_detail_icon.texture = MedievalUIStyle.get_icon("icon_sword")
		_detail_label.text = "Acquire a weapon from a merchant or find one in Witherfeld first."
		_close_btn.grab_focus()
		return

	for i in range(weapons.size()):
		var wid: String = weapons[i]
		var def := _inventory.get_item_def(wid)
		var lvl := _inventory.get_weapon_upgrade_level(wid)
		var cost := _inventory.get_weapon_upgrade_cost(wid)
		var maxed := cost < 0
		var can_afford := not maxed and _inventory.coins >= cost
		var dname := _inventory.get_item_display_name(wid)
		var tag := "   ·   Max Tier" if maxed else ("   ·   %d Coins  (→ +%d)" % [cost, lvl + 1])

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0.0, 36.0)
		btn.icon = MedievalUIStyle.get_item_icon(wid, def)
		btn.expand_icon = true
		btn.text = "  %s%s" % [dname, tag]
		btn.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT if (can_afford or maxed) else MedievalUIStyle.COL_PARCHMENT_FAINT)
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
	_detail_icon.texture = MedievalUIStyle.get_item_icon(wid, def)
	var lvl := _inventory.get_weapon_upgrade_level(wid)
	var cost := _inventory.get_weapon_upgrade_cost(wid)
	var cur_mult := _inventory.get_weapon_damage_mult(wid)
	var next_mult := 1.0 + float(lvl + 1) * 0.14
	var base_dmg := float(def.get("stats", {}).get("damage", 20.0))
	var cost_line := "[color=#91b09c]Maximum Forging Reached (+10)[/color]" if cost < 0 else (
		"Reinforcement Cost: [color=#c7b896][b]%d Coins[/b][/color]\nDamage: [b]%.0f → %.0f[/b]  (%d%% → %d%%)" % [
			cost, base_dmg * cur_mult, base_dmg * next_mult, int(roundf(cur_mult * 100.0)), int(roundf(next_mult * 100.0))
		]
	)
	_detail_label.text = (
		"[color=#c7b896][b]%s[/b][/color]\n"
		+ "[color=#999286]%s   ·   Weight %.1f kg   ·   Value %d[/color]\n\n"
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


func _input(event: InputEvent) -> void:
	if is_open and _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()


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
