extends CanvasLayer

const HP_BAR_WIDTH: float = 276.0
const ARCANE_BAR_WIDTH: float = 236.0
const STAMINA_BAR_WIDTH: float = 252.0
const RAGE_BAR_WIDTH: float = 216.0

@onready var root_control: Control = $Root

# TOP-LEFT: Vitals (HP, Arcane, Stamina, Rage)
@onready var hp_value_label: Label = $Root/TopLeft/VBox/HPHeader/HPValueLabel
@onready var hp_frame: Panel = $Root/TopLeft/VBox/HPFrame
@onready var hp_trail_fill: ColorRect = $Root/TopLeft/VBox/HPFrame/TrailFill
@onready var hp_fill: ColorRect = $Root/TopLeft/VBox/HPFrame/HPFill
@onready var damage_label: Label = $Root/TopLeft/VBox/HPHeader/DamageLabel

@onready var arcane_value_label: Label = $Root/TopLeft/VBox/ArcaneHeader/ArcaneValueLabel
@onready var arcane_frame: Panel = $Root/TopLeft/VBox/ArcaneFrame
@onready var arcane_trail_fill: ColorRect = $Root/TopLeft/VBox/ArcaneFrame/TrailFill
@onready var arcane_fill: ColorRect = $Root/TopLeft/VBox/ArcaneFrame/ArcaneFill

@onready var stamina_title_label: Label = $Root/TopLeft/VBox/StaminaHeader/TitleLabel
@onready var stamina_value_label: Label = $Root/TopLeft/VBox/StaminaHeader/StaminaValueLabel
@onready var stamina_frame: Panel = $Root/TopLeft/VBox/StaminaFrame
@onready var stamina_trail_fill: ColorRect = $Root/TopLeft/VBox/StaminaFrame/TrailFill
@onready var stamina_fill: ColorRect = $Root/TopLeft/VBox/StaminaFrame/StaminaFill

@onready var rage_title_label: Label = $Root/TopLeft/VBox/RageHeader/TitleLabel
@onready var rage_value_label: Label = $Root/TopLeft/VBox/RageHeader/RageValueLabel
@onready var rage_frame: Panel = $Root/TopLeft/VBox/RageFrame
@onready var rage_fill: ColorRect = $Root/TopLeft/VBox/RageFrame/RageFill
@onready var stance_label: Label = $Root/TopLeft/VBox/StanceLabel

# TOP-RIGHT: Minimap
@onready var minimap_frame: PanelContainer = $Root/TopRight/VBox/MinimapFrame
@onready var minimap_widget: MinimapWidget = $Root/TopRight/VBox/MinimapFrame/MinimapWidget
@onready var zone_label: Label = $Root/TopRight/VBox/ZoneLabel

# BOTTOM-LEFT: Equipments Cross HUD
@onready var slot_spell_panel: PanelContainer = $Root/BottomLeft/VBox/CrossGrid/SpellSlot
@onready var slot_spell_key: Label = $Root/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/TopRow/KeyLabel
@onready var slot_spell_name: Label = $Root/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/NameLabel
@onready var slot_spell_bar: ColorRect = $Root/BottomLeft/VBox/CrossGrid/SpellSlot/VBox/AccentBar

@onready var slot_relic_panel: PanelContainer = $Root/BottomLeft/VBox/CrossGrid/RelicSlot
@onready var slot_relic_key: Label = $Root/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/TopRow/KeyLabel
@onready var slot_relic_name: Label = $Root/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/NameLabel
@onready var slot_relic_bar: ColorRect = $Root/BottomLeft/VBox/CrossGrid/RelicSlot/VBox/AccentBar

@onready var slot_weapon_panel: PanelContainer = $Root/BottomLeft/VBox/CrossGrid/WeaponSlot
@onready var slot_weapon_key: Label = $Root/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/TopRow/KeyLabel
@onready var slot_weapon_name: Label = $Root/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/NameLabel
@onready var slot_weapon_bar: ColorRect = $Root/BottomLeft/VBox/CrossGrid/WeaponSlot/VBox/AccentBar

@onready var slot_item_panel: PanelContainer = $Root/BottomLeft/VBox/CrossGrid/ItemSlot
@onready var slot_item_key: Label = $Root/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/TopRow/KeyLabel
@onready var slot_item_count: Label = $Root/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/TopRow/CountLabel
@onready var slot_item_name: Label = $Root/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/NameLabel
@onready var slot_item_bar: ColorRect = $Root/BottomLeft/VBox/CrossGrid/ItemSlot/VBox/AccentBar

@onready var equip_hint_label: Label = $Root/BottomLeft/VBox/EquipHintLabel

# BOTTOM-RIGHT: Withershards & Coins
@onready var currency_panel: PanelContainer = $Root/BottomRight/CurrencyPanel
@onready var shards_value_label: Label = $Root/BottomRight/CurrencyPanel/VBox/ShardsRow/ValueLabel
@onready var shards_delta_label: Label = $Root/BottomRight/CurrencyPanel/VBox/ShardsRow/DeltaLabel
@onready var coins_value_label: Label = $Root/BottomRight/CurrencyPanel/VBox/CoinsRow/ValueLabel
@onready var coins_delta_label: Label = $Root/BottomRight/CurrencyPanel/VBox/CoinsRow/DeltaLabel

# TOP-CENTER: Atmospheric Event Banner (Shrine Kindled / Rage Unleashed / Loot)
@onready var banner_panel: PanelContainer = $Root/TopCenter/BannerPanel
@onready var banner_label: Label = $Root/TopCenter/BannerPanel/BannerLabel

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

var _max_rage: float = 100.0
var _rage: float = 0.0
var _rage_active: bool = false
var _pulse_tick: int = 0

# Rolling HP damage/heal delta
var _delta_accum: float = 0.0
var _delta_is_heal: bool = false
var _delta_hold_ticks: int = 0
var _delta_alpha: float = 0.0

# Rolling Currency deltas
var _shards_delta_accum: int = 0
var _shards_delta_ticks: int = 0
var _coins_delta_accum: int = 0
var _coins_delta_ticks: int = 0

# Banner fade
var _banner_hold_ticks: int = 0
var _banner_alpha: float = 0.0

var _using_gamepad: bool = false
var _in_combat: bool = false
var _rage_frame_style: StyleBoxFlat
var _normal_frame_border: Color = Color(0.64, 0.58, 0.44, 0.78)


func _ready() -> void:
	_build_styles()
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
	_apply_all_bars()
	_refresh_key_hints()
	_apply_combat_state()


func _build_styles() -> void:
	for bar_f in [hp_frame, arcane_frame, stamina_frame]:
		if bar_f:
			bar_f.add_theme_stylebox_override("panel", _make_bar_style(_normal_frame_border))
	if rage_frame:
		_rage_frame_style = _make_bar_style(Color(0.76, 0.42, 0.24, 0.85))
		rage_frame.add_theme_stylebox_override("panel", _rage_frame_style)

	var frame_box := StyleBoxFlat.new()
	frame_box.bg_color = Color(0.036, 0.044, 0.052, 0.88)
	frame_box.border_color = Color(0.66, 0.58, 0.40, 0.76)
	frame_box.set_border_width_all(1)
	frame_box.set_corner_radius_all(3)
	frame_box.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	frame_box.shadow_size = 6
	frame_box.shadow_offset = Vector2(0.0, 2.0)

	if minimap_frame:
		var mm_style := frame_box.duplicate() as StyleBoxFlat
		mm_style.content_margin_left = 4.0
		mm_style.content_margin_right = 4.0
		mm_style.content_margin_top = 4.0
		mm_style.content_margin_bottom = 4.0
		minimap_frame.add_theme_stylebox_override("panel", mm_style)

	if currency_panel:
		var cur_style := frame_box.duplicate() as StyleBoxFlat
		cur_style.content_margin_left = 14.0
		cur_style.content_margin_right = 14.0
		cur_style.content_margin_top = 9.0
		cur_style.content_margin_bottom = 9.0
		currency_panel.add_theme_stylebox_override("panel", cur_style)

	var slot_style := frame_box.duplicate() as StyleBoxFlat
	slot_style.bg_color = Color(0.042, 0.050, 0.060, 0.88)
	slot_style.border_color = Color(0.56, 0.52, 0.40, 0.72)
	slot_style.content_margin_left = 6.0
	slot_style.content_margin_right = 6.0
	slot_style.content_margin_top = 5.0
	slot_style.content_margin_bottom = 5.0
	for sp in [slot_spell_panel, slot_relic_panel, slot_weapon_panel, slot_item_panel]:
		if sp:
			sp.add_theme_stylebox_override("panel", slot_style)

	if banner_panel:
		var b_style := StyleBoxFlat.new()
		b_style.bg_color = Color(0.032, 0.042, 0.050, 0.88)
		b_style.border_color = Color(0.84, 0.72, 0.40, 0.82)
		b_style.set_border_width_all(1)
		b_style.set_corner_radius_all(2)
		b_style.content_margin_left = 22.0
		b_style.content_margin_right = 22.0
		b_style.content_margin_top = 8.0
		b_style.content_margin_bottom = 8.0
		banner_panel.add_theme_stylebox_override("panel", b_style)


func _make_bar_style(border_col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.050, 0.056, 0.064, 0.90)
	s.border_color = border_col
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0.0, 2.0)
	return s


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


func _apply_combat_state() -> void:
	if stance_label == null:
		return
	var btn := "B" if _using_gamepad else "C / Ctrl"
	if _in_combat:
		stance_label.text = "⚔ IN COMBAT  ·  [%s] ROLL" % btn
		stance_label.add_theme_color_override("font_color", Color(1.0, 0.54, 0.34, 0.96))
	else:
		stance_label.text = "EXPLORING  ·  [%s] CROUCH" % btn
		stance_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.74, 0.80))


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


func set_rage(current_rage: float, max_rage: float, active: bool) -> void:
	_max_rage = maxf(1.0, max_rage)
	_rage = clampf(current_rage, 0.0, _max_rage)
	_rage_active = active
	_apply_rage_bar()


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


func set_equipment_slots(slot_state: Dictionary, current_arcane: float = 100.0) -> void:
	if slot_spell_name:
		var cost := float(slot_state.get("spell_cost", 20.0))
		slot_spell_name.text = str(slot_state.get("spell_name", "NONE"))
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

	if slot_item_name:
		var cnt := int(slot_state.get("consumable_count", 0))
		slot_item_name.text = str(slot_state.get("consumable_name", "NONE"))
		slot_item_name.modulate.a = 1.0 if cnt > 0 else 0.42
		if slot_item_count:
			slot_item_count.text = "x%d" % cnt
			slot_item_count.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82) if cnt > 0 else Color(0.68, 0.34, 0.32))
		if slot_item_bar:
			slot_item_bar.color = slot_state.get("consumable_color", Color(0.86, 0.30, 0.28))


func _refresh_key_hints() -> void:
	if slot_spell_key:
		slot_spell_key.text = "↑" if _using_gamepad else "1"
	if slot_weapon_key:
		slot_weapon_key.text = "→" if _using_gamepad else "2"
	if slot_item_key:
		slot_item_key.text = "↓ / X" if _using_gamepad else "3 / R"
	if slot_relic_key:
		slot_relic_key.text = "←" if _using_gamepad else "4"
	if equip_hint_label:
		equip_hint_label.text = "[Start] Inventory" if _using_gamepad else "[I] Inventory"


func _update_damage_text() -> void:
	if damage_label == null:
		return
	var amt := int(roundf(_delta_accum))
	if _delta_is_heal:
		damage_label.text = "+%d" % amt
		damage_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.64))
	else:
		damage_label.text = "-%d" % amt
		damage_label.add_theme_color_override("font_color", Color(1.0, 0.40, 0.34))
	damage_label.modulate.a = _delta_alpha


func _apply_all_bars() -> void:
	_apply_hp_bar()
	_apply_arcane_bar()
	_apply_stamina_bar()
	_apply_rage_bar()


func _apply_hp_bar() -> void:
	var ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	var inner_w := HP_BAR_WIDTH - 4.0
	if hp_fill:
		hp_fill.size.x = inner_w * ratio
	if hp_trail_fill:
		hp_trail_fill.size.x = inner_w * clampf(_hp_trail_ratio, ratio, 1.0)
	if hp_value_label:
		hp_value_label.text = "%d / %d" % [int(ceilf(_hp)), int(roundf(_max_hp))]


func _apply_arcane_bar() -> void:
	var ratio := clampf(_arcane / maxf(1.0, _max_arcane), 0.0, 1.0)
	var inner_w := ARCANE_BAR_WIDTH - 4.0
	if arcane_fill:
		arcane_fill.size.x = inner_w * ratio
	if arcane_trail_fill:
		arcane_trail_fill.size.x = inner_w * clampf(_arcane_trail_ratio, ratio, 1.0)
	if arcane_value_label:
		arcane_value_label.text = "%d / %d" % [int(floorf(_arcane)), int(roundf(_max_arcane))]


func _apply_stamina_bar() -> void:
	var ratio := clampf(_stamina / maxf(1.0, _max_stamina), 0.0, 1.0)
	var inner_w := STAMINA_BAR_WIDTH - 4.0
	if stamina_fill:
		stamina_fill.size.x = inner_w * ratio
		if _stamina_exhausted:
			stamina_fill.color = Color(0.74, 0.36, 0.18, 1.0)
		elif _rage_active:
			stamina_fill.color = Color(0.46, 0.88, 0.44, 1.0)
		else:
			stamina_fill.color = Color(0.22, 0.62, 0.34, 1.0)
	if stamina_trail_fill:
		stamina_trail_fill.size.x = inner_w * clampf(_stamina_trail_ratio, ratio, 1.0)
	if stamina_title_label:
		stamina_title_label.text = "STAMINA (EXHAUSTED)" if _stamina_exhausted else "STAMINA"
		stamina_title_label.add_theme_color_override("font_color", Color(0.96, 0.56, 0.34) if _stamina_exhausted else Color(0.76, 0.84, 0.74, 0.90))
	if stamina_value_label:
		stamina_value_label.text = "%d / %d" % [int(floorf(_stamina)), int(roundf(_max_stamina))]


func _apply_rage_bar() -> void:
	var ratio := clampf(_rage / maxf(1.0, _max_rage), 0.0, 1.0)
	var inner_w := RAGE_BAR_WIDTH - 4.0
	if rage_fill:
		rage_fill.size.x = inner_w * ratio
		if _rage_active:
			var pulse := 0.5 + 0.5 * sin(float(_pulse_tick) * 0.42)
			rage_fill.color = Color(0.96, 0.32, 0.14).lerp(Color(1.0, 0.78, 0.24), pulse)
		else:
			rage_fill.color = Color(0.80, 0.30, 0.14, 1.0)
	if _rage_frame_style:
		_rage_frame_style.border_color = Color(1.0, 0.72, 0.24, 0.98) if _rage_active else Color(0.76, 0.42, 0.24, 0.78)
	if rage_title_label:
		rage_title_label.text = "RAGE · ENHANCED" if _rage_active else "RAGE"
		rage_title_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.30) if _rage_active else Color(0.90, 0.66, 0.52, 0.90))
	if rage_value_label:
		rage_value_label.text = "+35% ATK" if _rage_active else "%d%%" % int(roundf(ratio * 100.0))


func _physics_process(delta: float) -> void:
	_pulse_tick += 1

	# Delayed drain trails for HP, Arcane, Stamina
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

	if _rage_active:
		_apply_rage_bar()

	# Damage / Heal delta fade
	if _delta_hold_ticks > 0:
		_delta_hold_ticks -= 1
	elif _delta_alpha > 0.0:
		_delta_alpha = move_toward(_delta_alpha, 0.0, 2.4 * delta)
		if damage_label:
			damage_label.modulate.a = _delta_alpha
			if _delta_alpha <= 0.001:
				damage_label.text = ""
				_delta_accum = 0.0

	# Currency gain deltas fade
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

	# Banner fade
	if banner_panel and banner_panel.visible:
		if _banner_hold_ticks > 0:
			_banner_hold_ticks -= 1
		else:
			_banner_alpha = move_toward(_banner_alpha, 0.0, 1.8 * delta)
			banner_panel.modulate.a = _banner_alpha
			if _banner_alpha <= 0.001:
				banner_panel.visible = false
