extends SceneTree
# Generates res://resources/ui/eternafall_theme.tres — Vintage PS1 Dark-Fantasy Theme
# (Castlevania: SotN / Vagrant Story / King's Field / Diablo PS1 aesthetic).
# Uses crisp aliased Almendra-Bold & EBGaramond bitmap serifs, 2x Nearest pixel-art
# carved-gold StyleBoxTextures, hard (2,2) pixel drop shadows, ZERO grunge & ZERO blur.
#
# Run:
#   godot --headless --path . --script res://tools/generate_ui_theme.gd

func _init() -> void:
	var theme := Theme.new()

	var ts := TextServerManager.get_primary_interface()
	var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652

	var almendra_bold: FontFile = load("res://assets/fonts/almendra_bold.ttf")
	var almendra_reg: FontFile = load("res://assets/fonts/almendra_regular.ttf")
	var garamond_file: FontFile = load("res://assets/fonts/eb_garamond.ttf")

	var font_body := FontVariation.new()
	font_body.base_font = garamond_file
	font_body.variation_opentype = { wght_tag: 550 }

	var font_body_bold := FontVariation.new()
	font_body_bold.base_font = garamond_file
	font_body_bold.variation_opentype = { wght_tag: 700 }

	var font_display := FontVariation.new()
	font_display.base_font = almendra_bold
	font_display.spacing_glyph = 1

	var font_vintage := FontVariation.new()
	font_vintage.base_font = almendra_reg

	theme.default_font = font_body
	theme.default_font_size = 16

	# Vintage 32-bit PS1 RPG Text Palette (high-contrast crisp bone & burnished gold)
	var col_bone := Color(0.94, 0.91, 0.82, 1.0)
	var col_bone_muted := Color(0.72, 0.69, 0.62, 1.0)
	var col_gold := Color(0.94, 0.84, 0.50, 1.0)
	var col_gold_hi := Color(0.99, 0.94, 0.72, 1.0)
	var col_shadow := Color(0.03, 0.025, 0.04, 1.0)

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

	# --- Base Label & RichTextLabel (Hard 2px PS1 shadow, zero soft outline blur!) ---
	theme.set_font("font", "Label", font_body)
	theme.set_color("font_color", "Label", col_bone)
	theme.set_color("font_shadow_color", "Label", col_shadow)
	theme.set_color("font_outline_color", "Label", col_shadow)
	theme.set_constant("shadow_offset_x", "Label", 2)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 0)
	theme.set_constant("outline_size", "Label", 1)
	theme.set_font_size("font_size", "Label", 16)

	theme.set_font("normal_font", "RichTextLabel", font_body)
	theme.set_font("bold_font", "RichTextLabel", font_body_bold)
	theme.set_color("default_color", "RichTextLabel", col_bone)
	theme.set_color("font_shadow_color", "RichTextLabel", col_shadow)
	theme.set_constant("shadow_offset_x", "RichTextLabel", 2)
	theme.set_constant("shadow_offset_y", "RichTextLabel", 2)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_font_size("bold_font_size", "RichTextLabel", 16)

	# --- Base Button (Crisp stepped PS1 list row with golden pixel pointer on focus!) ---
	var btn_normal := _flat(Color(0.08, 0.075, 0.11, 0.55), Color(0.24, 0.20, 0.16, 0.70), 0, 22, 5)
	btn_normal.border_width_bottom = 2
	var btn_hover := _tex_box(tex_row_hover, 8, 6, 8, 6, 22, 5)
	var btn_focus := _tex_box(tex_row_focus, 20, 6, 8, 6, 22, 5)
	var btn_pressed := _tex_box(tex_row_focus, 20, 6, 8, 6, 22, 5)
	btn_pressed.modulate_color = Color(1.12, 1.06, 0.94, 1.0)
	var btn_disabled := _flat(Color(0.06, 0.055, 0.08, 0.45), Color(0.18, 0.16, 0.15, 0.50), 0, 22, 5)

	theme.set_font("font", "Button", font_body)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", col_bone)
	theme.set_color("font_hover_color", "Button", col_gold_hi)
	theme.set_color("font_focus_color", "Button", col_gold_hi)
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.98, 0.86))
	theme.set_color("font_disabled_color", "Button", Color(0.48, 0.46, 0.44, 0.75))
	theme.set_font_size("font_size", "Button", 16)

	# --- GearSlotButton (Recessed 32-bit PS1 inventory slot) ---
	theme.set_type_variation("GearSlotButton", "Button")
	var slot_norm := _tex_box(tex_slot_norm, 8, 8, 8, 8, 10, 6)
	var slot_hov := _tex_box(tex_slot_norm, 8, 8, 8, 8, 10, 6)
	slot_hov.modulate_color = Color(1.18, 1.12, 1.02, 1.0)
	var slot_foc := _tex_box(tex_slot_sel, 8, 8, 8, 8, 10, 6)
	theme.set_stylebox("normal", "GearSlotButton", slot_norm)
	theme.set_stylebox("hover", "GearSlotButton", slot_hov)
	theme.set_stylebox("focus", "GearSlotButton", slot_foc)
	theme.set_stylebox("pressed", "GearSlotButton", slot_foc)
	theme.set_font("font", "GearSlotButton", font_body)
	theme.set_font_size("font_size", "GearSlotButton", 15)

	# --- MenuActionButton (Classic PS1 RPG Command List, Almendra-Bold) ---
	theme.set_type_variation("MenuActionButton", "Button")
	var act_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 22, 6)
	theme.set_stylebox("normal", "MenuActionButton", act_norm)
	theme.set_stylebox("hover", "MenuActionButton", btn_hover)
	theme.set_stylebox("focus", "MenuActionButton", btn_focus)
	theme.set_stylebox("pressed", "MenuActionButton", btn_pressed)
	theme.set_font("font", "MenuActionButton", font_display)
	theme.set_font_size("font_size", "MenuActionButton", 18)
	theme.set_color("font_color", "MenuActionButton", col_bone)
	theme.set_color("font_hover_color", "MenuActionButton", col_gold_hi)
	theme.set_color("font_focus_color", "MenuActionButton", col_gold_hi)

	# --- Classic Carved Stone Tabs (Raised Gold Active / Recessed Slate Idle) ---
	theme.set_type_variation("TabButton", "Button")
	var tab_idle := _tex_box(tex_tab_idle, 8, 8, 8, 8, 14, 6)
	var tab_hov := _tex_box(tex_tab_idle, 8, 8, 8, 8, 14, 6)
	tab_hov.modulate_color = Color(1.20, 1.14, 1.04, 1.0)
	var tab_act := _tex_box(tex_tab_act, 8, 8, 8, 8, 14, 6)
	theme.set_font("font", "TabButton", font_display)
	theme.set_font_size("font_size", "TabButton", 15)
	theme.set_stylebox("normal", "TabButton", tab_idle)
	theme.set_stylebox("hover", "TabButton", tab_hov)
	theme.set_stylebox("focus", "TabButton", tab_act)
	theme.set_stylebox("pressed", "TabButton", tab_act)
	theme.set_color("font_color", "TabButton", col_bone_muted)
	theme.set_color("font_hover_color", "TabButton", col_gold_hi)
	theme.set_color("font_focus_color", "TabButton", col_gold_hi)

	theme.set_type_variation("TabActiveButton", "Button")
	theme.set_font("font", "TabActiveButton", font_display)
	theme.set_font_size("font_size", "TabActiveButton", 15)
	theme.set_stylebox("normal", "TabActiveButton", tab_act)
	theme.set_stylebox("hover", "TabActiveButton", tab_act)
	theme.set_stylebox("focus", "TabActiveButton", tab_act)
	theme.set_stylebox("pressed", "TabActiveButton", tab_act)
	theme.set_color("font_color", "TabActiveButton", col_gold_hi)

	# --- ChoiceButton (PS1 RPG Dialogue options) ---
	theme.set_type_variation("ChoiceButton", "Button")
	var ch_norm := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 22, 5)
	theme.set_stylebox("normal", "ChoiceButton", ch_norm)
	theme.set_stylebox("hover", "ChoiceButton", btn_hover)
	theme.set_stylebox("focus", "ChoiceButton", btn_focus)
	theme.set_stylebox("pressed", "ChoiceButton", btn_focus)
	theme.set_font("font", "ChoiceButton", font_body)
	theme.set_font_size("font_size", "ChoiceButton", 18)

	# --- Panels (Classic PS1 Carved Gold-Bevel Stone Windows!) ---
	var win_box := _tex_box(tex_window, 14, 14, 14, 14, 18, 14)
	var sub_box := _tex_box(tex_subpanel, 8, 8, 8, 8, 12, 10)
	theme.set_stylebox("panel", "PanelContainer", win_box)
	theme.set_stylebox("panel", "Panel", sub_box)

	theme.set_type_variation("ModalWindow", "PanelContainer")
	theme.set_stylebox("panel", "ModalWindow", win_box)

	theme.set_type_variation("HudPanel", "PanelContainer")
	theme.set_stylebox("panel", "HudPanel", win_box)

	theme.set_type_variation("SubPanel", "PanelContainer")
	theme.set_stylebox("panel", "SubPanel", sub_box)

	theme.set_type_variation("HudSlot", "PanelContainer")
	theme.set_stylebox("panel", "HudSlot", _tex_box(tex_slot_norm, 8, 8, 8, 8, 8, 8))

	theme.set_type_variation("CurrencyStrip", "PanelContainer")
	theme.set_stylebox("panel", "CurrencyStrip", _tex_box(tex_currency, 10, 6, 10, 6, 10, 4))

	theme.set_type_variation("BannerPanel", "PanelContainer")
	theme.set_stylebox("panel", "BannerPanel", _tex_box(tex_banner, 22, 10, 22, 10, 34, 10))

	theme.set_type_variation("PromptBox", "PanelContainer")
	theme.set_stylebox("panel", "PromptBox", _tex_box(tex_currency, 10, 6, 10, 6, 14, 7))

	theme.set_type_variation("DialogueSpeech", "PanelContainer")
	theme.set_stylebox("panel", "DialogueSpeech", _tex_box(tex_window, 14, 14, 14, 14, 20, 14))

	theme.set_type_variation("DialogueChoices", "PanelContainer")
	theme.set_stylebox("panel", "DialogueChoices", _tex_box(tex_subpanel, 8, 8, 8, 8, 12, 10))

	theme.set_type_variation("KeyBadgeKB", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgeKB", _tex_box(tex_key_kb, 6, 6, 6, 6, 5, 2))

	theme.set_type_variation("KeyBadgePad", "PanelContainer")
	theme.set_stylebox("panel", "KeyBadgePad", _tex_box(tex_key_pad, 6, 6, 6, 6, 5, 2))

	# --- Chunky PS1 Beveled Scrollbar ---
	var sb_bg := _flat(Color(0.06, 0.055, 0.09, 0.90), Color(0.28, 0.22, 0.14, 0.85), 2, 2, 2)
	var sb_grab := _flat(Color(0.62, 0.48, 0.22, 1.0), Color(0.92, 0.82, 0.50, 1.0), 2, 2, 2)
	var sb_grab_hi := _flat(Color(0.84, 0.70, 0.36, 1.0), Color(0.98, 0.94, 0.74, 1.0), 2, 2, 2)
	theme.set_stylebox("scroll", "VScrollBar", sb_bg)
	theme.set_stylebox("grabber", "VScrollBar", sb_grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hi)
	theme.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hi)

	# --- Vintage PS1 Typography Type Variations ---
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", font_display)
	theme.set_color("font_color", "TitleLabel", col_gold)
	theme.set_font_size("font_size", "TitleLabel", 24)

	theme.set_type_variation("SectionLabel", "Label")
	theme.set_font("font", "SectionLabel", font_display)
	theme.set_color("font_color", "SectionLabel", Color(0.88, 0.78, 0.48, 1.0))
	theme.set_font_size("font_size", "SectionLabel", 15)

	theme.set_type_variation("HudHeaderLabel", "Label")
	theme.set_font("font", "HudHeaderLabel", font_display)
	theme.set_color("font_color", "HudHeaderLabel", col_bone)
	theme.set_font_size("font_size", "HudHeaderLabel", 15)

	theme.set_type_variation("SlotNameLabel", "Label")
	theme.set_font("font", "SlotNameLabel", font_vintage)
	theme.set_color("font_color", "SlotNameLabel", col_bone)
	theme.set_font_size("font_size", "SlotNameLabel", 16)

	theme.set_type_variation("CurrencyValueLabel", "Label")
	theme.set_font("font", "CurrencyValueLabel", font_display)
	theme.set_color("font_color", "CurrencyValueLabel", col_bone)
	theme.set_font_size("font_size", "CurrencyValueLabel", 16)

	theme.set_type_variation("HintLabel", "Label")
	theme.set_font("font", "HintLabel", font_body)
	theme.set_color("font_color", "HintLabel", col_bone_muted)
	theme.set_font_size("font_size", "HintLabel", 14)

	DirAccess.make_dir_recursive_absolute("res://resources/ui")
	var err := ResourceSaver.save(theme, "res://resources/ui/eternafall_theme.tres")
	if err != OK:
		push_error("Failed to save eternafall_theme.tres: " + str(err))
		quit(1)
	else:
		print("Saved vintage PS1 res://resources/ui/eternafall_theme.tres!")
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
