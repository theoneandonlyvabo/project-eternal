extends CanvasLayer

signal inventory_closed
signal consumable_used(item_id: String)

@onready var root_control: Control = $Root
@onready var equip_list: VBoxContainer = $Root/Center/WindowPanel/MainVBox/Columns/LeftPanel/LeftVBox/EquipList
@onready var stats_label: RichTextLabel = $Root/Center/WindowPanel/MainVBox/Columns/LeftPanel/LeftVBox/StatsBox/StatsLabel
@onready var tab_gear_btn: Button = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/TabRow/GearTabBtn
@onready var tab_world_btn: Button = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/TabRow/WorldTabBtn
@onready var item_list: VBoxContainer = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/Scroll/ItemList
@onready var detail_title: Label = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/DetailBox/DetailVBox/DetailTitle
@onready var detail_desc: Label = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/DetailBox/DetailVBox/DetailDesc
@onready var detail_stats: Label = $Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/DetailBox/DetailVBox/DetailStats
@onready var currency_label: Label = $Root/Center/WindowPanel/MainVBox/HeaderRow/CurrencyLabel
@onready var hint_label: Label = $Root/Center/WindowPanel/MainVBox/HintLabel

var is_open: bool = false
var _inventory: InventorySystem = null
var _rage_active: bool = false
var _using_gamepad: bool = false
var _active_tab: String = "gear" # "gear" | "world"
var _selected_item_id: String = ""
var _open_guard_ticks: int = 0

var _style_panel: StyleBoxFlat
var _style_subpanel: StyleBoxFlat
var _style_btn_normal: StyleBoxFlat
var _style_btn_selected: StyleBoxFlat
var _style_tab_active: StyleBoxFlat
var _style_tab_idle: StyleBoxFlat


func _ready() -> void:
	_build_styles()
	if root_control:
		root_control.visible = false
	if tab_gear_btn:
		tab_gear_btn.pressed.connect(func(): _switch_tab("gear"))
	if tab_world_btn:
		tab_world_btn.pressed.connect(func(): _switch_tab("world"))


func _build_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.032, 0.042, 0.050, 0.94)
	_style_panel.border_color = Color(0.72, 0.62, 0.40, 0.82)
	_style_panel.set_border_width_all(1)
	_style_panel.set_corner_radius_all(3)
	_style_panel.content_margin_left = 18.0
	_style_panel.content_margin_right = 18.0
	_style_panel.content_margin_top = 14.0
	_style_panel.content_margin_bottom = 14.0

	_style_subpanel = StyleBoxFlat.new()
	_style_subpanel.bg_color = Color(0.050, 0.062, 0.072, 0.88)
	_style_subpanel.border_color = Color(0.46, 0.44, 0.36, 0.55)
	_style_subpanel.set_border_width_all(1)
	_style_subpanel.set_corner_radius_all(2)
	_style_subpanel.content_margin_left = 12.0
	_style_subpanel.content_margin_right = 12.0
	_style_subpanel.content_margin_top = 10.0
	_style_subpanel.content_margin_bottom = 10.0

	_style_btn_normal = StyleBoxFlat.new()
	_style_btn_normal.bg_color = Color(0.075, 0.090, 0.102, 0.72)
	_style_btn_normal.border_color = Color(0.36, 0.38, 0.36, 0.45)
	_style_btn_normal.set_border_width_all(1)
	_style_btn_normal.set_corner_radius_all(2)
	_style_btn_normal.content_margin_left = 10.0
	_style_btn_normal.content_margin_right = 10.0
	_style_btn_normal.content_margin_top = 6.0
	_style_btn_normal.content_margin_bottom = 6.0

	_style_btn_selected = StyleBoxFlat.new()
	_style_btn_selected.bg_color = Color(0.42, 0.32, 0.14, 0.42)
	_style_btn_selected.border_color = Color(0.90, 0.74, 0.38, 0.92)
	_style_btn_selected.set_border_width_all(1)
	_style_btn_selected.set_corner_radius_all(2)
	_style_btn_selected.content_margin_left = 10.0
	_style_btn_selected.content_margin_right = 10.0
	_style_btn_selected.content_margin_top = 6.0
	_style_btn_selected.content_margin_bottom = 6.0

	_style_tab_active = _style_btn_selected.duplicate()
	_style_tab_idle = _style_btn_normal.duplicate()

	var win := get_node_or_null("Root/Center/WindowPanel") as PanelContainer
	if win:
		win.add_theme_stylebox_override("panel", _style_panel)
	for p in [
		"Root/Center/WindowPanel/MainVBox/Columns/LeftPanel",
		"Root/Center/WindowPanel/MainVBox/Columns/RightPanel",
		"Root/Center/WindowPanel/MainVBox/Columns/LeftPanel/LeftVBox/StatsBox",
		"Root/Center/WindowPanel/MainVBox/Columns/RightPanel/RightVBox/DetailBox",
	]:
		var pc := get_node_or_null(p) as PanelContainer
		if pc:
			pc.add_theme_stylebox_override("panel", _style_subpanel)


func open_menu(inv: InventorySystem, rage_active: bool, using_gamepad: bool) -> void:
	_inventory = inv
	_rage_active = rage_active
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 4
	if root_control:
		root_control.visible = true
	_refresh_all()


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	if root_control:
		root_control.visible = false
	inventory_closed.emit()


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_selected_item_id = ""
	_refresh_all()


func _update_hint() -> void:
	if hint_label == null:
		return
	if _using_gamepad:
		hint_label.text = "[Click / A] Equip or Use   ·   [Start / B] Close   ·   D-Pad Quick-Slots in HUD"
	else:
		hint_label.text = "[Click] Equip / Unequip / Use   ·   [I / Esc] Close   ·   [1-4] Quick-Slots in HUD"


func _refresh_all() -> void:
	if _inventory == null:
		return
	_update_hint()

	if currency_label:
		currency_label.text = "◆ %d Withershards    ● %d Coins    ⚖ %.1f / %.1f" % [
			_inventory.withershards,
			_inventory.coins,
			_inventory.get_equip_load(),
			_inventory.get_max_equip_load(),
		]

	if tab_gear_btn and tab_world_btn:
		var g_active := _active_tab == "gear"
		tab_gear_btn.add_theme_stylebox_override("normal", _style_tab_active if g_active else _style_tab_idle)
		tab_gear_btn.add_theme_stylebox_override("hover", _style_tab_active if g_active else _style_tab_idle)
		tab_world_btn.add_theme_stylebox_override("normal", _style_tab_idle if g_active else _style_tab_active)
		tab_world_btn.add_theme_stylebox_override("hover", _style_tab_idle if g_active else _style_tab_active)

	_rebuild_equipment_slots()
	_rebuild_stats_readout()
	_rebuild_inventory_list()
	_update_detail_panel()


func _rebuild_equipment_slots() -> void:
	if equip_list == null or _inventory == null:
		return
	for c in equip_list.get_children():
		c.queue_free()

	for raw_slot in InventorySystem.SLOT_ORDER:
		var slot: String = str(raw_slot)
		var iid := str(_inventory.equipped.get(slot, ""))
		var def := _inventory.get_item_def(iid)
		var slot_title := str(InventorySystem.SLOT_LABELS.get(slot, slot.capitalize()))
		var item_name := str(def.get("name", "— Empty —")) if not def.is_empty() else ("Unarmed" if slot == "main_hand" else "— Empty —")

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 14)
		btn.text = "%-11s  |  %s" % [slot_title, item_name]
		var col: Color = def.get("color", Color(0.58, 0.60, 0.58)) if not def.is_empty() else Color(0.54, 0.56, 0.56)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_color_override("font_hover_color", Color(0.98, 0.92, 0.72))
		btn.add_theme_stylebox_override("normal", _style_btn_normal)
		btn.add_theme_stylebox_override("hover", _style_btn_selected)
		btn.add_theme_stylebox_override("pressed", _style_btn_selected)

		var captured_slot: String = slot
		var captured_id: String = iid
		btn.mouse_entered.connect(func():
			if not captured_id.is_empty():
				_selected_item_id = captured_id
				_update_detail_panel()
		)
		btn.pressed.connect(func():
			if not captured_id.is_empty():
				_inventory.unequip_slot(captured_slot)
				_refresh_all()
		)
		equip_list.add_child(btn)


func _rebuild_stats_readout() -> void:
	if stats_label == null or _inventory == null:
		return
	var st := _inventory.get_effective_stats(_rage_active)
	var rage_tag := "  [color=#ff8a36][b][RAGE ENHANCED][/b][/color]" if _rage_active else ""
	var dmg_pct := int(roundf(float(st["phys_dmg_mult"]) * 100.0))
	var regen_pct := int(roundf(float(st["stamina_regen_mult"]) * 100.0))
	var mit_pct := int(roundf((1.0 - float(st["damage_taken_mult"])) * 100.0))

	stats_label.text = (
		"[color=#d8cfa8][b]CORE STATS[/b][/color]%s\n"
		+ "Vitality: [b]%d[/b]   Endurance: [b]%d[/b]\n"
		+ "Strength: [b]%d[/b]   Magicka: [b]%d[/b]\n"
		+ "[color=#88989a]──────────────────────────[/color]\n"
		+ "Max HP: [b]%d[/b]   Max Arcane: [b]%d[/b]\n"
		+ "Max Stamina: [b]%d[/b]   Stamina Regen: [b]%d%%[/b]\n"
		+ "Attack Power: [b]%d%%[/b]   Damage Mit: [b]%d%%[/b]\n"
		+ "Defense: [b]%.1f[/b]   Poise: [b]%.0f[/b]"
	) % [
		rage_tag,
		_inventory.vitality, _inventory.endurance,
		_inventory.strength, _inventory.magicka,
		int(roundf(float(st["max_hp"]))), int(roundf(float(st["max_arcane"]))),
		int(roundf(float(st["max_stamina"]))), regen_pct,
		dmg_pct, mit_pct,
		float(st["defense"]), float(st["poise"]),
	]


func _rebuild_inventory_list() -> void:
	if item_list == null or _inventory == null:
		return
	for c in item_list.get_children():
		c.queue_free()

	if _active_tab == "gear":
		if _inventory.gear_items.is_empty():
			_add_empty_row("No gear carried.")
			return
		for iid in _inventory.gear_items:
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var slot := str(def.get("slot", ""))
			var is_eq := str(_inventory.equipped.get(slot, "")) == iid
			var slot_tag := str(InventorySystem.SLOT_LABELS.get(slot, slot)).to_upper()
			var eq_mark := " [EQUIPPED]" if is_eq else ""
			var btn := _make_item_row("[%s] %s%s" % [slot_tag, str(def.get("name", iid)), eq_mark], def.get("color", Color.WHITE), iid == _selected_item_id or is_eq)
			var captured_id := iid
			btn.mouse_entered.connect(func():
				_selected_item_id = captured_id
				_update_detail_panel()
			)
			btn.pressed.connect(func():
				_selected_item_id = captured_id
				_inventory.toggle_equip_gear(captured_id)
				_refresh_all()
			)
			item_list.add_child(btn)
			if _selected_item_id.is_empty():
				_selected_item_id = iid
	else:
		var keys := _inventory.world_items.keys()
		if keys.is_empty():
			_add_empty_row("No world items or consumables.")
			return
		for raw_k in keys:
			var iid := str(raw_k)
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var cnt := _inventory.get_item_count(iid)
			var is_cons := str(def.get("slot", "")) == "consumable"
			var active_mark := " [QUICK-SLOT]" if (is_cons and _inventory.active_consumable_id == iid) else ""
			var kind_tag := "USE" if is_cons else "KEY"
			var btn := _make_item_row("[%s] %s  x%d%s" % [kind_tag, str(def.get("name", iid)), cnt, active_mark], def.get("color", Color.WHITE), iid == _selected_item_id)
			var captured_id := iid
			btn.mouse_entered.connect(func():
				_selected_item_id = captured_id
				_update_detail_panel()
			)
			btn.pressed.connect(func():
				_selected_item_id = captured_id
				if is_cons:
					_inventory.active_consumable_id = captured_id
					_inventory.quick_slots_changed.emit()
					if cnt > 0:
						consumable_used.emit(captured_id)
				_refresh_all()
			)
			item_list.add_child(btn)
			if _selected_item_id.is_empty():
				_selected_item_id = iid


func _make_item_row(label_text: String, tint: Color, highlight: bool) -> Button:
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 14)
	btn.text = label_text
	btn.add_theme_color_override("font_color", tint)
	btn.add_theme_color_override("font_hover_color", Color(0.98, 0.92, 0.72))
	btn.add_theme_stylebox_override("normal", _style_btn_selected if highlight else _style_btn_normal)
	btn.add_theme_stylebox_override("hover", _style_btn_selected)
	btn.add_theme_stylebox_override("pressed", _style_btn_selected)
	return btn


func _add_empty_row(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.add_theme_color_override("font_color", Color(0.60, 0.62, 0.60))
	lbl.add_theme_font_size_override("font_size", 14)
	item_list.add_child(lbl)


func _update_detail_panel() -> void:
	if _inventory == null or detail_title == null:
		return
	var def := _inventory.get_item_def(_selected_item_id)
	if def.is_empty():
		detail_title.text = "Select an item"
		detail_desc.text = "Click an equipment slot to unequip, or pick an item on the right."
		detail_stats.text = ""
		return

	detail_title.text = str(def.get("name", ""))
	detail_title.add_theme_color_override("font_color", def.get("color", Color(0.94, 0.90, 0.76)))
	detail_desc.text = str(def.get("desc", ""))

	var parts: PackedStringArray = PackedStringArray()
	var stats: Dictionary = def.get("stats", {})
	for k in stats.keys():
		var v := float(stats[k])
		match str(k):
			"damage": parts.append("Base DMG +%.0f" % v)
			"defense": parts.append("DEF +%.0f" % v)
			"max_hp": parts.append("Max HP %+.0f" % v)
			"max_stamina": parts.append("Max Stamina %+.0f" % v)
			"max_arcane": parts.append("Max Arcane %+.0f" % v)
			"poise": parts.append("Poise +%.0f" % v)
			"damage_mult": parts.append("Attack %+.0f%%" % (v * 100.0))
			"stamina_regen_mult": parts.append("Stamina Regen %+.0f%%" % (v * 100.0))
			"rage_gain_mult": parts.append("Rage Gain %+.0f%%" % (v * 100.0))
	if def.has("weight"):
		parts.append("Weight %.1f" % float(def["weight"]))
	detail_stats.text = "   ·   ".join(parts)


func _input(event: InputEvent) -> void:
	if not is_open or _open_guard_ticks > 0:
		return
	if event.is_action_pressed("toggle_inventory") or event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		close_menu()
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1
