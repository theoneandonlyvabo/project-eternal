extends CanvasLayer
class_name AreaTitleOverlay

# Dark Souls / Elden Ring-style Area Title Banner & Fade-In-From-Black overlay +
# Unattributed Narrator Whisper + Device-Aware Basic Onboarding Hint + Chapter Complete screen.
# Runs deterministically at 30 TPS on CanvasLayer layer 42 (above HUD, crisp native PS1 pixel serif).

var _black_veil: ColorRect = null
var _title_box: VBoxContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _narrator_label: Label = null
var _onboard_panel: PanelContainer = null
var _onboard_label: Label = null
var _onboard_strip: HBoxContainer = null
var _note_panel: PanelContainer = null
var _note_title: Label = null
var _note_subtitle: Label = null
var _note_body: Label = null
var _note_hint_strip: HBoxContainer = null

var _fade_ticks: int = 0
var _fade_total: int = 48
var _fade_from_black: bool = false
var _title_ticks: int = 0
var _title_fade_ticks: int = 0

var _narrator_ticks: int = 0
var _onboard_ticks: int = 0
var _chapter_fade_active: bool = false
var _chapter_ticks: int = 0
var _note_open: bool = false


func _ready() -> void:
	layer = 42
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MedievalUIStyle.apply_hd_ui_filter(root)
	add_child(root)

	_black_veil = ColorRect.new()
	_black_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black_veil.color = Color(0.012, 0.011, 0.010, 0.0)
	_black_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black_veil)

	# Centered Elden Ring / Dark Souls Area Title Card
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_title_box = VBoxContainer.new()
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 6)
	_title_box.modulate.a = 0.0
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_title_box)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_title_label.add_theme_font_size_override("font_size", 44)
	_title_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT)
	MedievalUIStyle.apply_floating_shadow(_title_label, 2, 2, 0.76)
	_title_box.add_child(_title_label)

	var rule := TextureRect.new()
	rule.texture = MedievalUIStyle.get_tex("res://assets/ui/divider_filigree.png")
	MedievalUIStyle.apply_hd_icon_filter(rule)
	rule.custom_minimum_size = Vector2(360, 14)
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_child(rule)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_override("font", MedievalUIStyle.get_italic_font())
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT_DIM)
	MedievalUIStyle.apply_floating_shadow(_subtitle_label, 1, 1, 0.72)
	_title_box.add_child(_subtitle_label)

	# Unattributed bare Narrator text at lower-center (NEVER shows a speaker label!)
	_narrator_label = Label.new()
	_narrator_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_narrator_label.offset_top = -132.0
	_narrator_label.offset_bottom = -74.0
	_narrator_label.offset_left = 120.0
	_narrator_label.offset_right = -120.0
	_narrator_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narrator_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narrator_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narrator_label.add_theme_font_override("font", MedievalUIStyle.get_italic_font())
	_narrator_label.add_theme_font_size_override("font_size", 20)
	_narrator_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT)
	MedievalUIStyle.apply_floating_shadow(_narrator_label, 1, 2, 0.74)
	_narrator_label.modulate.a = 0.0
	_narrator_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_narrator_label)

	# Subtle Device-Aware One-Time Onboarding Controls Prompt (bottom-center plaque w/ colored controller glyphs / keycaps)
	_onboard_panel = PanelContainer.new()
	_onboard_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_onboard_panel.offset_left = -350.0
	_onboard_panel.offset_right = 350.0
	_onboard_panel.offset_top = -74.0
	_onboard_panel.offset_bottom = -26.0
	_onboard_panel.visible = false
	_onboard_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onboard_panel.theme_type_variation = &"PromptBox"
	root.add_child(_onboard_panel)

	var ob_center := CenterContainer.new()
	ob_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onboard_panel.add_child(ob_center)

	_onboard_strip = HBoxContainer.new()
	_onboard_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_onboard_strip.add_theme_constant_override("separation", 6)
	_onboard_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ob_center.add_child(_onboard_strip)

	_onboard_label = Label.new()
	_onboard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_onboard_label.add_theme_font_override("font", MedievalUIStyle.get_body_font())
	_onboard_label.add_theme_font_size_override("font_size", 16)
	_onboard_label.add_theme_color_override("font_color", MedievalUIStyle.COL_PARCHMENT)
	_onboard_label.visible = false
	ob_center.add_child(_onboard_label)

	# Aged Folded Parchment Lore Note / Book Reader Modal (written in dark iron-gall ink on PSX paper!)
	_note_panel = PanelContainer.new()
	_note_panel.set_anchors_preset(Control.PRESET_CENTER)
	_note_panel.offset_left = -280.0
	_note_panel.offset_right = 280.0
	_note_panel.offset_top = -230.0
	_note_panel.offset_bottom = 230.0
	_note_panel.visible = false
	var parch_tex := MedievalUIStyle.get_tex("res://assets/ui/parchment_note.png")
	if parch_tex != null:
		var psb := StyleBoxTexture.new()
		psb.texture = parch_tex
		psb.content_margin_left = 36.0
		psb.content_margin_right = 36.0
		psb.content_margin_top = 30.0
		psb.content_margin_bottom = 26.0
		psb.modulate_color = Color(0.95, 0.92, 0.86, 0.98)
		_note_panel.add_theme_stylebox_override("panel", psb)
		_note_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		_note_panel.theme_type_variation = &"ModalWindow"
	root.add_child(_note_panel)

	var ink_title := Color(0.14, 0.09, 0.05, 1.0)
	var ink_body := Color(0.18, 0.13, 0.08, 1.0)
	var ink_dim := Color(0.30, 0.22, 0.14, 0.95)

	var nvbox := VBoxContainer.new()
	nvbox.add_theme_constant_override("separation", 10)
	_note_panel.add_child(nvbox)

	_note_title = Label.new()
	_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_title.add_theme_font_override("font", MedievalUIStyle.get_display_font())
	_note_title.add_theme_font_size_override("font_size", 22)
	_note_title.add_theme_color_override("font_color", ink_title)
	nvbox.add_child(_note_title)

	_note_subtitle = Label.new()
	_note_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_subtitle.add_theme_font_override("font", MedievalUIStyle.get_italic_font())
	_note_subtitle.add_theme_font_size_override("font_size", 15)
	_note_subtitle.add_theme_color_override("font_color", ink_dim)
	_note_subtitle.visible = false
	nvbox.add_child(_note_subtitle)

	var nrule := ColorRect.new()
	nrule.custom_minimum_size = Vector2(260, 2)
	nrule.color = Color(0.28, 0.20, 0.12, 0.65)
	nrule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	nrule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nvbox.add_child(nrule)

	_note_body = Label.new()
	_note_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note_body.add_theme_font_override("font", MedievalUIStyle.get_body_font())
	_note_body.add_theme_font_size_override("font_size", 17)
	_note_body.add_theme_color_override("font_color", ink_body)
	nvbox.add_child(_note_body)

	var nhint_center := CenterContainer.new()
	nvbox.add_child(nhint_center)
	_note_hint_strip = HBoxContainer.new()
	_note_hint_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_note_hint_strip.add_theme_constant_override("separation", 6)
	nhint_center.add_child(_note_hint_strip)


func show_area_arrival(area_name: String, fade_from_black: bool = true, subtitle: String = "", narrator_line: String = "") -> void:
	_chapter_fade_active = false
	if _title_label:
		_title_label.text = area_name.to_upper()
	if _subtitle_label:
		_subtitle_label.text = subtitle
		_subtitle_label.visible = not subtitle.is_empty()
	if fade_from_black and _black_veil:
		_black_veil.color = Color(0.01, 0.012, 0.01, 1.0)
		_fade_from_black = true
		_fade_ticks = 48
		_fade_total = 48
	else:
		_fade_from_black = false
	_title_ticks = 96
	_title_fade_ticks = 30
	if _title_box:
		_title_box.modulate.a = 1.0
	if not narrator_line.is_empty() and _narrator_label:
		_narrator_label.text = narrator_line
		_narrator_label.modulate.a = 1.0
		_narrator_ticks = 165


func show_onboarding_hint(text: String, hold_ticks: int = 120) -> void:
	if _onboard_panel == null or _onboard_label == null:
		return
	if _onboard_strip != null:
		_onboard_strip.visible = false
	_onboard_label.visible = true
	_onboard_label.text = text
	_onboard_panel.visible = true
	_onboard_panel.modulate.a = 1.0
	_onboard_ticks = hold_ticks


func show_onboarding_controls(entries: Array, using_gamepad: bool, hold_ticks: int = 180) -> void:
	if _onboard_panel == null or _onboard_strip == null:
		return
	if _onboard_label != null:
		_onboard_label.visible = false
	_onboard_strip.visible = true
	MedievalUIStyle.populate_prompt_strip(_onboard_strip, entries, using_gamepad, 22)
	_onboard_panel.visible = true
	_onboard_panel.modulate.a = 1.0
	_onboard_ticks = hold_ticks


func show_lore_note(title_text: String, body_text: String, subtitle_text: String = "") -> void:
	if _note_panel == null:
		return
	_note_title.text = title_text
	if _note_subtitle != null:
		_note_subtitle.text = subtitle_text
		_note_subtitle.visible = not subtitle_text.is_empty()
	_note_body.text = body_text
	if _note_hint_strip != null:
		var has_pad := Input.get_connected_joypads().size() > 0
		var entries := [["B", "Close · Saved to Journal"]] if has_pad else [["ESC", "Close"], ["E", "Saved to Journal"]]
		MedievalUIStyle.populate_prompt_strip(_note_hint_strip, entries, has_pad, 20)
		for ch in _note_hint_strip.get_children():
			if ch is Label:
				(ch as Label).add_theme_color_override("font_color", Color(0.26, 0.18, 0.11, 0.95))
	_note_panel.visible = true
	_note_open = true


func close_lore_note() -> void:
	if _note_panel:
		_note_panel.visible = false
	_note_open = false


func is_note_open() -> bool:
	return _note_open


func start_chapter_complete(title_text: String, subtitle_text: String) -> void:
	_chapter_fade_active = true
	_chapter_ticks = 0
	if _title_label:
		_title_label.text = title_text.to_upper()
	if _subtitle_label:
		_subtitle_label.text = subtitle_text
		_subtitle_label.visible = true
	if _title_box:
		_title_box.modulate.a = 0.0


func _input(event: InputEvent) -> void:
	if not _note_open:
		return
	var jb_idx: int = (event as InputEventJoypadButton).button_index if (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed) else -1
	var joy_close: bool = (jb_idx == JOY_BUTTON_A or jb_idx == JOY_BUTTON_B)
	if joy_close or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.is_action_pressed("sprint"):
		close_lore_note()
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if _chapter_fade_active:
		_chapter_ticks += 1
		if _black_veil:
			_black_veil.color = Color(0.015, 0.025, 0.020, clampf(float(_chapter_ticks) / 60.0, 0.0, 0.96))
		if _title_box and _chapter_ticks > 25:
			_title_box.modulate.a = clampf(float(_chapter_ticks - 25) / 35.0, 0.0, 1.0)
		return

	if _fade_from_black and _black_veil:
		if _fade_ticks > 0:
			_fade_ticks -= 1
			var t := float(_fade_ticks) / float(maxi(1, _fade_total))
			_black_veil.color.a = t * t
		else:
			_black_veil.color.a = 0.0
			_fade_from_black = false

	if _title_box:
		if _title_ticks > 0:
			_title_ticks -= 1
		elif _title_fade_ticks > 0:
			_title_fade_ticks -= 1
			_title_box.modulate.a = float(_title_fade_ticks) / 30.0
		else:
			_title_box.modulate.a = 0.0

	if _narrator_label and _narrator_label.modulate.a > 0.0:
		if _narrator_ticks > 0:
			_narrator_ticks -= 1
		else:
			_narrator_label.modulate.a = maxf(0.0, _narrator_label.modulate.a - 0.04)

	if _onboard_panel and _onboard_panel.visible:
		if _onboard_ticks > 0:
			_onboard_ticks -= 1
		else:
			_onboard_panel.modulate.a = maxf(0.0, _onboard_panel.modulate.a - 0.06)
			if _onboard_panel.modulate.a <= 0.01:
				_onboard_panel.visible = false
