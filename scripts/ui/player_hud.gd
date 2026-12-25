extends CanvasLayer

@onready var root_control: Control = $Root
@onready var lock_on_reticle: LockOnReticle = $Root/LockOnReticle
@onready var safe_margin: MarginContainer = $Root/SafeMargin

# TOP-LEFT: Vitals (HP, Arcane, Stamina, Acuity) + Combat Stance
@onready var hp_value_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/HPHeader/HPValueLabel
@onready var hp_trail_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/HPFrame/Inner/TrailFill
@onready var hp_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/HPFrame/Inner/HPFill
@onready var damage_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/HPHeader/DamageLabel

@onready var arcane_value_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/ArcaneHeader/ArcaneValueLabel
@onready var arcane_trail_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/ArcaneFrame/Inner/TrailFill
@onready var arcane_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/ArcaneFrame/Inner/ArcaneFill

@onready var stamina_title_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/StaminaHeader/TitleLabel
@onready var stamina_value_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/StaminaHeader/StaminaValueLabel
@onready var stamina_trail_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/StaminaFrame/Inner/TrailFill
@onready var stamina_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/StaminaFrame/Inner/StaminaFill

@onready var acuity_title_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/AcuityHeader/TitleLabel
@onready var acuity_value_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/AcuityHeader/AcuityValueLabel
@onready var acuity_frame: Panel = $Root/SafeMargin/HudFrame/TopLeft/VBox/AcuityFrame
@onready var acuity_fill: ColorRect = $Root/SafeMargin/HudFrame/TopLeft/VBox/AcuityFrame/Inner/AcuityFill
@onready var stance_label: Label = $Root/SafeMargin/HudFrame/TopLeft/VBox/StanceLabel

# TOP-RIGHT: Minimap
@onready var minimap_widget: MinimapWidget = $Root/SafeMargin/HudFrame/TopRight/VBox/MinimapFrame/MinimapWidget
@onready var zone_label: Label = $Root/SafeMargin/HudFrame/TopRight/VBox/ZoneLabel

# BOTTOM-LEFT: Equipments Cross HUD
@onready var slot_spell_key: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/TopRow/KeyLabel
@onready var slot_spell_tag: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/TopRow/TagLabel
@onready var slot_spell_name: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/NameLabel
@onready var slot_spell_bar: ColorRect = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/AccentBar

@onready var slot_relic_key: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/TopRow/KeyLabel
@onready var slot_relic_name: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/NameLabel
@onready var slot_relic_bar: ColorRect = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/AccentBar

@onready var slot_weapon_key: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/TopRow/KeyLabel
@onready var slot_weapon_tag: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/TopRow/TagLabel
@onready var slot_weapon_name: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/NameLabel
@onready var slot_weapon_bar: ColorRect = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/AccentBar

@onready var slot_item_key: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/TopRow/KeyLabel
@onready var slot_item_count: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/TopRow/CountLabel
@onready var slot_item_name: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/NameLabel
@onready var slot_item_bar: ColorRect = $Root/SafeMargin/HudFrame/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/AccentBar

@onready var equip_hint_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/VBox/EquipHintLabel

# BOTTOM-RIGHT: Withershards & Coins
@onready var shards_value_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyPanel/VBox/ShardsRow/ValueLabel
@onready var shards_delta_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyPanel/VBox/ShardsRow/DeltaLabel
@onready var coins_value_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyPanel/VBox/CoinsRow/ValueLabel
@onready var coins_delta_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyPanel/VBox/CoinsRow/DeltaLabel

# BOTTOM-CENTER: Elden Ring Boss Health Bar + TOP-CENTER Atmospheric Event Banner
@onready var boss_bar_anchor: Control = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor") as Control
@onready var boss_name_label: Label = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/HeaderRow/BossNameLabel") as Label
@onready var boss_damage_label: Label = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/HeaderRow/BossDamageLabel") as Label
@onready var boss_hp_frame: Panel = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/BossHPFrame") as Panel
@onready var boss_hp_trail_fill: ColorRect = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/BossHPFrame/Inner/TrailFill") as ColorRect
@onready var boss_hp_fill: ColorRect = get_node_or_null("Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/BossHPFrame/Inner/BossHPFill") as ColorRect
@onready var banner_panel: PanelContainer = $Root/SafeMargin/HudFrame/TopCenter/BannerPanel
@onready var banner_label: Label = $Root/SafeMargin/HudFrame/TopCenter/BannerPanel/BannerLabel

const BASE_EDGE_MARGIN: int = 22

# Vital states
var _max_hp: float = 100.0
var _hp: float = 100.0
var _hp_trail_ratio: float = 1.0
var _hp_trail_hold: int = 0

var _max_arcane: float = 80.0
var _arcane: float = 80.0
var _arcane_trail_ratio: float = 1.0
var _arcane_trail_hold: int = 0

var _max_stamina: float = 100.0
var _stamina: float = 100.0
var _stamina_trail_ratio: float = 1.0
var _stamina_trail_hold: int = 0
var _stamina_exhausted: bool = false

var _max_acuity: float = 100.0
var _acuity: float = 0.0
var _acuity_active: bool = false
var _pulse_tick: int = 0

# Rolling deltas
var _delta_accum: float = 0.0
var _delta_is_heal: bool = false
var _delta_hold_ticks: int = 0
var _delta_alpha: float = 0.0

var _shards_delta_accum: int = 0
var _shards_delta_ticks: int = 0
var _coins_delta_accum: int = 0
var _coins_delta_ticks: int = 0

var _banner_hold_ticks: int = 0
var _banner_alpha: float = 0.0

# Boss Fight Bar state (Top-Center)
var _boss_active: bool = false
var _boss_hp: float = 1000.0
var _boss_max_hp: float = 1000.0
var _boss_trail_ratio: float = 1.0
var _boss_trail_hold: int = 0
var _boss_dmg_accum: float = 0.0
var _boss_dmg_hold: int = 0
var _boss_dmg_alpha: float = 0.0

var _using_gamepad: bool = false
var _in_combat: bool = false
var _weapon_sheathed: bool = false
var _weapon_sheath_mount: String = "none"
var _acuity_frame_style: StyleBoxFlat
var _bound_player: Node = null


func _ready() -> void:
	# Dynamic Acuity border accent override (all other frames come cleanly from project Theme!)
	if acuity_frame:
		_acuity_frame_style = StyleBoxFlat.new()
		_acuity_frame_style.bg_color = Color(0.050, 0.056, 0.066, 0.92)
		_acuity_frame_style.border_color = Color(0.74, 0.66, 0.36, 0.80)
		_acuity_frame_style.set_border_width_all(1)
		_acuity_frame_style.set_corner_radius_all(2)
		acuity_frame.add_theme_stylebox_override("panel", _acuity_frame_style)

	# Sleek Elden Ring tarnished iron frame for the bottom-center Boss HP bar
	if boss_hp_frame:
		var boss_style := StyleBoxFlat.new()
		boss_style.bg_color = Color(0.05, 0.05, 0.06, 0.88)
		boss_style.border_color = Color(0.56, 0.50, 0.38, 0.90)
		boss_style.set_border_width_all(1)
		boss_style.set_corner_radius_all(0)
		boss_hp_frame.add_theme_stylebox_override("panel", boss_style)

	if damage_label:
		damage_label.text = ""
		damage_label.modulate.a = 0.0
	if shards_delta_label:
		shards_delta_label.text = ""
	if coins_delta_label:
		coins_delta_label.text = ""
	if banner_panel:
		banner_panel.modulate.a = 0.0
		banner_panel.visible = false
	if boss_bar_anchor:
		boss_bar_anchor.visible = false
	if boss_damage_label:
		boss_damage_label.text = ""
		boss_damage_label.modulate.a = 0.0

	# Safe-area inset support on mobile/notched screens (game-ui-ux Pattern 3)
	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(_apply_safe_area)
		_apply_safe_area.call_deferred()

	_apply_all_bars()
	_refresh_key_hints()
	_apply_combat_state()


func bind_player(player: Node, inv: InventorySystem) -> void:
	# Event-driven HUD binding (game-ui-ux Pattern 5): subscribe once & sync initial state
	_bound_player = player
	if player:
		if player.has_signal("health_changed") and not player.health_changed.is_connected(set_health):
			player.health_changed.connect(set_health)
		if player.has_signal("arcane_changed") and not player.arcane_changed.is_connected(set_arcane):
			player.arcane_changed.connect(set_arcane)
		if player.has_signal("stamina_changed") and not player.stamina_changed.is_connected(set_stamina):
			player.stamina_changed.connect(set_stamina)
		if player.has_signal("acuity_changed") and not player.acuity_changed.is_connected(set_acuity):
			player.acuity_changed.connect(set_acuity)
		if player.has_signal("combat_state_changed") and not player.combat_state_changed.is_connected(set_combat_state):
			player.combat_state_changed.connect(set_combat_state)
		if player.has_signal("lock_target_changed") and not player.lock_target_changed.is_connected(set_lock_target):
			player.lock_target_changed.connect(set_lock_target)
		if player.has_signal("banner_requested") and not player.banner_requested.is_connected(show_banner):
			player.banner_requested.connect(show_banner)
		if player.has_signal("boss_encounter_started") and not player.boss_encounter_started.is_connected(show_boss_bar):
			player.boss_encounter_started.connect(show_boss_bar)
		if player.has_signal("boss_health_updated") and not player.boss_health_updated.is_connected(update_boss_health):
			player.boss_health_updated.connect(update_boss_health)
		if player.has_signal("boss_encounter_ended") and not player.boss_encounter_ended.is_connected(hide_boss_bar):
			player.boss_encounter_ended.connect(hide_boss_bar)
		if player.has_signal("weapon_sheathe_changed") and not player.weapon_sheathe_changed.is_connected(set_weapon_sheathed):
			player.weapon_sheathe_changed.connect(set_weapon_sheathed)
	if inv:
		if not inv.currency_changed.is_connected(set_currencies):
			inv.currency_changed.connect(set_currencies)
		if not inv.quick_slots_changed.is_connected(_on_inventory_quick_slots_changed):
			inv.quick_slots_changed.connect(_on_inventory_quick_slots_changed)
		set_currencies(inv.withershards, inv.coins, 0, 0)
		set_equipment_slots(inv.get_hud_quick_slot_state(), _arcane)


func _on_inventory_quick_slots_changed() -> void:
	if _bound_player and is_instance_valid(_bound_player) and "inventory" in _bound_player:
		var inv: InventorySystem = _bound_player.get("inventory")
		if inv:
			set_equipment_slots(inv.get_hud_quick_slot_state(), _arcane)


func _apply_safe_area() -> void:
	if safe_margin == null:
		return
	var win := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var ui_size := get_viewport().get_visible_rect().size
	if not win.has_area() or ui_size.x <= 0.0 or ui_size.y <= 0.0:
		return
	var inner := safe.intersection(win)
	if not inner.has_area():
		return
	var units := ui_size / win.size
	var first := (inner.position - win.position) * units
	var last := (win.end - inner.end) * units
	safe_margin.add_theme_constant_override("margin_left", BASE_EDGE_MARGIN + ceili(first.x))
	safe_margin.add_theme_constant_override("margin_top", BASE_EDGE_MARGIN + ceili(first.y))
	safe_margin.add_theme_constant_override("margin_right", BASE_EDGE_MARGIN + ceili(last.x))
	safe_margin.add_theme_constant_override("margin_bottom", BASE_EDGE_MARGIN + ceili(last.y))


func set_hud_visible(show_hud: bool) -> void:
	if root_control:
		root_control.visible = show_hud


func set_input_mode(using_gamepad: bool) -> void:
	if _using_gamepad == using_gamepad:
		return
	_using_gamepad = using_gamepad
	_refresh_key_hints()
	_apply_combat_state()


func set_combat_state(in_combat: bool) -> void:
	if _in_combat == in_combat:
		return
	_in_combat = in_combat
	_apply_combat_state()


func set_lock_target(target: Node3D, cam: Camera3D) -> void:
	if lock_on_reticle:
		lock_on_reticle.set_lock_target(target, cam)


func set_zone_name(text: String) -> void:
	if zone_label:
		zone_label.text = text.to_upper()


func update_minimap(player: Node3D, visual_yaw: float, cam_fwd_3d: Vector3) -> void:
	if minimap_widget:
		minimap_widget.set_tracking_target(player, visual_yaw, cam_fwd_3d)


func show_banner(text: String, tint: Color = Color(0.92, 0.86, 0.64), duration_ticks: int = 75) -> void:
	if banner_panel == null or banner_label == null:
		return
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", tint)
	_banner_hold_ticks = duration_ticks
	_banner_alpha = 1.0
	banner_panel.modulate.a = 1.0
	banner_panel.visible = true


func _format_boss_title(raw_name: String) -> String:
	var words := raw_name.strip_edges().to_lower().split(" ", false)
	var out: PackedStringArray = []
	for w in words:
		if w.is_empty():
			continue
		out.append(w.substr(0, 1).to_upper() + w.substr(1))
	return " ".join(out)


func show_boss_bar(b_name: String, _subtitle: String, current_hp: float, max_hp_val: float) -> void:
	_boss_active = true
	_boss_max_hp = maxf(1.0, max_hp_val)
	_boss_hp = clampf(current_hp, 0.0, _boss_max_hp)
	_boss_trail_ratio = _boss_hp / _boss_max_hp
	_boss_trail_hold = 0
	_boss_dmg_accum = 0.0
	_boss_dmg_hold = 0
	_boss_dmg_alpha = 0.0
	if boss_name_label:
		boss_name_label.text = _format_boss_title(b_name)
	if boss_damage_label:
		boss_damage_label.text = ""
		boss_damage_label.modulate.a = 0.0
	if boss_bar_anchor:
		boss_bar_anchor.visible = true
	_apply_boss_bar()


func update_boss_health(current_hp: float, max_hp_val: float, delta_amount: float = 0.0) -> void:
	_boss_max_hp = maxf(1.0, max_hp_val)
	_boss_hp = clampf(current_hp, 0.0, _boss_max_hp)
	var ratio := _boss_hp / _boss_max_hp
	if delta_amount < 0.0:
		_boss_trail_hold = 14
		if _boss_dmg_hold > 0:
			_boss_dmg_accum += absf(delta_amount)
		else:
			_boss_dmg_accum = absf(delta_amount)
		_boss_dmg_hold = 48
		_boss_dmg_alpha = 1.0
		if boss_damage_label:
			boss_damage_label.text = "%d" % int(roundf(_boss_dmg_accum))
			boss_damage_label.modulate.a = 1.0
	elif ratio > _boss_trail_ratio:
		_boss_trail_ratio = ratio
	_apply_boss_bar()


func hide_boss_bar() -> void:
	_boss_active = false
	if boss_bar_anchor:
		boss_bar_anchor.visible = false


func _apply_boss_bar() -> void:
	var ratio := clampf(_boss_hp / maxf(1.0, _boss_max_hp), 0.0, 1.0)
	if boss_hp_fill:
		boss_hp_fill.anchor_right = ratio
	if boss_hp_trail_fill:
		boss_hp_trail_fill.anchor_right = clampf(_boss_trail_ratio, ratio, 1.0)


func set_health(current_hp: float, max_hp: float, delta_amount: float = 0.0) -> void:
	_max_hp = maxf(1.0, max_hp)
	_hp = clampf(current_hp, 0.0, _max_hp)
	var ratio := _hp / _max_hp

	if delta_amount < 0.0:
		_hp_trail_hold = 12
		if _delta_hold_ticks > 0 and not _delta_is_heal:
			_delta_accum += absf(delta_amount)
		else:
			_delta_accum = absf(delta_amount)
			_delta_is_heal = false
		_delta_hold_ticks = 48
		_delta_alpha = 1.0
		_update_damage_text()
	elif delta_amount > 0.0:
		_hp_trail_ratio = maxf(_hp_trail_ratio, ratio)
		if _delta_hold_ticks > 0 and _delta_is_heal:
			_delta_accum += delta_amount
		else:
			_delta_accum = delta_amount
			_delta_is_heal = true
		_delta_hold_ticks = 42
		_delta_alpha = 1.0
		_update_damage_text()
	else:
		_hp_trail_ratio = ratio

	_apply_hp_bar()


func set_arcane(current_arcane: float, max_arcane: float, spent: bool = false) -> void:
	_max_arcane = maxf(1.0, max_arcane)
	_arcane = clampf(current_arcane, 0.0, _max_arcane)
	var ratio := _arcane / _max_arcane
	if spent:
		_arcane_trail_hold = 10
	elif ratio >= _arcane_trail_ratio:
		_arcane_trail_ratio = ratio
	_apply_arcane_bar()
	_on_inventory_quick_slots_changed()


func set_stamina(current_stamina: float, max_stamina: float, exhausted: bool = false, spent: bool = false) -> void:
	_max_stamina = maxf(1.0, max_stamina)
	_stamina = clampf(current_stamina, 0.0, _max_stamina)
	_stamina_exhausted = exhausted
	var ratio := _stamina / _max_stamina
	if spent:
		_stamina_trail_hold = 8
	elif ratio >= _stamina_trail_ratio:
		_stamina_trail_ratio = ratio
	_apply_stamina_bar()


func set_acuity(current_acuity: float, max_acuity: float, active: bool) -> void:
	_max_acuity = maxf(1.0, max_acuity)
	_acuity = clampf(current_acuity, 0.0, _max_acuity)
	_acuity_active = active
	_apply_acuity_bar()


func set_currencies(withershards: int, coins: int, delta_shards: int = 0, delta_coins: int = 0) -> void:
	if shards_value_label:
		shards_value_label.text = str(withershards)
	if coins_value_label:
		coins_value_label.text = str(coins)

	if delta_shards != 0:
		_shards_delta_accum = (_shards_delta_accum + delta_shards) if _shards_delta_ticks > 0 else delta_shards
		_shards_delta_ticks = 60
		if shards_delta_label:
			shards_delta_label.text = "%+d" % _shards_delta_accum
			shards_delta_label.modulate.a = 1.0

	if delta_coins != 0:
		_coins_delta_accum = (_coins_delta_accum + delta_coins) if _coins_delta_ticks > 0 else delta_coins
		_coins_delta_ticks = 60
		if coins_delta_label:
			coins_delta_label.text = "%+d" % _coins_delta_accum
			coins_delta_label.modulate.a = 1.0


func set_weapon_sheathed(sheathed: bool, mount_type: String = "none") -> void:
	_weapon_sheathed = sheathed
	_weapon_sheath_mount = mount_type
	_apply_weapon_sheathe_visual()


func _apply_weapon_sheathe_visual() -> void:
	if slot_weapon_name:
		slot_weapon_name.modulate.a = 0.56 if _weapon_sheathed else 1.0
	if slot_weapon_tag:
		if _weapon_sheathed:
			slot_weapon_tag.text = "BACK" if _weapon_sheath_mount == "back" else "HIP"
		else:
			slot_weapon_tag.text = "ARM"


func set_equipment_slots(slot_state: Dictionary, current_arcane: float = 100.0) -> void:
	if slot_spell_name:
		var cost := float(slot_state.get("spell_cost", 20.0))
		slot_spell_name.text = str(slot_state.get("spell_name", "NONE"))
		if slot_spell_tag:
			slot_spell_tag.text = "◈ " + str(slot_state.get("spell_type_tag", "ARC"))
		var can_cast := current_arcane >= cost
		slot_spell_name.modulate.a = 1.0 if can_cast else 0.45
		if slot_spell_bar:
			slot_spell_bar.color = slot_state.get("spell_color", Color(0.32, 0.88, 0.96))

	if slot_relic_name:
		var rname := str(slot_state.get("off_hand_name", "NONE"))
		slot_relic_name.text = rname
		slot_relic_name.modulate.a = 1.0 if rname != "NONE" else 0.50
		if slot_relic_bar:
			slot_relic_bar.color = slot_state.get("off_hand_color", Color(0.46, 0.50, 0.52))

	if slot_weapon_name:
		slot_weapon_name.text = str(slot_state.get("main_hand_name", "UNARMED"))
		if slot_weapon_bar:
			slot_weapon_bar.color = slot_state.get("main_hand_color", Color(0.76, 0.74, 0.68))
		_apply_weapon_sheathe_visual()

	if slot_item_name:
		var cnt := int(slot_state.get("consumable_count", 0))
		slot_item_name.text = str(slot_state.get("consumable_name", "NONE"))
		slot_item_name.modulate.a = 1.0 if cnt > 0 else 0.44
		if slot_item_count:
			slot_item_count.text = "x%d" % cnt
			slot_item_count.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82) if cnt > 0 else Color(0.84, 0.36, 0.32))
		if slot_item_bar:
			slot_item_bar.color = slot_state.get("consumable_color", Color(0.86, 0.30, 0.28))


func _refresh_key_hints() -> void:
	if slot_spell_key:
		slot_spell_key.text = "↑" if _using_gamepad else "1 / 5"
	if slot_weapon_key:
		slot_weapon_key.text = "→" if _using_gamepad else "2"
	if slot_item_key:
		slot_item_key.text = "↓ / X" if _using_gamepad else "3 / R"
	if slot_relic_key:
		slot_relic_key.text = "←" if _using_gamepad else "4"
	if equip_hint_label:
		equip_hint_label.text = "[Start] Inventory  ·  [Hold ↑] Cycle Spell" if _using_gamepad else "[I] Inventory  ·  [5/T] Cycle Spell"


func _apply_combat_state() -> void:
	if stance_label == null:
		return
	var roll_hint := "[B] Roll/Sprint · [L3] Crouch" if _using_gamepad else "[Shift] Roll/Sprint · [C] Crouch"
	if _in_combat:
		stance_label.text = "⚔ IN COMBAT  ·  %s" % roll_hint
		stance_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34, 0.98))
	else:
		stance_label.text = "◎ EXPLORING  ·  %s" % roll_hint
		stance_label.add_theme_color_override("font_color", Color(0.72, 0.84, 0.78, 0.88))


func _update_damage_text() -> void:
	if damage_label == null:
		return
	var amt := int(roundf(_delta_accum))
	if _delta_is_heal:
		damage_label.text = "+%d" % amt
		damage_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.64))
	else:
		damage_label.text = "-%d" % amt
		damage_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34))
	damage_label.modulate.a = _delta_alpha


func _apply_all_bars() -> void:
	_apply_hp_bar()
	_apply_arcane_bar()
	_apply_stamina_bar()
	_apply_acuity_bar()


func _apply_hp_bar() -> void:
	var ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	if hp_fill:
		hp_fill.anchor_right = ratio
	if hp_trail_fill:
		hp_trail_fill.anchor_right = clampf(_hp_trail_ratio, ratio, 1.0)
	if hp_value_label:
		hp_value_label.text = "%d / %d" % [int(ceilf(_hp)), int(roundf(_max_hp))]


func _apply_arcane_bar() -> void:
	var ratio := clampf(_arcane / maxf(1.0, _max_arcane), 0.0, 1.0)
	if arcane_fill:
		arcane_fill.anchor_right = ratio
	if arcane_trail_fill:
		arcane_trail_fill.anchor_right = clampf(_arcane_trail_ratio, ratio, 1.0)
	if arcane_value_label:
		arcane_value_label.text = "%d / %d" % [int(floorf(_arcane)), int(roundf(_max_arcane))]


func _apply_stamina_bar() -> void:
	var ratio := clampf(_stamina / maxf(1.0, _max_stamina), 0.0, 1.0)
	if stamina_fill:
		stamina_fill.anchor_right = ratio
		if _stamina_exhausted:
			stamina_fill.color = Color(0.80, 0.38, 0.18, 1.0)
		elif _acuity_active:
			stamina_fill.color = Color(0.42, 0.84, 0.52, 1.0)
		else:
			stamina_fill.color = Color(0.24, 0.66, 0.36, 1.0)
	if stamina_trail_fill:
		stamina_trail_fill.anchor_right = clampf(_stamina_trail_ratio, ratio, 1.0)
	if stamina_title_label:
		stamina_title_label.text = "▸ STAMINA · EXHAUSTED" if _stamina_exhausted else "▸ STAMINA"
		stamina_title_label.add_theme_color_override("font_color", Color(0.98, 0.58, 0.34) if _stamina_exhausted else Color(0.80, 0.88, 0.78, 0.94))
	if stamina_value_label:
		stamina_value_label.text = "%d / %d" % [int(floorf(_stamina)), int(roundf(_max_stamina))]


func _apply_acuity_bar() -> void:
	var ratio := clampf(_acuity / maxf(1.0, _max_acuity), 0.0, 1.0)
	if acuity_fill:
		acuity_fill.anchor_right = ratio
		if _acuity_active:
			var pulse := 0.5 + 0.5 * sin(float(_pulse_tick) * 0.42)
			acuity_fill.color = Color(0.88, 0.78, 0.38).lerp(Color(1.0, 0.97, 0.80), pulse)
		else:
			acuity_fill.color = Color(0.84, 0.74, 0.36, 1.0)
	if _acuity_frame_style:
		_acuity_frame_style.border_color = Color(1.0, 0.94, 0.62, 0.98) if _acuity_active else Color(0.74, 0.66, 0.36, 0.80)
	if acuity_title_label:
		acuity_title_label.text = "◈ ACUITY · UNBROKEN" if _acuity_active else "◈ ACUITY"
		acuity_title_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.64) if _acuity_active else Color(0.92, 0.86, 0.62, 0.94))
	if acuity_value_label:
		acuity_value_label.text = "STAGGER+" if _acuity_active else "%d%%" % int(roundf(ratio * 100.0))


func _physics_process(delta: float) -> void:
	_pulse_tick += 1

	var hp_r := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	if _hp_trail_ratio > hp_r:
		if _hp_trail_hold > 0:
			_hp_trail_hold -= 1
		else:
			_hp_trail_ratio = move_toward(_hp_trail_ratio, hp_r, 0.55 * delta)
			_apply_hp_bar()
	elif _hp_trail_ratio < hp_r:
		_hp_trail_ratio = hp_r
		_apply_hp_bar()

	var arc_r := clampf(_arcane / maxf(1.0, _max_arcane), 0.0, 1.0)
	if _arcane_trail_ratio > arc_r:
		if _arcane_trail_hold > 0:
			_arcane_trail_hold -= 1
		else:
			_arcane_trail_ratio = move_toward(_arcane_trail_ratio, arc_r, 0.70 * delta)
			_apply_arcane_bar()
	elif _arcane_trail_ratio < arc_r:
		_arcane_trail_ratio = arc_r
		_apply_arcane_bar()

	var sta_r := clampf(_stamina / maxf(1.0, _max_stamina), 0.0, 1.0)
	if _stamina_trail_ratio > sta_r:
		if _stamina_trail_hold > 0:
			_stamina_trail_hold -= 1
		else:
			_stamina_trail_ratio = move_toward(_stamina_trail_ratio, sta_r, 0.85 * delta)
			_apply_stamina_bar()
	elif _stamina_trail_ratio < sta_r:
		_stamina_trail_ratio = sta_r
		_apply_stamina_bar()

	if _acuity_active:
		_apply_acuity_bar()

	if _delta_hold_ticks > 0:
		_delta_hold_ticks -= 1
	elif _delta_alpha > 0.0:
		_delta_alpha = move_toward(_delta_alpha, 0.0, 2.4 * delta)
		if damage_label:
			damage_label.modulate.a = _delta_alpha
			if _delta_alpha <= 0.001:
				damage_label.text = ""
				_delta_accum = 0.0

	if _shards_delta_ticks > 0:
		_shards_delta_ticks -= 1
		if _shards_delta_ticks == 0 and shards_delta_label:
			shards_delta_label.text = ""
			_shards_delta_accum = 0
	if _coins_delta_ticks > 0:
		_coins_delta_ticks -= 1
		if _coins_delta_ticks == 0 and coins_delta_label:
			coins_delta_label.text = ""
			_coins_delta_accum = 0

	if banner_panel and banner_panel.visible:
		if _banner_hold_ticks > 0:
			_banner_hold_ticks -= 1
		else:
			_banner_alpha = move_toward(_banner_alpha, 0.0, 1.8 * delta)
			banner_panel.modulate.a = _banner_alpha
			if _banner_alpha <= 0.001:
				banner_panel.visible = false

	if _boss_active:
		var br := clampf(_boss_hp / maxf(1.0, _boss_max_hp), 0.0, 1.0)
		if _boss_trail_ratio > br:
			if _boss_trail_hold > 0:
				_boss_trail_hold -= 1
			else:
				_boss_trail_ratio = move_toward(_boss_trail_ratio, br, 0.45 * delta)
				_apply_boss_bar()
		elif _boss_trail_ratio < br:
			_boss_trail_ratio = br
			_apply_boss_bar()
		if _boss_dmg_hold > 0:
			_boss_dmg_hold -= 1
		elif _boss_dmg_alpha > 0.0:
			_boss_dmg_alpha = move_toward(_boss_dmg_alpha, 0.0, 2.2 * delta)
			if boss_damage_label:
				boss_damage_label.modulate.a = _boss_dmg_alpha
				if _boss_dmg_alpha <= 0.001:
					boss_damage_label.text = ""
					_boss_dmg_accum = 0.0
