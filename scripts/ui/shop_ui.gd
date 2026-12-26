extends CanvasLayer

signal shop_closed

var root_control: Control = null
var _currency_label: Label = null
var _tab_buy_btn: Button = null
var _tab_sell_btn: Button = null
var _close_btn: Button = null
var _list_box: VBoxContainer = null
var _detail_label: RichTextLabel = null
var _hint_label: Label = null

var is_open: bool = false
var _inventory: InventorySystem = null
var _factions: FactionSystem = null
var _using_gamepad: bool = false
var _active_tab: String = "buy" # "buy" | "sell"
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
	dim.color = Color(0.02, 0.025, 0.03, 0.64)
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
	panel.custom_minimum_size = Vector2(820, 480)
	panel.theme_type_variation = &"HudPanel"
	center.add_child(panel)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	panel.add_child(main_v)

	var header := HBoxContainer.new()
	main_v.add_child(header)

	var title := Label.new()
	title.text = "● HEARTHSHORE MERCHANT  ·  BUY & SELL"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = &"SectionLabel"
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	header.add_child(title)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_currency_label.theme_type_variation = &"HudHeaderLabel"
	header.add_child(_currency_label)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	main_v.add_child(tab_row)

	_tab_buy_btn = Button.new()
	_tab_buy_btn.text = "BUY WARES"
	_tab_buy_btn.focus_mode = Control.FOCUS_ALL
	_tab_buy_btn.pressed.connect(func(): _switch_tab("buy"))
	_tab_buy_btn.mouse_entered.connect(func(): _tab_buy_btn.grab_focus())
	tab_row.add_child(_tab_buy_btn)

	_tab_sell_btn = Button.new()
	_tab_sell_btn.text = "SELL ITEMS"
	_tab_sell_btn.focus_mode = Control.FOCUS_ALL
	_tab_sell_btn.pressed.connect(func(): _switch_tab("sell"))
	_tab_sell_btn.mouse_entered.connect(func(): _tab_sell_btn.grab_focus())
	tab_row.add_child(_tab_sell_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(sp)

	_close_btn = Button.new()
	_close_btn.text = "Leave Shop"
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.pressed.connect(close_menu)
	_close_btn.mouse_entered.connect(func(): _close_btn.grab_focus())
	tab_row.add_child(_close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	main_v.add_child(cols)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(440, 320)
	cols.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	left_scroll.add_child(_list_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.custom_minimum_size = Vector2(310, 320)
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


func open_menu(inv: InventorySystem, using_gamepad: bool, factions: FactionSystem = null) -> void:
	_inventory = inv
	_factions = factions
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	root_control.visible = true
	_refresh_all(0)


func _get_discount_pct() -> float:
	if _factions != null:
		return _factions.get_shop_discount_pct()
	return 0.0


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	root_control.visible = false
	shop_closed.emit()


func get_default_focus_control() -> Control:
	if not _row_buttons.is_empty():
		return _row_buttons[0]
	return _close_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_refresh_all(0)


func _update_hint() -> void:
	if _using_gamepad:
		_hint_label.text = "[D-Pad / Stick] Browse   ·   [A] Buy / Sell   ·   [LB / RB] Buy/Sell Tab   ·   [B] Leave Shop"
	else:
		_hint_label.text = "[Arrows / Click] Buy or Sell Item   ·   [Esc / E] Leave Shop"


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	var disc := _get_discount_pct()
	if disc > 0.001 and _factions != null:
		_currency_label.text = "HEARTHSHORE: %s (-%d%%)   ·   ● %d Coins" % [_factions.get_tier_name("hearthshore"), int(roundf(disc * 100.0)), _inventory.coins]
	else:
		_currency_label.text = "● %d Coins" % _inventory.coins
	_tab_buy_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "buy" else &""
	_tab_sell_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "sell" else &""

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()

	var shown_ids: Array[String] = []
	if _active_tab == "buy":
		var catalog := _inventory.get_shop_catalog()
		for i in range(catalog.size()):
			var iid: String = catalog[i]
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var price := _inventory.get_buy_price(iid, disc)
			var is_gear := str(def.get("category", "")) == "gear"
			var owned := is_gear and _inventory.gear_items.has(iid)
			var can_buy := (not owned) and _inventory.coins >= price
			var badge := _short_tag_for(def)
			var right_txt := " [OWNED]" if owned else (" [● %d]" % price)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.text = "[%s] %s%s" % [badge, str(def.get("name", iid)), right_txt]
			btn.add_theme_color_override("font_color", def.get("color", Color.WHITE) if can_buy else Color(0.52, 0.54, 0.54))
			var cap_id: String = iid
			var cap_i: int = shown_ids.size()
			btn.focus_entered.connect(func(): _show_item_detail(cap_id, true))
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				if _inventory.buy_item(cap_id, _get_discount_pct()):
					_refresh_all(cap_i)
			)
			_list_box.add_child(btn)
			_row_buttons.append(btn)
			shown_ids.append(iid)
	else:
		# Sell tab: owned gear + owned consumables + quest items (shown at value 1, protected!)
		var sell_pool: Array[String] = []
		for gid in _inventory.gear_items:
			sell_pool.append(gid)
		for wid in _inventory.world_items.keys():
			if _inventory.get_item_count(str(wid)) > 0:
				sell_pool.append(str(wid))
		for iid in sell_pool:
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var is_q := _inventory.is_quest_item(iid)
			var sp := _inventory.get_sell_price(iid)
			var cnt_str := " x%d" % _inventory.get_item_count(iid) if str(def.get("category", "")) == "world" else ""
			var right_txt := "  [QUEST · ● 1]" if is_q else ("  [SELL ● %d]" % sp)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.text = "%s%s%s" % [_inventory.get_item_display_name(iid), cnt_str, right_txt]
			btn.add_theme_color_override("font_color", Color(0.56, 0.68, 0.62) if is_q else def.get("color", Color.WHITE))
			var cap_id: String = iid
			var cap_i: int = shown_ids.size()
			btn.focus_entered.connect(func(): _show_item_detail(cap_id, false))
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				if _inventory.sell_item(cap_id):
					_refresh_all(cap_i)
			)
			_list_box.add_child(btn)
			_row_buttons.append(btn)
			shown_ids.append(iid)

	_wire_focus()
	if not shown_ids.is_empty():
		var idx := clampi(focus_idx, 0, shown_ids.size() - 1)
		_show_item_detail(shown_ids[idx], _active_tab == "buy")
		if _row_buttons[idx].is_inside_tree():
			_row_buttons[idx].grab_focus()
	else:
		_detail_label.text = "No items available."
		_close_btn.grab_focus()


func _short_tag_for(def: Dictionary) -> String:
	var slot := str(def.get("slot", ""))
	if slot == "main_hand":
		var g := str(def.get("grip_type", "2h"))
		match g:
			"1h":
				return "1H"
			"2h":
				return "2H"
			"1h_magic":
				return "MAG 1H"
			"2h_magic":
				return "MAG 2H"
	elif slot == "consumable":
		return "ITEM"
	elif slot == "key":
		return "QUEST"
	return slot.to_upper()


func _show_item_detail(iid: String, is_buy_mode: bool) -> void:
	if _inventory == null:
		return
	var def := _inventory.get_item_def(iid)
	if def.is_empty():
		return
	var is_q := _inventory.is_quest_item(iid)
	var val := _inventory.get_item_value(iid)
	var price_line := ""
	if is_buy_mode:
		var disc := _get_discount_pct()
		var p_final := _inventory.get_buy_price(iid, disc)
		var disc_txt := " [color=#88f0b0](-%d%% Hearthshore)[/color]" % int(roundf(disc * 100.0)) if disc > 0.001 else ""
		price_line = "Buy Price: [color=#fae078][b]● %d Coins[/b][/color]%s" % [p_final, disc_txt]
	elif is_q:
		price_line = "Quest Item Value: [color=#92d6b6][b]● 1 Coin[/b][/color] (Protected from sale)"
	else:
		price_line = "Item Value: ● %d   ·   Sell For: [color=#88f0b0][b]+● %d Coins[/b][/color]" % [val, _inventory.get_sell_price(iid)]

	var extra := ""
	if str(def.get("slot", "")) == "main_hand":
		var mount := "Back" if InventorySystem.is_weapon_back_sheathed(iid) else "Hip"
		extra = "\nClass: [b]%s[/b]  ·  Sheath: [b]%s[/b]\nWeight: %.1fkg  ·  Poise Break: %.0f  ·  Riposte: %.2fx" % [
			str(def.get("weapon_class", "")), mount, float(def.get("weight", 0.0)), float(def.get("poise_dmg", 18.0)), float(def.get("riposte_mult", 1.0))
		]

	_detail_label.text = (
		"[color=#f8dc94][b]%s[/b][/color]\n"
		+ "%s%s\n\n"
		+ "%s"
	) % [_inventory.get_item_display_name(iid), price_line, extra, str(def.get("desc", ""))]


func _wire_focus() -> void:
	_tab_buy_btn.focus_neighbor_right = _tab_sell_btn.get_path()
	_tab_sell_btn.focus_neighbor_left = _tab_buy_btn.get_path()
	_tab_sell_btn.focus_neighbor_right = _close_btn.get_path()
	_close_btn.focus_neighbor_left = _tab_sell_btn.get_path()
	if not _row_buttons.is_empty():
		_tab_buy_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_tab_sell_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_close_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		var active_tab := _tab_buy_btn if _active_tab == "buy" else _tab_sell_btn
		for i in range(_row_buttons.size()):
			var b := _row_buttons[i]
			b.focus_neighbor_top = active_tab.get_path() if i == 0 else _row_buttons[i - 1].get_path()
			b.focus_neighbor_bottom = _close_btn.get_path() if i == _row_buttons.size() - 1 else _row_buttons[i + 1].get_path()
			b.focus_neighbor_right = _close_btn.get_path()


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
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			close_menu()
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab("buy")
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab("sell")
			get_viewport().set_input_as_handled()
