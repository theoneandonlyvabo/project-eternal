extends CanvasLayer

@onready var root_control: Control = $Root
@onready var lock_on_reticle: LockOnReticle = $Root/LockOnReticle
@onready var safe_margin: MarginContainer = $Root/SafeMargin

# TOP-LEFT: Borderless Elden Ring x Witcher 3 Medallion + Tapered Medieval Bars
@onready var vital_bars: MedievalVitalBars = $Root/SafeMargin/HudFrame/TopLeft

# TOP-RIGHT: Witcher 3 Circular Minimap + Floating Zone & Quest Text
@onready var minimap_widget: MinimapWidget = $Root/SafeMargin/HudFrame/TopRight/VBox/MinimapWidget
@onready var zone_label: Label = $Root/SafeMargin/HudFrame/TopRight/VBox/ZoneLabel
@onready var objective_box: VBoxContainer = $Root/SafeMargin/HudFrame/TopRight/VBox/ObjectiveBox
@onready var quest_rule: TextureRect = $Root/SafeMargin/HudFrame/TopRight/VBox/ObjectiveBox/QuestRule
@onready var quest_title_label: Label = $Root/SafeMargin/HudFrame/TopRight/VBox/ObjectiveBox/QuestTitle
@onready var quest_objective_label: Label = $Root/SafeMargin/HudFrame/TopRight/VBox/ObjectiveBox/QuestObjective

# BOTTOM-LEFT: Witcher 3 Borderless Quick-Slot Stack
@onready var weapon_key_badge: PanelContainer = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/WeaponRow/KeyBadge
@onready var weapon_key_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/WeaponRow/KeyBadge/KeyLabel
@onready var weapon_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/WeaponRow/Icon
@onready var weapon_name_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/WeaponRow/NameLabel
@onready var weapon_tag_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/WeaponRow/TagLabel

@onready var spell_key_badge: PanelContainer = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/SpellRow/KeyBadge
@onready var spell_key_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/SpellRow/KeyBadge/KeyLabel
@onready var spell_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/SpellRow/Icon
@onready var spell_name_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/SpellRow/NameLabel

@onready var item_key_badge: PanelContainer = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/ItemRow/KeyBadge
@onready var item_key_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/ItemRow/KeyBadge/KeyLabel
@onready var item_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/ItemRow/Icon
@onready var item_count_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/ItemRow/CountLabel
@onready var item_name_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/ItemRow/NameLabel

@onready var relic_key_badge: PanelContainer = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/RelicRow/KeyBadge
@onready var relic_key_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/RelicRow/KeyBadge/KeyLabel
@onready var relic_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/RelicRow/Icon
@onready var relic_name_label: Label = $Root/SafeMargin/HudFrame/BottomLeft/QuickStack/RelicRow/NameLabel

# BOTTOM-RIGHT: Elden Ring Minimalist Currency Strips
@onready var shards_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/ShardsStrip/Row/Icon
@onready var shards_delta_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/ShardsStrip/Row/DeltaLabel
@onready var shards_value_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/ShardsStrip/Row/ValueLabel
@onready var coins_icon: TextureRect = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/CoinsStrip/Row/Icon
@onready var coins_delta_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/CoinsStrip/Row/DeltaLabel
@onready var coins_value_label: Label = $Root/SafeMargin/HudFrame/BottomRight/CurrencyStack/CoinsStrip/Row/ValueLabel

# BOTTOM-CENTER: Elden Ring Boss Health Bar + TOP-CENTER Atmospheric Event Banner
@onready var boss_bar_anchor: Control = $Root/SafeMargin/HudFrame/BossBarAnchor
@onready var boss_name_label: Label = $Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/HeaderRow/BossNameLabel
@onready var boss_damage_label: Label = $Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/HeaderRow/BossDamageLabel
@onready var boss_bar: MedievalBossBar = $Root/SafeMargin/HudFrame/BossBarAnchor/BossPanel/VBox/BossBar
@onready var banner_panel: PanelContainer = $Root/SafeMargin/HudFrame/TopCenter/BannerPanel
@onready var banner_label: Label = $Root/SafeMargin/HudFrame/TopCenter/BannerPanel/BannerLabel

const BASE_EDGE_MARGIN: int = 24

# Vital states
var _max_hp: float = 100.0
var _hp: float = 100.0
var _hp_trail_ratio: float = 1.0
var _hp_trail_hold: int = 0

var _max_stamina: float = 120.0
var _stamina: float = 120.0
var _stamina_trail_ratio: float = 1.0
var _stamina_trail_hold: int = 0

var _max_arcane: float = 80.0
var _arcane: float = 80.0
var _arcane_trail_ratio: float = 1.0
var _arcane_trail_hold: int = 0

var _max_acuity: float = 100.0
var _acuity: float = 0.0
var _acuity_active: bool = false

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

# Boss bar state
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
var _bound_player: Node = null
var _bound_quests: QuestSystem = null


func _ready() -> void:
	# Assign HD battle-worn icons & filigree divider textures with mipmapped linear filtering
	for ico in [quest_rule, shards_icon, coins_icon, weapon_icon, spell_icon, item_icon, relic_icon]:
		MedievalUIStyle.apply_hd_icon_filter(ico)
	if quest_rule:
		quest_rule.texture = MedievalUIStyle.get_tex("res://assets/ui/divider_filigree.png")
	if shards_icon:
		shards_icon.texture = MedievalUIStyle.get_icon("icon_withershard")
	if coins_icon:
		coins_icon.texture = MedievalUIStyle.get_icon("icon_coin")
	if weapon_icon:
		weapon_icon.texture = MedievalUIStyle.get_icon("icon_sword")
	if spell_icon:
		spell_icon.texture = MedievalUIStyle.get_icon("icon_spell_proj")
	if item_icon:
		item_icon.texture = MedievalUIStyle.get_icon("icon_vial_crimson")
	if relic_icon:
		relic_icon.texture = MedievalUIStyle.get_icon("icon_talisman")

	# Ensure every unboxed floating HUD label carries a crisp subtle drop shadow
	for fl in [zone_label, quest_title_label, quest_objective_label, weapon_name_label, weapon_tag_label, spell_name_label, item_count_label, item_name_label, relic_name_label, boss_name_label, boss_damage_label]:
		MedievalUIStyle.apply_floating_shadow(fl)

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

	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(_apply_safe_area)
		_apply_safe_area.call_deferred()

	_sync_vital_bars()
	_refresh_key_hints()


func bind_player(player: Node, inv: InventorySystem, quests: QuestSystem = null) -> void:
	_bound_player = player
	_bound_quests = quests
	if player:
		if player.has_signal("health_changed") and not player.health_changed.is_connected(set_health):
			player.health_changed.connect(set_health)
		if player.has_signal("stamina_changed") and not player.stamina_changed.is_connected(set_stamina):
			player.stamina_changed.connect(set_stamina)
		if player.has_signal("arcane_changed") and not player.arcane_changed.is_connected(set_arcane):
			player.arcane_changed.connect(set_arcane)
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
	if _bound_quests:
		if not _bound_quests.quests_changed.is_connected(_refresh_quest_tracker):
			_bound_quests.quests_changed.connect(_refresh_quest_tracker)
		_refresh_quest_tracker()


func _refresh_quest_tracker() -> void:
	if objective_box == null or _bound_quests == null:
		return
	var data := _bound_quests.get_hud_tracker_data()
	var show_q := bool(data.get("visible", false))
	objective_box.visible = show_q
	if show_q:
		if quest_title_label:
			quest_title_label.text = str(data.get("title", "")).to_upper()
		if quest_objective_label:
			quest_objective_label.text = str(data.get("objective", ""))


func set_tracked_objective(title_text: String, objective_text: String, show_panel: bool = true) -> void:
	if objective_box == null:
		return
	objective_box.visible = show_panel
	if quest_title_label:
		quest_title_label.text = title_text.to_upper()
	if quest_objective_label:
		quest_objective_label.text = objective_text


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


func set_combat_state(in_combat: bool) -> void:
	if _in_combat == in_combat:
		return
	_in_combat = in_combat
	_sync_vital_bars()


func set_lock_target(target: Node3D, cam: Camera3D) -> void:
	if lock_on_reticle:
		lock_on_reticle.set_lock_target(target, cam)


func set_zone_name(text: String) -> void:
	if zone_label:
		zone_label.text = text.to_upper()


func update_minimap(player: Node3D, visual_yaw: float, cam_fwd_3d: Vector3) -> void:
	if minimap_widget:
		minimap_widget.set_tracking_target(player, visual_yaw, cam_fwd_3d)


func show_banner(text: String, tint: Color = Color(0.78, 0.72, 0.59), duration_ticks: int = 75) -> void:
	if banner_panel == null or banner_label == null:
		return
	banner_label.text = text.to_upper()
	banner_label.add_theme_color_override("font_color", tint.lerp(MedievalUIStyle.COL_GOLD_BRIGHT, 0.40))
	_banner_hold_ticks = duration_ticks
	_banner_alpha = 1.0
	banner_panel.modulate.a = 1.0
	banner_panel.visible = true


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
		boss_name_label.text = MedievalUIStyle.format_title_case(b_name)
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
	if boss_bar:
		var ratio := clampf(_boss_hp / maxf(1.0, _boss_max_hp), 0.0, 1.0)
		boss_bar.set_ratios(ratio, _boss_trail_ratio)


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
		_delta_hold_ticks = 45
		_delta_alpha = 1.0
		_sync_delta_visual()
	elif delta_amount > 0.0:
		_hp_trail_ratio = maxf(_hp_trail_ratio, ratio)
		if _delta_hold_ticks > 0 and _delta_is_heal:
			_delta_accum += delta_amount
		else:
			_delta_accum = delta_amount
			_delta_is_heal = true
		_delta_hold_ticks = 40
		_delta_alpha = 1.0
		_sync_delta_visual()
	else:
		_hp_trail_ratio = ratio

	_sync_vital_bars()


func set_stamina(current_stamina: float, max_stamina_val: float, spent: bool = false) -> void:
	_max_stamina = maxf(1.0, max_stamina_val)
	_stamina = clampf(current_stamina, 0.0, _max_stamina)
	var ratio := _stamina / _max_stamina
	if spent:
		_stamina_trail_hold = 8
	elif ratio >= _stamina_trail_ratio:
		_stamina_trail_ratio = ratio
	_sync_vital_bars()


func set_arcane(current_arcane: float, max_arcane: float, spent: bool = false) -> void:
	_max_arcane = maxf(1.0, max_arcane)
	_arcane = clampf(current_arcane, 0.0, _max_arcane)
	var ratio := _arcane / _max_arcane
	if spent:
		_arcane_trail_hold = 10
	elif ratio >= _arcane_trail_ratio:
		_arcane_trail_ratio = ratio
	_sync_vital_bars()
	_on_inventory_quick_slots_changed()


func set_acuity(current_acuity: float, max_acuity: float, active: bool) -> void:
	_max_acuity = maxf(1.0, max_acuity)
	_acuity = clampf(current_acuity, 0.0, _max_acuity)
	_acuity_active = active
	_sync_vital_bars()


func set_currencies(withershards: int, coins: int, delta_shards: int = 0, delta_coins: int = 0) -> void:
	if shards_value_label:
		shards_value_label.text = MedievalUIStyle.format_number(withershards)
	if coins_value_label:
		coins_value_label.text = MedievalUIStyle.format_number(coins)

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
	if weapon_name_label:
		weapon_name_label.modulate.a = 0.62 if _weapon_sheathed else 1.0
	if weapon_icon:
		weapon_icon.modulate.a = 0.62 if _weapon_sheathed else 1.0
	if weapon_tag_label:
		if _weapon_sheathed:
			weapon_tag_label.text = "(Back)" if _weapon_sheath_mount == "back" else "(Hip)"
		else:
			weapon_tag_label.text = ""


func set_equipment_slots(slot_state: Dictionary, current_arcane: float = 100.0) -> void:
	# Main-Hand Armament
	var main_id := str(slot_state.get("main_hand_id", ""))
	if weapon_name_label:
		weapon_name_label.text = MedievalUIStyle.format_title_case(str(slot_state.get("main_hand_name", "Unarmed")))
	if weapon_icon:
		weapon_icon.texture = MedievalUIStyle.get_item_icon(main_id, {"slot": "main_hand"})
	_apply_weapon_sheathe_visual()

	# Active Arcane Spell
	var cost := float(slot_state.get("spell_cost", 20.0))
	var can_cast := current_arcane >= cost
	if spell_name_label:
		spell_name_label.text = MedievalUIStyle.format_title_case(str(slot_state.get("spell_name", "None")))
		spell_name_label.modulate.a = 1.0 if can_cast else 0.48
	if spell_icon:
		spell_icon.texture = MedievalUIStyle.get_spell_icon(str(slot_state.get("spell_type_tag", "PROJ")))
		spell_icon.modulate.a = 1.0 if can_cast else 0.48

	# Quick Consumable (Witcher 3 rhythm: count + item name)
	var cons_id := str(slot_state.get("consumable_id", ""))
	var cnt := int(slot_state.get("consumable_count", 0))
	if item_name_label:
		item_name_label.text = MedievalUIStyle.format_title_case(str(slot_state.get("consumable_name", "None")))
		item_name_label.modulate.a = 1.0 if cnt > 0 else 0.45
	if item_icon:
		item_icon.texture = MedievalUIStyle.get_item_icon(cons_id, {"slot": "consumable"})
		item_icon.modulate.a = 1.0 if cnt > 0 else 0.45
	if item_count_label:
		item_count_label.text = str(cnt)
		item_count_label.add_theme_color_override("font_color", MedievalUIStyle.COL_GOLD_TITLE if cnt > 0 else MedievalUIStyle.COL_CRIMSON_TEXT)

	# Active Talisman
	var tal_id := str(slot_state.get("talisman_id", slot_state.get("off_hand_id", "")))
	var tal_raw := str(slot_state.get("talisman_name", slot_state.get("off_hand_name", "NONE")))
	var has_tal := not tal_id.is_empty() and tal_raw != "NONE"
	if relic_name_label:
		relic_name_label.text = MedievalUIStyle.format_title_case(tal_raw) if has_tal else "—"
		relic_name_label.modulate.a = 0.96 if has_tal else 0.42
	if relic_icon:
		relic_icon.texture = MedievalUIStyle.get_item_icon(tal_id, {"slot": "talisman"}) if has_tal else MedievalUIStyle.get_icon("icon_talisman")
		relic_icon.modulate.a = 0.96 if has_tal else 0.36


func _refresh_key_hints() -> void:
	var badge_var := &"KeyBadgePad" if _using_gamepad else &"KeyBadgeKB"
	for b in [weapon_key_badge, spell_key_badge, item_key_badge, relic_key_badge]:
		if b:
			b.theme_type_variation = badge_var
	if weapon_key_label:
		weapon_key_label.text = "→" if _using_gamepad else "2"
	if spell_key_label:
		spell_key_label.text = "↑" if _using_gamepad else "1"
	if item_key_label:
		item_key_label.text = "↓" if _using_gamepad else "R"
	if relic_key_label:
		relic_key_label.text = "←" if _using_gamepad else "4"


func _sync_vital_bars() -> void:
	if vital_bars == null:
		return
	vital_bars.set_values(
		_hp / maxf(1.0, _max_hp),
		_hp_trail_ratio,
		_stamina / maxf(1.0, _max_stamina),
		_stamina_trail_ratio,
		_arcane / maxf(1.0, _max_arcane),
		_arcane_trail_ratio,
		_acuity / maxf(1.0, _max_acuity),
		_acuity_active,
		_in_combat
	)


func _sync_delta_visual() -> void:
	if vital_bars == null:
		return
	if _delta_alpha <= 0.005:
		vital_bars.set_delta("", false, 0.0)
	else:
		var amt := int(roundf(_delta_accum))
		var txt := ("+%d" % amt) if _delta_is_heal else ("-%d" % amt)
		vital_bars.set_delta(txt, _delta_is_heal, _delta_alpha)


func _physics_process(delta: float) -> void:
	var dirty_vitals := false
	var hp_r := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	if _hp_trail_ratio > hp_r:
		if _hp_trail_hold > 0:
			_hp_trail_hold -= 1
		else:
			_hp_trail_ratio = move_toward(_hp_trail_ratio, hp_r, 0.55 * delta)
			dirty_vitals = true
	elif _hp_trail_ratio < hp_r:
		_hp_trail_ratio = hp_r
		dirty_vitals = true

	var sta_r := clampf(_stamina / maxf(1.0, _max_stamina), 0.0, 1.0)
	if _stamina_trail_ratio > sta_r:
		if _stamina_trail_hold > 0:
			_stamina_trail_hold -= 1
		else:
			_stamina_trail_ratio = move_toward(_stamina_trail_ratio, sta_r, 0.85 * delta)
			dirty_vitals = true
	elif _stamina_trail_ratio < sta_r:
		_stamina_trail_ratio = sta_r
		dirty_vitals = true

	var arc_r := clampf(_arcane / maxf(1.0, _max_arcane), 0.0, 1.0)
	if _arcane_trail_ratio > arc_r:
		if _arcane_trail_hold > 0:
			_arcane_trail_hold -= 1
		else:
			_arcane_trail_ratio = move_toward(_arcane_trail_ratio, arc_r, 0.70 * delta)
			dirty_vitals = true
	elif _arcane_trail_ratio < arc_r:
		_arcane_trail_ratio = arc_r
		dirty_vitals = true

	if dirty_vitals:
		_sync_vital_bars()

	if _delta_hold_ticks > 0:
		_delta_hold_ticks -= 1
	elif _delta_alpha > 0.0:
		_delta_alpha = move_toward(_delta_alpha, 0.0, 2.4 * delta)
		if _delta_alpha <= 0.001:
			_delta_alpha = 0.0
			_delta_accum = 0.0
		_sync_delta_visual()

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
