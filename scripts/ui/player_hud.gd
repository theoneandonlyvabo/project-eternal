extends CanvasLayer

const BAR_WIDTH: float = 276.0
const BAR_HEIGHT: float = 14.0

@onready var root_control: Control = $Root
@onready var hp_value_label: Label = $Root/TopLeft/VBox/HeaderRow/HPValueLabel
@onready var bar_frame: Panel = $Root/TopLeft/VBox/BarFrame
@onready var trail_fill: ColorRect = $Root/TopLeft/VBox/BarFrame/TrailFill
@onready var hp_fill: ColorRect = $Root/TopLeft/VBox/BarFrame/HPFill
@onready var damage_label: Label = $Root/TopLeft/VBox/DamageLabel

var _max_hp: float = 100.0
var _hp: float = 100.0
var _trail_ratio: float = 1.0
var _trail_hold_ticks: int = 0

# Rolling damage/heal delta readout directly underneath the health bar (e.g. "-15")
var _delta_accum: float = 0.0
var _delta_is_heal: bool = false
var _delta_hold_ticks: int = 0
var _delta_alpha: float = 0.0


func _ready() -> void:
	_build_styles()
	if damage_label:
		damage_label.text = ""
		damage_label.modulate.a = 0.0
	_apply_bar_ratios()


func _build_styles() -> void:
	if bar_frame:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.055, 0.058, 0.065, 0.90)
		style.border_color = Color(0.64, 0.58, 0.44, 0.78)
		style.set_border_width_all(1)
		style.set_corner_radius_all(2)
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
		style.shadow_size = 6
		style.shadow_offset = Vector2(0.0, 2.0)
		bar_frame.add_theme_stylebox_override("panel", style)


func set_hud_visible(show_hud: bool) -> void:
	if root_control:
		root_control.visible = show_hud


func set_health(current_hp: float, max_hp: float, delta_amount: float = 0.0) -> void:
	_max_hp = maxf(1.0, max_hp)
	_hp = clampf(current_hp, 0.0, _max_hp)
	var ratio := _hp / _max_hp

	if delta_amount < 0.0:
		# Damage taken: hold delayed amber trail briefly, accumulate rolling "-XX" text below bar
		_trail_hold_ticks = 12
		if _delta_hold_ticks > 0 and not _delta_is_heal:
			_delta_accum += absf(delta_amount)
		else:
			_delta_accum = absf(delta_amount)
			_delta_is_heal = false
		_delta_hold_ticks = 48 # 1.6s at 30 TPS
		_delta_alpha = 1.0
		_update_damage_text()
	elif delta_amount > 0.0:
		# Heal: snap trail up with HP, show "+XX" in soft emerald below bar
		_trail_ratio = maxf(_trail_ratio, ratio)
		if _delta_hold_ticks > 0 and _delta_is_heal:
			_delta_accum += delta_amount
		else:
			_delta_accum = delta_amount
			_delta_is_heal = true
		_delta_hold_ticks = 42
		_delta_alpha = 1.0
		_update_damage_text()
	else:
		_trail_ratio = ratio

	_apply_bar_ratios()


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


func _apply_bar_ratios() -> void:
	var ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	var inner_w := BAR_WIDTH - 4.0
	if hp_fill:
		hp_fill.size.x = inner_w * ratio
	if trail_fill:
		trail_fill.size.x = inner_w * clampf(_trail_ratio, ratio, 1.0)
	if hp_value_label:
		hp_value_label.text = "%d / %d" % [int(ceilf(_hp)), int(roundf(_max_hp))]


func _physics_process(delta: float) -> void:
	var target_ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	if _trail_ratio > target_ratio:
		if _trail_hold_ticks > 0:
			_trail_hold_ticks -= 1
		else:
			_trail_ratio = move_toward(_trail_ratio, target_ratio, 0.55 * delta)
			_apply_bar_ratios()
	elif _trail_ratio < target_ratio:
		_trail_ratio = target_ratio
		_apply_bar_ratios()

	if _delta_hold_ticks > 0:
		_delta_hold_ticks -= 1
	elif _delta_alpha > 0.0:
		_delta_alpha = move_toward(_delta_alpha, 0.0, 2.4 * delta)
		if damage_label:
			damage_label.modulate.a = _delta_alpha
			if _delta_alpha <= 0.001:
				damage_label.text = ""
				_delta_accum = 0.0
