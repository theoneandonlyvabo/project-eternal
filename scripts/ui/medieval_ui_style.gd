extends RefCounted
class_name MedievalUIStyle

# Centralized HD Battle-Worn Dark-Fantasy UI visual tokens (Elden Ring x Dark Souls),
# crisp anti-aliased Cinzel + EB Garamond font accessors, 64x64 HD icon resolver,
# and floating unboxed text drop-shadow helper.

# --- Pale, Desaturated Battle-Worn Ash & Tarnished Bronze Palette ---
const COL_BACKDROP        := Color(0.032, 0.030, 0.028, 0.76)
const COL_SIDEBAR         := Color(0.055, 0.052, 0.048, 0.92)
const COL_PARCHMENT       := Color(0.84, 0.81, 0.75, 1.0)
const COL_PARCHMENT_DIM   := Color(0.60, 0.575, 0.525, 1.0)
const COL_PARCHMENT_FAINT := Color(0.42, 0.405, 0.375, 0.92)
const COL_GOLD_TITLE      := Color(0.78, 0.72, 0.59, 1.0)
const COL_GOLD_BRIGHT     := Color(0.89, 0.85, 0.75, 1.0)
const COL_BRASS_RULE      := Color(0.50, 0.45, 0.37, 0.82)
const COL_BRASS_FAINT     := Color(0.36, 0.325, 0.27, 0.58)
const COL_CRIMSON_TEXT    := Color(0.72, 0.38, 0.35, 1.0)
const COL_SAPPHIRE_TEXT   := Color(0.52, 0.64, 0.72, 1.0)
const COL_JADE_TEXT       := Color(0.57, 0.69, 0.61, 1.0)
const COL_AMBER_TEXT      := Color(0.78, 0.69, 0.52, 1.0)
const COL_SHADOW          := Color(0.02, 0.018, 0.016, 0.78)
const COL_SHADOW_SUBTLE   := Color(0.02, 0.018, 0.016, 0.34)

# Pale worn BBCode hex tags for RichTextLabel detail views
const HEX_TITLE := "#c7b896"
const HEX_MUTED := "#999286"
const HEX_SAGE  := "#91b09c"
const HEX_BLOOD := "#b86159"

static var _display_font: FontVariation = null
static var _display_bold_font: FontVariation = null
static var _body_font: FontVariation = null
static var _italic_font: FontVariation = null
static var _tex_cache: Dictionary = {}


static func apply_hd_ui_filter(ctrl: Control) -> void:
	if ctrl:
		ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func apply_hd_icon_filter(ctrl: Control) -> void:
	if ctrl:
		ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


# Kept as compatibility alias so legacy call sites automatically inherit crisp HD linear filtering.
static func apply_ps1_nearest(ctrl: Control) -> void:
	apply_hd_ui_filter(ctrl)


static func apply_floating_shadow(lbl: Control, offset_y: int = 1, blur_size: int = 1, alpha: float = 0.72) -> void:
	if lbl == null:
		return
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.018, 0.016, alpha))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", offset_y)
	lbl.add_theme_constant_override("shadow_outline_size", blur_size)
	lbl.add_theme_constant_override("outline_size", 0)


static func get_display_font(bold: bool = false) -> Font:
	var ts := TextServerManager.get_primary_interface()
	var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652
	if bold:
		if _display_bold_font == null:
			var fb: FontFile = load("res://assets/fonts/cinzel.ttf")
			_display_bold_font = FontVariation.new()
			_display_bold_font.base_font = fb
			_display_bold_font.variation_opentype = { wght_tag: 650 }
			_display_bold_font.spacing_glyph = 1
		return _display_bold_font
	if _display_font == null:
		var f: FontFile = load("res://assets/fonts/cinzel.ttf")
		_display_font = FontVariation.new()
		_display_font.base_font = f
		_display_font.variation_opentype = { wght_tag: 540 }
		_display_font.spacing_glyph = 1
	return _display_font


static func get_body_font() -> Font:
	if _body_font == null:
		var ts := TextServerManager.get_primary_interface()
		var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652
		var f: FontFile = load("res://assets/fonts/eb_garamond.ttf")
		_body_font = FontVariation.new()
		_body_font.base_font = f
		_body_font.variation_opentype = { wght_tag: 500 }
	return _body_font


static func get_italic_font() -> Font:
	if _italic_font == null:
		var f: FontFile = load("res://assets/fonts/eb_garamond_italic.ttf")
		_italic_font = FontVariation.new()
		_italic_font.base_font = f
	return _italic_font


static func get_tex(res_path: String) -> Texture2D:
	if not _tex_cache.has(res_path):
		var tex: Texture2D = null
		if ResourceLoader.exists(res_path):
			tex = load(res_path) as Texture2D
		if tex == null:
			var abs_path := ProjectSettings.globalize_path(res_path)
			if FileAccess.file_exists(abs_path):
				var img := Image.load_from_file(abs_path)
				if img != null and not img.is_empty():
					tex = ImageTexture.create_from_image(img)
		_tex_cache[res_path] = tex
	return _tex_cache[res_path] as Texture2D


static func get_icon(icon_name: String) -> Texture2D:
	return get_tex("res://assets/ui/icons/%s.png" % icon_name)


static func get_item_icon(item_id: String, def: Dictionary = {}) -> Texture2D:
	if item_id.is_empty():
		return get_icon("icon_unarmed")
	var id_low := item_id.to_lower()
	if id_low.contains("dagger"):
		return get_icon("icon_dagger")
	if id_low.contains("falchion") or id_low.contains("saber") or id_low.contains("katana"):
		return get_icon("icon_curved_blade")
	if id_low.contains("dragonslayer") or id_low.contains("greatsword"):
		return get_icon("icon_greatsword")
	if id_low.contains("axe"):
		return get_icon("icon_axe")
	if id_low.contains("mace") or id_low.contains("hammer"):
		return get_icon("icon_mace")
	if id_low.contains("wand"):
		return get_icon("icon_wand")
	if id_low.contains("staff") or id_low.contains("scepter"):
		return get_icon("icon_staff")
	if id_low.contains("sword") or id_low.contains("rapier"):
		return get_icon("icon_sword")
	if id_low.contains("crimson") or id_low.contains("health"):
		return get_icon("icon_vial_crimson")
	if id_low.contains("arcane") or id_low.contains("draught"):
		return get_icon("icon_vial_arcane")
	if id_low.contains("meat") or id_low.contains("ration"):
		return get_icon("icon_meat")
	if id_low.contains("leather"):
		return get_icon("icon_leather")
	if id_low.contains("essence") or id_low.contains("remnant"):
		return get_icon("icon_essence")
	if id_low.contains("bone"):
		return get_icon("icon_bone")
	if id_low.contains("ingot") or id_low.contains("scrap") or id_low.contains("stone_core"):
		return get_icon("icon_ingot")
	if id_low.contains("cloth") or id_low.contains("shroud"):
		return get_icon("icon_cloth")
	if id_low.contains("tome") or id_low.contains("scroll"):
		return get_icon("icon_scroll")
	if id_low.contains("pouch") or id_low.contains("coin"):
		return get_icon("icon_coin")
	if id_low.contains("locket"):
		return get_icon("icon_ring")
	if id_low.contains("arcane_dust"):
		return get_icon("icon_essence")
	if id_low.contains("lucid") or id_low.contains("shard"):
		return get_icon("icon_shard_lucid")
	if id_low.contains("boot") or id_low.contains("sabaton") or id_low.contains("shoe") or id_low.contains("footwear"):
		return get_icon("icon_boots")
	if id_low.contains("talisman") or id_low.contains("sigil") or id_low.contains("band") or id_low.contains("relic"):
		return get_icon("icon_talisman")
	if id_low.contains("helm") or id_low.contains("hood") or id_low.contains("cowl"):
		return get_icon("icon_helm")
	if id_low.contains("coat") or id_low.contains("cloak") or id_low.contains("plate") or id_low.contains("cuirass") or id_low.contains("shirt") or id_low.contains("tunic"):
		return get_icon("icon_armor")
	if id_low.contains("greaves") or id_low.contains("trouser") or id_low.contains("wrap") or id_low.contains("legging"):
		return get_icon("icon_greaves")
	if id_low.contains("bell") or id_low.contains("key"):
		return get_icon("icon_key")

	var slot := str(def.get("slot", ""))
	match slot:
		"head": return get_icon("icon_helm")
		"chest": return get_icon("icon_armor")
		"legs": return get_icon("icon_greaves")
		"feet": return get_icon("icon_boots")
		"talisman": return get_icon("icon_talisman")
		"off_hand": return get_icon("icon_talisman")
		"accessory": return get_icon("icon_talisman")
		"consumable": return get_icon("icon_vial_crimson")
		"key": return get_icon("icon_key")
		"quest": return get_icon("icon_withershard")
		"main_hand": return get_icon("icon_sword")
	return get_icon("icon_talisman")


static func get_slot_icon(slot_name: String) -> Texture2D:
	match slot_name:
		"head": return get_icon("icon_helm")
		"chest": return get_icon("icon_armor")
		"legs": return get_icon("icon_greaves")
		"feet": return get_icon("icon_boots")
		"talisman": return get_icon("icon_talisman")
		"spell": return get_icon("icon_spell_proj")
		"path": return get_icon("icon_path")
		"main_hand": return get_icon("icon_sword")
		"off_hand": return get_icon("icon_talisman")
		"accessory": return get_icon("icon_talisman")
	return get_icon("icon_talisman")


static func get_spell_icon(type_tag: String) -> Texture2D:
	match type_tag.to_upper():
		"UTIL": return get_icon("icon_spell_util")
		"PROJ": return get_icon("icon_spell_proj")
		"AREA": return get_icon("icon_spell_area")
		"CAST": return get_icon("icon_spell_cast")
		"CONJ": return get_icon("icon_spell_conj")
		"BUFF": return get_icon("icon_spell_buff")
	return get_icon("icon_spell_proj")


static func make_filigree_divider(min_height: float = 12.0) -> Control:
	# Razor-thin HD tarnished-bronze divider with centered etched diamond
	var hb := HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0.0, min_height)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	for side in range(2):
		var line := ColorRect.new()
		line.custom_minimum_size = Vector2(0.0, 1.0)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.color = COL_BRASS_RULE
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(line)
		if side == 0:
			var dia := TextureRect.new()
			dia.texture = get_icon("icon_quest")
			dia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			dia.custom_minimum_size = Vector2(12.0, 12.0)
			dia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			dia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(dia)
	return hb


static func make_hrule(col: Color = COL_BRASS_FAINT) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0.0, 1.0)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func make_vrule(col: Color = COL_BRASS_FAINT) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(1.0, 0.0)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func format_title_case(raw: String) -> String:
	var cleaned := raw.strip_edges()
	if cleaned.is_empty():
		return ""
	var words := cleaned.to_lower().split(" ", false)
	var out: PackedStringArray = []
	for w in words:
		if w.is_empty():
			continue
		if w.begins_with("+") or w.begins_with("["):
			out.append(w.to_upper())
		else:
			out.append(w.substr(0, 1).to_upper() + w.substr(1))
	return " ".join(out)


static func format_number(val: int) -> String:
	var neg := val < 0
	var s := str(absi(val))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[i] + out
		cnt += 1
	return ("-" + out) if neg else out


# Hardware-authentic Xbox controller circular/pill icons & tactile beveled keyboard keycaps!
static func style_input_badge(panel: PanelContainer, label: Label, token: String, using_gamepad: bool, badge_size: int = 26) -> void:
	if panel == null or label == null:
		return
	var tok := token.strip_edges().to_upper()
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	var txt_col := COL_PARCHMENT

	if using_gamepad:
		var is_circle := tok in ["A", "B", "X", "Y", "L3", "R3", "LS", "RS"]
		var rad := int(badge_size / 2) if is_circle else 7
		sb.corner_radius_top_left = rad
		sb.corner_radius_top_right = rad
		sb.corner_radius_bottom_left = rad
		sb.corner_radius_bottom_right = rad
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.border_width_top = 2
		sb.border_width_bottom = 2
		match tok:
			"Y":
				sb.bg_color = Color(0.92, 0.74, 0.14, 0.98)
				sb.border_color = Color(1.0, 0.90, 0.48, 1.0)
				txt_col = Color(0.08, 0.06, 0.03, 1.0)
			"A":
				sb.bg_color = Color(0.22, 0.66, 0.28, 0.98)
				sb.border_color = Color(0.56, 0.92, 0.58, 1.0)
				txt_col = Color(0.98, 0.98, 0.94, 1.0)
			"B":
				sb.bg_color = Color(0.78, 0.20, 0.18, 0.98)
				sb.border_color = Color(0.98, 0.54, 0.48, 1.0)
				txt_col = Color(0.98, 0.96, 0.92, 1.0)
			"X":
				sb.bg_color = Color(0.18, 0.46, 0.82, 0.98)
				sb.border_color = Color(0.54, 0.78, 0.98, 1.0)
				txt_col = Color(0.96, 0.98, 1.0, 1.0)
			"L3", "R3", "LS", "RS":
				sb.bg_color = Color(0.08, 0.08, 0.09, 0.98)
				sb.border_color = Color(0.62, 0.64, 0.68, 0.95)
				txt_col = Color(0.94, 0.95, 0.96, 1.0)
			_:
				# LB / RB / LT / RT / START / BACK / D-PAD
				sb.bg_color = Color(0.13, 0.14, 0.16, 0.98)
				sb.border_color = Color(0.58, 0.60, 0.62, 0.95)
				txt_col = Color(0.94, 0.94, 0.90, 1.0)
		panel.custom_minimum_size = Vector2(float(badge_size), float(badge_size)) if is_circle else Vector2(float(badge_size + 10), float(badge_size - 2))
	else:
		# Tactile beveled keyboard keycap badge!
		sb.bg_color = Color(0.12, 0.115, 0.105, 0.98)
		sb.border_color = Color(0.76, 0.70, 0.56, 0.95)
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 3
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		txt_col = Color(0.96, 0.93, 0.84, 1.0)
		var min_w := float(badge_size) if tok.length() <= 1 else float(badge_size + tok.length() * 6)
		panel.custom_minimum_size = Vector2(min_w, float(badge_size))

	panel.add_theme_stylebox_override("panel", sb)
	label.text = tok
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", txt_col)
	label.add_theme_font_size_override("font_size", 13 if tok.length() > 2 else 14)


static func make_input_glyph_badge(token: String, using_gamepad: bool, badge_size: int = 24) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", get_display_font())
	pc.add_child(lbl)
	style_input_badge(pc, lbl, token, using_gamepad, badge_size)
	return pc


static func populate_prompt_strip(hbox: HBoxContainer, entries: Array, using_gamepad: bool, badge_size: int = 22) -> void:
	if hbox == null:
		return
	for ch in hbox.get_children():
		hbox.remove_child(ch)
		ch.queue_free()
	for i in range(entries.size()):
		var item: Array = entries[i]
		if item.size() < 2:
			continue
		var tok := str(item[0])
		var act := str(item[1])
		hbox.add_child(make_input_glyph_badge(tok, using_gamepad, badge_size))
		var albl := Label.new()
		albl.text = act
		albl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		albl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		albl.add_theme_font_override("font", get_body_font())
		albl.add_theme_font_size_override("font_size", 15)
		albl.add_theme_color_override("font_color", COL_PARCHMENT)
		hbox.add_child(albl)
		if i < entries.size() - 1:
			var sep := Label.new()
			sep.text = " · "
			sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sep.add_theme_color_override("font_color", COL_PARCHMENT_DIM)
			hbox.add_child(sep)
