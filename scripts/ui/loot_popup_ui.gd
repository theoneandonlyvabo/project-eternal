extends CanvasLayer
class_name LootPopupUI

# Compact PS1 dark-fantasy Corpse Loot List Popup modal.
# Displays every rolled item/currency inside a slain mob/enemy/boss/NPC body,
# letting the player inspect items, Take Individual Items [Click / Enter / A],
# Take All [R / X], or Close [Esc / E / B] while leaving unlooted items on the corpse.

signal loot_closed

var root_control: Control = null
var _title_label: Label = null
var _count_label: Label = null
var _list_box: VBoxContainer = null
var _detail_icon: TextureRect = null
var _detail_label: RichTextLabel = null
var _take_all_btn: Button = null
var _close_btn: Button = null
var _hint_label: Label = null

var is_open: bool = false
var _corpse: Node3D = null
var _actor: Node3D = null
var _inventory: InventorySystem = null
var _using_gamepad: bool = false
var _open_guard_ticks: int = 0
var _row_buttons: Array[Button] = []


func _ready() -> void:
	layer = 17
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
	dim.color = Color(0.028, 0.026, 0.024, 0.62)
	root_control.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(center)

	var win := PanelContainer.new()
	win.name = "LootWindow"
	win.theme_type_variation = &"ModalWindow"
	win.custom_minimum_size = Vector2(548.0, 412.0)
	center.add_child(win)

	var main_v := VBoxContainer.new()
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_theme_constant_override("separation", 10)
	win.add_child(main_v)

	# Header: Corpse name + remaining count
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main_v.add_child(header)

	_title_label = Label.new()
	_title_label.text = "LOOT  ·  CORPSE"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.theme_type_variation = &"TitleLabel"
	_title_label.add_theme_font_size_override("font_size", 21)
	header.add_child(_title_label)

	_count_label = Label.new()
	_count_label.text = "0 Items"
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count_label.theme_type_variation = &"MutedLabel"
	header.add_child(_count_label)

	main_v.add_child(MedievalUIStyle.make_filigree_divider(10.0))

	# Scrollable loot list panel
	var list_frame := PanelContainer.new()
	list_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_frame.custom_minimum_size = Vector2(0.0, 174.0)
	list_frame.theme_type_variation = &"SubPanel"
	main_v.add_child(list_frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_frame.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_list_box)

	# Focused item detail footer
	var detail_frame := PanelContainer.new()
	detail_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_frame.custom_minimum_size = Vector2(0.0, 74.0)
	detail_frame.theme_type_variation = &"SubPanel"
	main_v.add_child(detail_frame)

	var detail_row := HBoxContainer.new()
	detail_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_row.add_theme_constant_override("separation", 12)
	detail_frame.add_child(detail_row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(54.0, 54.0)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.theme_type_variation = &"HudSlot"
	detail_row.add_child(icon_box)

	_detail_icon = TextureRect.new()
	MedievalUIStyle.apply_hd_icon_filter(_detail_icon)
	_detail_icon.custom_minimum_size = Vector2(36.0, 36.0)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.add_child(_detail_icon)

	_detail_label = RichTextLabel.new()
	_detail_label.bbcode_enabled = true
	_detail_label.scroll_active = false
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_row.add_child(_detail_label)

	# Action buttons: Take All + Close
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	main_v.add_child(action_row)

	_take_all_btn = Button.new()
	_take_all_btn.text = "Take All [R]"
	_take_all_btn.theme_type_variation = &"TabActiveButton"
	_take_all_btn.focus_mode = Control.FOCUS_ALL
	_take_all_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_take_all_btn.pressed.connect(_on_take_all_pressed)
	_take_all_btn.mouse_entered.connect(func(): _take_all_btn.grab_focus())
	action_row.add_child(_take_all_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(sp)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.theme_type_variation = &"TabButton"
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_btn.pressed.connect(close_menu)
	_close_btn.mouse_entered.connect(func(): _close_btn.grab_focus())
	action_row.add_child(_close_btn)

	main_v.add_child(MedievalUIStyle.make_hrule())

	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_v.add_child(_hint_label)


func open_loot(corpse: Node3D, actor: Node3D, inv: InventorySystem, using_gamepad: bool) -> void:
	if corpse == null or not is_instance_valid(corpse):
		return
	if corpse.has_method("is_empty") and bool(corpse.is_empty()):
		return
	_corpse = corpse
	_actor = actor
	_inventory = inv
	_using_gamepad = using_gamepad
	is_open = true
	_open_guard_ticks = 6
	root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	root_control.visible = true
	_refresh_list(0)


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	_corpse = null
	_actor = null
	root_control.visible = false
	loot_closed.emit()


func get_default_focus_control() -> Control:
	if not _row_buttons.is_empty():
		return _row_buttons[0]
	return _take_all_btn


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if is_open:
		_update_input_labels()


func _update_input_labels() -> void:
	_take_all_btn.text = "Take All [X]" if _using_gamepad else "Take All [R]"
	_close_btn.text = "Close [B]" if _using_gamepad else "Close [Esc]"
	_hint_label.text = (
		"D-Pad: Select   ·   A: Take Item   ·   X: Take All   ·   B: Close"
		if _using_gamepad else
		"Click / Enter: Take Item   ·   R: Take All   ·   Esc / E: Close"
	)


func _entry_icon(entry: Dictionary) -> Texture2D:
	var iid := str(entry.get("item_id", ""))
	if not iid.is_empty():
		var def: Dictionary = _inventory.get_item_def(iid) if _inventory != null else InventorySystem.ITEM_DB.get(iid, {})
		return MedievalUIStyle.get_item_icon(iid, def)
	if int(entry.get("coins", 0)) > 0:
		return MedievalUIStyle.get_icon("icon_coin")
	return MedievalUIStyle.get_icon("icon_essence")


func _entry_tag(entry: Dictionary) -> String:
	var iid := str(entry.get("item_id", ""))
	if iid.is_empty():
		return "Currency"
	var def: Dictionary = _inventory.get_item_def(iid) if _inventory != null else InventorySystem.ITEM_DB.get(iid, {})
	var eff: Dictionary = def.get("effect", {})
	if eff.has("learn_spell"):
		return "Spell Tome"
	if str(def.get("category", "")) == "gear":
		return str(def.get("slot", "gear")).replace("_", " ").capitalize()
	if str(def.get("slot", "")) == "consumable":
		return "Consumable"
	return "Material"


func _entry_row_text(entry: Dictionary) -> String:
	var iid := str(entry.get("item_id", ""))
	var tag := _entry_tag(entry)
	if not iid.is_empty():
		var nm := str(entry.get("name", iid.capitalize()))
		var amt := int(entry.get("amount", 1))
		var qty_str := " ×%d" % amt if amt > 1 else ""
		return "  %s%s   ·   %s" % [nm, qty_str, tag]
	var c := int(entry.get("coins", 0))
	var s := int(entry.get("shards", 0))
	if c > 0 and s > 0:
		return "  %d Coins · %d Withershards   ·   Currency" % [c, s]
	if c > 0:
		return "  %d Coins   ·   Currency" % c
	return "  %d Withershards   ·   Currency" % s


func _entry_tint(entry: Dictionary) -> Color:
	var iid := str(entry.get("item_id", ""))
	if iid.is_empty():
		return MedievalUIStyle.COL_GOLD_TITLE if int(entry.get("coins", 0)) > 0 else MedievalUIStyle.COL_JADE_TEXT
	var def: Dictionary = _inventory.get_item_def(iid) if _inventory != null else InventorySystem.ITEM_DB.get(iid, {})
	var eff: Dictionary = def.get("effect", {})
	if eff.has("learn_spell") or iid.contains("essence") or iid.contains("remnant") or iid.contains("shard"):
		return MedievalUIStyle.COL_JADE_TEXT
	if str(def.get("category", "")) == "gear":
		return MedievalUIStyle.COL_GOLD_TITLE
	return MedievalUIStyle.COL_PARCHMENT


func _refresh_list(focus_idx: int = 0) -> void:
	_update_input_labels()
	if _corpse == null or not is_instance_valid(_corpse):
		close_menu()
		return
	var entries: Array = _corpse.call("get_loot_entries") if _corpse.has_method("get_loot_entries") else []
	if entries.is_empty():
		close_menu()
		return

	var cname := str(_corpse.get("corpse_name")) if "corpse_name" in _corpse else "CORPSE"
	_title_label.text = "LOOT  ·  " + cname.to_upper()
	_count_label.text = "%d Item" % entries.size() if entries.size() == 1 else "%d Items" % entries.size()

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()

	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0.0, 36.0)
		btn.icon = _entry_icon(entry)
		btn.expand_icon = true
		btn.text = _entry_row_text(entry)
		btn.add_theme_color_override("font_color", _entry_tint(entry))

		var cap_idx: int = i
		var cap_entry: Dictionary = entry
		btn.focus_entered.connect(func(): _show_entry_detail(cap_entry))
		btn.mouse_entered.connect(func(): btn.grab_focus())
		btn.pressed.connect(func(): _take_single_item(cap_idx))
		_list_box.add_child(btn)
		_row_buttons.append(btn)

	_wire_focus()
	var idx := clampi(focus_idx, 0, _row_buttons.size() - 1)
	_show_entry_detail(entries[idx])
	if _row_buttons[idx].is_inside_tree():
		_row_buttons[idx].grab_focus()


func _show_entry_detail(entry: Dictionary) -> void:
	_detail_icon.texture = _entry_icon(entry)
	var iid := str(entry.get("item_id", ""))
	if iid.is_empty():
		var c := int(entry.get("coins", 0))
		var s := int(entry.get("shards", 0))
		var title := "%d Coins" % c if c > 0 else "%d Withershards" % s
		var desc := "Loose hammered coinage recovered from the fallen." if c > 0 else "Crystallized Withershard essence absorbed into your vessel."
		_detail_label.text = "[color=#c7b896][b]%s[/b][/color]\n%s" % [title, desc]
		return

	var def: Dictionary = _inventory.get_item_def(iid) if _inventory != null else InventorySystem.ITEM_DB.get(iid, {})
	var nm := str(def.get("name", entry.get("name", iid.capitalize())))
	var amt := int(entry.get("amount", 1))
	var val := int(def.get("value", 0))
	var qty_txt := " ×%d" % amt if amt > 1 else ""
	var val_txt := "   ·   Value: %d Coins" % val if val > 0 else ""
	var desc := str(def.get("desc", "Recovered from a slain foe."))
	_detail_label.text = "[color=#c7b896][b]%s%s[/b][/color][color=#999286]   (%s%s)[/color]\n%s" % [
		nm, qty_txt, _entry_tag(entry), val_txt, desc
	]


func _wire_focus() -> void:
	_take_all_btn.focus_neighbor_right = _close_btn.get_path()
	_close_btn.focus_neighbor_left = _take_all_btn.get_path()
	if not _row_buttons.is_empty():
		var last_btn := _row_buttons[_row_buttons.size() - 1]
		_take_all_btn.focus_neighbor_top = last_btn.get_path()
		_close_btn.focus_neighbor_top = last_btn.get_path()
		_take_all_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		_close_btn.focus_neighbor_bottom = _row_buttons[0].get_path()
		for i in range(_row_buttons.size()):
			var b := _row_buttons[i]
			b.focus_neighbor_top = _take_all_btn.get_path() if i == 0 else _row_buttons[i - 1].get_path()
			b.focus_neighbor_bottom = _take_all_btn.get_path() if i == _row_buttons.size() - 1 else _row_buttons[i + 1].get_path()
			b.focus_neighbor_right = _take_all_btn.get_path()
			b.focus_neighbor_left = _close_btn.get_path()


func _take_single_item(index: int) -> void:
	if _corpse == null or not is_instance_valid(_corpse):
		close_menu()
		return
	_corpse.call("take_entry", index, _actor)
	if not is_instance_valid(_corpse) or bool(_corpse.call("is_empty")):
		close_menu()
	else:
		_refresh_list(index)


func _on_take_all_pressed() -> void:
	if _corpse != null and is_instance_valid(_corpse):
		_corpse.call("take_all", _actor)
	close_menu()


func take_item_at(index: int) -> void:
	_take_single_item(index)


func take_all_items() -> void:
	_on_take_all_pressed()


func get_listed_item_count() -> int:
	return _row_buttons.size()


func _physics_process(_delta: float) -> void:
	if is_open and _open_guard_ticks > 0:
		_open_guard_ticks -= 1
	if is_open and (_corpse == null or not is_instance_valid(_corpse) or bool(_corpse.call("is_empty"))):
		close_menu()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_R:
			_on_take_all_pressed()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_X:
			_on_take_all_pressed()
			get_viewport().set_input_as_handled()
			return
		if jb == JOY_BUTTON_B:
			close_menu()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_menu()
		get_viewport().set_input_as_handled()
