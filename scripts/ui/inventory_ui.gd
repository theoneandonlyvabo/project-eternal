extends CanvasLayer

signal inventory_closed
signal consumable_used(item_id: String)

@onready var root_control: Control = $Root
@onready var title_label: Label = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/TitleLabel
@onready var shards_icon: TextureRect = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/ShardsBox/Icon
@onready var shards_val: Label = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/ShardsBox/Value
@onready var coins_icon: TextureRect = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/CoinsBox/Icon
@onready var coins_val: Label = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/CoinsBox/Value
@onready var weight_icon: TextureRect = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/WeightBox/Icon
@onready var weight_val: Label = $Root/SafeMargin/WindowPanel/MainVBox/HeaderRow/StatusChips/WeightBox/Value
@onready var top_rule_diamond: TextureRect = $Root/SafeMargin/WindowPanel/MainVBox/TopRule/Diamond

@onready var equip_list: VBoxContainer = $Root/SafeMargin/WindowPanel/MainVBox/Columns/LeftCol/EquipList
@onready var stats_grid: GridContainer = $Root/SafeMargin/WindowPanel/MainVBox/Columns/LeftCol/StatsPanel/StatsVBox/StatsGrid

@onready var tab_gear_btn: Button = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/TabRow/GearTabBtn
@onready var tab_world_btn: Button = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/TabRow/WorldTabBtn
@onready var tab_journal_btn: Button = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/TabRow/JournalTabBtn
@onready var item_list: VBoxContainer = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/ListFrame/Scroll/ItemList
@onready var detail_icon: TextureRect = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/DetailBox/DetailArea/DetailIconFrame/DetailIcon
@onready var detail_title: Label = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/DetailBox/DetailArea/DetailVBox/DetailTitle
@onready var detail_desc: Label = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/DetailBox/DetailArea/DetailVBox/DetailDesc
@onready var detail_stats: Label = $Root/SafeMargin/WindowPanel/MainVBox/Columns/RightCol/DetailBox/DetailArea/DetailVBox/DetailStats
@onready var hint_label: Label = $Root/SafeMargin/WindowPanel/MainVBox/HintLabel

var is_open: bool = false
var _inventory: InventorySystem = null
var _quests: QuestSystem = null
var _factions: FactionSystem = null
var _acuity_active: bool = false
var _using_gamepad: bool = false
var _active_tab: String = "gear" # "gear" | "world" | "journal"
var _selected_item_id: String = ""
var _selected_journal_kind: String = "" # "" | "quest" | "faction"
var _selected_journal_id: String = ""
var _open_guard_ticks: int = 0

var _equip_buttons: Array[Button] = []
var _item_buttons: Array[Button] = []


func _ready() -> void:
	if root_control:
		root_control.visible = false
		MedievalUIStyle.apply_hd_ui_filter(root_control)
	for ico in [top_rule_diamond, shards_icon, coins_icon, weight_icon, detail_icon]:
		MedievalUIStyle.apply_hd_icon_filter(ico)
	if top_rule_diamond:
		top_rule_diamond.texture = MedievalUIStyle.get_icon("icon_quest")
	if shards_icon:
		shards_icon.texture = MedievalUIStyle.get_icon("icon_withershard")
	if coins_icon:
		coins_icon.texture = MedievalUIStyle.get_icon("icon_coin")
	if weight_icon:
		weight_icon.texture = MedievalUIStyle.get_icon("icon_weight")
	if detail_icon:
		detail_icon.texture = MedievalUIStyle.get_icon("icon_sword")

	if tab_gear_btn:
		tab_gear_btn.focus_mode = Control.FOCUS_ALL
		tab_gear_btn.pressed.connect(func(): _switch_tab("gear"))
		tab_gear_btn.mouse_entered.connect(func(): tab_gear_btn.grab_focus())
	if tab_world_btn:
		tab_world_btn.focus_mode = Control.FOCUS_ALL
		tab_world_btn.pressed.connect(func(): _switch_tab("world"))
		tab_world_btn.mouse_entered.connect(func(): tab_world_btn.grab_focus())
	if tab_journal_btn:
		tab_journal_btn.focus_mode = Control.FOCUS_ALL
		tab_journal_btn.pressed.connect(func(): _switch_tab("journal"))
		tab_journal_btn.mouse_entered.connect(func(): tab_journal_btn.grab_focus())


func open_menu(inv: InventorySystem, acuity_active: bool, using_gamepad: bool, quests: QuestSystem = null, factions: FactionSystem = null, initial_tab: String = "") -> void:
	_inventory = inv
	_quests = quests
	_factions = factions
	_acuity_active = acuity_active
	_using_gamepad = using_gamepad
	if not initial_tab.is_empty():
		_active_tab = initial_tab
	is_open = true
	_open_guard_ticks = 4
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_refresh_all("items", 0)


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	if root_control:
		root_control.visible = false
	inventory_closed.emit()


func get_default_focus_control() -> Control:
	if not _item_buttons.is_empty():
		return _item_buttons[0]
	if not _equip_buttons.is_empty():
		return _equip_buttons[0]
	return tab_gear_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_hint()


func _switch_tab(tab_name: String) -> void:
	if _active_tab == tab_name and not _item_buttons.is_empty():
		_item_buttons[0].grab_focus()
		return
	_active_tab = tab_name
	_selected_item_id = ""
	_selected_journal_kind = ""
	_selected_journal_id = ""
	_refresh_all("items", 0)


func _cycle_tab(step: int) -> void:
	var order := ["gear", "world", "journal"]
	var idx := order.find(_active_tab)
	if idx < 0:
		idx = 0
	_switch_tab(str(order[posmod(idx + step, order.size())]))


func _update_hint() -> void:
	if hint_label == null:
		return
	if _active_tab == "journal":
		hint_label.text = "D-Pad: Browse   ·   A: Track Quest   ·   LB / RB: Switch Tab   ·   B: Close" if _using_gamepad else "Click: Track Quest   ·   I / J / Esc: Close"
	elif _using_gamepad:
		hint_label.text = "D-Pad / Stick: Navigate   ·   A: Equip / Use   ·   X: Off-Hand 1H   ·   LB / RB: Tab   ·   B: Close"
	else:
		hint_label.text = "Click: Equip / Use   ·   Right-Click / F: Off-Hand 1H   ·   I / J / Esc: Close"


func _refresh_all(focus_column: String = "items", focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_hint()

	if title_label:
		match _active_tab:
			"world": title_label.text = "ITEMS & CONSUMABLES"
			"journal": title_label.text = "QUESTS & STANDING"
			_: title_label.text = "EQUIPMENT & INVENTORY"

	if shards_val:
		shards_val.text = MedievalUIStyle.format_number(_inventory.withershards)
	if coins_val:
		coins_val.text = MedievalUIStyle.format_number(_inventory.coins)
	if weight_val:
		weight_val.text = "%.1f / %.1f" % [_inventory.get_equip_load(), _inventory.get_max_equip_load()]

	if tab_gear_btn:
		tab_gear_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "gear" else &"TabButton"
	if tab_world_btn:
		tab_world_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "world" else &"TabButton"
	if tab_journal_btn:
		tab_journal_btn.theme_type_variation = &"TabActiveButton" if _active_tab == "journal" else &"TabButton"

	_rebuild_equipment_slots()
	_rebuild_stats_readout()
	_rebuild_inventory_list()
	_wire_focus_neighbors()
	_update_detail_panel()
	_restore_focus(focus_column, focus_idx)


func _rebuild_equipment_slots() -> void:
	if equip_list == null or _inventory == null:
		return
	for c in equip_list.get_children():
		equip_list.remove_child(c)
		c.queue_free()
	_equip_buttons.clear()

	for i in range(InventorySystem.SLOT_ORDER.size()):
		var slot: String = str(InventorySystem.SLOT_ORDER[i])
		var iid := str(_inventory.equipped.get(slot, ""))
		var def := _inventory.get_item_def(iid)
		var slot_title := str(InventorySystem.SLOT_LABELS.get(slot, slot.capitalize()))
		var item_name := _inventory.get_item_display_name(iid) if not def.is_empty() else ("Unarmed" if slot == "main_hand" else "Empty")

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_ALL
		btn.theme_type_variation = &"GearSlotButton"
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.icon = MedievalUIStyle.get_item_icon(iid, def) if not def.is_empty() else MedievalUIStyle.get_slot_icon(slot)
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(0.0, 34.0)
		btn.text = "  %s  —  %s" % [slot_title, item_name]
		var col := MedievalUIStyle.COL_PARCHMENT if not def.is_empty() else MedievalUIStyle.COL_PARCHMENT_FAINT
		btn.add_theme_color_override("font_color", col)

		var captured_slot: String = slot
		var captured_id: String = iid
		var captured_idx: int = i
		btn.focus_entered.connect(func():
			if not captured_id.is_empty():
				_selected_item_id = captured_id
				_update_detail_panel()
		)
		btn.mouse_entered.connect(func():
			btn.grab_focus()
		)
		btn.pressed.connect(func():
			if not captured_id.is_empty():
				_inventory.unequip_slot(captured_slot)
				_refresh_all("equip", captured_idx)
		)
		equip_list.add_child(btn)
		_equip_buttons.append(btn)


func _rebuild_stats_readout() -> void:
	if stats_grid == null or _inventory == null:
		return
	for c in stats_grid.get_children():
		stats_grid.remove_child(c)
		c.queue_free()

	var st := _inventory.get_effective_stats(_acuity_active)
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	var dmg_pct := int(roundf(float(st["phys_dmg_mult"]) * 100.0))
	var arc_pct := int(roundf(float(st["arcane_dmg_mult"]) * 100.0))
	var max_sta := int(roundf(float(st.get("max_stamina", 120.0))))
	var mit_pct := int(roundf((1.0 - float(st["damage_taken_mult"])) * 100.0))

	var rows := [
		["Level", str(_inventory.get_character_level()), MedievalUIStyle.COL_GOLD_BRIGHT],
		["Sworn Path", str(pdef["name"]), MedievalUIStyle.COL_JADE_TEXT],
		["Vitality / Endurance", "%d  /  %d" % [_inventory.vitality, _inventory.endurance], MedievalUIStyle.COL_PARCHMENT],
		["Strength / Magicka", "%d  /  %d" % [_inventory.strength, _inventory.magicka], MedievalUIStyle.COL_PARCHMENT],
		["Max HP / Arcane", "%d  /  %d" % [int(roundf(float(st["max_hp"]))), int(roundf(float(st["max_arcane"])))], MedievalUIStyle.COL_PARCHMENT],
		["Stamina / Poise", "%d  /  %.0f" % [max_sta, float(st["poise"])], MedievalUIStyle.COL_PARCHMENT],
		["Attack / Spell Power", "%d%%  /  %d%%" % [dmg_pct, arc_pct], MedievalUIStyle.COL_PARCHMENT],
		["Defense / Mitigation", "%.1f  (%d%%)" % [float(st["defense"]), mit_pct], MedievalUIStyle.COL_PARCHMENT],
		["Total Mass", "%.1f kg" % float(st.get("total_weight", 65.0)), MedievalUIStyle.COL_PARCHMENT_DIM],
	]
	if _acuity_active:
		rows.insert(2, ["Acuity", "Unbroken", MedievalUIStyle.COL_GOLD_BRIGHT])

	for row_v in rows:
		var row: Array = row_v
		var k_lbl := Label.new()
		k_lbl.text = str(row[0])
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
		k_lbl.add_theme_font_size_override("font_size", 15)
		stats_grid.add_child(k_lbl)

		var v_lbl := Label.new()
		v_lbl.text = str(row[1])
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v_lbl.add_theme_color_override("font_color", row[2])
		v_lbl.add_theme_font_size_override("font_size", 15)
		stats_grid.add_child(v_lbl)


func _rebuild_inventory_list() -> void:
	if item_list == null or _inventory == null:
		return
	for c in item_list.get_children():
		item_list.remove_child(c)
		c.queue_free()
	_item_buttons.clear()

	if _active_tab == "gear":
		if _inventory.gear_items.is_empty():
			_add_empty_row("No equipment carried.")
			return
		for i in range(_inventory.gear_items.size()):
			var iid: String = _inventory.gear_items[i]
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var slot := str(def.get("slot", ""))
			var is_eq_main := str(_inventory.equipped.get(slot, "")) == iid
			var is_eq_off := (slot == "main_hand" and str(_inventory.equipped.get("off_hand", "")) == iid)
			var slot_tag := str(InventorySystem.SLOT_LABELS.get(slot, slot.capitalize()))
			var eq_mark := ""
			if is_eq_main and is_eq_off:
				eq_mark = "   ·   Paired"
			elif is_eq_main:
				eq_mark = "   ·   Equipped"
			elif is_eq_off:
				eq_mark = "   ·   Off-Hand"
			var label_col := MedievalUIStyle.COL_GOLD_BRIGHT if (is_eq_main or is_eq_off) else MedievalUIStyle.COL_PARCHMENT
			var btn := _make_item_row(
				"  %s   (%s)%s" % [_inventory.get_item_display_name(iid), slot_tag, eq_mark],
				label_col,
				MedievalUIStyle.get_item_icon(iid, def)
			)
			var captured_id: String = iid
			var captured_idx: int = i
			btn.focus_entered.connect(func():
				_selected_journal_kind = ""
				_selected_item_id = captured_id
				_update_detail_panel()
			)
			btn.mouse_entered.connect(func():
				btn.grab_focus()
			)
			btn.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
					if InventorySystem.is_weapon_one_handed(captured_id):
						_selected_item_id = captured_id
						_inventory.equip_offhand_weapon(captured_id)
						_refresh_all("items", captured_idx)
						get_viewport().set_input_as_handled()
			)
			btn.pressed.connect(func():
				_selected_item_id = captured_id
				_inventory.toggle_equip_gear(captured_id)
				_refresh_all("items", captured_idx)
			)
			item_list.add_child(btn)
			_item_buttons.append(btn)
			if _selected_item_id.is_empty():
				_selected_item_id = iid
	elif _active_tab == "journal":
		_rebuild_journal_list()
	else:
		var keys := _inventory.world_items.keys()
		if keys.is_empty():
			_add_empty_row("No consumables or key items carried.")
			return
		for i in range(keys.size()):
			var iid: String = str(keys[i])
			var def := _inventory.get_item_def(iid)
			if def.is_empty():
				continue
			var cnt := _inventory.get_item_count(iid)
			var is_cons := str(def.get("slot", "")) == "consumable"
			var active_mark := "   ·   Quick-Slot" if (is_cons and _inventory.active_consumable_id == iid) else ""
			var col := MedievalUIStyle.COL_GOLD_BRIGHT if not active_mark.is_empty() else MedievalUIStyle.COL_PARCHMENT
			var btn := _make_item_row(
				"  %s  ×%d%s" % [str(def.get("name", iid)), cnt, active_mark],
				col,
				MedievalUIStyle.get_item_icon(iid, def)
			)
			var captured_id: String = iid
			var captured_idx: int = i
			btn.focus_entered.connect(func():
				_selected_journal_kind = ""
				_selected_item_id = captured_id
				_update_detail_panel()
			)
			btn.mouse_entered.connect(func():
				btn.grab_focus()
			)
			btn.pressed.connect(func():
				_selected_item_id = captured_id
				if is_cons:
					_inventory.active_consumable_id = captured_id
					_inventory.quick_slots_changed.emit()
					if cnt > 0:
						consumable_used.emit(captured_id)
				_refresh_all("items", captured_idx)
			)
			item_list.add_child(btn)
			_item_buttons.append(btn)
			if _selected_item_id.is_empty():
				_selected_item_id = iid


func _wire_focus_neighbors() -> void:
	var first_equip: Control = _equip_buttons[0] if not _equip_buttons.is_empty() else tab_gear_btn

	if tab_gear_btn and tab_world_btn:
		tab_gear_btn.focus_neighbor_right = tab_world_btn.get_path()
		tab_world_btn.focus_neighbor_left = tab_gear_btn.get_path()
		tab_gear_btn.focus_neighbor_left = first_equip.get_path()
		if tab_journal_btn:
			tab_world_btn.focus_neighbor_right = tab_journal_btn.get_path()
			tab_journal_btn.focus_neighbor_left = tab_world_btn.get_path()
		if not _item_buttons.is_empty():
			tab_gear_btn.focus_neighbor_bottom = _item_buttons[0].get_path()
			tab_world_btn.focus_neighbor_bottom = _item_buttons[0].get_path()
			if tab_journal_btn:
				tab_journal_btn.focus_neighbor_bottom = _item_buttons[0].get_path()

	for i in range(_equip_buttons.size()):
		var b := _equip_buttons[i]
		var prev_b := _equip_buttons[wrapi(i - 1, 0, _equip_buttons.size())]
		var next_b := _equip_buttons[wrapi(i + 1, 0, _equip_buttons.size())]
		b.focus_neighbor_top = prev_b.get_path()
		b.focus_neighbor_bottom = next_b.get_path()
		var right_target: Control = _item_buttons[mini(i, _item_buttons.size() - 1)] if not _item_buttons.is_empty() else tab_gear_btn
		b.focus_neighbor_right = right_target.get_path()

	var active_tab_btn := tab_gear_btn
	if _active_tab == "world" and tab_world_btn:
		active_tab_btn = tab_world_btn
	elif _active_tab == "journal" and tab_journal_btn:
		active_tab_btn = tab_journal_btn
	for i in range(_item_buttons.size()):
		var b := _item_buttons[i]
		b.focus_neighbor_top = active_tab_btn.get_path() if i == 0 else _item_buttons[i - 1].get_path()
		b.focus_neighbor_bottom = _item_buttons[i + 1].get_path() if i < _item_buttons.size() - 1 else active_tab_btn.get_path()
		if not _equip_buttons.is_empty():
			b.focus_neighbor_left = _equip_buttons[mini(i, _equip_buttons.size() - 1)].get_path()


func _restore_focus(column: String, idx: int) -> void:
	if not is_open:
		return
	var target: Control = null
	if column == "equip" and not _equip_buttons.is_empty():
		target = _equip_buttons[clampi(idx, 0, _equip_buttons.size() - 1)]
	elif not _item_buttons.is_empty():
		target = _item_buttons[clampi(idx, 0, _item_buttons.size() - 1)]
	elif not _equip_buttons.is_empty():
		target = _equip_buttons[0]
	else:
		target = tab_gear_btn
	if target and target.is_inside_tree():
		target.grab_focus()


func _make_item_row(label_text: String, tint: Color, row_icon: Texture2D = null) -> Button:
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 34.0)
	if row_icon:
		btn.icon = row_icon
		btn.expand_icon = true
	btn.add_theme_color_override("font_color", tint)
	return btn


func _add_empty_row(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.theme_type_variation = &"HintLabel"
	item_list.add_child(lbl)


func _rebuild_journal_list() -> void:
	var row_idx := 0
	if _quests != null and not _quests.quests.is_empty():
		var q_hdr := Label.new()
		q_hdr.text = "QUESTS"
		q_hdr.theme_type_variation = &"SectionLabel"
		item_list.add_child(q_hdr)
		for q in _quests.quests:
			var qid := str(q.get("id", ""))
			var done := bool(q.get("completed", false))
			var tracked := (not done and _quests.tracked_quest_id == qid)
			var status := "Completed" if done else ("Tracked" if tracked else "Active")
			var summary := _quests.get_objective_summary(q)
			var tint := MedievalUIStyle.COL_JADE_TEXT if done else (MedievalUIStyle.COL_GOLD_BRIGHT if tracked else MedievalUIStyle.COL_PARCHMENT)
			var btn := _make_item_row("  %s   ·   %s  (%s)" % [str(q.get("title", qid)), summary, status], tint, MedievalUIStyle.get_icon("icon_quest"))
			var cap_qid: String = qid
			var cap_idx: int = row_idx
			btn.focus_entered.connect(func():
				_selected_journal_kind = "quest"
				_selected_journal_id = cap_qid
				_update_detail_panel()
			)
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				if not done and _quests != null:
					_quests.set_tracked_quest(cap_qid)
				_selected_journal_kind = "quest"
				_selected_journal_id = cap_qid
				_refresh_all("items", cap_idx)
			)
			item_list.add_child(btn)
			_item_buttons.append(btn)
			if _selected_journal_id.is_empty():
				_selected_journal_kind = "quest"
				_selected_journal_id = qid
			row_idx += 1

	if _factions != null:
		var f_hdr := Label.new()
		f_hdr.text = "REGIONAL STANDING"
		f_hdr.theme_type_variation = &"SectionLabel"
		item_list.add_child(f_hdr)
		for fid_v in FactionSystem.FACTION_ORDER:
			var fid: String = str(fid_v)
			var fdef := _factions.get_faction_def(fid)
			var fav := _factions.get_favor(fid)
			var tier := _factions.get_tier_name(fid)
			var btn := _make_item_row("  %s   ·   %s  (Favor %d)" % [str(fdef.get("name", fid)), tier, fav], MedievalUIStyle.COL_PARCHMENT, MedievalUIStyle.get_icon("icon_faction"))
			var cap_fid: String = fid
			btn.focus_entered.connect(func():
				_selected_journal_kind = "faction"
				_selected_journal_id = cap_fid
				_update_detail_panel()
			)
			btn.mouse_entered.connect(func(): btn.grab_focus())
			btn.pressed.connect(func():
				_selected_journal_kind = "faction"
				_selected_journal_id = cap_fid
				_update_detail_panel()
			)
			item_list.add_child(btn)
			_item_buttons.append(btn)
			if _selected_journal_id.is_empty():
				_selected_journal_kind = "faction"
				_selected_journal_id = fid
			row_idx += 1

	if _quests != null:
		var lore_list: Array = _quests.get_discovered_lore()
		if not lore_list.is_empty():
			var l_hdr := Label.new()
			l_hdr.text = "DISCOVERED BOOKS & NOTES (%d)" % lore_list.size()
			l_hdr.theme_type_variation = &"SectionLabel"
			item_list.add_child(l_hdr)
			for entry_v in lore_list:
				var entry: Dictionary = entry_v
				var lid := str(entry.get("id", ""))
				var ltitle := str(entry.get("title", lid))
				var lsub := str(entry.get("subtitle", ""))
				var row_txt := "  %s%s" % [ltitle, ("   ·   " + lsub if not lsub.is_empty() else "")]
				var btn := _make_item_row(row_txt, MedievalUIStyle.COL_PARCHMENT, MedievalUIStyle.get_icon("icon_quest"))
				var cap_lid: String = lid
				btn.focus_entered.connect(func():
					_selected_journal_kind = "lore"
					_selected_journal_id = cap_lid
					_update_detail_panel()
				)
				btn.mouse_entered.connect(func(): btn.grab_focus())
				btn.pressed.connect(func():
					_selected_journal_kind = "lore"
					_selected_journal_id = cap_lid
					_update_detail_panel()
				)
				item_list.add_child(btn)
				_item_buttons.append(btn)
				if _selected_journal_id.is_empty():
					_selected_journal_kind = "lore"
					_selected_journal_id = lid
				row_idx += 1

	if _item_buttons.is_empty():
		_add_empty_row("No quests or standing recorded yet.")


func _update_detail_panel() -> void:
	if _inventory == null or detail_title == null:
		return
	if _active_tab == "journal" and not _selected_journal_kind.is_empty():
		if _selected_journal_kind == "quest" and _quests != null:
			var q := _quests.get_quest(_selected_journal_id)
			if not q.is_empty():
				if detail_icon:
					detail_icon.texture = MedievalUIStyle.get_icon("icon_quest")
				detail_title.text = str(q.get("title", ""))
				detail_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
				var obj_lines: PackedStringArray = PackedStringArray()
				for o_v in q.get("objectives", []):
					var o: Dictionary = o_v
					var cur := int(o.get("current", 0))
					var tgt := int(o.get("target", 1))
					obj_lines.append("%s (%d/%d)" % [str(o.get("label", "")), cur, tgt])
				detail_desc.text = str(q.get("desc", "")) + "\n" + "   ·   ".join(obj_lines)
				var fname := str(_factions.get_faction_def(str(q.get("faction_id", ""))).get("name", "")) if _factions else str(q.get("faction_id", ""))
				detail_stats.text = "Reward: %d Withershards   ·   %d Coins   ·   +%d %s Favor" % [
					int(q.get("shards_reward", 0)), int(q.get("coins_reward", 0)), int(q.get("favor_reward", 0)), fname
				]
				return
		elif _selected_journal_kind == "lore" and _quests != null:
			var entry := _quests.get_lore_entry(_selected_journal_id)
			if not entry.is_empty():
				if detail_icon:
					detail_icon.texture = MedievalUIStyle.get_icon("icon_quest")
				detail_title.text = str(entry.get("title", ""))
				detail_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
				detail_desc.text = str(entry.get("body", ""))
				var sub := str(entry.get("subtitle", ""))
				var kind_lbl := str(entry.get("style", "note")).capitalize()
				detail_stats.text = ("%s   ·   %s" % [kind_lbl, sub]) if not sub.is_empty() else kind_lbl
				return
		elif _selected_journal_kind == "faction" and _factions != null:
			var fdef := _factions.get_faction_def(_selected_journal_id)
			if not fdef.is_empty():
				if detail_icon:
					detail_icon.texture = MedievalUIStyle.get_icon("icon_faction")
				detail_title.text = "%s  —  %s" % [str(fdef.get("name", "")), _factions.get_tier_name(_selected_journal_id)]
				detail_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
				detail_desc.text = str(fdef.get("desc", ""))
				detail_stats.text = "Favor: %d / %d   ·   %s" % [
					_factions.get_favor(_selected_journal_id),
					_factions.get_next_tier_threshold(_selected_journal_id),
					_factions.get_active_perk_description(_selected_journal_id),
				]
				return

	var def := _inventory.get_item_def(_selected_item_id)
	if def.is_empty():
		if detail_icon:
			detail_icon.texture = MedievalUIStyle.get_icon("icon_relic")
		detail_title.text = "Inspect Item"
		detail_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
		detail_desc.text = "Select an equipped slot to unequip, or choose an item to equip or use."
		detail_stats.text = ""
		return

	if detail_icon:
		detail_icon.texture = MedievalUIStyle.get_item_icon(_selected_item_id, def)
	detail_title.text = _inventory.get_item_display_name(_selected_item_id)
	detail_title.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
	detail_desc.text = str(def.get("desc", ""))

	var parts: PackedStringArray = PackedStringArray()
	parts.append("Value %d%s" % [_inventory.get_item_value(_selected_item_id), (" (Quest)" if _inventory.is_quest_item(_selected_item_id) else "")])
	var stats: Dictionary = def.get("stats", {})
	for k in stats.keys():
		var v := float(stats[k])
		match str(k):
			"damage": parts.append("Damage +%.0f" % (v * _inventory.get_weapon_damage_mult(_selected_item_id)))
			"defense": parts.append("Defense +%.0f" % v)
			"max_hp": parts.append("Max HP %+.0f" % v)
			"guard_stability": parts.append("Guard %+.0f" % v)
			"max_arcane": parts.append("Max Arcane %+.0f" % v)
			"poise": parts.append("Poise +%.0f" % v)
			"damage_mult": parts.append("Attack %+.0f%%" % (v * 100.0))
			"arcane_dmg_mult": parts.append("Spell %+.0f%%" % (v * 100.0))
			"acuity_gain_mult": parts.append("Acuity %+.0f%%" % (v * 100.0))
	if def.has("weight"):
		parts.append("Weight %.1f kg" % float(def["weight"]))
	detail_stats.text = "   ·   ".join(parts)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_inventory") or event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_J:
		close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F:
		if _active_tab == "gear" and not _selected_item_id.is_empty() and InventorySystem.is_weapon_one_handed(_selected_item_id):
			_inventory.equip_offhand_weapon(_selected_item_id)
			_refresh_all("items", maxi(0, _inventory.gear_items.find(_selected_item_id)))
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			close_menu()
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_X:
			if _active_tab == "gear" and not _selected_item_id.is_empty() and InventorySystem.is_weapon_one_handed(_selected_item_id):
				_inventory.equip_offhand_weapon(_selected_item_id)
				_refresh_all("items", maxi(0, _inventory.gear_items.find(_selected_item_id)))
				get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_LEFT_SHOULDER:
			_cycle_tab(-1)
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER:
			_cycle_tab(1)
			get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1
