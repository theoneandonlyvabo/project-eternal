extends SceneTree
# Generates res://resources/ui/eternafall_theme.tres — HD Battle-Worn Dark-Fantasy Theme
# (Elden Ring x Dark Souls 1/2/3 aesthetic).
# Uses crisp HD anti-aliased Cinzel + EB Garamond serifs, pale worn ash/bronze palette,
# razor-thin HD 9-slice weathered frames, clean panel text, and subtle drop shadows for
# floating unboxed HUD text.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_theme.gd

func _init() -> void:
	var theme := Theme.new()

	var ts := TextServerManager.get_primary_interface()
	var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652

	var cinzel_file: FontFile = load("res://assets/fonts/cinzel.ttf")
	var garamond_file: FontFile = load("res://assets/fonts/eb_garamond.ttf")

	var font_body := FontVariation.new()
	font_body.base_font = garamond_file
	font_body.variation_opentype = { wght_tag: 500 }

	var font_body_bold := FontVariation.new()
	font_body_bold.base_font = garamond_file
	font_body_bold.variation_opentype = { wght_tag: 680 }

	var font_display := FontVariation.new()
	font_display.base_font = cinzel_file
	font_display.variation_opentype = { wght_tag: 540 }
	font_display.spacing_glyph = 1

	var font_display_bold := FontVariation.new()
	font_display_bold.base_font = cinzel_file
	font_display_bold.variation_opentype = { wght_tag: 650 }
	font_display_bold.spacing_glyph = 1

	theme.default_font = font_body
	theme.default_font_size = 16

	# Pale, Battle-Worn Ash & Tarnished Brass Text Palette (Elden Ring / Dark Souls)
	var col_bone := Color(0.84, 0.81, 0.75, 1.0)
	var col_bone_muted := Color(0.60, 0.575, 0.525, 1.0)
	var col_brass := Color(0.78, 0.72, 0.59, 1.0)
	var col_brass_hi := Color(0.89, 0.85, 0.75, 1.0)
	var col_shadow_boxed := Color(0.02, 0.018, 0.016, 0.34)
	var col_shadow_float := Color(0.02, 0.018, 0.016, 0.72)

	var tex_window: Texture2D = load("res://assets/ui/frame_window.png")
	var tex_subpanel: Texture2D = load("res://assets/ui/frame_subpanel.png")
	var tex_slot_norm: Texture2D = load("res://assets/ui/frame_slot.png")
	var tex_slot_sel: Texture2D = load("res://assets/ui/frame_slot_selected.png")
	var tex_tab_act: Texture2D = load("res://assets/ui/frame_tab_active.png")
	var tex_tab_idle: Texture2D = load("res://assets/ui/frame_tab_idle.png")
	var tex_row_focus: Texture2D = load("res://assets/ui/row_focus_wash.png")
	var tex_row_hover: Texture2D = load("res://assets/ui/row_hover_wash.png")
	var tex_currency: Texture2D = load("res://assets/ui/currency_strip.png")
	var tex_banner: Texture2D = load("res://assets/ui/banner_band.png")
	var tex_key_kb: Texture2D = load("res://assets/ui/keycap_iron.png")
	var tex_key_pad: Texture2D = load("res://assets/ui/keycap_pad.png")

	# --- Base Label & RichTextLabel (Clean HD text inside containers — ZERO muddy outline!) ---
	theme.set_font("font", "Label", font_body)
	theme.set_color("font_color", "Label", col_bone)
	theme.set_color("font_shadow_color", "Label", col_shadow_boxed)
	theme.set_constant("shadow_offset_x", "Label", 0)
	theme.set_constant("shadow_offset_y", "Label", 1)
	theme.set_constant("shadow_outline_size", "Label", 0)
	theme.set_constant("outline_size", "Label", 0)
	theme.set_font_size("font_size", "Label", 16)

	theme.set_font("normal_font", "RichTextLabel", font_body)
	theme.set_font("bold_font", "RichTextLabel", font_body_bold)
	theme.set_color("default_color", "RichTextLabel", col_bone)
	theme.set_color("font_shadow_color", "RichTextLabel", col_shadow_boxed)
	theme.set_constant("shadow_offset_x", "RichTextLabel", 0)
	theme.set_constant("shadow_offset_y", "RichTextLabel", 1)
	theme.set_constant("outline_size", "RichTextLabel", 0)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_font_size("bold_font_size", "RichTextLabel", 16)

	# --- Base Button (Restrained Elden Ring / DS3 list row with fading bronze focus wash) ---
	var btn_normal := _flat(Color(0.06, 0.056, 0.052, 0.36), Color(0.32, 0.29, 0.24, 0.32), 0, 24, 6)
	btn_normal.border_width_bottom = 1
	var btn_hover := _tex_box(tex_row_hover, 10, 6, 12, 6, 24, 6)
	var btn_focus := _tex_box(tex_row_focus, 24, 6, 12, 6, 24, 6)
	var btn_pressed := _tex_box(tex_row_focus, 24, 6, 12, 6, 24, 6)
	btn_pressed.modulate_color = Color(1.08, 1.05, 1.00, 1.0)
	var btn_disabled := _flat(Color(0.05, 0.048, 0.045, 0.28), Color(0.22, 0.20, 0.17, 0.25), 0, 24, 6)

	theme.set_font("font", "Button", font_body)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", col_bone)
	theme.set_color("font_hover_color", "Button", col_brass_hi)
	theme.set_color("font_focus_color", "Button", col_brass_hi)
	theme.set_color("font_pressed_color", "Button", Color(0.94, 0.91, 0.84, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.44, 0.42, 0.39, 0.72))
	theme.set_font_size("font_size", "Button", 16)

	# --- GearSlotButton (Recessed worn dark-iron equipment slot) ---
	theme.set_type_variation("GearSlotButton", "Button")
	var slot_norm := _tex_box(tex_slot_norm, 12, 12, 12, 12, 10, 6)
	var slot_hov := _tex_box(tex_slot_norm, 12, 12, 12, 12, 10, 6)
	slot_hov.modulate_color = Color(1.14, 1.11, 1.06, 1.0)
	var slot_foc := _tex_box(tex_slot_sel, 12, 12, 12, 12, 10, 6)
	theme.set_stylebox("normal", "GearSlotButton", slot_norm)
	theme.set_stylebox("hover", "GearSlotButton", slot_hov)
	theme.set_stylebox("focus", "GearSlotButton", slot_foc)
	theme.set_stylebox("pressed", "GearSlotButton", slot_foc)
	theme.set_font("font", "GearSlotButton", font_body)
	theme.set_font_size("font_size", "GearSlotButton", 15)

	# --- MenuActionButton (Elden Ring / Dark Souls command strip button, crisp Cinzel) ---
	theme.set_type_variation("MenuActionButton", "Button")
	var act_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 24, 6)
	theme.set_stylebox("normal", "MenuActionButton", act_norm)
	theme.set_stylebox("hover", "MenuActionButton", btn_hover)
	theme.set_stylebox("focus", "MenuActionButton", btn_focus)
	theme.set_stylebox("pressed", "MenuActionButton", btn_pressed)
	theme.set_font("font", "MenuActionButton", font_display)
	theme.set_font_size("font_size", "MenuActionButton", 16)
	theme.set_color("font_color", "MenuActionButton", col_bone)
	theme.set_color("font_hover_color", "MenuActionButton", col_brass_hi)
	theme.set_color("font_focus_color", "MenuActionButton", col_brass_hi)

	# --- Minimalist Worn Bronze Tabs ---
	theme.set_type_variation("TabButton", "Button")
	var tab_idle := _tex_box(tex_tab_idle, 12, 10, 12, 10, 14, 6)
	var tab_hov := _tex_box(tex_tab_idle, 12, 10, 12, 10, 14, 6)
	tab_hov.modulate_color = Color(1.16, 1.13, 1.08, 1.0)
	var tab_act := _tex_box(tex_tab_act, 12, 10, 12, 10, 14, 6)
	theme.set_font("font", "TabButton", font_display)
	theme.set_font_size("font_size", "TabButton", 14)
	theme.set_stylebox("normal", "TabButton", tab_idle)
	theme.set_stylebox("hover", "TabButton", tab_hov)
	theme.set_stylebox("focus", "TabButton", tab_act)
	theme.set_stylebox("pressed", "TabButton", tab_act)
	theme.set_color("font_color", "TabButton", col_bone_muted)
	theme.set_color("font_hover_color", "TabButton", col_brass_hi)
	theme.set_color("font_focus_color", "TabButton", col_brass_hi)

	theme.set_type_variation("TabActiveButton", "Button")
	theme.set_font("font", "TabActiveButton", font_display_bold)
	theme.set_font_size("font_size", "TabActiveButton", 14)
	theme.set_stylebox("normal", "TabActiveButton", tab_act)
	theme.set_stylebox("hover", "TabActiveButton", tab_act)
	theme.set_stylebox("focus", "TabActiveButton", tab_act)
	theme.set_stylebox("pressed", "TabActiveButton", tab_act)
	theme.set_color("font_color", "TabActiveButton", col_brass_hi)

	# --- ChoiceButton (Dialogue options, clear EB Garamond) ---
	theme.set_type_variation("ChoiceButton", "Button")
	var ch_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 24, 5)
	theme.set_stylebox("normal", "ChoiceButton", ch_norm)
	theme.set_stylebox("hover", "ChoiceButton", btn_hover)
	theme.set_stylebox("focus", "ChoiceButton", btn_focus)
	theme.set_stylebox("pressed", "ChoiceButton", btn_focus)
	theme.set_font("font", "ChoiceButton", font_body)
	theme.set_font_size("font_size", "ChoiceButton", 17)

	# --- Panels (HD Worn Charcoal-Ash & Double-Etched Tarnished Bronze Frames) ---
	var win_box := _tex_box(tex_window, 24, 24, 24, 24, 22, 16)
	var sub_box := _tex_box(tex_subpanel, 14, 14, 14, 14, 14, 11)
	theme.set_stylebox("panel", "PanelContainer", win_box)
	theme.set_stylebox("panel", "Panel", sub_box)

	theme.set_type_variation("ModalWindow", "PanelContainer")
	theme.set_stylebox("panel", "ModalWindow", win_box)

	theme.set_type_variation("HudPanel", "PanelContainer")
	theme.set_stylebox("panel", "HudPanel", win_box)

	theme.set_type_variation("SubPanel", "PanelContainer")
	theme.set_stylebox("panel", "SubPanel", sub_box)

	theme.set_type_variation("HudSlot", "PanelContainer")
	theme.set_stylebox("panel", "HudSlot", _tex_box(tex_slot_norm, 12, 12, 12, 12, 8, 8))

	theme.set_type_variation("CurrencyStrip", "PanelContainer")
	theme.set_stylebox("panel", "CurrencyStrip", _tex_box(tex_currency, 12, 8, 12, 8, 12, 5))

	theme.set_type_variation("BannerPanel", "PanelContainer")
	theme.set_stylebox("panel", "BannerPanel", _tex_box(tex_banner, 48, 14, 48, 14, 38, 12))

	theme.set_type_variation("PromptBox", "PanelContainer")
	theme.set_stylebox("panel", "PromptBox", _tex_box(tex_currency, 12, 8, 12, 8, 15, 7))

	theme.set_type_variation("DialogueSpeech", "PanelContainer")
	theme.set_stylebox("panel", "DialogueSpeech", _tex_box(tex_window, 24, 24, 24, 24, 24, 16))

	theme.set_type_variation("DialogueChoices", "PanelContainer")
	theme.set_stylebox("panel", "DialogueChoices", _tex_box(tex_subpanel, 14, 14, 14, 14, 14, 10))

	theme.set_type_variation("KeyBadgeKB", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgeKB", _tex_box(tex_key_kb, 10, 10, 10, 10, 5, 2))

	theme.set_type_variation("KeyBadgePad", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgePad", _tex_box(tex_key_pad, 10, 10, 10, 10, 5, 2))

	# --- Slim Worn Iron Scrollbar ---
	var sb_bg := _flat(Color(0.05, 0.048, 0.044, 0.85), Color(0.24, 0.215, 0.175, 0.65), 1, 2, 2)
	var sb_grab := _flat(Color(0.36, 0.32, 0.26, 0.92), Color(0.56, 0.50, 0.41, 0.88), 1, 2, 2)
	var sb_grab_hi := _flat(Color(0.50, 0.45, 0.37, 0.96), Color(0.74, 0.68, 0.56, 0.96), 1, 2, 2)
	theme.set_stylebox("scroll", "VScrollBar", sb_bg)
	theme.set_stylebox("grabber", "VScrollBar", sb_grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hi)
	theme.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hi)

	# --- Container Typography Type Variations (Clean HD serif, NO outline) ---
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", font_display)
	theme.set_color("font_color", "TitleLabel", col_brass)
	theme.set_font_size("font_size", "TitleLabel", 22)

	theme.set_type_variation("SectionLabel", "Label")
	theme.set_font("font", "SectionLabel", font_display)
	theme.set_color("font_color", "SectionLabel", Color(0.70, 0.65, 0.54, 1.0))
	theme.set_font_size("font_size", "SectionLabel", 13)

	theme.set_type_variation("HudHeaderLabel", "Label")
	theme.set_font("font", "HudHeaderLabel", font_display)
	theme.set_color("font_color", "HudHeaderLabel", col_bone)
	theme.set_font_size("font_size", "HudHeaderLabel", 14)

	theme.set_type_variation("CurrencyValueLabel", "Label")
	theme.set_font("font", "CurrencyValueLabel", font_display)
	theme.set_color("font_color", "CurrencyValueLabel", col_bone)
	theme.set_font_size("font_size", "CurrencyValueLabel", 15)

	theme.set_type_variation("HintLabel", "Label")
	theme.set_font("font", "HintLabel", font_body)
	theme.set_color("font_color", "HintLabel", col_bone_muted)
	theme.set_font_size("font_size", "HintLabel", 14)

	theme.set_type_variation("MutedLabel", "Label")
	theme.set_font("font", "MutedLabel", font_body)
	theme.set_color("font_color", "MutedLabel", col_bone_muted)
	theme.set_font_size("font_size", "MutedLabel", 14)

	# --- Floating / Unboxed HUD Text Variations (Subtle HD drop shadow for readability over 3D!) ---
	theme.set_type_variation("FloatingLabel", "Label")
	theme.set_font("font", "FloatingLabel", font_body)
	theme.set_color("font_color", "FloatingLabel", col_bone)
	theme.set_color("font_shadow_color", "FloatingLabel", col_shadow_float)
	theme.set_constant("shadow_offset_x", "FloatingLabel", 1)
	theme.set_constant("shadow_offset_y", "FloatingLabel", 1)
	theme.set_constant("shadow_outline_size", "FloatingLabel", 1)
	theme.set_constant("outline_size", "FloatingLabel", 0)
	theme.set_font_size("font_size", "FloatingLabel", 16)

	theme.set_type_variation("FloatingHeaderLabel", "Label")
	theme.set_font("font", "FloatingHeaderLabel", font_display)
	theme.set_color("font_color", "FloatingHeaderLabel", col_bone)
	theme.set_color("font_shadow_color", "FloatingHeaderLabel", col_shadow_float)
	theme.set_constant("shadow_offset_x", "FloatingHeaderLabel", 1)
	theme.set_constant("shadow_offset_y", "FloatingHeaderLabel", 1)
	theme.set_constant("shadow_outline_size", "FloatingHeaderLabel", 1)
	theme.set_constant("outline_size", "FloatingHeaderLabel", 0)
	theme.set_font_size("font_size", "FloatingHeaderLabel", 15)

	theme.set_type_variation("FloatingSectionLabel", "Label")
	theme.set_font("font", "FloatingSectionLabel", font_display)
	theme.set_color("font_color", "FloatingSectionLabel", col_brass)
	theme.set_color("font_shadow_color", "FloatingSectionLabel", col_shadow_float)
	theme.set_constant("shadow_offset_x", "FloatingSectionLabel", 1)
	theme.set_constant("shadow_offset_y", "FloatingSectionLabel", 1)
	theme.set_constant("shadow_outline_size", "FloatingSectionLabel", 1)
	theme.set_constant("outline_size", "FloatingSectionLabel", 0)
	theme.set_font_size("font_size", "FloatingSectionLabel", 13)

	theme.set_type_variation("SlotNameLabel", "Label")
	theme.set_font("font", "SlotNameLabel", font_body)
	theme.set_color("font_color", "SlotNameLabel", col_bone)
	theme.set_color("font_shadow_color", "SlotNameLabel", col_shadow_float)
	theme.set_constant("shadow_offset_x", "SlotNameLabel", 1)
	theme.set_constant("shadow_offset_y", "SlotNameLabel", 1)
	theme.set_constant("shadow_outline_size", "SlotNameLabel", 1)
	theme.set_constant("outline_size", "SlotNameLabel", 0)
	theme.set_font_size("font_size", "SlotNameLabel", 16)

	DirAccess.make_dir_recursive_absolute("res://resources/ui")
	var err := ResourceSaver.save(theme, "res://resources/ui/eternafall_theme.tres")
	if err != OK:
		push_error("Failed to save eternafall_theme.tres: " + str(err))
		quit(1)
	else:
		print("Saved HD battle-worn res://resources/ui/eternafall_theme.tres!")
		quit(0)


func _flat(bg: Color, border: Color, bw: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(0)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _tex_box(tex: Texture2D, ml: float, mt: float, mr: float, mb: float, cl: float, ct: float) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = ml
	s.texture_margin_top = mt
	s.texture_margin_right = mr
	s.texture_margin_bottom = mb
	s.content_margin_left = cl
	s.content_margin_right = cl
	s.content_margin_top = ct
	s.content_margin_bottom = ct
	return s
