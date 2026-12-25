extends CanvasLayer

@export var bottom_margin: int = 80
@export var fade_speed: float = 16.0

@onready var bottom_anchor: MarginContainer = $Root/BottomAnchor
@onready var prompt_box: PanelContainer = $Root/BottomAnchor/Centerer/PromptBox
@onready var key_badge: PanelContainer = $Root/BottomAnchor/Centerer/PromptBox/Content/KeyBadge
@onready var key_label: Label = $Root/BottomAnchor/Centerer/PromptBox/Content/KeyBadge/KeyLabel
@onready var action_label: Label = $Root/BottomAnchor/Centerer/PromptBox/Content/ActionLabel

var _visible_target: bool = false
var _using_gamepad: bool = false
var _alpha: float = 0.0


func _ready() -> void:
	_apply_input_badge()
	if bottom_anchor:
		bottom_anchor.add_theme_constant_override("margin_bottom", bottom_margin)
	if prompt_box:
		# Godot 4.7+ offset_transform animates smoothly inside Containers without triggering re-layout!
		prompt_box.offset_transform_enabled = true
		prompt_box.modulate.a = 0.0
		prompt_box.visible = false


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
			Color(0.96, 0.84, 0.42) if _using_gamepad else Color(0.94, 0.96, 0.92)
		)
	if key_badge:
		key_badge.theme_type_variation = &"KeyBadgePad" if _using_gamepad else &"KeyBadgeKB"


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
	prompt_box.offset_transform_position = Vector2(0.0, (1.0 - _alpha) * 8.0)
	if _alpha <= 0.001 and not _visible_target:
		prompt_box.visible = false
