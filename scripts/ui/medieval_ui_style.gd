extends RefCounted
class_name MedievalUIStyle

# Centralized Medieval Dark-Fantasy visual tokens, font accessors, icon resolution,
# and ornamental divider factories shared across HUD & all menus.

# --- Core Dark-Fantasy Palette (ZERO neon, ZERO cold web-dev teal) ---
const COL_BACKDROP := Color(0.036, 0.032, 0.028, 0.84)
const COL_SIDEBAR := Color(0.038, 0.033, 0.028, 0.88)
const COL_PARCHMENT := Color(0.88, 0.85, 0.78, 1.0)
const COL_PARCHMENT_DIM := Color(0.64, 0.60, 0.52, 0.90)
const COL_PARCHMENT_FAINT := Color(0.56, 0.52, 0.45, 0.82)
const COL_GOLD_TITLE := Color(0.87, 0.78, 0.58, 1.0)
const COL_GOLD_BRIGHT := Color(0.95, 0.88, 0.70, 1.0)
const COL_BRASS_RULE := Color(0.56, 0.48, 0.33, 0.55)
const COL_BRASS_FAINT := Color(0.42, 0.36, 0.25, 0.36)
const COL_CRIMSON_TEXT := Color(0.84, 0.34, 0.30, 1.0)
const COL_SAPPHIRE_TEXT := Color(0.56, 0.72, 0.86, 1.0)
const COL_JADE_TEXT := Color(0.52, 0.78, 0.64, 1.0)
const COL_AMBER_TEXT := Color(0.86, 0.72, 0.42, 1.0)
const COL_SHADOW := Color(0.0, 0.0, 0.0, 0.92)

static var _display_font: FontVariation = null
static var _display_bold_font: FontVariation = null
static var _body_font: FontVariation = null
static var _italic_font: FontVariation = null
static var _tex_cache: Dictionary = {}


static func get_display_font(bold: bool = false) -> Font:
	if _display_font == null:
		var ts := TextServerManager.get_primary_interface()
		var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652
		var f: FontFile = load("res://assets/fonts/Cinzel.ttf")
		_display_font = FontVariation.new()
		_display_font.base_font = f
		_display_font.variation_opentype = { wght_tag: 550 }
		_display_font.spacing_glyph = 1
		_display_bold_font = FontVariation.new()
		_display_bold_font.base_font = f
		_display_bold_font.variation_opentype = { wght_tag: 650 }
		_display_bold_font.spacing_glyph = 2
	return _display_bold_font if bold else _display_font


static func get_body_font() -> Font:
	if _body_font == null:
		var ts := TextServerManager.get_primary_interface()
		var wght_tag: int = ts.name_to_tag("wght") if ts else 2003265652
		var f: FontFile = load("res://assets/fonts/EBGaramond.ttf")
		_body_font = FontVariation.new()
		_body_font.base_font = f
		_body_font.variation_opentype = { wght_tag: 500 }
	return _body_font


static func get_italic_font() -> Font:
	if _italic_font == null:
		var f: FontFile = load("res://assets/fonts/EBGaramond-Italic.ttf")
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
	if id_low.contains("lucid") or id_low.contains("shard"):
		return get_icon("icon_shard_lucid")
	if id_low.contains("bell") or id_low.contains("key"):
		return get_icon("icon_key")

	var slot := str(def.get("slot", ""))
	match slot:
		"head":
			return get_icon("icon_helm")
		"chest":
			return get_icon("icon_armor")
		"legs":
			return get_icon("icon_greaves")
		"off_hand":
			return get_icon("icon_relic")
		"accessory":
			return get_icon("icon_ring")
		"consumable":
			return get_icon("icon_vial_crimson")
		"key":
			return get_icon("icon_key")
		"main_hand":
			return get_icon("icon_sword")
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


static func make_filigree_divider(min_height: float = 11.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_tex("res://assets/ui/divider_filigree.png")
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.custom_minimum_size = Vector2(0.0, min_height)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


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


static func mute_item_color(raw: Color) -> Color:
	# Desaturates any overly bright neon/cyan item colors from data tables so UI stays
	# cohesive in warm parchment/iron dark-fantasy tones.
	return raw.lerp(COL_PARCHMENT, 0.58)
