extends SceneTree
# Generates res://resources/ui/eternafall_theme.tres — single project-wide dark-fantasy Theme
# following awesome-gamedev-agent-skills (godot-ui-control & game-ui-ux).

func _init() -> void:
	var theme := Theme.new()
	theme.default_font_size = 15

	# Shared ETERNAFALL dark-fantasy obsidian + tarnished brass palette (>= 4.5:1 text contrast)
	var col_bg_deep := Color(0.032, 0.042, 0.050, 0.92)
	var col_bg_panel := Color(0.048, 0.060, 0.070, 0.90)
	var col_bg_btn := Color(0.076, 0.092, 0.106, 0.84)
	var col_bg_hover := Color(0.24, 0.21, 0.14, 0.82)
	var col_bg_focus := Color(0.42, 0.31, 0.13, 0.62)
	var col_bg_press := Color(0.54, 0.40, 0.16, 0.82)

	var col_border_brass := Color(0.72, 0.62, 0.40, 0.84)
	var col_border_subtle := Color(0.48, 0.50, 0.44, 0.62)
	var col_border_focus := Color(0.98, 0.84, 0.44, 1.0)

	var col_text_primary := Color(0.94, 0.92, 0.86, 1.0)
	var col_text_muted := Color(0.74, 0.78, 0.74, 0.90)
	var col_text_gold := Color(0.96, 0.84, 0.50, 1.0)
	var col_shadow := Color(0.0, 0.0, 0.0, 0.90)

	# --- Base Label & RichTextLabel ---
	theme.set_color("font_color", "Label", col_text_primary)
	theme.set_color("font_shadow_color", "Label", col_shadow)
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 1)
	theme.set_font_size("font_size", "Label", 15)

	theme.set_color("default_color", "RichTextLabel", col_text_primary)
	theme.set_color("font_shadow_color", "RichTextLabel", col_shadow)
	theme.set_constant("shadow_offset_x", "RichTextLabel", 1)
	theme.set_constant("shadow_offset_y", "RichTextLabel", 1)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_font_size("bold_font_size", "RichTextLabel", 16)

	# --- Base Button (distinct hover vs. gamepad focus style per game-ui-ux!) ---
	var btn_normal := _flat(col_bg_btn, col_border_subtle, 1, 2, 12, 8)
	var btn_hover := _flat(col_bg_hover, col_border_brass, 1, 2, 12, 8)
	var btn_pressed := _flat(col_bg_press, col_border_focus, 2, 2, 11, 7)
	var btn_focus := _flat(col_bg_focus, col_border_focus, 2, 3, 11, 7)
	btn_focus.shadow_color = Color(0.96, 0.76, 0.30, 0.36)
	btn_focus.shadow_size = 5
	var btn_disabled := _flat(Color(0.05, 0.06, 0.07, 0.55), Color(0.30, 0.32, 0.32, 0.35), 1, 2, 12, 8)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", col_text_primary)
	theme.set_color("font_hover_color", "Button", col_text_gold)
	theme.set_color("font_focus_color", "Button", col_text_gold)
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.95, 0.76))
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.56, 0.56, 0.65))
	theme.set_font_size("font_size", "Button", 15)

	# --- Base PanelContainer & Panel ---
	var base_panel := _flat(col_bg_deep, col_border_brass, 1, 3, 14, 10)
	base_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	base_panel.shadow_size = 6
	base_panel.shadow_offset = Vector2(0.0, 2.0)
	theme.set_stylebox("panel", "PanelContainer", base_panel)
	theme.set_stylebox("panel", "Panel", _flat(col_bg_panel, col_border_brass, 1, 2, 0, 0))

	# --- Type Variations: Panels ---
	theme.set_type_variation("HudPanel", "PanelContainer")
	var hud_panel := _flat(Color(0.036, 0.046, 0.054, 0.90), Color(0.68, 0.60, 0.42, 0.78), 1, 3, 12, 9)
	hud_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	hud_panel.shadow_size = 6
	hud_panel.shadow_offset = Vector2(0.0, 2.0)
	theme.set_stylebox("panel", "HudPanel", hud_panel)

	theme.set_type_variation("MinimapFrame", "PanelContainer")
	var mm_panel := hud_panel.duplicate() as StyleBoxFlat
	mm_panel.set_content_margin_all(5.0)
	theme.set_stylebox("panel", "MinimapFrame", mm_panel)

	theme.set_type_variation("HudSlot", "PanelContainer")
	var slot_panel := _flat(Color(0.042, 0.052, 0.062, 0.90), Color(0.58, 0.54, 0.42, 0.76), 1, 3, 8, 6)
	slot_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	slot_panel.shadow_size = 4
	slot_panel.shadow_offset = Vector2(0.0, 2.0)
	theme.set_stylebox("panel", "HudSlot", slot_panel)

	theme.set_type_variation("HudBarFrame", "Panel")
	var bar_panel := _flat(Color(0.050, 0.056, 0.066, 0.92), Color(0.66, 0.58, 0.42, 0.80), 1, 2, 0, 0)
	bar_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	bar_panel.shadow_size = 5
	bar_panel.shadow_offset = Vector2(0.0, 2.0)
	theme.set_stylebox("panel", "HudBarFrame", bar_panel)

	theme.set_type_variation("ModalWindow", "PanelContainer")
	var modal_panel := _flat(Color(0.030, 0.040, 0.048, 0.95), Color(0.76, 0.65, 0.42, 0.88), 2, 4, 20, 16)
	modal_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	modal_panel.shadow_size = 14
	modal_panel.shadow_offset = Vector2(0.0, 4.0)
	theme.set_stylebox("panel", "ModalWindow", modal_panel)

	theme.set_type_variation("SubPanel", "PanelContainer")
	var sub_panel := _flat(Color(0.048, 0.060, 0.070, 0.90), Color(0.46, 0.46, 0.38, 0.58), 1, 2, 12, 10)
	theme.set_stylebox("panel", "SubPanel", sub_panel)

	theme.set_type_variation("DialogueSpeech", "PanelContainer")
	var speech_panel := _flat(Color(0.034, 0.046, 0.055, 0.88), Color(0.68, 0.60, 0.44, 0.56), 1, 3, 20, 14)
	theme.set_stylebox("panel", "DialogueSpeech", speech_panel)

	theme.set_type_variation("DialogueChoices", "PanelContainer")
	var choices_panel := _flat(Color(0.028, 0.040, 0.048, 0.92), Color(0.78, 0.66, 0.40, 0.72), 1, 3, 12, 10)
	theme.set_stylebox("panel", "DialogueChoices", choices_panel)

	theme.set_type_variation("PromptBox", "PanelContainer")
	var prompt_panel := _flat(Color(0.042, 0.062, 0.072, 0.90), Color(0.58, 0.70, 0.66, 0.62), 1, 3, 14, 9)
	prompt_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	prompt_panel.shadow_size = 8
	prompt_panel.shadow_offset = Vector2(0.0, 3.0)
	theme.set_stylebox("panel", "PromptBox", prompt_panel)

	theme.set_type_variation("KeyBadgeKB", "PanelContainer")
	var kb_badge := _flat(Color(0.13, 0.17, 0.20, 0.98), Color(0.78, 0.86, 0.82, 0.88), 1, 3, 8, 3)
	kb_badge.border_width_bottom = 2
	theme.set_stylebox("panel", "KeyBadgeKB", kb_badge)

	theme.set_type_variation("KeyBadgePad", "PanelContainer")
	var pad_badge := _flat(Color(0.12, 0.14, 0.14, 0.98), Color(0.92, 0.76, 0.32, 0.94), 2, 16, 8, 3)
	theme.set_stylebox("panel", "KeyBadgePad", pad_badge)

	theme.set_type_variation("BannerPanel", "PanelContainer")
	var banner := _flat(Color(0.030, 0.042, 0.050, 0.92), Color(0.86, 0.74, 0.42, 0.86), 1, 3, 24, 9)
	banner.shadow_color = Color(0.0, 0.0, 0.0, 0.70)
	banner.shadow_size = 8
	theme.set_stylebox("panel", "BannerPanel", banner)

	# --- Type Variations: Buttons ---
	theme.set_type_variation("ChoiceButton", "Button")
	var choice_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 2, 12, 7)
	var choice_hov := _flat(Color(0.32, 0.25, 0.12, 0.34), Color(0.74, 0.62, 0.36, 0.64), 1, 2, 11, 6)
	var choice_foc := _flat(Color(0.46, 0.34, 0.14, 0.42), Color(0.96, 0.82, 0.44, 0.98), 2, 2, 10, 5)
	theme.set_stylebox("normal", "ChoiceButton", choice_norm)
	theme.set_stylebox("hover", "ChoiceButton", choice_hov)
	theme.set_stylebox("focus", "ChoiceButton", choice_foc)
	theme.set_stylebox("pressed", "ChoiceButton", choice_foc)
	theme.set_font_size("font_size", "ChoiceButton", 17)

	theme.set_type_variation("TabActiveButton", "Button")
	var tab_act := _flat(Color(0.44, 0.33, 0.14, 0.56), Color(0.94, 0.78, 0.40, 0.95), 2, 2, 10, 7)
	theme.set_stylebox("normal", "TabActiveButton", tab_act)
	theme.set_stylebox("hover", "TabActiveButton", tab_act)
	theme.set_stylebox("focus", "TabActiveButton", btn_focus)
	theme.set_color("font_color", "TabActiveButton", col_text_gold)

	# --- Type Variations: Labels ---
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_color("font_color", "TitleLabel", col_text_gold)
	theme.set_font_size("font_size", "TitleLabel", 20)

	theme.set_type_variation("SectionLabel", "Label")
	theme.set_color("font_color", "SectionLabel", Color(0.88, 0.80, 0.58, 0.96))
	theme.set_font_size("font_size", "SectionLabel", 14)

	theme.set_type_variation("HudHeaderLabel", "Label")
	theme.set_color("font_color", "HudHeaderLabel", Color(0.88, 0.86, 0.78, 0.95))
	theme.set_font_size("font_size", "HudHeaderLabel", 13)

	theme.set_type_variation("SlotNameLabel", "Label")
	theme.set_color("font_color", "SlotNameLabel", col_text_primary)
	theme.set_font_size("font_size", "SlotNameLabel", 12)

	theme.set_type_variation("HintLabel", "Label")
	theme.set_color("font_color", "HintLabel", col_text_muted)
	theme.set_font_size("font_size", "HintLabel", 13)

	DirAccess.make_dir_recursive_absolute("res://resources/ui")
	var err := ResourceSaver.save(theme, "res://resources/ui/eternafall_theme.tres")
	if err != OK:
		push_error("Failed to save eternafall_theme.tres: " + str(err))
		quit(1)
	else:
		print("Saved res://resources/ui/eternafall_theme.tres successfully!")
		quit(0)


func _flat(bg: Color, border: Color, bw: int, radius: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s
