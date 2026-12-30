extends CanvasLayer

# Unified 3-Page Menu Hub for ETERNAFALL:
#   Page 0: Map       (Full-canvas interactive 2D top-down map; LS Pan, RS Zoom)
#   Page 1: Inventory (Left: 3D Player Model paperdoll + Headgear/Chest/Legs/Footwear/Talisman/Spell/Armament/Path + Stats;
#                      Right: L1/R1 7-category bar + 8x5 square icon grid + Hovered Item Detail w/ Shard Value & Coin Value)
#   Page 2: Journal   (Left-edge scrollable Main Quest / Side Quest / Completed list + Right Mission Detail panel)
#
# Page Switching: L2 / R2 (Gamepad triggers), Q / E (Keyboard), or clicking top adjacent page tabs.
# Category Switching (Inventory): L1 / R1 (Gamepad bumpers) or clicking category tabs.

signal inventory_closed
signal consumable_used(item_id: String)

const WorldMapWidgetScript := preload("res://scripts/ui/world_map_widget.gd")
const PlayerModelPreviewScript := preload("res://scripts/ui/player_model_preview.gd")

const PAGE_ORDER := ["map", "inventory", "journal"]
const PAGE_TITLES := {
	"map": "MAP",
	"inventory": "INVENTORY",
	"journal": "JOURNAL",
}
const GRID_COLUMNS: int = 8
const MIN_GRID_SLOTS: int = 40 # 8 x 5 visible grid layout matching wireframe

var root_control: Control = null

# Top L2 / R2 Page Navigation Bar
var _l2_badge_panel: PanelContainer = null
var _l2_badge_lbl: Label = null
var _prev_page_btn: Button = null
var _active_page_lbl: Label = null
var _next_page_btn: Button = null
var _r2_badge_panel: PanelContainer = null
var _r2_badge_lbl: Label = null

# Page Containers
var _map_page: Control = null
var _inv_page: Control = null
var _journal_page: Control = null
var _hint_label: Label = null

# Map Page
var _world_map: WorldMapWidget = null

# Inventory Page — Left Paperdoll & Stats
var _model_preview: PlayerModelPreview = null
var _paperdoll_slots: Dictionary = {} # slot_key -> { "btn": Button, "icon": TextureRect, "sub": Label }
var _path_badge_panel: PanelContainer = null
var _path_icon: TextureRect = null
var _path_caption: Label = null
var _wallet_shards_lbl: Label = null
var _wallet_coins_lbl: Label = null
var _stats_grid: GridContainer = null

# Inventory Page — Right Category Bar, 8x5 Grid & Hovered Item Detail
var _l1_badge_panel: PanelContainer = null
var _l1_badge_lbl: Label = null
var _r1_badge_panel: PanelContainer = null
var _r1_badge_lbl: Label = null
var _cat_buttons: Dictionary = {} # cat_id -> Button
var _grid_scroll: ScrollContainer = null
var _item_grid: GridContainer = null
var _detail_panel: PanelContainer = null
var _detail_sprite_icon: TextureRect = null
var _detail_sprite_tag: Label = null
var _detail_name_lbl: Label = null
var _detail_shard_lbl: Label = null
var _detail_coin_lbl: Label = null
var _detail_info_lbl: RichTextLabel = null

# Journal Page — Left Scroll List & Right Mission Detail
var _journal_scroll: ScrollContainer = null
var _journal_list_vbox: VBoxContainer = null
var _mission_title_lbl: Label = null
var _mission_subtitle_lbl: Label = null
var _mission_body_rtl: RichTextLabel = null
var _mission_track_btn: Button = null

# Runtime State
var is_open: bool = false
var _inventory: InventorySystem = null
var _quests: QuestSystem = null
var _factions: FactionSystem = null
var _player_ref: Node3D = null
var _acuity_active: bool = false
var _using_gamepad: bool = false
var _active_page: String = "inventory" # "map" | "inventory" | "journal"
var _active_category: String = "all" # InventorySystem.INVENTORY_CATEGORIES
var _selected_entry: Dictionary = {} # { "kind": "item"|"spell"|"slot"|"path", "id": String }
var _selected_journal_kind: String = "" # "quest" | "faction" | "lore"
var _selected_journal_id: String = ""
var _open_guard_ticks: int = 0
var _l2_trigger_held: bool = false
var _r2_trigger_held: bool = false

# Exposed focusable button pools (kept compatible with tests & gamepad navigation)
var _equip_buttons: Array[Button] = []
var _item_buttons: Array[Button] = []
var _journal_buttons: Array[Button] = []

# Custom StyleBoxes aligned with ETERNAFALL HD battle-worn palette
var _sb_slot_norm: StyleBoxFlat = null
var _sb_slot_hover: StyleBoxFlat = null
var _sb_slot_focus: StyleBoxFlat = null
var _sb_slot_empty: StyleBoxFlat = null
var _sb_cat_idle: StyleBoxFlat = null
var _sb_cat_active: StyleBoxFlat = null
var _sb_detail_accent: StyleBoxFlat = null
var _sb_active_page: StyleBoxFlat = null
var _sb_side_page: StyleBoxFlat = null
var _sb_journal_hdr: StyleBoxFlat = null
var _sb_journal_card: StyleBoxFlat = null
var _sb_journal_card_focus: StyleBoxFlat = null


func _ready() -> void:
	layer = 16
	_init_styleboxes()
	_build_ui()
	if root_control:
		root_control.visible = false


func _init_styleboxes() -> void:
	var bg_recess := Color(0.070, 0.066, 0.061, 0.94)
	var bg_empty := Color(0.052, 0.049, 0.045, 0.72)
	var col_brass := Color(0.50, 0.45, 0.37, 0.85)
	var col_brass_dim := Color(0.32, 0.29, 0.24, 0.72)
	# Battle-worn arterial crimson-brass accent (matches wireframe focus cue without loud neon)
	var col_crimson_focus := Color(0.68, 0.25, 0.22, 0.98)

	_sb_slot_norm = _make_flat(bg_recess, col_brass_dim, 1, 4, 4)
	_sb_slot_hover = _make_flat(Color(0.115, 0.106, 0.094, 0.96), Color(0.76, 0.69, 0.56, 0.95), 2, 4, 4)
	_sb_slot_focus = _make_flat(Color(0.125, 0.096, 0.088, 0.98), col_crimson_focus, 2, 4, 4)
	_sb_slot_empty = _make_flat(bg_empty, Color(0.24, 0.22, 0.19, 0.46), 1, 4, 4)

	_sb_cat_idle = _make_flat(Color(0.090, 0.085, 0.078, 0.92), col_brass_dim, 1, 5, 5)
	_sb_cat_active = _make_flat(Color(0.165, 0.145, 0.122, 0.98), col_crimson_focus, 2, 5, 5)

	_sb_detail_accent = _make_flat(Color(0.068, 0.063, 0.058, 0.96), Color(0.62, 0.32, 0.28, 0.88), 2, 10, 8)

	_sb_active_page = _make_flat(Color(0.165, 0.152, 0.132, 0.98), Color(0.78, 0.72, 0.59, 0.96), 2, 24, 6)
	_sb_side_page = _make_flat(Color(0.092, 0.087, 0.080, 0.94), col_brass, 1, 14, 4)

	_sb_journal_hdr = _make_flat(Color(0.185, 0.172, 0.148, 0.96), Color(0.72, 0.66, 0.54, 0.92), 1, 12, 6)
	_sb_journal_card = _make_flat(Color(0.082, 0.077, 0.070, 0.94), col_brass_dim, 1, 12, 8)
	_sb_journal_card_focus = _make_flat(Color(0.140, 0.120, 0.102, 0.98), col_crimson_focus, 2, 12, 8)


func _make_flat(bg: Color, border: Color, bw: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _build_ui() -> void:
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	MedievalUIStyle.apply_hd_ui_filter(root_control)
	add_child(root_control)

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.028, 0.026, 0.024, 0.84)
	root_control.add_child(backdrop)

	var safe := MarginContainer.new()
	safe.name = "SafeMargin"
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 28)
	safe.add_theme_constant_override("margin_right", 28)
	safe.add_theme_constant_override("margin_top", 16)
	safe.add_theme_constant_override("margin_bottom", 14)
	root_control.add_child(safe)

	var win := PanelContainer.new()
	win.name = "WindowPanel"
	win.theme_type_variation = &"ModalWindow"
	win.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(win)

	var main_v := VBoxContainer.new()
	main_v.name = "MainVBox"
	main_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_theme_constant_override("separation", 8)
	win.add_child(main_v)

	# ------------------------------------------------------------------
	# 1. TOP PAGE CAROUSEL BAR: [L2] [Prev] | [ ACTIVE PAGE ] | [Next] [R2]
	# ------------------------------------------------------------------
	var nav_bar := HBoxContainer.new()
	nav_bar.name = "TopPageBar"
	nav_bar.custom_minimum_size = Vector2(0.0, 42.0)
	nav_bar.add_theme_constant_override("separation", 12)
	main_v.add_child(nav_bar)

	# Left Wing (right-aligned so [L2] [Prev] hugs the left edge of the centered title!)
	var left_wing := HBoxContainer.new()
	left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_wing.alignment = BoxContainer.ALIGNMENT_END
	left_wing.add_theme_constant_override("separation", 8)
	nav_bar.add_child(left_wing)

	_l2_badge_panel = PanelContainer.new()
	_l2_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_l2_badge_lbl = Label.new()
	_l2_badge_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_l2_badge_panel.add_child(_l2_badge_lbl)
	left_wing.add_child(_l2_badge_panel)

	_prev_page_btn = Button.new()
	_prev_page_btn.name = "PrevPageBtn"
	_prev_page_btn.custom_minimum_size = Vector2(104.0, 30.0)
	_prev_page_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prev_page_btn.focus_mode = Control.FOCUS_NONE
	_prev_page_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_prev_page_btn.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_prev_page_btn.add_theme_font_size_override("font_size", 13)
	_prev_page_btn.add_theme_stylebox_override("normal", _sb_side_page)
	_prev_page_btn.add_theme_stylebox_override("hover", _sb_slot_hover)
	_prev_page_btn.add_theme_stylebox_override("pressed", _sb_slot_focus)
	_prev_page_btn.pressed.connect(func(): _cycle_page(-1))
	left_wing.add_child(_prev_page_btn)

	# Center Active Page Title Plaque (always centered!)
	var active_plaque := PanelContainer.new()
	active_plaque.name = "ActivePagePlaque"
	active_plaque.custom_minimum_size = Vector2(260.0, 38.0)
	active_plaque.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	active_plaque.add_theme_stylebox_override("panel", _sb_active_page)
	nav_bar.add_child(active_plaque)

	_active_page_lbl = Label.new()
	_active_page_lbl.name = "ActivePageLabel"
	_active_page_lbl.text = "INVENTORY"
	_active_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_active_page_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_active_page_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font(true))
	_active_page_lbl.add_theme_font_size_override("font_size", 21)
	_active_page_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
	active_plaque.add_child(_active_page_lbl)

	# Right Wing (left-aligned so [Next] [R2] hugs the right edge of the centered title!)
	var right_wing := HBoxContainer.new()
	right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wing.alignment = BoxContainer.ALIGNMENT_BEGIN
	right_wing.add_theme_constant_override("separation", 8)
	nav_bar.add_child(right_wing)

	_next_page_btn = Button.new()
	_next_page_btn.name = "NextPageBtn"
	_next_page_btn.custom_minimum_size = Vector2(104.0, 30.0)
	_next_page_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next_page_btn.focus_mode = Control.FOCUS_NONE
	_next_page_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_next_page_btn.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_next_page_btn.add_theme_font_size_override("font_size", 13)
	_next_page_btn.add_theme_stylebox_override("normal", _sb_side_page)
	_next_page_btn.add_theme_stylebox_override("hover", _sb_slot_hover)
	_next_page_btn.add_theme_stylebox_override("pressed", _sb_slot_focus)
	_next_page_btn.pressed.connect(func(): _cycle_page(1))
	right_wing.add_child(_next_page_btn)

	_r2_badge_panel = PanelContainer.new()
	_r2_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_r2_badge_lbl = Label.new()
	_r2_badge_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_r2_badge_panel.add_child(_r2_badge_lbl)
	right_wing.add_child(_r2_badge_panel)

	main_v.add_child(MedievalUIStyle.make_filigree_divider(10.0))

	# ------------------------------------------------------------------
	# 2. PAGE BODY HOST (switches cleanly between Map, Inventory, Journal)
	# ------------------------------------------------------------------
	var body_host := Control.new()
	body_host.name = "PageHost"
	body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_child(body_host)

	_build_map_page(body_host)
	_build_inventory_page(body_host)
	_build_journal_page(body_host)

	# ------------------------------------------------------------------
	# 3. BOTTOM CONTEXT HINT STRIP
	# ------------------------------------------------------------------
	_hint_label = Label.new()
	_hint_label.name = "HintLabel"
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 13)
	main_v.add_child(_hint_label)


# =============================================================================
# PAGE 0: MAP (Wireframe 2 — Full-Canvas Interactive 2D Top-Down Map)
# =============================================================================
func _build_map_page(parent: Control) -> void:
	_map_page = PanelContainer.new()
	_map_page.name = "MapPage"
	_map_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_page.theme_type_variation = &"SubPanel"
	_map_page.visible = false
	parent.add_child(_map_page)

	_world_map = WorldMapWidgetScript.new()
	_world_map.name = "WorldMapWidget"
	_world_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_page.add_child(_world_map)


# =============================================================================
# PAGE 1: INVENTORY (Wireframe 1 — Paperdoll + Stats | Category Bar + 8x5 Grid + Detail)
# =============================================================================
func _build_inventory_page(parent: Control) -> void:
	_inv_page = HBoxContainer.new()
	_inv_page.name = "InventoryPage"
	_inv_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inv_page.add_theme_constant_override("separation", 16)
	parent.add_child(_inv_page)

	# --- LEFT COLUMN (~37%): Paperdoll (top) + Stats (bottom) ---
	var left_col := VBoxContainer.new()
	left_col.name = "LeftCol"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.72
	left_col.add_theme_constant_override("separation", 10)
	_inv_page.add_child(left_col)

	# Paperdoll Area: [4 Left Armor Slots] [3D Player Model + Bottom-Center Path] [Talisman / Spell / Tall Armament]
	var doll_row := HBoxContainer.new()
	doll_row.name = "PaperdollRow"
	doll_row.custom_minimum_size = Vector2(0.0, 276.0)
	doll_row.add_theme_constant_override("separation", 10)
	left_col.add_child(doll_row)

	# Left 4 Armor Slots: Headgear, Chestpiece, Legging, Footwear
	var left_slots_v := VBoxContainer.new()
	left_slots_v.name = "LeftArmorSlots"
	left_slots_v.add_theme_constant_override("separation", 6)
	left_slots_v.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	doll_row.add_child(left_slots_v)

	for pair in [["head", "Headgear"], ["chest", "Chestpiece"], ["legs", "Legging"], ["feet", "Footwear"]]:
		var btn := _create_paperdoll_slot(str(pair[0]), str(pair[1]), Vector2(64.0, 62.0))
		left_slots_v.add_child(btn)

	# Center 3D Player Model Stage + Bottom-Center Overlapping Path Badge (Display-Only!)
	var center_stage := Control.new()
	center_stage.name = "PlayerModelStage"
	center_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stage.custom_minimum_size = Vector2(150.0, 274.0)
	doll_row.add_child(center_stage)

	var model_frame := PanelContainer.new()
	model_frame.name = "PlayerModelFrame"
	model_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	model_frame.offset_bottom = -18.0 # Leaves clean overlap notch for Path badge
	model_frame.add_theme_stylebox_override("panel", _make_flat(Color(0.055, 0.052, 0.048, 0.96), Color(0.42, 0.375, 0.305, 0.80), 1, 2, 2))
	center_stage.add_child(model_frame)

	_model_preview = PlayerModelPreviewScript.new()
	_model_preview.name = "PlayerModelPreview"
	_model_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	model_frame.add_child(_model_preview)

	# Display-only Path Square Badge overlapping bottom center of Player Model frame (Wireframe 1!)
	_path_badge_panel = PanelContainer.new()
	_path_badge_panel.name = "PathDisplaySlot"
	_path_badge_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_path_badge_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_path_badge_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_path_badge_panel.offset_left = -31.0
	_path_badge_panel.offset_right = 31.0
	_path_badge_panel.offset_top = -56.0
	_path_badge_panel.offset_bottom = 0.0
	_path_badge_panel.custom_minimum_size = Vector2(62.0, 56.0)
	_path_badge_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_path_badge_panel.add_theme_stylebox_override("panel", _make_flat(Color(0.10, 0.094, 0.084, 0.98), Color(0.62, 0.56, 0.45, 0.92), 2, 4, 3))
	_path_badge_panel.mouse_entered.connect(func():
		_selected_entry = {"kind": "path", "id": _inventory.active_path_id if _inventory else "unbound"}
		_update_detail_panel()
	)
	center_stage.add_child(_path_badge_panel)

	var path_v := VBoxContainer.new()
	path_v.alignment = BoxContainer.ALIGNMENT_CENTER
	path_v.add_theme_constant_override("separation", 1)
	path_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_badge_panel.add_child(path_v)

	_path_icon = TextureRect.new()
	_path_icon.custom_minimum_size = Vector2(28.0, 28.0)
	_path_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_path_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_path_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_path_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_icon.texture = MedievalUIStyle.get_icon("icon_path")
	MedievalUIStyle.apply_hd_icon_filter(_path_icon)
	path_v.add_child(_path_icon)

	_path_caption = Label.new()
	_path_caption.text = "Path"
	_path_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_path_caption.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_path_caption.add_theme_font_size_override("font_size", 10)
	_path_caption.add_theme_color_override("font_color", MedievalUIStyle.COL_JADE_TEXT)
	_path_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_v.add_child(_path_caption)

	# Right 3 Slots: Talisman (square), Spell (square), Armament (tall 2x height!)
	var right_slots_v := VBoxContainer.new()
	right_slots_v.name = "RightEquipSlots"
	right_slots_v.add_theme_constant_override("separation", 6)
	right_slots_v.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	doll_row.add_child(right_slots_v)

	right_slots_v.add_child(_create_paperdoll_slot("talisman", "Talisman", Vector2(64.0, 62.0)))
	right_slots_v.add_child(_create_paperdoll_slot("spell", "Spell", Vector2(64.0, 62.0)))
	right_slots_v.add_child(_create_paperdoll_slot("main_hand", "Armament", Vector2(64.0, 130.0)))

	# Bottom Left: Stats Panel
	var stats_panel := PanelContainer.new()
	stats_panel.name = "StatsPanel"
	stats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_panel.theme_type_variation = &"SubPanel"
	left_col.add_child(stats_panel)

	var stats_v := VBoxContainer.new()
	stats_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_v.add_theme_constant_override("separation", 5)
	stats_panel.add_child(stats_v)

	var stats_hdr_row := HBoxContainer.new()
	stats_hdr_row.add_theme_constant_override("separation", 10)
	stats_v.add_child(stats_hdr_row)

	var stats_title := Label.new()
	stats_title.text = "STATS"
	stats_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_title.theme_type_variation = &"SectionLabel"
	stats_hdr_row.add_child(stats_title)

	# Compact Wallet Strip in Stats header corner (Withershards + Coins)
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 10)
	stats_hdr_row.add_child(wallet_row)

	var w_s_ico := TextureRect.new()
	w_s_ico.texture = MedievalUIStyle.get_icon("icon_withershard")
	MedievalUIStyle.apply_hd_icon_filter(w_s_ico)
	w_s_ico.custom_minimum_size = Vector2(16, 16)
	w_s_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w_s_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wallet_row.add_child(w_s_ico)

	_wallet_shards_lbl = Label.new()
	_wallet_shards_lbl.text = "0"
	_wallet_shards_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_wallet_shards_lbl.add_theme_font_size_override("font_size", 13)
	_wallet_shards_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_JADE_TEXT)
	wallet_row.add_child(_wallet_shards_lbl)

	var w_c_ico := TextureRect.new()
	w_c_ico.texture = MedievalUIStyle.get_icon("icon_coin")
	MedievalUIStyle.apply_hd_icon_filter(w_c_ico)
	w_c_ico.custom_minimum_size = Vector2(16, 16)
	w_c_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w_c_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wallet_row.add_child(w_c_ico)

	_wallet_coins_lbl = Label.new()
	_wallet_coins_lbl.text = "0"
	_wallet_coins_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_wallet_coins_lbl.add_theme_font_size_override("font_size", 13)
	_wallet_coins_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
	wallet_row.add_child(_wallet_coins_lbl)

	stats_v.add_child(MedievalUIStyle.make_hrule())

	var stats_scroll := ScrollContainer.new()
	stats_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stats_v.add_child(stats_scroll)

	_stats_grid = GridContainer.new()
	_stats_grid.name = "StatsGrid"
	_stats_grid.columns = 2
	_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.add_theme_constant_override("h_separation", 8)
	_stats_grid.add_theme_constant_override("v_separation", 2)
	stats_scroll.add_child(_stats_grid)

	# --- RIGHT COLUMN (~63%): L1/R1 Category Bar + 8x5 Square Icon Grid + Hovered Item Detail ---
	var right_col := VBoxContainer.new()
	right_col.name = "RightCol"
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.28
	right_col.add_theme_constant_override("separation", 8)
	_inv_page.add_child(right_col)

	# Category Filter Bar: [L1] All | Weapon | Armory | Magic | Consumables | Materials | Key Items [R1]
	var cat_frame := PanelContainer.new()
	cat_frame.name = "CategoryBarPanel"
	cat_frame.add_theme_stylebox_override("panel", _make_flat(Color(0.068, 0.064, 0.058, 0.94), Color(0.38, 0.34, 0.28, 0.72), 1, 8, 5))
	right_col.add_child(cat_frame)

	var cat_row := HBoxContainer.new()
	cat_row.name = "CategoryRow"
	cat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_row.add_theme_constant_override("separation", 5)
	cat_frame.add_child(cat_row)

	_l1_badge_panel = PanelContainer.new()
	_l1_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_l1_badge_lbl = Label.new()
	_l1_badge_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_l1_badge_panel.add_child(_l1_badge_lbl)
	cat_row.add_child(_l1_badge_panel)

	for cat_id_v in InventorySystem.INVENTORY_CATEGORIES:
		var cat_id: String = str(cat_id_v)
		var cat_label := str(InventorySystem.INVENTORY_CATEGORY_LABELS.get(cat_id, cat_id.capitalize()))
		var btn := Button.new()
		btn.name = "CatBtn_" + cat_id
		btn.text = cat_label
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_stretch_ratio = maxf(0.55, float(cat_label.length()) * 0.14)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", MedievalUIStyle.get_display_font())
		btn.add_theme_font_size_override("font_size", 10)
		btn.clip_text = false
		var cap_cat := cat_id
		btn.pressed.connect(func(): _switch_category(cap_cat))
		cat_row.add_child(btn)
		_cat_buttons[cat_id] = btn

	_r1_badge_panel = PanelContainer.new()
	_r1_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_r1_badge_lbl = Label.new()
	_r1_badge_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_r1_badge_panel.add_child(_r1_badge_lbl)
	cat_row.add_child(_r1_badge_panel)

	# 8x5 Square Icon Grid inside ScrollContainer (right-edge scrollbar)
	var grid_panel := PanelContainer.new()
	grid_panel.name = "ItemGridPanel"
	grid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_panel.theme_type_variation = &"SubPanel"
	right_col.add_child(grid_panel)

	_grid_scroll = ScrollContainer.new()
	_grid_scroll.name = "GridScroll"
	_grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.follow_focus = true
	grid_panel.add_child(_grid_scroll)

	_item_grid = GridContainer.new()
	_item_grid.name = "ItemGrid"
	_item_grid.columns = GRID_COLUMNS
	_item_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_grid.add_theme_constant_override("h_separation", 6)
	_item_grid.add_theme_constant_override("v_separation", 6)
	_grid_scroll.add_child(_item_grid)

	# Bottom Hovered Item Detail Panel (Wireframe 1 red-accented bottom right frame!)
	_detail_panel = PanelContainer.new()
	_detail_panel.name = "HoveredDetailPanel"
	_detail_panel.custom_minimum_size = Vector2(0.0, 142.0)
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.add_theme_stylebox_override("panel", _sb_detail_accent)
	right_col.add_child(_detail_panel)

	var detail_h := HBoxContainer.new()
	detail_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_h.add_theme_constant_override("separation", 12)
	_detail_panel.add_child(detail_h)

	# Left: Tall Portrait Item Sprite Showcase Card
	var sprite_card := PanelContainer.new()
	sprite_card.name = "ItemSpriteCard"
	sprite_card.custom_minimum_size = Vector2(106.0, 122.0)
	sprite_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sprite_card.add_theme_stylebox_override("panel", _make_flat(Color(0.088, 0.083, 0.076, 0.96), Color(0.45, 0.40, 0.33, 0.80), 1, 8, 6))
	detail_h.add_child(sprite_card)

	var sprite_v := VBoxContainer.new()
	sprite_v.alignment = BoxContainer.ALIGNMENT_CENTER
	sprite_v.add_theme_constant_override("separation", 4)
	sprite_card.add_child(sprite_v)

	_detail_sprite_icon = TextureRect.new()
	_detail_sprite_icon.name = "DetailSpriteIcon"
	_detail_sprite_icon.custom_minimum_size = Vector2(68.0, 68.0)
	_detail_sprite_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_sprite_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_sprite_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail_sprite_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MedievalUIStyle.apply_hd_icon_filter(_detail_sprite_icon)
	sprite_v.add_child(_detail_sprite_icon)

	_detail_sprite_tag = Label.new()
	_detail_sprite_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_sprite_tag.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_detail_sprite_tag.add_theme_font_size_override("font_size", 10)
	_detail_sprite_tag.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	sprite_v.add_child(_detail_sprite_tag)

	# Right: [Item Name | Shard Value (Green) | Coin Value (Gold)] + Item Information Box
	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 6)
	detail_h.add_child(info_v)

	var top_info_row := HBoxContainer.new()
	top_info_row.add_theme_constant_override("separation", 8)
	info_v.add_child(top_info_row)

	var name_plate := PanelContainer.new()
	name_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_plate.add_theme_stylebox_override("panel", _make_flat(Color(0.115, 0.108, 0.098, 0.94), Color(0.46, 0.41, 0.34, 0.72), 1, 10, 3))
	top_info_row.add_child(name_plate)

	_detail_name_lbl = Label.new()
	_detail_name_lbl.name = "DetailItemName"
	_detail_name_lbl.text = "Inspect Item"
	_detail_name_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font(true))
	_detail_name_lbl.add_theme_font_size_override("font_size", 15)
	_detail_name_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
	_detail_name_lbl.clip_text = true
	name_plate.add_child(_detail_name_lbl)

	# Shard Value Pill (weathered emerald/verdigris matching Wireframe 1 green pill!)
	var shard_pill := PanelContainer.new()
	shard_pill.name = "ShardValuePill"
	shard_pill.add_theme_stylebox_override("panel", _make_flat(Color(0.11, 0.22, 0.16, 0.96), Color(0.45, 0.68, 0.54, 0.92), 1, 9, 3))
	top_info_row.add_child(shard_pill)

	var sh_h := HBoxContainer.new()
	sh_h.add_theme_constant_override("separation", 5)
	shard_pill.add_child(sh_h)

	var sh_ico := TextureRect.new()
	sh_ico.texture = MedievalUIStyle.get_icon("icon_withershard")
	MedievalUIStyle.apply_hd_icon_filter(sh_ico)
	sh_ico.custom_minimum_size = Vector2(16, 16)
	sh_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_h.add_child(sh_ico)

	_detail_shard_lbl = Label.new()
	_detail_shard_lbl.name = "ShardValueLabel"
	_detail_shard_lbl.text = "0"
	_detail_shard_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_detail_shard_lbl.add_theme_font_size_override("font_size", 13)
	_detail_shard_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 0.75, 1.0))
	sh_h.add_child(_detail_shard_lbl)

	# Coin Value Pill (weathered antique gold matching Wireframe 1 yellow pill!)
	var coin_pill := PanelContainer.new()
	coin_pill.name = "CoinValuePill"
	coin_pill.add_theme_stylebox_override("panel", _make_flat(Color(0.24, 0.19, 0.09, 0.96), Color(0.78, 0.66, 0.36, 0.92), 1, 9, 3))
	top_info_row.add_child(coin_pill)

	var cn_h := HBoxContainer.new()
	cn_h.add_theme_constant_override("separation", 5)
	coin_pill.add_child(cn_h)

	var cn_ico := TextureRect.new()
	cn_ico.texture = MedievalUIStyle.get_icon("icon_coin")
	MedievalUIStyle.apply_hd_icon_filter(cn_ico)
	cn_ico.custom_minimum_size = Vector2(16, 16)
	cn_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cn_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cn_h.add_child(cn_ico)

	_detail_coin_lbl = Label.new()
	_detail_coin_lbl.name = "CoinValueLabel"
	_detail_coin_lbl.text = "0"
	_detail_coin_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_detail_coin_lbl.add_theme_font_size_override("font_size", 13)
	_detail_coin_lbl.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56, 1.0))
	cn_h.add_child(_detail_coin_lbl)

	# Item Information Recessed Box
	var info_box := PanelContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_theme_stylebox_override("panel", _make_flat(Color(0.056, 0.052, 0.048, 0.92), Color(0.32, 0.29, 0.24, 0.62), 1, 10, 6))
	info_v.add_child(info_box)

	_detail_info_lbl = RichTextLabel.new()
	_detail_info_lbl.name = "DetailItemInfo"
	_detail_info_lbl.bbcode_enabled = true
	_detail_info_lbl.fit_content = false
	_detail_info_lbl.scroll_active = true
	_detail_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_info_lbl.add_theme_font_size_override("normal_font_size", 14)
	_detail_info_lbl.add_theme_font_size_override("bold_font_size", 14)
	info_box.add_child(_detail_info_lbl)


func _create_paperdoll_slot(slot_key: String, caption: String, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.name = "Slot_" + slot_key
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _sb_slot_norm)
	btn.add_theme_stylebox_override("hover", _sb_slot_hover)
	btn.add_theme_stylebox_override("focus", _sb_slot_focus)
	btn.add_theme_stylebox_override("pressed", _sb_slot_focus)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var ico := TextureRect.new()
	var ico_dim := 44.0 if min_sz.y > 90.0 else 32.0
	ico.custom_minimum_size = Vector2(ico_dim, ico_dim)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MedievalUIStyle.apply_hd_icon_filter(ico)
	vb.add_child(ico)

	var sub := Label.new()
	sub.text = caption
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	sub.add_theme_font_size_override("font_size", 9)
	sub.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sub)

	var cap_slot := slot_key
	btn.focus_entered.connect(func():
		_on_paperdoll_slot_focused(cap_slot)
	)
	btn.mouse_entered.connect(func():
		btn.grab_focus()
	)
	btn.pressed.connect(func():
		_on_paperdoll_slot_pressed(cap_slot)
	)

	_paperdoll_slots[slot_key] = {"btn": btn, "icon": ico, "sub": sub, "caption": caption}
	_equip_buttons.append(btn)
	return btn


# =============================================================================
# PAGE 2: JOURNAL (Wireframe 3 — Left-Edge Scrollable Quests | Right Mission Detail)
# =============================================================================
func _build_journal_page(parent: Control) -> void:
	_journal_page = HBoxContainer.new()
	_journal_page.name = "JournalPage"
	_journal_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal_page.add_theme_constant_override("separation", 16)
	_journal_page.visible = false
	parent.add_child(_journal_page)

	# Left Column (~36%): Scrollable Quest List with LEFT-EDGE scrollbar (Wireframe 3!)
	var left_frame := PanelContainer.new()
	left_frame.name = "JournalListFrame"
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_stretch_ratio = 0.56
	left_frame.theme_type_variation = &"SubPanel"
	_journal_page.add_child(left_frame)

	_journal_scroll = ScrollContainer.new()
	_journal_scroll.name = "JournalScroll"
	_journal_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_journal_scroll.follow_focus = true
	# RTL on ScrollContainer places the VScrollBar on the LEFT edge per Wireframe 3;
	# inner VBox resets LTR so all quest text reads normally left-to-right!
	_journal_scroll.layout_direction = Control.LAYOUT_DIRECTION_RTL
	left_frame.add_child(_journal_scroll)

	var list_pad := MarginContainer.new()
	list_pad.layout_direction = Control.LAYOUT_DIRECTION_LTR
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_theme_constant_override("margin_left", 8)
	list_pad.add_theme_constant_override("margin_right", 4)
	_journal_scroll.add_child(list_pad)

	_journal_list_vbox = VBoxContainer.new()
	_journal_list_vbox.name = "JournalListVBox"
	_journal_list_vbox.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_journal_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_list_vbox.add_theme_constant_override("separation", 6)
	list_pad.add_child(_journal_list_vbox)

	# Right Column (~64%): Big Mission Detail Panel
	var right_frame := PanelContainer.new()
	right_frame.name = "MissionDetailFrame"
	right_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.size_flags_stretch_ratio = 1.0
	right_frame.theme_type_variation = &"SubPanel"
	_journal_page.add_child(right_frame)

	var detail_v := VBoxContainer.new()
	detail_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_v.add_theme_constant_override("separation", 10)
	right_frame.add_child(detail_v)

	_mission_title_lbl = Label.new()
	_mission_title_lbl.name = "MissionDetailTitle"
	_mission_title_lbl.text = "Mission Detail"
	_mission_title_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font(true))
	_mission_title_lbl.add_theme_font_size_override("font_size", 22)
	_mission_title_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
	_mission_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_v.add_child(_mission_title_lbl)

	_mission_subtitle_lbl = Label.new()
	_mission_subtitle_lbl.name = "MissionDetailSubtitle"
	_mission_subtitle_lbl.theme_type_variation = &"SectionLabel"
	detail_v.add_child(_mission_subtitle_lbl)

	detail_v.add_child(MedievalUIStyle.make_filigree_divider(10.0))

	_mission_body_rtl = RichTextLabel.new()
	_mission_body_rtl.name = "MissionDetailBody"
	_mission_body_rtl.bbcode_enabled = true
	_mission_body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mission_body_rtl.add_theme_font_size_override("normal_font_size", 16)
	_mission_body_rtl.add_theme_font_size_override("bold_font_size", 16)
	detail_v.add_child(_mission_body_rtl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	detail_v.add_child(btn_row)

	_mission_track_btn = Button.new()
	_mission_track_btn.name = "TrackQuestBtn"
	_mission_track_btn.text = "Track Mission"
	_mission_track_btn.custom_minimum_size = Vector2(160.0, 34.0)
	_mission_track_btn.focus_mode = Control.FOCUS_ALL
	_mission_track_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mission_track_btn.theme_type_variation = &"TabButton"
	_mission_track_btn.pressed.connect(_on_track_selected_quest)
	btn_row.add_child(_mission_track_btn)


# =============================================================================
# PUBLIC API (Compatible with Player, SoulShrineUI, PauseMenuUI & Headless Tests)
# =============================================================================
func set_player_context(player: Node3D) -> void:
	_player_ref = player


func open_menu(inv: InventorySystem, acuity_active: bool, using_gamepad: bool, quests: QuestSystem = null, factions: FactionSystem = null, initial_tab: String = "") -> void:
	_inventory = inv
	_quests = quests
	_factions = factions
	_acuity_active = acuity_active
	_using_gamepad = using_gamepad
	if _player_ref == null and get_parent() is Node3D:
		_player_ref = get_parent() as Node3D

	if not initial_tab.is_empty():
		_apply_tab_route(initial_tab)
	is_open = true
	_open_guard_ticks = 4
	_l2_trigger_held = false
	_r2_trigger_held = false
	if root_control:
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		root_control.visible = true
	_refresh_all("items", 0)


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	if _world_map:
		_world_map.set_map_active(false, _player_ref, _using_gamepad)
	if _model_preview:
		_model_preview.set_preview_active(false)
	if root_control:
		root_control.visible = false
	inventory_closed.emit()


func get_default_focus_control() -> Control:
	if _active_page == "map":
		return _world_map
	if _active_page == "journal":
		if not _journal_buttons.is_empty():
			return _journal_buttons[0]
		return _mission_track_btn
	if not _item_buttons.is_empty():
		return _item_buttons[0]
	if not _equip_buttons.is_empty():
		return _equip_buttons[0]
	return null


func set_input_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if _world_map:
		_world_map.set_input_mode(using_gamepad)
	if is_open:
		_update_input_badges()
		_update_hint()


func get_active_page() -> String:
	return _active_page


func get_active_category() -> String:
	return _active_category


func get_world_map_widget() -> WorldMapWidget:
	return _world_map


func get_model_preview() -> PlayerModelPreview:
	return _model_preview


func _apply_tab_route(tab_name: String) -> void:
	match tab_name.to_lower():
		"map":
			_active_page = "map"
		"journal":
			_active_page = "journal"
		"world", "consumables":
			_active_page = "inventory"
			_active_category = "consumables"
		"gear", "inventory", "all":
			_active_page = "inventory"
			_active_category = "all"
		"weapon", "armory", "magic", "materials", "key_items":
			_active_page = "inventory"
			_active_category = tab_name.to_lower()
		_:
			_active_page = "inventory"


func _switch_tab(tab_name: String) -> void:
	_apply_tab_route(tab_name)
	_selected_entry = {}
	_refresh_all("items", 0)


func _switch_page(page_name: String) -> void:
	if not PAGE_ORDER.has(page_name):
		return
	if _active_page == page_name:
		return
	_active_page = page_name
	_refresh_all("items", 0)


func _cycle_page(step: int) -> void:
	var idx := PAGE_ORDER.find(_active_page)
	if idx < 0:
		idx = 1
	var next_idx := clampi(idx + step, 0, PAGE_ORDER.size() - 1)
	if next_idx != idx:
		_switch_page(PAGE_ORDER[next_idx])


func _switch_category(cat_id: String) -> void:
	if not InventorySystem.INVENTORY_CATEGORIES.has(cat_id):
		return
	_active_category = cat_id
	_selected_entry = {}
	_refresh_all("items", 0)


func _cycle_category(step: int) -> void:
	var cats := InventorySystem.INVENTORY_CATEGORIES
	var idx := cats.find(_active_category)
	if idx < 0:
		idx = 0
	_switch_category(str(cats[posmod(idx + step, cats.size())]))


# =============================================================================
# REFRESH & BUILD VIEWS
# =============================================================================
func _update_input_badges() -> void:
	var l2_tok := "L2" if _using_gamepad else "Q"
	var r2_tok := "R2" if _using_gamepad else "E"
	var l1_tok := "L1" if _using_gamepad else "Z"
	var r1_tok := "R1" if _using_gamepad else "C"
	MedievalUIStyle.style_input_badge(_l2_badge_panel, _l2_badge_lbl, l2_tok, _using_gamepad, 24)
	MedievalUIStyle.style_input_badge(_r2_badge_panel, _r2_badge_lbl, r2_tok, _using_gamepad, 24)
	MedievalUIStyle.style_input_badge(_l1_badge_panel, _l1_badge_lbl, l1_tok, _using_gamepad, 22)
	MedievalUIStyle.style_input_badge(_r1_badge_panel, _r1_badge_lbl, r1_tok, _using_gamepad, 22)


func _update_hint() -> void:
	if _hint_label == null:
		return
	match _active_page:
		"map":
			_hint_label.text = "Left Stick: Pan   ·   Right Stick: Zoom   ·   R3: Center   ·   R2: Inventory   ·   B: Close" if _using_gamepad else "Drag / WASD: Pan   ·   Scroll / +/-: Zoom   ·   Space: Center   ·   E: Inventory   ·   Esc: Close"
		"journal":
			_hint_label.text = "D-Pad / Stick: Browse   ·   A: Track Quest   ·   L2: Inventory   ·   B: Close" if _using_gamepad else "Click: Inspect / Track   ·   Q: Inventory   ·   J / Esc: Close"
		_:
			_hint_label.text = "D-Pad: Browse   ·   A: Equip / Use   ·   L1 / R1: Category   ·   L2 / R2: Map / Journal   ·   B: Close" if _using_gamepad else "Click: Equip / Use   ·   Drag Model: Rotate   ·   Z / C: Category   ·   Q / E: Map / Journal   ·   Esc: Close"


func _refresh_all(focus_column: String = "items", focus_idx: int = 0) -> void:
	if _inventory == null:
		return
	_update_input_badges()
	_update_hint()

	# Update Top Page Bar visibility & titles matching Wireframes 1, 2, 3!
	var p_idx := PAGE_ORDER.find(_active_page)
	if p_idx < 0:
		p_idx = 1
	_active_page_lbl.text = str(PAGE_TITLES.get(_active_page, "INVENTORY"))

	var has_prev := p_idx > 0
	var has_next := p_idx < PAGE_ORDER.size() - 1
	_l2_badge_panel.visible = has_prev
	_prev_page_btn.visible = has_prev
	if has_prev:
		_prev_page_btn.text = str(PAGE_TITLES[PAGE_ORDER[p_idx - 1]]).capitalize()

	_r2_badge_panel.visible = has_next
	_next_page_btn.visible = has_next
	if has_next:
		_next_page_btn.text = str(PAGE_TITLES[PAGE_ORDER[p_idx + 1]]).capitalize()

	# Toggle page visibility
	_map_page.visible = (_active_page == "map")
	_inv_page.visible = (_active_page == "inventory")
	_journal_page.visible = (_active_page == "journal")

	if _world_map:
		_world_map.set_map_active(_active_page == "map" and is_open, _player_ref, _using_gamepad)
	if _model_preview:
		_model_preview.set_preview_active(_active_page == "inventory" and is_open)

	if _active_page == "map":
		if is_open and _world_map and _world_map.is_inside_tree():
			_world_map.grab_focus()
	elif _active_page == "inventory":
		_refresh_inventory_page(focus_column, focus_idx)
	elif _active_page == "journal":
		_refresh_journal_page(focus_idx)


func _refresh_inventory_page(focus_column: String, focus_idx: int) -> void:
	# 1. Refresh Category Buttons (L1 / R1)
	for cat_id in _cat_buttons.keys():
		var btn: Button = _cat_buttons[cat_id]
		var is_act := (str(cat_id) == _active_category)
		btn.add_theme_stylebox_override("normal", _sb_cat_active if is_act else _sb_cat_idle)
		btn.add_theme_stylebox_override("hover", _sb_cat_active if is_act else _sb_slot_hover)
		btn.add_theme_stylebox_override("pressed", _sb_cat_active)
		btn.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT if is_act else MedievalUIStyle.COL_PARCHMENT_DIM)

	# 2. Refresh Paperdoll Slots + 3D Player Model Preview + Display-Only Path Badge
	_rebuild_paperdoll_slots()
	if _model_preview:
		_model_preview.sync_equipment(_inventory)
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	if _path_caption:
		_path_caption.text = "Path" if _inventory.active_path_id == "unbound" else str(pdef.get("short_name", "Path")).substr(0, 9)
	if _path_badge_panel:
		_path_badge_panel.tooltip_text = "%s (Sworn at Soul Shrines)" % str(pdef.get("name", "Unbound"))

	# 3. Refresh Stats & Wallet
	_rebuild_stats_readout()

	# 4. Refresh 8x5 Square Icon Grid
	_rebuild_item_grid()
	_wire_inventory_focus()
	_update_detail_panel()
	_restore_inventory_focus(focus_column, focus_idx)


func _rebuild_paperdoll_slots() -> void:
	for slot_key in _paperdoll_slots.keys():
		var entry: Dictionary = _paperdoll_slots[slot_key]
		var ico: TextureRect = entry["icon"]
		var sub: Label = entry["sub"]
		var base_cap: String = str(entry["caption"])
		if slot_key == "spell":
			var sp := _inventory.get_active_spell()
			if not sp.is_empty():
				ico.texture = MedievalUIStyle.get_spell_icon(str(sp.get("type_tag", "PROJ")))
				ico.modulate = Color(1.0, 1.0, 1.0, 1.0)
				sub.text = base_cap
				sub.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
			else:
				ico.texture = MedievalUIStyle.get_slot_icon("spell")
				ico.modulate = Color(0.55, 0.52, 0.48, 0.42)
				sub.text = base_cap
				sub.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_FAINT)
		else:
			var iid := str(_inventory.equipped.get(slot_key, ""))
			var def := _inventory.get_item_def(iid)
			if not def.is_empty():
				ico.texture = MedievalUIStyle.get_item_icon(iid, def)
				ico.modulate = Color(1.0, 1.0, 1.0, 1.0)
				sub.text = base_cap
				sub.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE)
			else:
				ico.texture = MedievalUIStyle.get_slot_icon(slot_key)
				ico.modulate = Color(0.55, 0.52, 0.48, 0.42)
				sub.text = base_cap
				sub.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_FAINT)


func _on_paperdoll_slot_focused(slot_key: String) -> void:
	if _inventory == null:
		return
	if slot_key == "spell":
		var sp := _inventory.get_active_spell()
		if not sp.is_empty():
			_selected_entry = {"kind": "spell", "id": str(sp.get("id", ""))}
		else:
			_selected_entry = {"kind": "slot", "id": "spell"}
	else:
		var iid := str(_inventory.equipped.get(slot_key, ""))
		if not iid.is_empty():
			_selected_entry = {"kind": "item", "id": iid}
		else:
			_selected_entry = {"kind": "slot", "id": slot_key}
	_update_detail_panel()


func _on_paperdoll_slot_pressed(slot_key: String) -> void:
	if _inventory == null:
		return
	var slot_idx := _get_paperdoll_index(slot_key)
	if slot_key == "spell":
		_inventory.cycle_spell()
		var sp := _inventory.get_active_spell()
		_selected_entry = {"kind": "spell", "id": str(sp.get("id", ""))} if not sp.is_empty() else {"kind": "slot", "id": "spell"}
		_refresh_all("equip", slot_idx)
		return
	var iid := str(_inventory.equipped.get(slot_key, ""))
	if not iid.is_empty():
		_inventory.unequip_slot(slot_key)
		_selected_entry = {"kind": "slot", "id": slot_key}
		_refresh_all("equip", slot_idx)


func _get_paperdoll_index(slot_key: String) -> int:
	if not _paperdoll_slots.has(slot_key):
		return 0
	var btn: Button = _paperdoll_slots[slot_key]["btn"]
	return maxi(0, _equip_buttons.find(btn))


func _rebuild_stats_readout() -> void:
	if _stats_grid == null or _inventory == null:
		return
	if _wallet_shards_lbl:
		_wallet_shards_lbl.text = MedievalUIStyle.format_number(_inventory.withershards)
	if _wallet_coins_lbl:
		_wallet_coins_lbl.text = MedievalUIStyle.format_number(_inventory.coins)

	for c in _stats_grid.get_children():
		_stats_grid.remove_child(c)
		c.queue_free()

	var st := _inventory.get_effective_stats(_acuity_active)
	var pdef := PathSystem.get_path_def(_inventory.active_path_id)
	var dmg_pct := int(roundf(float(st["phys_dmg_mult"]) * 100.0))
	var arc_pct := int(roundf(float(st["arcane_dmg_mult"]) * 100.0))
	var max_sta := int(roundf(float(st.get("max_stamina", 120.0))))
	var mit_pct := int(roundf((1.0 - float(st["damage_taken_mult"])) * 100.0))

	var rows := [
		["Level", str(_inventory.get_character_level()), MedievalUIStyle.COL_GOLD_BRIGHT],
		["Sworn Path", str(pdef.get("name", "Unbound")), MedievalUIStyle.COL_JADE_TEXT],
		["Vitality / Endurance", "%d / %d" % [_inventory.vitality, _inventory.endurance], MedievalUIStyle.COL_PARCHMENT],
		["Strength / Magicka", "%d / %d" % [_inventory.strength, _inventory.magicka], MedievalUIStyle.COL_PARCHMENT],
		["HP / Stamina / Arcane", "%d / %d / %d" % [int(roundf(float(st["max_hp"]))), max_sta, int(roundf(float(st["max_arcane"])))], MedievalUIStyle.COL_PARCHMENT],
		["Attack / Spell Power", "%d%% / %d%%" % [dmg_pct, arc_pct], MedievalUIStyle.COL_PARCHMENT],
		["Defense / Poise", "%.1f (%d%%) / %.0f" % [float(st["defense"]), mit_pct, float(st["poise"])], MedievalUIStyle.COL_PARCHMENT],
		["Equip Load", "%.1f / %.1f kg" % [_inventory.get_equip_load(), _inventory.get_max_equip_load()], MedievalUIStyle.COL_PARCHMENT_DIM],
	]
	if _acuity_active:
		rows.insert(2, ["Acuity", "Unbroken", MedievalUIStyle.COL_GOLD_BRIGHT])

	for row_v in rows:
		var row: Array = row_v
		var k_lbl := Label.new()
		k_lbl.text = str(row[0])
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
		k_lbl.add_theme_font_size_override("font_size", 13)
		_stats_grid.add_child(k_lbl)

		var v_lbl := Label.new()
		v_lbl.text = str(row[1])
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v_lbl.add_theme_color_override("font_color", row[2])
		v_lbl.add_theme_font_size_override("font_size", 13)
		_stats_grid.add_child(v_lbl)


func _collect_filtered_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _inventory == null:
		return entries

	# 1. Gear items matching active category
	for gid in _inventory.gear_items:
		if _inventory.item_matches_category(gid, _active_category):
			entries.append({"kind": "item", "id": gid})

	# 2. Learned spells in "all" or "magic"
	if _active_category == "all" or _active_category == "magic":
		for sp in _inventory.get_available_spells():
			entries.append({"kind": "spell", "id": str(sp.get("id", ""))})

	# 3. World items (consumables, materials, key items, spell tomes) matching active category
	for wid_v in _inventory.world_items.keys():
		var wid: String = str(wid_v)
		var def := _inventory.get_item_def(wid)
		if def.is_empty():
			continue
		var cnt := _inventory.get_item_count(wid)
		if cnt <= 0 and int(def.get("shrine_refill", 0)) <= 0:
			continue
		if _inventory.item_matches_category(wid, _active_category):
			entries.append({"kind": "item", "id": wid})

	return entries


func _rebuild_item_grid() -> void:
	if _item_grid == null or _inventory == null:
		return
	for c in _item_grid.get_children():
		_item_grid.remove_child(c)
		c.queue_free()
	_item_buttons.clear()

	var entries := _collect_filtered_entries()
	var active_spell := _inventory.get_active_spell()
	var active_spell_id := str(active_spell.get("id", ""))

	for i in range(entries.size()):
		var ent: Dictionary = entries[i]
		var kind := str(ent["kind"])
		var eid := str(ent["id"])

		var btn := Button.new()
		btn.name = "GridSlot_%d" % i
		btn.custom_minimum_size = Vector2(58.0, 58.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", _sb_slot_norm)
		btn.add_theme_stylebox_override("hover", _sb_slot_hover)
		btn.add_theme_stylebox_override("focus", _sb_slot_focus)
		btn.add_theme_stylebox_override("pressed", _sb_slot_focus)

		var ico := TextureRect.new()
		ico.set_anchors_preset(Control.PRESET_CENTER)
		ico.offset_left = -21.0
		ico.offset_right = 21.0
		ico.offset_top = -21.0
		ico.offset_bottom = 21.0
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MedievalUIStyle.apply_hd_icon_filter(ico)
		btn.add_child(ico)

		var is_equipped := false
		var count_txt := ""
		if kind == "spell":
			var sp := _inventory.get_spell_def(eid)
			ico.texture = MedievalUIStyle.get_spell_icon(str(sp.get("type_tag", "PROJ")))
			is_equipped = (eid == active_spell_id)
		else:
			var def := _inventory.get_item_def(eid)
			ico.texture = MedievalUIStyle.get_item_icon(eid, def)
			var slot := str(def.get("slot", ""))
			if str(def.get("category", "")) == "gear":
				is_equipped = (str(_inventory.equipped.get(slot, "")) == eid)
			else:
				var cnt := _inventory.get_item_count(eid)
				if cnt > 1 or int(def.get("shrine_refill", 0)) > 0:
					count_txt = str(cnt)
				if slot == "consumable" and _inventory.active_consumable_id == eid:
					is_equipped = true

		if is_equipped:
			var eq_tag := Label.new()
			eq_tag.text = "E"
			eq_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			eq_tag.offset_left = -16.0
			eq_tag.offset_right = -3.0
			eq_tag.offset_top = 1.0
			eq_tag.offset_bottom = 15.0
			eq_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			eq_tag.add_theme_font_override("font", MedievalUIStyle.get_display_font(true))
			eq_tag.add_theme_font_size_override("font_size", 10)
			eq_tag.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
			eq_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(eq_tag)

		if not count_txt.is_empty():
			var cnt_lbl := Label.new()
			cnt_lbl.text = count_txt
			cnt_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			cnt_lbl.offset_left = -28.0
			cnt_lbl.offset_right = -4.0
			cnt_lbl.offset_top = -17.0
			cnt_lbl.offset_bottom = -2.0
			cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cnt_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
			cnt_lbl.add_theme_font_size_override("font_size", 11)
			cnt_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT)
			cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(cnt_lbl)

		var cap_ent := ent.duplicate()
		var cap_idx := i
		btn.focus_entered.connect(func():
			_selected_entry = cap_ent
			_update_detail_panel()
		)
		btn.mouse_entered.connect(func():
			btn.grab_focus()
		)
		btn.pressed.connect(func():
			_activate_grid_entry(cap_ent, cap_idx)
		)

		_item_grid.add_child(btn)
		_item_buttons.append(btn)
		if _selected_entry.is_empty():
			_selected_entry = ent.duplicate()

	# Pad with empty recessed cells so the 8x5 visual grid silhouette always stays crisp (Wireframe 1!)
	var total_cells := maxi(MIN_GRID_SLOTS, int(ceilf(float(entries.size()) / float(GRID_COLUMNS))) * GRID_COLUMNS)
	for j in range(entries.size(), total_cells):
		var empty_cell := Panel.new()
		empty_cell.custom_minimum_size = Vector2(58.0, 58.0)
		empty_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_cell.add_theme_stylebox_override("panel", _sb_slot_empty)
		_item_grid.add_child(empty_cell)


func _activate_grid_entry(ent: Dictionary, idx: int) -> void:
	if _inventory == null:
		return
	var kind := str(ent.get("kind", ""))
	var eid := str(ent.get("id", ""))
	_selected_entry = ent.duplicate()
	if kind == "spell":
		_inventory.select_spell_by_id(eid)
		_refresh_all("items", idx)
		return
	var def := _inventory.get_item_def(eid)
	if def.is_empty():
		return
	if str(def.get("category", "")) == "gear":
		_inventory.toggle_equip_gear(eid)
		_refresh_all("items", idx)
	elif str(def.get("slot", "")) == "consumable":
		var eff: Dictionary = def.get("effect", {})
		if eff.has("learn_spell"):
			consumable_used.emit(eid)
		else:
			_inventory.active_consumable_id = eid
			_inventory.quick_slots_changed.emit()
			if _inventory.get_item_count(eid) > 0:
				consumable_used.emit(eid)
		_refresh_all("items", idx)


func _wire_inventory_focus() -> void:
	# Paperdoll left-to-right internal navigation & link into 8-column item grid
	var first_item: Control = _item_buttons[0] if not _item_buttons.is_empty() else null
	var left_keys := ["head", "chest", "legs", "feet"]
	var right_keys := ["talisman", "spell", "main_hand"]

	for i in range(left_keys.size()):
		var b: Button = _paperdoll_slots[left_keys[i]]["btn"]
		b.focus_neighbor_top = _paperdoll_slots[left_keys[wrapi(i - 1, 0, left_keys.size())]]["btn"].get_path()
		b.focus_neighbor_bottom = _paperdoll_slots[left_keys[wrapi(i + 1, 0, left_keys.size())]]["btn"].get_path()
		var r_key: String = right_keys[mini(i, right_keys.size() - 1)]
		b.focus_neighbor_right = _paperdoll_slots[r_key]["btn"].get_path()

	for i in range(right_keys.size()):
		var b: Button = _paperdoll_slots[right_keys[i]]["btn"]
		b.focus_neighbor_top = _paperdoll_slots[right_keys[wrapi(i - 1, 0, right_keys.size())]]["btn"].get_path()
		b.focus_neighbor_bottom = _paperdoll_slots[right_keys[wrapi(i + 1, 0, right_keys.size())]]["btn"].get_path()
		var l_key: String = left_keys[mini(i, left_keys.size() - 1)]
		b.focus_neighbor_left = _paperdoll_slots[l_key]["btn"].get_path()
		if first_item:
			var row_item := _item_buttons[mini(i * GRID_COLUMNS, _item_buttons.size() - 1)]
			b.focus_neighbor_right = row_item.get_path()

	# 8-column item grid navigation
	var n := _item_buttons.size()
	for i in range(n):
		var b := _item_buttons[i]
		var col := i % GRID_COLUMNS
		var row := i / GRID_COLUMNS
		if col == 0:
			var r_key: String = right_keys[mini(row, right_keys.size() - 1)]
			b.focus_neighbor_left = _paperdoll_slots[r_key]["btn"].get_path()
		else:
			b.focus_neighbor_left = _item_buttons[i - 1].get_path()
		if col < GRID_COLUMNS - 1 and i + 1 < n:
			b.focus_neighbor_right = _item_buttons[i + 1].get_path()
		if i - GRID_COLUMNS >= 0:
			b.focus_neighbor_top = _item_buttons[i - GRID_COLUMNS].get_path()
		if i + GRID_COLUMNS < n:
			b.focus_neighbor_bottom = _item_buttons[i + GRID_COLUMNS].get_path()


func _restore_inventory_focus(column: String, idx: int) -> void:
	if not is_open:
		return
	var target: Control = null
	if column == "equip" and not _equip_buttons.is_empty():
		target = _equip_buttons[clampi(idx, 0, _equip_buttons.size() - 1)]
	elif not _item_buttons.is_empty():
		target = _item_buttons[clampi(idx, 0, _item_buttons.size() - 1)]
	elif not _equip_buttons.is_empty():
		target = _equip_buttons[0]
	if target and target.is_inside_tree():
		target.grab_focus()


func _update_detail_panel() -> void:
	if _inventory == null or _detail_name_lbl == null:
		return

	var kind := str(_selected_entry.get("kind", ""))
	var eid := str(_selected_entry.get("id", ""))

	if kind == "path":
		var pdef := PathSystem.get_path_def(_inventory.active_path_id)
		_detail_sprite_icon.texture = MedievalUIStyle.get_icon("icon_path")
		_detail_sprite_tag.text = "SWORN PATH"
		_detail_name_lbl.text = str(pdef.get("name", "Path of the Unbound"))
		_detail_shard_lbl.text = "—"
		_detail_coin_lbl.text = "—"
		_detail_info_lbl.text = "[color=%s]%s[/color]\n[color=%s]Display only — commune at a Soul Shrine to swear a different Path.[/color]" % [
			MedievalUIStyle.HEX_TITLE,
			str(pdef.get("desc", "Balanced stance with standard parry and combat rhythm.")),
			MedievalUIStyle.HEX_MUTED,
		]
		return

	if kind == "spell":
		var sp := _inventory.get_spell_def(eid)
		if not sp.is_empty():
			var ttag := str(sp.get("type_tag", "PROJ"))
			_detail_sprite_icon.texture = MedievalUIStyle.get_spell_icon(ttag)
			_detail_sprite_tag.text = "SPELL · " + ttag
			_detail_name_lbl.text = str(sp.get("name", eid))
			_detail_shard_lbl.text = str(_inventory.get_spell_shard_value(eid))
			_detail_coin_lbl.text = str(_inventory.get_spell_coin_value(eid))
			var sp_parts: PackedStringArray = PackedStringArray()
			sp_parts.append("Arcane Cost: %.0f" % float(sp.get("arcane_cost", 20.0)))
			if float(sp.get("base_damage", 0.0)) > 0.0:
				sp_parts.append("Base Power: %.0f" % float(sp.get("base_damage", 0.0)))
			if float(sp.get("duration_sec", 0.0)) > 0.0:
				sp_parts.append("Duration: %.0fs" % float(sp.get("duration_sec", 0.0)))
			_detail_info_lbl.text = "%s\n[color=%s]%s[/color]" % [
				str(sp.get("desc", "")),
				MedievalUIStyle.HEX_TITLE,
				"   ·   ".join(sp_parts),
			]
			return

	if kind == "item":
		var def := _inventory.get_item_def(eid)
		if not def.is_empty():
			var slot := str(def.get("slot", ""))
			var slot_lbl := str(InventorySystem.SLOT_LABELS.get(slot, slot.capitalize()))
			_detail_sprite_icon.texture = MedievalUIStyle.get_item_icon(eid, def)
			_detail_sprite_tag.text = slot_lbl.to_upper()
			_detail_name_lbl.text = _inventory.get_item_display_name(eid)
			_detail_shard_lbl.text = str(_inventory.get_item_shard_value(eid))
			_detail_coin_lbl.text = str(_inventory.get_item_value(eid))

			var parts: PackedStringArray = PackedStringArray()
			var stats: Dictionary = def.get("stats", {})
			for k in stats.keys():
				var v := float(stats[k])
				match str(k):
					"damage": parts.append("Damage +%.0f" % (v * _inventory.get_weapon_damage_mult(eid)))
					"defense": parts.append("Defense +%.0f" % v)
					"max_hp": parts.append("Max HP %+.0f" % v)
					"guard_stability": parts.append("Guard %+.0f" % v)
					"max_arcane": parts.append("Max Arcane %+.0f" % v)
					"poise": parts.append("Poise +%.0f" % v)
					"damage_mult": parts.append("Attack %+.0f%%" % (v * 100.0))
					"arcane_dmg_mult": parts.append("Spell %+.0f%%" % (v * 100.0))
					"arcane_cost_mult": parts.append("Arcane Cost %+.0f%%" % (v * 100.0))
					"acuity_gain_mult": parts.append("Acuity %+.0f%%" % (v * 100.0))
			if def.has("weight"):
				parts.append("Weight %.1f kg" % float(def["weight"]))
			if _inventory.is_quest_item(eid):
				parts.append("Quest Item")
			var stat_line := ("\n[color=%s]%s[/color]" % [MedievalUIStyle.HEX_TITLE, "   ·   ".join(parts)]) if not parts.is_empty() else ""
			_detail_info_lbl.text = "%s%s" % [str(def.get("desc", "")), stat_line]
			return

	# Empty slot or fallback
	var slot_name := str(InventorySystem.SLOT_LABELS.get(eid, "Empty Slot")) if kind == "slot" else "Inspect Item"
	_detail_sprite_icon.texture = MedievalUIStyle.get_slot_icon(eid if kind == "slot" else "talisman")
	_detail_sprite_tag.text = slot_name.to_upper()
	_detail_name_lbl.text = slot_name
	_detail_shard_lbl.text = "0"
	_detail_coin_lbl.text = "0"
	_detail_info_lbl.text = "[color=%s]Hover or select an item from the grid to inspect its Shard Value, Coin Value, and properties.[/color]" % MedievalUIStyle.HEX_MUTED


# =============================================================================
# JOURNAL PAGE REFRESH (Wireframe 3: Main Quest / Side Quest / Completed)
# =============================================================================
func _refresh_journal_page(focus_idx: int = 0) -> void:
	for c in _journal_list_vbox.get_children():
		_journal_list_vbox.remove_child(c)
		c.queue_free()
	_journal_buttons.clear()

	var main_quests: Array[Dictionary] = []
	var side_quests: Array[Dictionary] = []
	var completed_quests: Array[Dictionary] = []

	if _quests != null:
		for q in _quests.quests:
			if bool(q.get("completed", false)):
				completed_quests.append(q)
			elif str(q.get("quest_type", "side")) == "main":
				main_quests.append(q)
			else:
				side_quests.append(q)

	_add_journal_section_header("Main Quest")
	if main_quests.is_empty():
		_add_journal_empty_note("No active main quests.")
	else:
		for q in main_quests:
			_add_journal_quest_card(q)

	_add_journal_section_header("Side Quest")
	if side_quests.is_empty():
		_add_journal_empty_note("No active side quests.")
	else:
		for q in side_quests:
			_add_journal_quest_card(q)

	_add_journal_section_header("Completed")
	if completed_quests.is_empty():
		_add_journal_empty_note("No completed quests yet.")
	else:
		for q in completed_quests:
			_add_journal_quest_card(q)

	# Preserve Faction Standing & Discovered Books/Notes neatly below Completed quests
	if _quests != null and not _quests.get_discovered_lore().is_empty():
		_add_journal_section_header("Discovered Chronicles")
		for entry_v in _quests.get_discovered_lore():
			var entry: Dictionary = entry_v
			var lid := str(entry.get("id", ""))
			_add_journal_card_button(str(entry.get("title", lid)), str(entry.get("subtitle", "Lore Note")), "lore", lid, MedievalUIStyle.COL_PARCHMENT)

	if _factions != null:
		_add_journal_section_header("Regional Standing")
		for fid_v in FactionSystem.FACTION_ORDER:
			var fid: String = str(fid_v)
			var fdef := _factions.get_faction_def(fid)
			_add_journal_card_button(
				str(fdef.get("name", fid)),
				"%s  ·  Favor %d" % [_factions.get_tier_name(fid), _factions.get_favor(fid)],
				"faction",
				fid,
				MedievalUIStyle.COL_PARCHMENT
			)

	# Wire vertical focus loop
	for i in range(_journal_buttons.size()):
		var b := _journal_buttons[i]
		b.focus_neighbor_top = _journal_buttons[wrapi(i - 1, 0, _journal_buttons.size())].get_path()
		b.focus_neighbor_bottom = _journal_buttons[wrapi(i + 1, 0, _journal_buttons.size())].get_path()
		if _mission_track_btn:
			b.focus_neighbor_right = _mission_track_btn.get_path()
	if _mission_track_btn and not _journal_buttons.is_empty():
		_mission_track_btn.focus_neighbor_left = _journal_buttons[0].get_path()

	_update_mission_detail_panel()
	if is_open:
		if not _journal_buttons.is_empty():
			var tgt := _journal_buttons[clampi(focus_idx, 0, _journal_buttons.size() - 1)]
			if tgt.is_inside_tree():
				tgt.grab_focus()
		elif _mission_track_btn and _mission_track_btn.is_inside_tree():
			_mission_track_btn.grab_focus()


func _add_journal_section_header(title_text: String) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _sb_journal_hdr)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font(true))
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_BRIGHT)
	p.add_child(lbl)
	_journal_list_vbox.add_child(p)


func _add_journal_empty_note(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = "  " + msg
	lbl.theme_type_variation = &"HintLabel"
	lbl.add_theme_font_size_override("font_size", 13)
	_journal_list_vbox.add_child(lbl)


func _add_journal_quest_card(q: Dictionary) -> void:
	var qid := str(q.get("id", ""))
	var done := bool(q.get("completed", false))
	var tracked := (not done and _quests != null and _quests.tracked_quest_id == qid)
	var summary := _quests.get_objective_summary(q) if _quests != null else ""
	var sub := ("Completed" if done else (("★ Tracked  ·  " if tracked else "") + summary))
	var tint := MedievalUIStyle.COL_JADE_TEXT if done else (MedievalUIStyle.COL_GOLD_BRIGHT if tracked else MedievalUIStyle.COL_PARCHMENT)
	_add_journal_card_button(str(q.get("title", qid)), sub, "quest", qid, tint)


func _add_journal_card_button(title_txt: String, sub_txt: String, kind: String, eid: String, title_col: Color) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 52.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _sb_journal_card)
	btn.add_theme_stylebox_override("hover", _sb_slot_hover)
	btn.add_theme_stylebox_override("focus", _sb_journal_card_focus)
	btn.add_theme_stylebox_override("pressed", _sb_journal_card_focus)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 10.0
	vb.offset_right = -8.0
	vb.offset_top = 5.0
	vb.offset_bottom = -5.0
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.clip_text = true
	t_lbl.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", title_col)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.clip_text = true
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(s_lbl)

	var cap_idx := _journal_buttons.size()
	btn.focus_entered.connect(func():
		_selected_journal_kind = kind
		_selected_journal_id = eid
		_update_mission_detail_panel()
	)
	btn.mouse_entered.connect(func():
		btn.grab_focus()
	)
	btn.pressed.connect(func():
		_selected_journal_kind = kind
		_selected_journal_id = eid
		if kind == "quest" and _quests != null:
			var q := _quests.get_quest(eid)
			if not q.is_empty() and not bool(q.get("completed", false)):
				_quests.set_tracked_quest(eid)
				_refresh_journal_page(cap_idx)
				return
		_update_mission_detail_panel()
	)

	_journal_list_vbox.add_child(btn)
	_journal_buttons.append(btn)
	if _selected_journal_id.is_empty():
		_selected_journal_kind = kind
		_selected_journal_id = eid


func _on_track_selected_quest() -> void:
	if _selected_journal_kind == "quest" and _quests != null and not _selected_journal_id.is_empty():
		var q := _quests.get_quest(_selected_journal_id)
		if not q.is_empty() and not bool(q.get("completed", false)):
			_quests.set_tracked_quest(_selected_journal_id)
			_refresh_journal_page(0)


func _update_mission_detail_panel() -> void:
	if _mission_title_lbl == null:
		return
	if _selected_journal_kind == "quest" and _quests != null:
		var q := _quests.get_quest(_selected_journal_id)
		if not q.is_empty():
			var done := bool(q.get("completed", false))
			var tracked := (not done and _quests.tracked_quest_id == _selected_journal_id)
			var qtype := "MAIN QUEST" if str(q.get("quest_type", "side")) == "main" else "SIDE QUEST"
			var fname := str(_factions.get_faction_def(str(q.get("faction_id", ""))).get("name", "")) if _factions else str(q.get("faction_id", ""))
			_mission_title_lbl.text = str(q.get("title", ""))
			_mission_subtitle_lbl.text = "%s   ·   %s   ·   %s" % [qtype, fname.to_upper(), "COMPLETED" if done else ("TRACKED" if tracked else "ACTIVE")]

			var obj_bb := ""
			for o_v in q.get("objectives", []):
				var o: Dictionary = o_v
				var cur := int(o.get("current", 0))
				var tgt := int(o.get("target", 1))
				var ok := cur >= tgt
				var col := MedievalUIStyle.HEX_SAGE if ok else MedievalUIStyle.HEX_TITLE
				var mark := "◆" if ok else "◇"
				obj_bb += "[color=%s]%s  %s  (%d / %d)[/color]\n" % [col, mark, str(o.get("label", "")), cur, tgt]

			var rew_bb := "[color=%s]REWARDS:[/color]  %d Withershards   ·   %d Coins   ·   +%d %s Favor" % [
				MedievalUIStyle.HEX_TITLE,
				int(q.get("shards_reward", 0)),
				int(q.get("coins_reward", 0)),
				int(q.get("favor_reward", 0)),
				fname,
			]
			_mission_body_rtl.text = "%s\n\n[color=%s]OBJECTIVES[/color]\n%s\n%s" % [
				str(q.get("desc", "")),
				MedievalUIStyle.HEX_MUTED,
				obj_bb,
				rew_bb,
			]
			if _mission_track_btn:
				_mission_track_btn.visible = not done
				_mission_track_btn.text = "Currently Tracked" if tracked else "Track Quest"
				_mission_track_btn.disabled = tracked
			return

	if _selected_journal_kind == "lore" and _quests != null:
		var entry := _quests.get_lore_entry(_selected_journal_id)
		if not entry.is_empty():
			_mission_title_lbl.text = str(entry.get("title", ""))
			_mission_subtitle_lbl.text = str(entry.get("subtitle", "DISCOVERED CHRONICLE")).to_upper()
			_mission_body_rtl.text = str(entry.get("body", ""))
			if _mission_track_btn:
				_mission_track_btn.visible = false
			return

	if _selected_journal_kind == "faction" and _factions != null:
		var fdef := _factions.get_faction_def(_selected_journal_id)
		if not fdef.is_empty():
			_mission_title_lbl.text = str(fdef.get("name", ""))
			_mission_subtitle_lbl.text = "REGIONAL STANDING   ·   %s" % _factions.get_tier_name(_selected_journal_id).to_upper()
			_mission_body_rtl.text = "%s\n\n[color=%s]Favor:[/color] %d / %d\n[color=%s]Active Perk:[/color] %s" % [
				str(fdef.get("desc", "")),
				MedievalUIStyle.HEX_TITLE,
				_factions.get_favor(_selected_journal_id),
				_factions.get_next_tier_threshold(_selected_journal_id),
				MedievalUIStyle.HEX_SAGE,
				_factions.get_active_perk_description(_selected_journal_id),
			]
			if _mission_track_btn:
				_mission_track_btn.visible = false
			return

	_mission_title_lbl.text = "Journal"
	_mission_subtitle_lbl.text = "MISSION DETAIL"
	_mission_body_rtl.text = "[color=%s]Select a Main Quest, Side Quest, or Completed entry to review its details.[/color]" % MedievalUIStyle.HEX_MUTED
	if _mission_track_btn:
		_mission_track_btn.visible = false


# =============================================================================
# INPUT HANDLING (L2/R2 Pages, L1/R1 Categories, M/I/J/Esc/B Close)
# =============================================================================
func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _open_guard_ticks > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		if _active_page == "inventory":
			close_menu()
		else:
			_switch_page("inventory")
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_M:
			if _active_page == "map":
				close_menu()
			else:
				_switch_page("map")
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_J:
			if _active_page == "journal":
				close_menu()
			else:
				_switch_page("journal")
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_Q:
			_cycle_page(-1)
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_E:
			_cycle_page(1)
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_Z and _active_page == "inventory":
			_cycle_category(-1)
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_C and _active_page == "inventory":
			_cycle_category(1)
			get_viewport().set_input_as_handled()
			return

	elif event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_B:
			close_menu()
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_LEFT_SHOULDER and _active_page == "inventory":
			_cycle_category(-1)
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER and _active_page == "inventory":
			_cycle_category(1)
			get_viewport().set_input_as_handled()

	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_TRIGGER_LEFT:
			if jm.axis_value > 0.55 and not _l2_trigger_held:
				_l2_trigger_held = true
				_cycle_page(-1)
				get_viewport().set_input_as_handled()
			elif jm.axis_value < 0.25:
				_l2_trigger_held = false
		elif jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			if jm.axis_value > 0.55 and not _r2_trigger_held:
				_r2_trigger_held = true
				_cycle_page(1)
				get_viewport().set_input_as_handled()
			elif jm.axis_value < 0.25:
				_r2_trigger_held = false


func _physics_process(_delta: float) -> void:
	if _open_guard_ticks > 0:
		_open_guard_ticks -= 1
