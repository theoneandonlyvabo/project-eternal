extends Control
class_name MedievalVitalBars

# Elden Ring x Witcher 3 borderless Top-Left Vitals widget:
# Octagonal hammered-iron & antique-brass Arcane Crest Medallion on the left,
# three sleek tapered metallic bars (Vitality, Arcane, Acuity) extending cleanly
# over the world — zero web box container, zero noisy numeric spam.

var hp_ratio: float = 1.0
var hp_trail_ratio: float = 1.0
var arcane_ratio: float = 1.0
var arcane_trail_ratio: float = 1.0
var acuity_ratio: float = 0.0
var acuity_active: bool = false
var in_combat: bool = false

var delta_text: String = ""
var delta_is_heal: bool = false
var delta_alpha: float = 0.0

var _pulse_tick: int = 0
var _crest_tex: Texture2D = null
var _crest_glow_tex: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(336.0, 62.0)
	_crest_tex = MedievalUIStyle.get_tex("res://assets/ui/hud_crest.png")
	_crest_glow_tex = MedievalUIStyle.get_tex("res://assets/ui/hud_crest_glow.png")


func set_values(
	p_hp: float, p_hp_trail: float,
	p_arc: float, p_arc_trail: float,
	p_acu: float, p_acu_active: bool,
	p_in_combat: bool
) -> void:
	hp_ratio = clampf(p_hp, 0.0, 1.0)
	hp_trail_ratio = clampf(p_hp_trail, hp_ratio, 1.0)
	arcane_ratio = clampf(p_arc, 0.0, 1.0)
	arcane_trail_ratio = clampf(p_arc_trail, arcane_ratio, 1.0)
	acuity_ratio = clampf(p_acu, 0.0, 1.0)
	acuity_active = p_acu_active
	in_combat = p_in_combat
	queue_redraw()


func set_delta(text_val: String, is_heal: bool, alpha_val: float) -> void:
	delta_text = text_val
	delta_is_heal = is_heal
	delta_alpha = clampf(alpha_val, 0.0, 1.0)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	_pulse_tick += 1
	if is_visible_in_tree() and (acuity_active or in_combat):
		queue_redraw()


func _draw() -> void:
	var bar_x := 56.0
	var hp_w := 234.0
	var arc_w := 182.0
	var acu_w := 142.0

	# Forged wrought-iron & tarnished-brass collar bracket uniting medallion and bars
	var collar := PackedVector2Array([
		Vector2(44.0, 9.0),
		Vector2(66.0, 9.0),
		Vector2(62.0, 50.0),
		Vector2(44.0, 50.0),
	])
	draw_colored_polygon(collar, Color(0.07, 0.06, 0.052, 0.90))
	draw_polyline(PackedVector2Array([collar[0], collar[1], collar[2], collar[3]]), Color(0.56, 0.48, 0.33, 0.78), 1.2)

	# 1. Three sleek tapered medieval metallic bars extending right from the crest
	# Top: Vitality (deep oxblood crimson, antique gold damage trail)
	_draw_tapered_bar(
		Rect2(bar_x, 12.0, hp_w, 11.0),
		hp_ratio, hp_trail_ratio,
		Color(0.64, 0.16, 0.15, 0.98),
		Color(0.46, 0.09, 0.09, 0.98),
		Color(0.30, 0.05, 0.05, 0.98),
		Color(0.74, 0.56, 0.27, 0.92),
		Color(0.58, 0.49, 0.33, 0.92),
		8.0
	)

	# Middle: Arcane / Magic (deep mystical twilight sapphire, silver-blue trail + subtle moonlit gleam)
	_draw_tapered_bar(
		Rect2(bar_x, 28.0, arc_w, 8.0),
		arcane_ratio, arcane_trail_ratio,
		Color(0.32, 0.56, 0.80, 0.98),
		Color(0.16, 0.34, 0.58, 0.98),
		Color(0.09, 0.20, 0.38, 0.98),
		Color(0.48, 0.65, 0.80, 0.85),
		Color(0.56, 0.52, 0.40, 0.88),
		6.5
	)
	if arcane_ratio > 0.03:
		var shimmer := 0.22 + 0.14 * sin(float(_pulse_tick) * 0.16)
		var glint_w := (arc_w - 6.0) * arcane_ratio
		draw_line(Vector2(bar_x + 2.0, 29.5), Vector2(bar_x + 2.0 + glint_w, 29.5), Color(0.76, 0.88, 0.98, shimmer), 1.0)

	# Bottom: Acuity (burnished antique ochre-gold; softly illuminated when Unbroken)
	var acu_pulse := 0.5 + 0.5 * sin(float(_pulse_tick) * 0.26)
	var acu_top := Color(0.84, 0.72, 0.40, 0.98).lerp(Color(0.95, 0.87, 0.62, 1.0), acu_pulse if acuity_active else 0.0)
	var acu_mid := Color(0.62, 0.50, 0.24, 0.96).lerp(Color(0.82, 0.70, 0.38, 0.98), acu_pulse if acuity_active else 0.0)
	var acu_bot := Color(0.38, 0.30, 0.14, 0.96)
	var acu_rim := Color(0.86, 0.74, 0.46, 0.98) if acuity_active else Color(0.48, 0.42, 0.30, 0.84)
	_draw_tapered_bar(
		Rect2(bar_x, 41.0, acu_w, 6.0),
		acuity_ratio, acuity_ratio,
		acu_top, acu_mid, acu_bot,
		acu_mid, acu_rim,
		5.0
	)

	# 2. Left Octagonal Medieval Arcane Crest Medallion overlapping bar roots cleanly
	var crest_rect := Rect2(0.0, 2.0, 58.0, 58.0)
	if _crest_tex:
		draw_texture_rect(_crest_tex, crest_rect, false)
	if _crest_glow_tex and (in_combat or acuity_active):
		var breath := 0.45 + 0.35 * sin(float(_pulse_tick) * (0.24 if acuity_active else 0.14))
		var glow_col := Color(0.96, 0.84, 0.54, breath * 0.85) if acuity_active else Color(0.86, 0.68, 0.42, breath * 0.52)
		draw_texture_rect(_crest_glow_tex, crest_rect, false, glow_col)

	# 3. Subtle transient damage / heal number beside HP tip (only appears briefly on hit/heal)
	var font := MedievalUIStyle.get_display_font(false)
	if delta_alpha > 0.01 and not delta_text.is_empty() and font:
		var dpos := Vector2(bar_x + hp_w + 8.0, 22.0)
		var dcol := Color(0.56, 0.82, 0.66, delta_alpha) if delta_is_heal else Color(0.92, 0.40, 0.32, delta_alpha)
		draw_string_outline(font, dpos, delta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0.02, 0.015, 0.01, 0.90 * delta_alpha))
		draw_string(font, dpos, delta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, dcol)

	# 4. Quiet serif whisper "Unbroken" beside Acuity tip ONLY during Peak Acuity
	if acuity_active and font:
		var upos := Vector2(bar_x + acu_w + 8.0, 47.0)
		var ualpha := 0.84 + 0.16 * acu_pulse
		draw_string_outline(font, upos, "Unbroken", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.02, 0.015, 0.01, 0.90))
		draw_string(font, upos, "Unbroken", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.94, 0.84, 0.56, ualpha))


func _draw_tapered_bar(
	rect: Rect2,
	fill_ratio: float,
	trail_ratio: float,
	col_top: Color,
	col_mid: Color,
	col_bot: Color,
	col_trail: Color,
	col_rim: Color,
	taper: float
) -> void:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var y1 := y0 + h
	var x_top_end := x0 + w
	var x_bot_end := x0 + w - taper

	# Subtle dark drop shadow behind bar
	var shadow_poly := PackedVector2Array([
		Vector2(x0 - 1.0, y0 + 2.0),
		Vector2(x_top_end + 2.0, y0 + 2.0),
		Vector2(x_bot_end + 2.0, y1 + 2.5),
		Vector2(x0 - 1.0, y1 + 2.5),
	])
	draw_colored_polygon(shadow_poly, Color(0.0, 0.0, 0.0, 0.56))

	# Recessed hammered dark-iron trough
	var trough := PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x_top_end, y0),
		Vector2(x_bot_end, y1),
		Vector2(x0, y1),
	])
	draw_colored_polygon(trough, Color(0.055, 0.048, 0.042, 0.88))

	# Inner padding for pigment fills
	var ix0 := x0 + 1.5
	var iy0 := y0 + 1.5
	var ih := maxf(2.0, h - 3.0)
	var iy1 := iy0 + ih
	var iw := maxf(2.0, w - 3.0)
	var itaper := taper * (ih / maxf(1.0, h))

	# Delayed trail fill
	if trail_ratio > fill_ratio + 0.002:
		var tx_top := ix0 + iw * trail_ratio
		var tx_bot := maxf(ix0, tx_top - itaper * trail_ratio)
		var trail_poly := PackedVector2Array([
			Vector2(ix0, iy0),
			Vector2(tx_top, iy0),
			Vector2(tx_bot, iy1),
			Vector2(ix0, iy1),
		])
		draw_colored_polygon(trail_poly, col_trail)

	# Rich 3-band beveled alchemical pigment fill
	if fill_ratio > 0.002:
		var fx_top := ix0 + iw * fill_ratio
		var fx_bot := maxf(ix0, fx_top - itaper * fill_ratio)
		var ym_hi := iy0 + ih * 0.34
		var ym_lo := iy0 + ih * 0.72
		var fx_m1 := lerpf(fx_top, fx_bot, 0.34)
		var fx_m2 := lerpf(fx_top, fx_bot, 0.72)

		draw_colored_polygon(PackedVector2Array([
			Vector2(ix0, iy0), Vector2(fx_top, iy0), Vector2(fx_m1, ym_hi), Vector2(ix0, ym_hi)
		]), col_top)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ix0, ym_hi), Vector2(fx_m1, ym_hi), Vector2(fx_m2, ym_lo), Vector2(ix0, ym_lo)
		]), col_mid)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ix0, ym_lo), Vector2(fx_m2, ym_lo), Vector2(fx_bot, iy1), Vector2(ix0, iy1)
		]), col_bot)

		# Crisp pale metallic highlight along active tip
		if fill_ratio < 0.995:
			draw_line(Vector2(fx_top, iy0), Vector2(fx_bot, iy1), Color(0.96, 0.92, 0.80, 0.55), 1.2)

	# Tarnished antique-brass forged rails + outer dark iron hairline
	var rim_pts := PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x_top_end, y0),
		Vector2(x_bot_end, y1),
		Vector2(x0, y1),
	])
	draw_polyline(rim_pts, col_rim, 1.35)
	# Subtle upper specular gleam on top brass rail
	draw_line(Vector2(x0 + 2.0, y0), Vector2(x_top_end - 2.0, y0), Color(0.86, 0.77, 0.56, 0.42), 1.0)
	# Tiny ornamental diamond finial at bar tip
	var tip := Vector2(x_top_end + 1.0, y0 + 1.0)
	var d_pts := PackedVector2Array([
		tip + Vector2(0.0, -2.2),
		tip + Vector2(2.6, 0.0),
		tip + Vector2(0.0, 2.2),
		tip + Vector2(-2.6, 0.0),
	])
	draw_colored_polygon(d_pts, col_rim)
