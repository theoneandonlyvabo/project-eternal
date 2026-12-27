extends RefCounted
class_name MedievalUIStyle

# Centralized Vintage PS1 Dark-Fantasy UI visual tokens, aliased serif font accessors,
# 16x16 pixel-art icon resolver, and crisp Nearest pixel helpers.

# --- Clean 15-bit PS1 RPG Palette (Castlevania SotN / Vagrant Story / King's Field) ---
const COL_BACKDROP := Color(0.03, 0.025, 0.045, 0.78)
const COL_SIDEBAR := Color(0.06, 0.055, 0.09, 0.94)
const COL_PARCHMENT := Color(0.94, 0.91, 0.82, 1.0)
const COL_PARCHMENT_DIM := Color(0.72, 0.69, 0.62, 1.0)
const COL_PARCHMENT_FAINT := Color(0.56, 0.54, 0.52, 0.90)
const COL_GOLD_TITLE := Color(0.94, 0.84, 0.50, 1.0)
const COL_GOLD_BRIGHT := Color(0.99, 0.94, 0.72, 1.0)
const COL_BRASS_RULE := Color(0.74, 0.58, 0.26, 1.0)
const COL_BRASS_FAINT := Color(0.48, 0.35, 0.14, 0.85)
const COL_CRIMSON_TEXT := Color(0.90, 0.34, 0.30, 1.0)
const COL_SAPPHIRE_TEXT := Color(0.56, 0.76, 0.96, 1.0)
const COL_JADE_TEXT := Color(0.52, 0.84, 0.62, 1.0)
const COL_AMBER_TEXT := Color(0.94, 0.80, 0.42, 1.0)
const COL_SHADOW := Color(0.03, 0.025, 0.04, 1.0)

static var _display_font: FontVariation = null
static var _body_font: FontVariation = null
static var _italic_font: FontVariation = null
static var _tex_cache: Dictionary = {}


static func apply_ps1_nearest(ctrl: Control) -> void:
	if ctrl:
		ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func get_display_font(_bold: bool = false) -> Font:
	if _display_font == null:
		var f: FontFile = load("res://assets/fonts/almendra_bold.ttf")
		_display_font = FontVariation.new()
		_display_font.base_font = f
		_display_font.spacing_glyph = 1
	return _display_font


static func get_body_font() -> Font:
	if _body_font == null:
		var ts := TextServerManager.get_primary_interface()
		var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652
		var f: FontFile = load("res://assets/fonts/eb_garamond.ttf")
		_body_font = FontVariation.new()
		_body_font.base_font = f
		_body_font.variation_opentype = { wght_tag: 550 }
	return _body_font


static func get_italic_font() -> Font:
	if _italic_font == null:
		var f: FontFile = load("res://assets/fonts/eb_garamond_italic.ttf")
		_italic_font = FontVariation.new()
		_italic_font.base_font = f
	return _italic_font


static func get_tex(res_path: String) -> Texture2D:
	if not _tex_cache.has(res_path):
		_tex_cache[res_path] = load(res_path) as Texture2D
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
	if id_low.contains("bell") or id_low.contains("key"):
		return get_icon("icon_key")

	var slot := str(def.get("slot", ""))
	match slot:
		"head": return get_icon("icon_helm")
		"chest": return get_icon("icon_armor")
		"legs": return get_icon("icon_greaves")
		"off_hand": return get_icon("icon_relic")
		"accessory": return get_icon("icon_ring")
		"consumable": return get_icon("icon_vial_crimson")
		"key": return get_icon("icon_key")
		"main_hand": return get_icon("icon_sword")
	return get_icon("icon_relic")


static func get_slot_icon(slot_name: String) -> Texture2D:
	match slot_name:
		"head": return get_icon("icon_helm")
		"chest": return get_icon("icon_armor")
		"legs": return get_icon("icon_greaves")
		"main_hand": return get_icon("icon_sword")
		"off_hand": return get_icon("icon_relic")
		"accessory": return get_icon("icon_ring")
	return get_icon("icon_relic")


static func get_spell_icon(type_tag: String) -> Texture2D:
	match type_tag.to_upper():
		"PROJ": return get_icon("icon_spell_proj")
		"AREA": return get_icon("icon_spell_area")
		"CAST": return get_icon("icon_spell_cast")
		"CONJ": return get_icon("icon_spell_conj")
		"BUFF": return get_icon("icon_spell_buff")
	return get_icon("icon_spell_proj")


static func make_filigree_divider(min_height: float = 14.0) -> Control:
	# 3-part pixel-exact divider so the center gold diamond never stretches on wide windows!
	var hb := HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0.0, min_height)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	for side in range(2):
		var line_v := VBoxContainer.new()
		line_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line_v.add_theme_constant_override("separation", 0)
		line_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var top_r := ColorRect.new()
		top_r.custom_minimum_size = Vector2(0.0, 2.0)
		top_r.color = COL_BRASS_RULE
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bot_r := ColorRect.new()
		bot_r.custom_minimum_size = Vector2(0.0, 2.0)
		bot_r.color = Color(0.26, 0.18, 0.08, 1.0)
		bot_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line_v.add_child(top_r)
		line_v.add_child(bot_r)
		hb.add_child(line_v)
		if side == 0:
			var dia := TextureRect.new()
			dia.texture = get_icon("icon_quest")
			dia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			dia.custom_minimum_size = Vector2(14.0, 14.0)
			dia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			dia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(dia)
	return hb


static func make_hrule(col: Color = COL_BRASS_FAINT) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0.0, 2.0)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func make_vrule(col: Color = COL_BRASS_FAINT) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(2.0, 0.0)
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
