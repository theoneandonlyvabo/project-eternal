extends SceneTree
# Generates res://resources/ui/eternafall_theme.tres — Medieval Dark-Fantasy Theme
# inspired by Elden Ring, The Witcher 3, and Skyrim/SkyUI.
# Uses Cinzel (display) + EB Garamond (body), warm obsidian-umber & tarnished bronze,
# 9-slice medieval textures, zero rounded web pills, zero neon.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_theme.gd

func _init() -> void:
	var theme := Theme.new()

	var ts := TextServerManager.get_primary_interface()
	var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652

	var cinzel_file: FontFile = load("res://assets/fonts/Cinzel.ttf")
	var garamond_file: FontFile = load("res://assets/fonts/EBGaramond.ttf")

	var font_body := FontVariation.new()
	font_body.base_font = garamond_file
	font_body.variation_opentype = { wght_tag: 500 }

	var font_body_bold := FontVariation.new()
	font_body_bold.base_font = garamond_file
	font_body_bold.variation_opentype = { wght_tag: 650 }

	var font_display := FontVariation.new()
	font_display.base_font = cinzel_file
	font_display.variation_opentype = { wght_tag: 550 }
	font_display.spacing_glyph = 1

	var font_display_bold := FontVariation.new()
	font_display_bold.base_font = cinzel_file
	font_display_bold.variation_opentype = { wght_tag: 650 }
	font_display_bold.spacing_glyph = 2

	theme.default_font = font_body
	theme.default_font_size = 16

	# Shared Medieval Dark-Fantasy Palette (Elden Ring / Witcher 3 / Skyrim)
	var col_ink_deep := Color(0.048, 0.042, 0.036, 0.90)
	var col_ink_panel := Color(0.068, 0.060, 0.052, 0.86)
	var col_brass_subtle := Color(0.42, 0.36, 0.25, 0.65)
	var col_brass_mid := Color(0.64, 0.54, 0.36, 0.82)
	var col_brass_hi := Color(0.84, 0.73, 0.49, 0.96)

	var col_parchment := Color(0.88, 0.85, 0.78, 1.0)
	var col_parchment_muted := Color(0.64, 0.60, 0.52, 0.92)
	var col_gold_text := Color(0.87, 0.78, 0.58, 1.0)
	var col_gold_bright := Color(0.95, 0.88, 0.70, 1.0)
	var col_shadow := Color(0.0, 0.0, 0.0, 0.92)

	var tex_row_focus: Texture2D = load("res://assets/ui/row_focus_wash.png")
	var tex_row_hover: Texture2D = load("res://assets/ui/row_hover_wash.png")
	var tex_slot_norm: Texture2D = load("res://assets/ui/frame_slot.png")
	var tex_slot_sel: Texture2D = load("res://assets/ui/frame_slot_selected.png")
	var tex_currency: Texture2D = load("res://assets/ui/currency_strip.png")
	var tex_banner: Texture2D = load("res://assets/ui/banner_band.png")
	var tex_key_kb: Texture2D = load("res://assets/ui/keycap_iron.png")
	var tex_key_pad: Texture2D = load("res://assets/ui/keycap_pad.png")

	# --- Base Label & RichTextLabel ---
	theme.set_font("font", "Label", font_body)
	theme.set_color("font_color", "Label", col_parchment)
	theme.set_color("font_shadow_color", "Label", col_shadow)
	theme.set_color("font_outline_color", "Label", Color(0.03, 0.025, 0.02, 0.86))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 2)
	theme.set_constant("outline_size", "Label", 2)
	theme.set_font_size("font_size", "Label", 16)

	theme.set_font("normal_font", "RichTextLabel", font_body)
	theme.set_font("bold_font", "RichTextLabel", font_body_bold)
	theme.set_color("default_color", "RichTextLabel", col_parchment)
	theme.set_color("font_shadow_color", "RichTextLabel", col_shadow)
	theme.set_constant("shadow_offset_x", "RichTextLabel", 1)
	theme.set_constant("shadow_offset_y", "RichTextLabel", 2)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_font_size("bold_font_size", "RichTextLabel", 16)

	# --- Base Button (Borderless Elden Ring / SkyUI row list style — zero web pills!) ---
	var btn_normal := _flat(Color(0.08, 0.07, 0.06, 0.18), Color(0.40, 0.34, 0.24, 0.22), 0, 12, 6)
	btn_normal.border_width_bottom = 1
	var btn_hover := _tex_box(tex_row_hover, 10, 4, 10, 4, 12, 6)
	var btn_focus := _tex_box(tex_row_focus, 10, 4, 10, 4, 12, 6)
	var btn_pressed := _tex_box(tex_row_focus, 10, 4, 10, 4, 12, 6)
	btn_pressed.modulate_color = Color(1.12, 1.06, 0.96, 1.0)
	var btn_disabled := _flat(Color(0.05, 0.045, 0.04, 0.10), Color(0.26, 0.23, 0.19, 0.15), 0, 12, 6)

	theme.set_font("font", "Button", font_body)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", col_parchment)
	theme.set_color("font_hover_color", "Button", col_gold_bright)
	theme.set_color("font_focus_color", "Button", col_gold_bright)
	theme.set_color("font_pressed_color", "Button", Color(0.98, 0.94, 0.82))
	theme.set_color("font_disabled_color", "Button", Color(0.46, 0.43, 0.38, 0.65))
	theme.set_font_size("font_size", "Button", 16)

	# --- GearSlotButton (Recessed medieval iron slot — Elden Ring / Witcher 3) ---
	theme.set_type_variation("GearSlotButton", "Button")
	var slot_norm := _tex_box(tex_slot_norm, 7, 7, 7, 7, 10, 7)
	var slot_hov := _tex_box(tex_slot_norm, 7, 7, 7, 7, 10, 7)
	slot_hov.modulate_color = Color(1.16, 1.10, 1.0, 1.0)
	var slot_foc := _tex_box(tex_slot_sel, 7, 7, 7, 7, 10, 7)
	theme.set_stylebox("normal", "GearSlotButton", slot_norm)
	theme.set_stylebox("hover", "GearSlotButton", slot_hov)
	theme.set_stylebox("focus", "GearSlotButton", slot_foc)
	theme.set_stylebox("pressed", "GearSlotButton", slot_foc)
	theme.set_font("font", "GearSlotButton", font_body)
	theme.set_font_size("font_size", "GearSlotButton", 15)

	# --- MenuActionButton (Left-side Pause / Soul Shrine command list, Cinzel serif) ---
	theme.set_type_variation("MenuActionButton", "Button")
	var act_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 14, 7)
	theme.set_stylebox("normal", "MenuActionButton", act_norm)
	theme.set_stylebox("hover", "MenuActionButton", btn_hover)
	theme.set_stylebox("focus", "MenuActionButton", btn_focus)
	theme.set_stylebox("pressed", "MenuActionButton", btn_pressed)
	theme.set_font("font", "MenuActionButton", font_display)
	theme.set_font_size("font_size", "MenuActionButton", 16)
	theme.set_color("font_color", "MenuActionButton", col_parchment)
	theme.set_color("font_hover_color", "MenuActionButton", col_gold_bright)
	theme.set_color("font_focus_color", "MenuActionButton", col_gold_bright)

	# --- Engraved Tabs (Borderless Cinzel text + gold underline, NO chunky web tabs!) ---
	theme.set_type_variation("TabButton", "Button")
	var tab_idle := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.42, 0.36, 0.26, 0.25), 0, 14, 7)
	tab_idle.border_width_bottom = 1
	var tab_hov := _flat(Color(0.28, 0.22, 0.12, 0.16), Color(0.68, 0.58, 0.38, 0.65), 0, 14, 7)
	tab_hov.border_width_bottom = 2
	var tab_foc := _flat(Color(0.34, 0.26, 0.14, 0.26), col_brass_hi, 0, 14, 7)
	tab_foc.border_width_bottom = 2
	theme.set_font("font", "TabButton", font_display)
	theme.set_font_size("font_size", "TabButton", 14)
	theme.set_stylebox("normal", "TabButton", tab_idle)
	theme.set_stylebox("hover", "TabButton", tab_hov)
	theme.set_stylebox("focus", "TabButton", tab_foc)
	theme.set_stylebox("pressed", "TabButton", tab_foc)
	theme.set_color("font_color", "TabButton", col_parchment_muted)
	theme.set_color("font_hover_color", "TabButton", col_gold_bright)
	theme.set_color("font_focus_color", "TabButton", col_gold_bright)

	theme.set_type_variation("TabActiveButton", "Button")
	var tab_act := _flat(Color(0.32, 0.24, 0.13, 0.22), col_brass_hi, 0, 14, 7)
	tab_act.border_width_bottom = 2
	theme.set_font("font", "TabActiveButton", font_display_bold)
	theme.set_font_size("font_size", "TabActiveButton", 14)
	theme.set_stylebox("normal", "TabActiveButton", tab_act)
	theme.set_stylebox("hover", "TabActiveButton", tab_act)
	theme.set_stylebox("focus", "TabActiveButton", tab_foc)
	theme.set_stylebox("pressed", "TabActiveButton", tab_foc)
	theme.set_color("font_color", "TabActiveButton", col_gold_bright)

	# --- ChoiceButton (Dialogue options — borderless ink with warm antique-gold highlight) ---
	theme.set_type_variation("ChoiceButton", "Button")
	var ch_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 12, 6)
	theme.set_stylebox("normal", "ChoiceButton", ch_norm)
	theme.set_stylebox("hover", "ChoiceButton", btn_hover)
	theme.set_stylebox("focus", "ChoiceButton", btn_focus)
	theme.set_stylebox("pressed", "ChoiceButton", btn_focus)
	theme.set_font("font", "ChoiceButton", font_body)
	theme.set_font_size("font_size", "ChoiceButton", 18)

	# --- Panels (Minimalist dark-smoke surfaces, ZERO Bootstrap cards!) ---
	var base_panel := _flat(col_ink_deep, col_brass_subtle, 1, 14, 10)
	theme.set_stylebox("panel", "PanelContainer", base_panel)
	theme.set_stylebox("panel", "Panel", _flat(col_ink_panel, col_brass_subtle, 1, 0, 0))

	theme.set_type_variation("HudPanel", "PanelContainer")
	var hud_p := _flat(Color(0.045, 0.040, 0.035, 0.78), col_brass_subtle, 1, 14, 10)
	theme.set_stylebox("panel", "HudPanel", hud_p)

	theme.set_type_variation("HudSlot", "PanelContainer")
	var slot_p := _tex_box(tex_slot_norm, 7, 7, 7, 7, 10, 8)
	theme.set_stylebox("panel", "HudSlot", slot_p)

	theme.set_type_variation("ModalWindow", "PanelContainer")
	var modal_p := _flat(Color(0.045, 0.040, 0.035, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 0, 0)
	theme.set_stylebox("panel", "ModalWindow", modal_p)

	theme.set_type_variation("SubPanel", "PanelContainer")
	var sub_p := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 4, 4)
	theme.set_stylebox("panel", "SubPanel", sub_p)

	theme.set_type_variation("CurrencyStrip", "PanelContainer")
	var cur_p := _tex_box(tex_currency, 24, 4, 10, 4, 12, 4)
	theme.set_stylebox("panel", "CurrencyStrip", cur_p)

	theme.set_type_variation("BannerPanel", "PanelContainer")
	var ban_p := _tex_box(tex_banner, 64, 8, 64, 8, 42, 11)
	theme.set_stylebox("panel", "BannerPanel", ban_p)

	theme.set_type_variation("PromptBox", "PanelContainer")
	var pr_p := _flat(Color(0.048, 0.042, 0.036, 0.80), col_brass_mid, 0, 18, 7)
	pr_p.border_width_top = 1
	pr_p.border_width_bottom = 1
	theme.set_stylebox("panel", "PromptBox", pr_p)

	theme.set_type_variation("DialogueSpeech", "PanelContainer")
	var sp_p := _flat(Color(0.042, 0.036, 0.032, 0.76), col_brass_subtle, 0, 20, 12)
	sp_p.border_width_top = 1
	theme.set_stylebox("panel", "DialogueSpeech", sp_p)

	theme.set_type_variation("DialogueChoices", "PanelContainer")
	var dc_p := _flat(Color(0.035, 0.030, 0.026, 0.74), col_brass_subtle, 0, 12, 8)
	dc_p.border_width_bottom = 1
	theme.set_stylebox("panel", "DialogueChoices", dc_p)

	theme.set_type_variation("KeyBadgeKB", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgeKB", _tex_box(tex_key_kb, 5, 5, 5, 5, 5, 2))

	theme.set_type_variation("KeyBadgePad", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgePad", _tex_box(tex_key_pad, 5, 5, 5, 5, 5, 2))

	# --- Thin Tarnished-Iron Scrollbar ---
	var sb_bg := _flat(Color(0.06, 0.05, 0.04, 0.40), Color(0.0, 0.0, 0.0, 0.0), 0, 2, 2)
	var sb_grab := _flat(Color(0.46, 0.39, 0.27, 0.65), Color(0.0, 0.0, 0.0, 0.0), 0, 2, 2)
	var sb_grab_hi := _flat(Color(0.74, 0.63, 0.42, 0.85), Color(0.0, 0.0, 0.0, 0.0), 0, 2, 2)
	theme.set_stylebox("scroll", "VScrollBar", sb_bg)
	theme.set_stylebox("grabber", "VScrollBar", sb_grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hi)
	theme.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hi)

	# --- Typography Type Variations ---
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", font_display_bold)
	theme.set_color("font_color", "TitleLabel", col_gold_text)
	theme.set_font_size("font_size", "TitleLabel", 22)

	theme.set_type_variation("SectionLabel", "Label")
	theme.set_font("font", "SectionLabel", font_display)
	theme.set_color("font_color", "SectionLabel", Color(0.78, 0.69, 0.50, 0.94))
	theme.set_font_size("font_size", "SectionLabel", 13)

	theme.set_type_variation("HudHeaderLabel", "Label")
	theme.set_font("font", "HudHeaderLabel", font_display)
	theme.set_color("font_color", "HudHeaderLabel", col_parchment)
	theme.set_font_size("font_size", "HudHeaderLabel", 13)

	theme.set_type_variation("SlotNameLabel", "Label")
	theme.set_font("font", "SlotNameLabel", font_body)
	theme.set_color("font_color", "SlotNameLabel", col_parchment)
	theme.set_font_size("font_size", "SlotNameLabel", 15)

	theme.set_type_variation("CurrencyValueLabel", "Label")
	theme.set_font("font", "CurrencyValueLabel", font_display)
	theme.set_color("font_color", "CurrencyValueLabel", col_parchment)
	theme.set_font_size("font_size", "CurrencyValueLabel", 15)

	theme.set_type_variation("HintLabel", "Label")
	theme.set_font("font", "HintLabel", font_body)
	theme.set_color("font_color", "HintLabel", col_parchment_muted)
	theme.set_font_size("font_size", "HintLabel", 14)

	DirAccess.make_dir_recursive_absolute("res://resources/ui")
	var err := ResourceSaver.save(theme, "res://resources/ui/eternafall_theme.tres")
	if err != OK:
		push_error("Failed to save eternafall_theme.tres: " + str(err))
		quit(1)
	else:
		print("Saved medieval dark-fantasy res://resources/ui/eternafall_theme.tres!")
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
