extends CanvasLayer

@export var bottom_margin: int = 76
@export var fade_speed: float = 16.0

@onready var bottom_anchor: MarginContainer = $Root/BottomAnchor
@onready var prompt_box: PanelContainer = $Root/BottomAnchor/Centerer/PromptBox
@onready var key_badge: PanelContainer = $Root/BottomAnchor/Centerer/PromptBox/Content/KeyBadge
@onready var key_label: Label = $Root/BottomAnchor/Centerer/PromptBox/Content/KeyBadge/KeyLabel
@onready var action_label: Label = $Root/BottomAnchor/Centerer/PromptBox/Content/ActionLabel

var _visible_target: bool = false
var _using_gamepad: bool = false
var _alpha: float = 0.0
var _kb_style: StyleBoxFlat
var _pad_style: StyleBoxFlat


func _ready() -> void:
	_build_styles()
	_apply_input_badge()
	if bottom_anchor:
		bottom_anchor.add_theme_constant_override("margin_bottom", bottom_margin)
	if prompt_box:
		prompt_box.modulate.a = 0.0
		prompt_box.visible = false


func _build_styles() -> void:
	# Outer gothic dark-fantasy obsidian frame
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.045, 0.068, 0.078, 0.86)
	box_style.border_color = Color(0.56, 0.68, 0.66, 0.55)
	box_style.set_border_width_all(1)
	box_style.set_corner_radius_all(3)
	box_style.content_margin_left = 14.0
	box_style.content_margin_right = 18.0
	box_style.content_margin_top = 8.0
	box_style.content_margin_bottom = 8.0
	box_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	box_style.shadow_size = 8
	box_style.shadow_offset = Vector2(0.0, 3.0)
	if prompt_box:
		prompt_box.add_theme_stylebox_override("panel", box_style)

	# Keyboard keycap badge (square weathered stone/bronze cap for "E")
	_kb_style = StyleBoxFlat.new()
	_kb_style.bg_color = Color(0.13, 0.17, 0.19, 0.96)
	_kb_style.border_color = Color(0.76, 0.84, 0.80, 0.85)
	_kb_style.set_border_width_all(1)
	_kb_style.border_width_bottom = 2
	_kb_style.set_corner_radius_all(3)
	_kb_style.content_margin_left = 7.0
	_kb_style.content_margin_right = 7.0
	_kb_style.content_margin_top = 2.0
	_kb_style.content_margin_bottom = 2.0

	# Controller button badge (circular face-button badge for "Y")
	_pad_style = StyleBoxFlat.new()
	_pad_style.bg_color = Color(0.12, 0.14, 0.14, 0.96)
	_pad_style.border_color = Color(0.90, 0.74, 0.30, 0.92)
	_pad_style.set_border_width_all(2)
	_pad_style.set_corner_radius_all(16)
	_pad_style.content_margin_left = 7.0
	_pad_style.content_margin_right = 7.0
	_pad_style.content_margin_top = 2.0
	_pad_style.content_margin_bottom = 2.0


func show_prompt(action_text: String, using_gamepad: bool) -> void:
	_visible_target = true
	if _using_gamepad != using_gamepad:
		_using_gamepad = using_gamepad
		_apply_input_badge()
	if action_label and action_label.text != action_text:
		action_label.text = action_text
	if prompt_box and not prompt_box.visible:
		prompt_box.visible = true


func hide_prompt() -> void:
	_visible_target = false


func set_input_mode(using_gamepad: bool) -> void:
	if _using_gamepad == using_gamepad:
		return
	_using_gamepad = using_gamepad
	_apply_input_badge()


func _apply_input_badge() -> void:
	if key_label:
		key_label.text = "Y" if _using_gamepad else "E"
		key_label.add_theme_color_override(
			"font_color",
			Color(0.96, 0.84, 0.42) if _using_gamepad else Color(0.93, 0.96, 0.92)
		)
	if key_badge:
		key_badge.add_theme_stylebox_override("panel", _pad_style if _using_gamepad else _kb_style)


func _physics_process(delta: float) -> void:
	if prompt_box == null:
		return
	var target := 1.0 if _visible_target else 0.0
	if is_equal_approx(_alpha, target):
		if target <= 0.0 and prompt_box.visible:
			prompt_box.visible = false
		return

	_alpha = move_toward(_alpha, target, fade_speed * delta)
	prompt_box.modulate.a = _alpha
	if bottom_anchor:
		var margin := int(roundf(float(bottom_margin) - (1.0 - _alpha) * 6.0))
		bottom_anchor.add_theme_constant_override("margin_bottom", margin)
	if _alpha <= 0.001 and not _visible_target:
		prompt_box.visible = false
