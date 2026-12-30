extends SceneTree
# Headless multi-resolution UI layout, overlap, mouse_filter & gamepad focus check
# implementing Pattern 4 from awesome-gamedev-agent-skills (godot-ui-control & game-ui-ux).
#
# Run:
#   godot --headless --path . --script res://tests/test_ui_layout.gd

const SIZES := [
	Vector2i(1280, 720),  # 16:9 base
	Vector2i(1706, 720),  # 21:9 ultrawide (canvas_items + expand)
	Vector2i(1280, 960),  # 4:3 tall
]

var _failed: int = 0


func _initialize() -> void:
	_run_tests.call_deferred()


func _run_tests() -> void:
	await _test_player_hud_layout()
	await _test_inventory_ui_layout_and_focus()
	await _test_dialogue_ui_layout_and_focus()
	await _test_interact_prompt_layout()
	await _test_death_overlay_layout()
	await _test_soul_shrine_ui_layout_and_focus()
	await _test_blacksmith_ui_layout_and_focus()
	await _test_shop_ui_layout_and_focus()
	await _test_loot_popup_ui_layout_and_focus()
	await _test_pause_menu_ui_layout_and_focus()
	await _test_gamepad_a_accept_on_all_ui_screens()
	await _test_debug_console_layout()
	await _test_modular_prefabs_load()

	print("UI Layout & Focus Test Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _check_all_visible_inside_screen(vp: SubViewport, root_ctrl: Control, label: String, sz: Vector2i) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(sz))
	for node in root_ctrl.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree():
			continue
		if _is_inside_scroll(c):
			continue
		var r := c.get_global_rect()
		if r.size.x <= 0.5 or r.size.y <= 0.5:
			continue
		# Allow 1px subpixel tolerance
		var expanded := screen.grow(1.5)
		if not expanded.encloses(r):
			_fail("%s off-screen at %s: %s -> %s" % [label, sz, root_ctrl.get_path_to(c), r])


func _is_inside_scroll(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _test_player_hud_layout() -> void:
	var packed := load("res://scenes/ui/player_hud.tscn") as PackedScene
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var hud := packed.instantiate()
		vp.add_child(hud)
		await process_frame
		await process_frame

		var hud_root: Control = hud.get_node("Root")
		if hud_root.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			_fail("PlayerHUD Root must use MOUSE_FILTER_IGNORE")
		_check_all_visible_inside_screen(vp, hud_root, "PlayerHUD", sz)

		# Verify 4 corners + Active Objective Whisper + Bottom-Center Boss Bar NEVER overlap each other at any resolution!
		hud.set_tracked_objective("Trial of the Proving Grounds", "Defeat hostile foes: 1/3", true)
		hud.show_boss_bar("SHARD GOLEM", "COLOSSUS OF WITHERED STONE", 1000.0, 1000.0)
		await process_frame
		_check_all_visible_inside_screen(vp, hud_root, "PlayerHUD+BossBar+Quest", sz)

		var tl: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/TopLeft").get_global_rect()
		var tr: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/TopRight/VBox").get_global_rect()
		var bl: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BottomLeft/QuickStack").get_global_rect()
		var br: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BottomRight/CurrencyStack").get_global_rect()
		var boss_r: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel").get_global_rect()
		var rects := {"TopLeft": tl, "TopRight": tr, "BottomLeft": bl, "BottomRight": br, "BossBar": boss_r}
		var keys := rects.keys()
		for i in range(keys.size()):
			for j in range(i + 1, keys.size()):
				var a: Rect2 = rects[keys[i]]
				var b: Rect2 = rects[keys[j]]
				if a.intersects(b):
					_fail("PlayerHUD %s overlaps %s at %s (%s vs %s)" % [keys[i], keys[j], sz, a, b])

		vp.queue_free()
		await process_frame
	print("OK: PlayerHUD 4-corner layout & zero-overlap verified across 16:9, 21:9, 4:3")


func _test_inventory_ui_layout_and_focus() -> void:
	var packed := load("res://scenes/ui/inventory_ui.tscn") as PackedScene
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var inv := InventorySystem.new()
		vp.add_child(inv)
		inv.add_gear("greymore_helm", true)
		inv.add_gear("greymore_plate", true)
		inv.add_gear("iron_greaves", true)
		inv.add_gear("greymore_sabatons", true)
		inv.add_gear("wyrm_fang_talisman", true)
		var fac := FactionSystem.new()
		vp.add_child(fac)
		var qst := QuestSystem.new()
		vp.add_child(qst)
		qst.bind_context(null, fac)
		var ui := packed.instantiate()
		vp.add_child(ui)
		await process_frame

		ui.open_menu(inv, false, true, qst, fac, "inventory")
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "InventoryUI(inventory)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("InventoryUI has NULL focus owner on open at %s (gamepad stranded!)" % [sz])

		# Verify all 7 categories (All, Weapon, Armory, Magic, Consumables, Materials, Key Items)
		for cat_id in InventorySystem.INVENTORY_CATEGORIES:
			ui._switch_category(cat_id)
			await process_frame
			_check_all_visible_inside_screen(vp, ui.get_node("Root"), "InventoryUI(cat:%s)" % cat_id, sz)
			if vp.gui_get_focus_owner() == null:
				_fail("InventoryUI lost focus on category '%s' at %s" % [cat_id, sz])

		# Verify live 3D PlayerModelPreview renders armor (head, chest, legs, feet) + weapon!
		var preview: PlayerModelPreview = ui.call("get_model_preview")
		if preview == null or preview.get_preview_armor_mesh_count() < 8 or not preview.has_preview_weapon():
			_fail("InventoryUI 3D PlayerModelPreview must render equipped armor meshes and weapon at %s" % [sz])

		# Verify every item in ITEM_DB exposes both positive Shard Value and Coin Value
		for iid in InventorySystem.ITEM_DB.keys():
			if inv.get_item_value(iid) <= 0 or inv.get_item_shard_value(iid) <= 0:
				_fail("Item '%s' must have positive Coin Value and Shard Value" % iid)

		# Switch to Map page (L2) and verify layout + Left Stick Pan + Right Stick Zoom!
		ui._switch_page("map")
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "InventoryUI(map)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("InventoryUI lost focus on Map page at %s" % [sz])
		var map_w: WorldMapWidget = ui.call("get_world_map_widget")
		var pan0 := map_w.pan_norm
		var zoom0 := map_w.zoom
		map_w.apply_pan_input(Vector2(0.85, -0.60), 0.25)
		map_w.apply_zoom_input(-0.85, 0.25) # Right Stick Up -> Zoom In
		if map_w.pan_norm.distance_to(pan0) < 0.005:
			_fail("WorldMapWidget Left-Stick pan failed to move map pan_norm at %s" % [sz])
		if map_w.zoom <= zoom0 + 0.05:
			_fail("WorldMapWidget Right-Stick up failed to zoom in at %s (%.2f -> %.2f)" % [sz, zoom0, map_w.zoom])

		# Switch to Journal page (R2) and verify Main Quest / Side Quest / Completed + Mission Detail
		ui._switch_page("journal")
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "InventoryUI(journal)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("InventoryUI lost focus after switching to Journal page at %s" % [sz])

		# Verify legacy _switch_tab("world") still maps cleanly into Consumables without breaking callers
		ui._switch_tab("world")
		await process_frame
		if str(ui.call("get_active_page")) != "inventory" or str(ui.call("get_active_category")) != "consumables":
			_fail("Legacy _switch_tab('world') must route to Inventory -> Consumables")

		vp.queue_free()
		await process_frame

	# Verify real-world Player 3D PSX armor rendering (head, chest, legs, feet) & inventory-only Talisman rule!
	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	var p_inst := player_scene.instantiate()
	root.add_child(p_inst)
	await process_frame
	var p_inv: InventorySystem = p_inst.get("inventory")
	p_inv.add_gear("weathered_hood", true)
	p_inv.add_gear("greymore_plate", true)
	p_inv.add_gear("iron_greaves", true)
	p_inv.add_gear("greymore_sabatons", true)
	p_inv.add_gear("wyrm_fang_talisman", true)
	await process_frame
	for slot_name in ["head", "chest", "legs", "feet"]:
		if int(p_inst.call("get_active_armor_mesh_count", slot_name)) <= 0:
			_fail("Real-world Player must render 3D PSX armor meshes for equipped '%s' slot" % slot_name)
	if not str(p_inst.call("get_belt_relic_visual_id")).is_empty():
		_fail("Equipped Talisman must remain inventory-only with NO physical 3D belt visualization on Player")
	p_inv.unequip_slot("chest")
	await process_frame
	if int(p_inst.call("get_active_armor_mesh_count", "chest")) != 0:
		_fail("Unequipping Chestpiece must immediately remove chest 3D armor meshes from Player")
	p_inst.queue_free()
	await process_frame
	print("OK: Unified Map / Inventory / Journal layout, 3D armor visuals, Shard/Coin values & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_dialogue_ui_layout_and_focus() -> void:
	var packed := load("res://scenes/ui/dialogue_ui.tscn") as PackedScene
	var sample_tree := {
		"start": {
			"text": "You woke near the Soul Shrine again.",
			"choices": [
				{"text": "What is this place?", "next": "place"},
				{"text": "Farewell.", "next": ""},
			]
		},
		"place": {
			"text": "Hearthshore proving grounds.",
			"choices": [{"text": "Leave.", "next": ""}]
		}
	}
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var ui := packed.instantiate()
		vp.add_child(ui)
		await process_frame

		ui.open_dialogue("Claude", sample_tree, true)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "DialogueUI", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("DialogueUI has NULL focus owner on open at %s (gamepad stranded!)" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: DialogueUI layout & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_interact_prompt_layout() -> void:
	var packed := load("res://scenes/ui/interact_prompt_ui.tscn") as PackedScene
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var ui := packed.instantiate()
		vp.add_child(ui)
		await process_frame
		ui.show_prompt("Kindle Soul Shrine", false)
		await process_frame
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "InteractPromptUI", sz)
		vp.queue_free()
		await process_frame
	print("OK: InteractPromptUI layout verified across 16:9, 21:9, 4:3")


func _test_death_overlay_layout() -> void:
	var packed := load("res://scenes/ui/death_overlay_ui.tscn") as PackedScene
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var ui := packed.instantiate()
		vp.add_child(ui)
		await process_frame
		ui.start_death_sequence()
		await process_frame
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "DeathOverlayUI", sz)
		vp.queue_free()
		await process_frame
	print("OK: DeathOverlayUI layout verified across 16:9, 21:9, 4:3")


func _test_soul_shrine_ui_layout_and_focus() -> void:
	var shrine_script := load("res://scripts/ui/soul_shrine_ui.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var inv := InventorySystem.new()
		vp.add_child(inv)
		var ui: CanvasLayer = shrine_script.new()
		vp.add_child(ui)
		await process_frame

		ui.open_menu(inv, true)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "SoulShrineUI(hub)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("SoulShrineUI has NULL focus owner on Hub open at %s" % [sz])

		ui._switch_tab("level")
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "SoulShrineUI(level)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("SoulShrineUI lost focus on Level Up tab at %s" % [sz])

		ui._switch_tab("path")
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "SoulShrineUI(path)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("SoulShrineUI lost focus on Path tab at %s" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: SoulShrineUI (Hub, Level-Up & Path) layout & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_blacksmith_ui_layout_and_focus() -> void:
	var smith_script := load("res://scripts/ui/blacksmith_ui.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var inv := InventorySystem.new()
		vp.add_child(inv)
		var ui: CanvasLayer = smith_script.new()
		vp.add_child(ui)
		await process_frame

		ui.open_menu(inv, true)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "BlacksmithUI", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("BlacksmithUI has NULL focus owner on open at %s" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: BlacksmithUI layout & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_shop_ui_layout_and_focus() -> void:
	var shop_script := load("res://scripts/ui/shop_ui.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var inv := InventorySystem.new()
		vp.add_child(inv)
		var ui: CanvasLayer = shop_script.new()
		vp.add_child(ui)
		await process_frame

		ui.open_menu(inv, true)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "ShopUI(buy)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("ShopUI has NULL focus owner on BUY tab at %s" % [sz])

		ui._switch_tab("sell")
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "ShopUI(sell)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("ShopUI lost focus on SELL tab at %s" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: ShopUI (Buy & Sell) layout & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_loot_popup_ui_layout_and_focus() -> void:
	var loot_ui_script := load("res://scripts/ui/loot_popup_ui.gd")
	var loot_drop_script := load("res://scripts/world/loot_drop.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var inv := InventorySystem.new()
		vp.add_child(inv)
		var corpse := Node3D.new()
		corpse.set_script(loot_drop_script)
		vp.add_child(corpse)
		var sample_entries: Array[Dictionary] = [
			{"item_id": "hound_meat", "name": "Hound Meat", "amount": 3, "coins": 0, "shards": 0, "color": Color(0.76, 0.30, 0.24), "auto_equip": false},
			{"item_id": "wither_leather", "name": "Withered Leather", "amount": 2, "coins": 0, "shards": 0, "color": Color(0.56, 0.40, 0.24), "auto_equip": false},
			{"item_id": "wither_essence", "name": "Wither Essence", "amount": 1, "coins": 0, "shards": 0, "color": Color(0.42, 0.96, 0.72), "auto_equip": false},
			{"item_id": "", "name": "Coins", "amount": 1, "coins": 42, "shards": 0, "color": Color(0.98, 0.84, 0.34), "auto_equip": false},
		]
		corpse.call("setup_corpse_loot", "Wither Hound", sample_entries, null, "wither_hound", 3.2)

		var ui: CanvasLayer = loot_ui_script.new()
		vp.add_child(ui)
		await process_frame

		ui.call("open_loot", corpse, null, inv, true)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "LootPopupUI", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("LootPopupUI has NULL focus owner on open at %s (gamepad stranded!)" % [sz])
		if int(ui.call("get_listed_item_count")) != 4:
			_fail("LootPopupUI expected 4 listed items at %s (got %d)" % [sz, int(ui.call("get_listed_item_count"))])

		ui.call("take_item_at", 0)
		await process_frame
		if vp.gui_get_focus_owner() == null:
			_fail("LootPopupUI lost focus after taking 1 item at %s" % [sz])

		ui.call("take_all_items")
		await process_frame
		if bool(ui.get("is_open")):
			_fail("LootPopupUI should auto-close after Take All at %s" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: LootPopupUI layout, single-take, take-all & gamepad focus verified across 16:9, 21:9, 4:3")


func _test_pause_menu_ui_layout_and_focus() -> void:
	var pause_script := load("res://scripts/ui/pause_menu_ui.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var ui: CanvasLayer = pause_script.new()
		vp.add_child(ui)
		await process_frame

		ui.open_menu(null, true, "main")
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "PauseMenuUI(main)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("PauseMenuUI has NULL focus owner on MAIN view at %s" % [sz])

		ui._view = "settings"
		ui._rebuild_view(0)
		await process_frame
		_check_all_visible_inside_screen(vp, ui.get_node("Root"), "PauseMenuUI(settings)", sz)
		if vp.gui_get_focus_owner() == null:
			_fail("PauseMenuUI lost focus on SETTINGS view at %s" % [sz])
		var found_fog_btn := false
		for b_v in ui.get("_buttons"):
			if b_v is Button and (b_v as Button).text.begins_with("Fog & Render:"):
				found_fog_btn = true
				break
		if not found_fog_btn:
			_fail("PauseMenuUI Settings must include 'Fog & Render:' graphics preset button at %s" % [sz])

		# Verify reopen after UIScreenStack pop restores focus/mouse interactivity and Settings click updates in place!
		var stack := UIScreenStack.new()
		vp.add_child(stack)
		stack.push_screen("pause_menu", ui.get("root_control"), ui.call("get_default_focus_control"))
		ui.close_menu(false)
		stack.pop_screen("pause_menu")
		await process_frame
		ui.open_menu(null, false, "main")
		stack.push_screen("pause_menu", ui.get("root_control"), ui.call("get_default_focus_control"))
		await process_frame
		var rc: Control = ui.get("root_control")
		if rc.mouse_behavior_recursive != Control.MOUSE_BEHAVIOR_INHERITED or rc.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_INHERITED:
			_fail("PauseMenuUI reopen must restore mouse & focus behavior to INHERITED at %s" % [sz])
		# Click Settings -> click Fog & Render twice in place (button node identity preserved, label changes!)
		var main_btns: Array = ui.get("_buttons")
		var settings_btn: Button = null
		for mb in main_btns:
			if mb is Button and (mb as Button).text == "Settings":
				settings_btn = mb as Button
				break
		if settings_btn == null:
			_fail("PauseMenuUI missing Settings button at %s" % [sz])
		else:
			settings_btn.pressed.emit()
		await process_frame
		var sbtns: Array = ui.get("_buttons")
		var fog_btn: Button = sbtns[2] as Button
		var fog_before := fog_btn.text
		fog_btn.pressed.emit()
		await process_frame
		if not is_instance_valid(fog_btn) or fog_btn.text == fog_before:
			_fail("PauseMenuUI Fog & Render button must update label in place without freeing on click at %s" % [sz])

		vp.queue_free()
		await process_frame
	print("OK: PauseMenuUI (Main & Settings) layout, reopen interactivity & in-place clicks verified across 16:9, 21:9, 4:3")


func _tap_joy_a(vp: Viewport) -> void:
	var ev_d := InputEventJoypadButton.new()
	ev_d.button_index = JOY_BUTTON_A
	ev_d.pressed = true
	vp.push_input(ev_d)
	var ev_u := InputEventJoypadButton.new()
	ev_u.button_index = JOY_BUTTON_A
	ev_u.pressed = false
	vp.push_input(ev_u)


func _test_gamepad_a_accept_on_all_ui_screens() -> void:
	# 1. Verify InputMap ui_accept includes JOY_BUTTON_A (Bottom Action / Xbox A / PS Cross)
	var has_joy_a := false
	for ev in InputMap.action_get_events("ui_accept"):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			has_joy_a = true
			break
	if not has_joy_a:
		_fail("InputMap action 'ui_accept' MUST include JOY_BUTTON_A so Gamepad A works across all UI screens")

	# 2. PauseMenuUI: Gamepad A enters Settings & cycles Fog preset, Keyboard A/D adjusts settings
	var pause_ui: CanvasLayer = load("res://scripts/ui/pause_menu_ui.gd").new()
	root.add_child(pause_ui)
	await process_frame
	pause_ui.open_menu(null, true, "main")
	pause_ui.set("_open_guard_ticks", 0)
	await process_frame
	var main_btns: Array = pause_ui.get("_buttons")
	for mb in main_btns:
		if mb is Button and (mb as Button).text == "Settings":
			(mb as Button).grab_focus()
			break
	await process_frame
	_tap_joy_a(root)
	await process_frame
	if str(pause_ui.get("_view")) != "settings":
		_fail("PauseMenuUI: Pressing Gamepad A on 'Settings' must open Settings view (got '%s')" % str(pause_ui.get("_view")))
	var sbtns: Array = pause_ui.get("_buttons")
	var fog_btn: Button = sbtns[2] as Button
	fog_btn.grab_focus()
	await process_frame
	var fog_before := fog_btn.text
	_tap_joy_a(root)
	await process_frame
	if fog_btn.text == fog_before:
		_fail("PauseMenuUI Settings: Pressing Gamepad A on 'Fog & Render' must cycle preset")
	var fog_after_a := fog_btn.text
	var key_a := InputEventKey.new()
	key_a.keycode = KEY_A
	key_a.pressed = true
	root.push_input(key_a)
	await process_frame
	if fog_btn.text == fog_after_a:
		_fail("PauseMenuUI Settings: Pressing Keyboard A on focused setting must step left")
	pause_ui.queue_free()
	await process_frame

	# 3. InventoryUI: Gamepad A equips/unequips focused gear item
	var inv := InventorySystem.new()
	root.add_child(inv)
	var inv_ui := (load("res://scenes/ui/inventory_ui.tscn") as PackedScene).instantiate()
	root.add_child(inv_ui)
	await process_frame
	inv_ui.open_menu(inv, false, true, null, null, "gear")
	inv_ui.set("_open_guard_ticks", 0)
	await process_frame
	var eq_before := str(inv.equipped.get("main_hand", ""))
	if inv.gear_items.is_empty():
		inv.add_item("rusted_broadsword", 1)
		inv_ui._refresh_all("items", 0)
		await process_frame
	var ibtns: Array = inv_ui.get("_item_buttons")
	if not ibtns.is_empty():
		(ibtns[0] as Button).grab_focus()
		await process_frame
		var snap_eq := inv.equipped.duplicate()
		_tap_joy_a(root)
		await process_frame
		if inv.equipped == snap_eq:
			_fail("InventoryUI: Pressing Gamepad A on focused gear button must toggle equip state (before=%s)" % eq_before)
	inv_ui.queue_free()
	await process_frame

	# 4. SoulShrineUI: Gamepad A enters Level Up sub-view from Hub
	var shrine_ui: CanvasLayer = load("res://scripts/ui/soul_shrine_ui.gd").new()
	root.add_child(shrine_ui)
	await process_frame
	shrine_ui.open_menu(inv, true, "hub")
	shrine_ui.set("_open_guard_ticks", 0)
	await process_frame
	_tap_joy_a(root)
	await process_frame
	if str(shrine_ui.call("get_view_mode")) != "level":
		_fail("SoulShrineUI: Pressing Gamepad A on 'Level Up' must open level view (got '%s')" % str(shrine_ui.call("get_view_mode")))
	shrine_ui.queue_free()
	await process_frame

	# 5. DialogueUI: Gamepad A finishes speech reveal then confirms choice
	var dlg_ui := (load("res://scenes/ui/dialogue_ui.tscn") as PackedScene).instantiate()
	root.add_child(dlg_ui)
	await process_frame
	var sample_tree := {
		"start": {"text": "Hello traveler.", "choices": [{"text": "Tell me more.", "next": "more"}]},
		"more": {"text": "The storm awaits.", "choices": [{"text": "Leave.", "next": ""}]},
	}
	dlg_ui.open_dialogue("Keeper", sample_tree, true)
	dlg_ui.set("_open_guard_ticks", 0)
	await process_frame
	_tap_joy_a(root) # finishes reveal
	await process_frame
	_tap_joy_a(root) # confirms choice -> "more"
	await process_frame
	if str(dlg_ui.call("get_current_node_id")) != "more":
		_fail("DialogueUI: Pressing Gamepad A must advance dialogue choice (got '%s')" % str(dlg_ui.call("get_current_node_id")))
	dlg_ui.queue_free()
	await process_frame

	# 6. ShopUI: Gamepad A buys focused item
	inv.coins = 5000
	var shop_ui: CanvasLayer = load("res://scripts/ui/shop_ui.gd").new()
	root.add_child(shop_ui)
	await process_frame
	shop_ui.open_menu(inv, true)
	shop_ui.set("_open_guard_ticks", 0)
	await process_frame
	var coins_before := inv.coins
	_tap_joy_a(root)
	await process_frame
	if inv.coins >= coins_before:
		_fail("ShopUI: Pressing Gamepad A on focused buyable ware must purchase item (coins %d -> %d)" % [coins_before, inv.coins])
	shop_ui.queue_free()
	await process_frame

	# 7. BlacksmithUI: Gamepad A reinforces focused weapon
	var smith_ui: CanvasLayer = load("res://scripts/ui/blacksmith_ui.gd").new()
	root.add_child(smith_ui)
	await process_frame
	var owned_w := inv.get_owned_weapons()
	if owned_w.is_empty():
		inv.add_item("rusted_broadsword", 1)
		owned_w = inv.get_owned_weapons()
	var w0 := owned_w[0]
	var lvl_before := inv.get_weapon_upgrade_level(w0)
	smith_ui.open_menu(inv, true)
	smith_ui.set("_open_guard_ticks", 0)
	await process_frame
	_tap_joy_a(root)
	await process_frame
	if inv.get_weapon_upgrade_level(w0) <= lvl_before:
		_fail("BlacksmithUI: Pressing Gamepad A on focused weapon must reinforce it")
	smith_ui.queue_free()
	await process_frame

	# 8. LootPopupUI: Gamepad A takes focused loot entry
	var corpse := Node3D.new()
	corpse.set_script(load("res://scripts/world/loot_drop.gd"))
	root.add_child(corpse)
	var entries: Array[Dictionary] = [
		{"item_id": "hound_meat", "name": "Hound Meat", "amount": 2, "coins": 0, "shards": 0, "color": Color.WHITE, "auto_equip": false},
		{"item_id": "", "name": "Coins", "amount": 1, "coins": 25, "shards": 0, "color": Color.GOLD, "auto_equip": false},
	]
	corpse.call("setup_corpse_loot", "Wither Hound", entries, null, "wither_hound", 3.2)
	var loot_ui: CanvasLayer = load("res://scripts/ui/loot_popup_ui.gd").new()
	root.add_child(loot_ui)
	await process_frame
	loot_ui.call("open_loot", corpse, null, inv, true)
	loot_ui.set("_open_guard_ticks", 0)
	await process_frame
	_tap_joy_a(root)
	await process_frame
	if int(loot_ui.call("get_listed_item_count")) != 1:
		_fail("LootPopupUI: Pressing Gamepad A must take focused loot item (remaining=%d)" % int(loot_ui.call("get_listed_item_count")))
	loot_ui.queue_free()
	corpse.queue_free()
	inv.queue_free()
	await process_frame

	print("OK: Gamepad A (JOY_BUTTON_A -> ui_accept) verified functional on all 7 modal UI screens!")


func _test_debug_console_layout() -> void:
	var hud_packed := load("res://scenes/ui/player_hud.tscn") as PackedScene
	var console_script := load("res://scripts/debug/debug_console.gd")
	for sz_v in SIZES:
		var sz: Vector2i = sz_v
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var hud := hud_packed.instantiate()
		vp.add_child(hud)
		var dbg: CanvasLayer = console_script.new()
		vp.add_child(dbg)
		await process_frame

		dbg.set_debug_mode(true)
		hud.set_tracked_objective("Trial of the Proving Grounds", "Defeat hostile foes: 1/3", true)
		hud.show_boss_bar("SHARD GOLEM", "COLOSSUS OF WITHERED STONE", 1000.0, 1000.0)
		await process_frame
		await process_frame

		_check_all_visible_inside_screen(vp, dbg.get_node("Root"), "DebugConsole", sz)

		var tel_r: Rect2 = dbg.get_node("Root/TelemetryPanel").get_global_rect()
		var con_r: Rect2 = dbg.get_node("Root/ConsolePanel").get_global_rect()
		var tl: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/TopLeft").get_global_rect()
		var tr: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/TopRight/VBox").get_global_rect()
		var bl: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BottomLeft/QuickStack").get_global_rect()
		var br: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BottomRight/CurrencyStack").get_global_rect()
		var boss_r: Rect2 = hud.get_node("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel").get_global_rect()

		if tel_r.intersects(con_r):
			_fail("DebugConsole TelemetryPanel overlaps ConsolePanel at %s (%s vs %s)" % [sz, tel_r, con_r])
		for pair in [
			["TopLeft", tl], ["TopRight", tr], ["BottomLeft", bl], ["BottomRight", br], ["BossBar", boss_r]
		]:
			var nm: String = pair[0]
			var hr: Rect2 = pair[1]
			if tel_r.intersects(hr):
				_fail("DebugConsole TelemetryPanel overlaps PlayerHUD %s at %s (%s vs %s)" % [nm, sz, tel_r, hr])
			if con_r.intersects(hr):
				_fail("DebugConsole ConsolePanel overlaps PlayerHUD %s at %s (%s vs %s)" % [nm, sz, con_r, hr])

		dbg.set_debug_mode(false)
		vp.queue_free()
		await process_frame
	print("OK: DebugConsole layout & zero-overlap with PlayerHUD verified across 16:9, 21:9, 4:3")


func _test_modular_prefabs_load() -> void:
	var prefabs := [
		"res://scenes/modular/architecture/modular_block.tscn",
		"res://scenes/modular/architecture/modular_wall.tscn",
		"res://scenes/modular/architecture/modular_ramp.tscn",
		"res://scenes/modular/architecture/modular_stairs.tscn",
		"res://scenes/modular/architecture/modular_crouch_tunnel.tscn",
		"res://scenes/modular/atmosphere/psx_light_shaft.tscn",
		"res://scenes/modular/atmosphere/psx_mist_card.tscn",
		"res://scenes/modular/nature/psx_grass_patch.tscn",
		"res://scenes/modular/doors/door_hinged_wooden.tscn",
		"res://scenes/modular/doors/door_sliding_gate.tscn",
		"res://scenes/modular/doors/lever_switch.tscn",
		"res://scenes/modular/interactables/treasure_chest.tscn",
		"res://scenes/modular/interactables/item_pickup_pedestal.tscn",
		"res://scenes/modular/interactables/weapon_dragonslayer_pickup.tscn",
		"res://scenes/modular/interactables/weapon_broadsword_pickup.tscn",
		"res://scenes/entities/enemies/enemy_skeleton.tscn",
		"res://scenes/entities/enemies/enemy_arcane_acolyte.tscn",
		"res://scenes/entities/enemies/enemy_shield_knight.tscn",
		"res://scenes/entities/enemies/enemy_wither_hound.tscn",
		"res://scenes/entities/enemies/enemy_wraith.tscn",
		"res://scenes/entities/enemies/enemy_training_dummy.tscn",
		"res://scenes/entities/bosses/boss_shard_golem.tscn",
		"res://scenes/entities/npcs/npc_story.tscn",
		"res://scenes/entities/npcs/npc_ambient.tscn",
		"res://scenes/entities/npcs/npc_blacksmith.tscn",
		"res://scenes/entities/npcs/npc_merchant.tscn",
		"res://scenes/props/timber_cottage.tscn",
		"res://scenes/props/soul_shrine.tscn",
		"res://scenes/props/bench.tscn",
		"res://scenes/props/lamp_post.tscn",
	]
	for p in prefabs:
		var packed := load(p) as PackedScene
		if packed == null:
			_fail("Modular prefab failed to load: " + p)
			continue
		var inst := packed.instantiate()
		if inst == null:
			_fail("Modular prefab failed to instantiate: " + p)
		else:
			if (p.begins_with("res://scenes/modular/") or p.begins_with("res://scenes/entities/")) and inst.get_script() == null:
				_fail("Prefab script failed to load: " + p)
			if p.ends_with("modular_stairs.tscn"):
				root.add_child(inst)
				await process_frame
				var sb := inst.find_child("SlopedStairBody", true, false) as StaticBody3D
				if sb == null:
					_fail("ModularStairs must generate a single smooth SlopedStairBody (never literal step boxes!)")
				root.remove_child(inst)
			inst.free()
	print("OK: All %d modular level/prop prefabs loaded & instantiated cleanly!" % prefabs.size())
