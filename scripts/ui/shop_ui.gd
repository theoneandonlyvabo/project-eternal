extends CanvasLayer

signal shop_closed

var root_control: Control = null
var _currency_label: Label = null
var _tab_buy_btn: Button = null
var _tab_sell_btn: Button = null
var _close_btn: Button = null
var _list_box: VBoxContainer = null
var _detail_icon: TextureRect = null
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
	title.text = "MERCHANT WARES"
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

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 12)
	main_v.add_child(tab_row)

	_tab_buy_btn = Button.new()
	_tab_buy_btn.text = "BUY WARES"
	_tab_buy_btn.theme_type_variation = &"TabButton"
	_tab_buy_btn.focus_mode = Control.FOCUS_ALL
	_tab_buy_btn.pressed.connect(func(): _switch_tab("buy"))
	_tab_buy_btn.mouse_entered.connect(func(): _tab_buy_btn.grab_focus())
	tab_row.add_child(_tab_buy_btn)

	_tab_sell_btn = Button.new()
	_tab_sell_btn.text = "SELL ITEMS"
	_tab_sell_btn.theme_type_variation = &"TabButton"
	_tab_sell_btn.focus_mode = Control.FOCUS_ALL
	_tab_sell_btn.pressed.connect(func(): _switch_tab("sell"))
	_tab_sell_btn.mouse_entered.connect(func(): _tab_sell_btn.grab_focus())
	tab_row.add_child(_tab_sell_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(sp)

	_close_btn = Button.new()
	_close_btn.text = "Leave Shop"
	_close_btn.theme_type_variation = &"TabButton"
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.pressed.connect(close_menu)
	_close_btn.mouse_entered.connect(func(): _close_btn.grab_focus())
	tab_row.add_child(_close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 24)
	main_v.add_child(cols)

	var left_frame := PanelContainer.new()
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_stretch_ratio = 1.15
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
	right_frame.size_flags_stretch_ratio = 0.85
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


func open_menu(inv: InventorySystem, using_gamepad: bool, factions: FactionSystem = null) -> void:
	_inventory = inv
	_factions = factions
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 5
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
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
	_hint_label.text = "D-Pad: Browse   ·   A: Buy / Sell   ·   LB / RB: Tab   ·   B: Leave" if _using_gamepad else "Click / Enter: Buy or Sell   ·   Esc / E: Leave Shop"


func _refresh_all(focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()
	var disc := _get_discount_pct()
	if disc > 0.001 and _factions != null:
		_currency_label.text = "%s (-%d%%)   ·   %s" % [_factions.get_tier_name("hearthshore"), int(roundf(disc * 100.0)), MedievalUIStyle.format_number(_inventory.coins)]
	else:
		_currency_label.text = MedievalUIStyle.format_number(_inventory.coins)
	_tab_buy_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "buy" else &"TabButton"
	_tab_sell_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "sell" else &"TabButton"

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
			var right_txt := "   ·   Owned" if owned else ("   ·   %d Coins" % price)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.custom_minimum_size = Vector2(0.0, 34.0)
			btn.icon = MedievalUIStyle.get_item_icon(iid, def)
			btn.expand_icon = true
			btn.text = "  %s%s" % [str(def.get("name", iid)), right_txt]
			btn.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT if can_buy else MedievalUIStyle.COL_PARCHMENT_FAINT)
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
			var cnt_str := " ×%d" % _inventory.get_item_count(iid) if str(def.get("category", "")) == "world" else ""
			var right_txt := "   ·   Quest Item" if is_q else ("   ·   Sell %d" % sp)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.custom_minimum_size = Vector2(0.0, 34.0)
			btn.icon = MedievalUIStyle.get_item_icon(iid, def)
			btn.expand_icon = true
			btn.text = "  %s%s%s" % [_inventory.get_item_display_name(iid), cnt_str, right_txt]
			btn.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_FAINT if is_q else MedievalUIStyle.COL_PARCHMENT)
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
		_detail_icon.texture = MedievalUIStyle.get_icon("icon_coin")
		_detail_label.text = "No items available."
		_close_btn.grab_focus()


func _show_item_detail(iid: String, is_buy_mode: bool) -> void:
	if _inventory == null:
		return
	var def := _inventory.get_item_def(iid)
	if def.is_empty():
		return
	_detail_icon.texture = MedievalUIStyle.get_item_icon(iid, def)
	var is_q := _inventory.is_quest_item(iid)
	var val := _inventory.get_item_value(iid)
	var price_line := ""
	if is_buy_mode:
		var disc := _get_discount_pct()
		var p_final := _inventory.get_buy_price(iid, disc)
		var disc_txt := " [color=#91b09c](-%d%% Standing)[/color]" % int(roundf(disc * 100.0)) if disc > 0.001 else ""
		price_line = "Price: [color=#c7b896][b]%d Coins[/b][/color]%s" % [p_final, disc_txt]
	elif is_q:
		price_line = "Quest Item  (Protected from sale)"
	else:
		price_line = "Value: %d   ·   Sell For: [color=#c7b896][b]%d Coins[/b][/color]" % [val, _inventory.get_sell_price(iid)]

	var extra := ""
	if str(def.get("slot", "")) == "main_hand":
		var mount := "Back" if InventorySystem.is_weapon_back_sheathed(iid) else "Hip"
		extra = "\n[color=#999286]%s   ·   Sheath: %s   ·   Weight %.1f kg   ·   Poise %.0f[/color]" % [
			str(def.get("weapon_class", "")), mount, float(def.get("weight", 0.0)), float(def.get("poise_dmg", 18.0))
		]

	_detail_label.text = (
		"[color=#c7b896][b]%s[/b][/color]\n"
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
