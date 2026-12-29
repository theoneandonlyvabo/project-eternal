extends Control
class_name MedievalVitalBars

# HD Battle-Worn Top-Left Vitals Widget (Elden Ring x Dark Souls):
# Smooth anti-aliased octagonal weathered-bronze Arcane Crest Medallion united with
# 4 slim tarnished-iron bars using pale desaturated war pigments
# (dried-blood HP, muted olive-moss Stamina, cold storm-slate Arcane, pale brass Acuity).

var hp_ratio: float = 1.0
var hp_trail_ratio: float = 1.0
var stamina_ratio: float = 1.0
var stamina_trail_ratio: float = 1.0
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(340.0, 68.0)
	_crest_tex = MedievalUIStyle.get_tex("res://assets/ui/hud_crest.png")
	_crest_glow_tex = MedievalUIStyle.get_tex("res://assets/ui/hud_crest_glow.png")


func set_values(
	p_hp: float, p_hp_trail: float,
	p_sta: float, p_sta_trail: float,
	p_arc: float, p_arc_trail: float,
	p_acu: float, p_acu_active: bool,
	p_in_combat: bool
) -> void:
	hp_ratio = clampf(p_hp, 0.0, 1.0)
	hp_trail_ratio = clampf(p_hp_trail, hp_ratio, 1.0)
	stamina_ratio = clampf(p_sta, 0.0, 1.0)
	stamina_trail_ratio = clampf(p_sta_trail, stamina_ratio, 1.0)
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
	var sta_w := 202.0
	var arc_w := 172.0
	var acu_w := 138.0

	# Forged dark-iron collar uniting octagonal crest with the 4 slim bar roots
	draw_rect(Rect2(45.0, 8.0, 16.0, 50.0), Color(0.03, 0.028, 0.026, 0.88))
	draw_rect(Rect2(46.0, 9.0, 14.0, 48.0), Color(0.08, 0.075, 0.068, 0.92))
	draw_line(Vector2(46.0, 9.0), Vector2(60.0, 9.0), Color(0.50, 0.45, 0.37, 0.78), 1.0, true)
	draw_line(Vector2(46.0, 57.0), Vector2(60.0, 57.0), Color(0.28, 0.25, 0.20, 0.78), 1.0, true)

	# 1. Vitality Bar (Battle-worn dried arterial crimson + pale dusty bone-ochre trail)
	_draw_hd_bar(
		bar_x, 9.0, hp_w, 11.0,
		hp_ratio, hp_trail_ratio,
		Color(0.58, 0.25, 0.23, 1.0),
		Color(0.44, 0.16, 0.15, 1.0),
		Color(0.26, 0.085, 0.085, 1.0),
		Color(0.66, 0.57, 0.40, 0.92),
		Color(0.54, 0.48, 0.39, 0.90),
		Color(0.28, 0.25, 0.20, 0.90)
	)

	# 2. Stamina Bar (Pale desaturated war-moss / dried olive-sage)
	_draw_hd_bar(
		bar_x, 24.0, sta_w, 9.0,
		stamina_ratio, stamina_trail_ratio,
		Color(0.42, 0.51, 0.39, 1.0),
		Color(0.27, 0.36, 0.25, 1.0),
		Color(0.16, 0.22, 0.15, 1.0),
		Color(0.56, 0.58, 0.46, 0.88),
		Color(0.48, 0.44, 0.36, 0.86),
		Color(0.25, 0.23, 0.19, 0.86)
	)

	# 3. Arcane Bar (Pale cold storm-slate / faded ink-cerulean)
	_draw_hd_bar(
		bar_x, 37.0, arc_w, 9.0,
		arcane_ratio, arcane_trail_ratio,
		Color(0.39, 0.50, 0.58, 1.0),
		Color(0.24, 0.34, 0.42, 1.0),
		Color(0.14, 0.21, 0.27, 1.0),
		Color(0.52, 0.60, 0.66, 0.88),
		Color(0.48, 0.44, 0.36, 0.86),
		Color(0.25, 0.23, 0.19, 0.86)
	)

	# 4. Acuity / Rage Bar (Tarnished pale ash-ochre; subtle smooth pulse when Unbroken)
	var pulse := 0.5 + 0.5 * sin(float(_pulse_tick) * 0.22)
	var acu_hi := Color(0.84, 0.79, 0.66, 1.0).lerp(Color(0.70, 0.63, 0.49, 1.0), 1.0 - pulse) if acuity_active else Color(0.68, 0.61, 0.46, 1.0)
	var acu_mid := Color(0.62, 0.54, 0.38, 1.0) if acuity_active else Color(0.50, 0.44, 0.31, 1.0)
	var acu_lo := Color(0.31, 0.26, 0.18, 1.0)
	var acu_rim_hi := Color(0.74, 0.68, 0.55, 0.94) if acuity_active else Color(0.46, 0.42, 0.34, 0.84)
	_draw_hd_bar(
		bar_x, 50.0, acu_w, 7.0,
		acuity_ratio, acuity_ratio,
		acu_hi, acu_mid, acu_lo,
		acu_mid, acu_rim_hi, Color(0.24, 0.21, 0.17, 0.84)
	)

	# 5. Crisp HD 64x64 (from 192x192 mipmapped) Octagonal Weathered Crest Medallion
	var crest_rect := Rect2(0.0, 2.0, 64.0, 64.0)
	if _crest_tex:
		draw_texture_rect(_crest_tex, crest_rect, false)
	if _crest_glow_tex and (in_combat or acuity_active):
		var glow_a := (0.45 + 0.30 * pulse) if acuity_active else (0.22 + 0.16 * pulse)
		var gcol := Color(0.86, 0.80, 0.65, glow_a) if acuity_active else Color(0.64, 0.76, 0.68, glow_a)
		draw_texture_rect(_crest_glow_tex, crest_rect, false, gcol)

	# 6. Crisp HD floating transient hit/heal delta beside HP tip (subtle drop shadow)
	var font := MedievalUIStyle.get_display_font(false)
	if delta_alpha > 0.05 and not delta_text.is_empty() and font:
		var dpos := Vector2(bar_x + hp_w + 10.0, 19.0)
		var dcol := Color(0.62, 0.74, 0.65, delta_alpha) if delta_is_heal else Color(0.78, 0.46, 0.42, delta_alpha)
		_draw_shadowed_string(font, dpos, delta_text, 14, dcol, delta_alpha)

	# 7. Subtle "UNBROKEN" beside Acuity tip during Peak Acuity (floating drop shadow)
	if acuity_active and font:
		var upos := Vector2(bar_x + acu_w + 10.0, 58.0)
		var ucol := Color(0.84, 0.79, 0.66, 0.78 + 0.20 * pulse)
		_draw_shadowed_string(font, upos, "UNBROKEN", 12, ucol, 0.95)


func _draw_shadowed_string(font: Font, pos: Vector2, text: String, font_size: int, col: Color, alpha_scale: float) -> void:
	var sh := Color(0.02, 0.018, 0.016, 0.72 * alpha_scale)
	draw_string(font, pos + Vector2(1.0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, sh)
	draw_string(font, pos + Vector2(0.0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(sh.r, sh.g, sh.b, sh.a * 0.55))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _draw_hd_bar(
	x: float, y: float, w: float, h: float,
	fill_r: float, trail_r: float,
	c_hi: Color, c_mid: Color, c_lo: Color,
	c_trail: Color, rim_hi: Color, rim_lo: Color
) -> void:
	# Subtle soft drop shadow directly beneath bar (floating over 3D world)
	draw_rect(Rect2(x + 1.0, y + 2.0, w + 1.0, h + 1.0), Color(0.015, 0.014, 0.013, 0.52))
	# Outer dark ink edge
	draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), Color(0.03, 0.028, 0.026, 0.90))

	# Dark weathered ash trough
	draw_rect(Rect2(x, y, w, h), Color(0.06, 0.056, 0.052, 0.94))

	var ix := x + 1.5
	var iy := y + 1.5
	var iw := maxf(1.0, w - 3.0)
	var ih := maxf(1.0, h - 3.0)

	# Smooth delayed pale-ochre damage trail
	var tw := iw * trail_r
	var fw := iw * fill_r
	if tw > fw + 0.4:
		draw_rect(Rect2(ix + fw, iy, tw - fw, ih), c_trail)

	# Smooth 3-tier battle-worn pigment fill (subtle metallic top catch, matte body, shaded underside)
	if fw >= 0.8:
		draw_rect(Rect2(ix, iy, fw, ih), c_mid)
		var sheen_h := minf(2.0, ih * 0.32)
		draw_rect(Rect2(ix, iy, fw, sheen_h), c_hi)
		if ih >= 4.0:
			var shade_h := minf(2.0, ih * 0.30)
			draw_rect(Rect2(ix, iy + ih - shade_h, fw, shade_h), c_lo)
		# Delicate pale ash glint at active fill tip
		if fw < iw - 1.0:
			draw_rect(Rect2(ix + fw - 1.2, iy, 1.2, ih), Color(0.88, 0.85, 0.78, 0.65))

	# Razor-thin 1px tarnished antique-bronze bevel border
	draw_line(Vector2(x, y), Vector2(x + w, y), rim_hi, 1.0, true)
	draw_line(Vector2(x, y), Vector2(x, y + h), rim_hi, 1.0, true)
	draw_line(Vector2(x, y + h), Vector2(x + w, y + h), rim_lo, 1.0, true)
	draw_line(Vector2(x + w, y), Vector2(x + w, y + h), rim_lo, 1.0, true)

	# Delicate tapered tarnished-brass finial point on right tip
	var cy := y + h * 0.5
	var tip := PackedVector2Array([
		Vector2(x + w - 0.5, cy - h * 0.5),
		Vector2(x + w + 4.5, cy),
		Vector2(x + w - 0.5, cy + h * 0.5),
	])
	draw_colored_polygon(tip, Color(0.03, 0.028, 0.026, 0.90))
	var tip_in := PackedVector2Array([
		Vector2(x + w, cy - h * 0.36),
		Vector2(x + w + 3.2, cy),
		Vector2(x + w, cy + h * 0.36),
	])
	draw_colored_polygon(tip_in, rim_hi)
