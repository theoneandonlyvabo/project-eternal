extends Control
class_name MedievalVitalBars

# Vintage PS1 32-bit Borderless Top-Left Vitals Widget:
# Strict 2x integer pixel-art grid (ZERO AA, ZERO blur, ZERO grunge).
# Octagonal pixel-art Arcane Crest Medallion joined to 4 stepped-bevel jewel bars
# (Vitality ruby-red, Stamina emerald-green, Arcane royal-sapphire, Acuity burnished-gold).

const PX: float = 2.0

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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	var bar_x := 58.0
	var hp_w := 232.0
	var sta_w := 200.0
	var arc_w := 172.0
	var acu_w := 140.0

	# Forged pixel-bevel collar uniting octagonal medallion with all 4 bar roots
	draw_rect(Rect2(44.0, 6.0, 22.0, 56.0), Color(0.04, 0.035, 0.055, 1.0))
	draw_rect(Rect2(46.0, 8.0, 18.0, 52.0), Color(0.12, 0.11, 0.16, 1.0))
	draw_rect(Rect2(46.0, 8.0, 18.0, 2.0), Color(0.74, 0.58, 0.26, 1.0))
	draw_rect(Rect2(46.0, 58.0, 18.0, 2.0), Color(0.48, 0.35, 0.14, 1.0))

	# 1. Vitality Bar (classic PS1 ruby-crimson 3-band jewel fill + gold trail)
	_draw_ps1_bar(
		bar_x, 6.0, hp_w, 14.0,
		hp_ratio, hp_trail_ratio,
		Color(0.90, 0.32, 0.28, 1.0),
		Color(0.68, 0.12, 0.12, 1.0),
		Color(0.38, 0.05, 0.07, 1.0),
		Color(0.88, 0.70, 0.28, 1.0),
		Color(0.92, 0.82, 0.50, 1.0),
		Color(0.48, 0.35, 0.14, 1.0)
	)

	# 2. Stamina Bar (classic dark-fantasy forest-emerald 3-band jewel fill + pale sage trail)
	_draw_ps1_bar(
		bar_x, 22.0, sta_w, 12.0,
		stamina_ratio, stamina_trail_ratio,
		Color(0.48, 0.86, 0.56, 1.0),
		Color(0.18, 0.56, 0.30, 1.0),
		Color(0.08, 0.30, 0.16, 1.0),
		Color(0.66, 0.84, 0.60, 1.0),
		Color(0.84, 0.76, 0.48, 1.0),
		Color(0.44, 0.34, 0.16, 1.0)
	)

	# 3. Arcane Bar (classic PS1 royal-sapphire 3-band jewel fill + ice trail)
	_draw_ps1_bar(
		bar_x, 36.0, arc_w, 12.0,
		arcane_ratio, arcane_trail_ratio,
		Color(0.46, 0.72, 0.96, 1.0),
		Color(0.18, 0.38, 0.74, 1.0),
		Color(0.08, 0.18, 0.42, 1.0),
		Color(0.62, 0.80, 0.94, 1.0),
		Color(0.82, 0.74, 0.48, 1.0),
		Color(0.44, 0.34, 0.16, 1.0)
	)

	# 4. Acuity / Rage Bar (burnished vintage gold; crisp stepped flash when Unbroken)
	var blink := ((_pulse_tick / 8) % 2) == 0
	var acu_hi := Color(0.99, 0.96, 0.78, 1.0) if (acuity_active and blink) else Color(0.94, 0.84, 0.50, 1.0)
	var acu_mid := Color(0.88, 0.72, 0.32, 1.0) if acuity_active else Color(0.74, 0.56, 0.22, 1.0)
	var acu_lo := Color(0.46, 0.34, 0.12, 1.0)
	var acu_rim_hi := Color(0.99, 0.94, 0.72, 1.0) if acuity_active else Color(0.74, 0.58, 0.26, 1.0)
	_draw_ps1_bar(
		bar_x, 50.0, acu_w, 10.0,
		acuity_ratio, acuity_ratio,
		acu_hi, acu_mid, acu_lo,
		acu_mid, acu_rim_hi, Color(0.38, 0.26, 0.10, 1.0)
	)

	# 5. Crisp 64x64 (2x Nearest) PS1 Octagonal Crest Medallion
	var crest_rect := Rect2(0.0, 2.0, 64.0, 64.0)
	if _crest_tex:
		draw_texture_rect(_crest_tex, crest_rect, false)
	if _crest_glow_tex and (in_combat or acuity_active):
		var step_a := 0.85 if ((_pulse_tick / 10) % 2 == 0) else 0.45
		var gcol := Color(1.0, 0.96, 0.72, step_a) if acuity_active else Color(0.94, 0.80, 0.48, step_a * 0.65)
		draw_texture_rect(_crest_glow_tex, crest_rect, false, gcol)

	# 6. Crisp aliased transient hit/heal delta beside HP tip (hard 2px PS1 shadow)
	var font := MedievalUIStyle.get_display_font(false)
	if delta_alpha > 0.05 and not delta_text.is_empty() and font:
		var dpos := Vector2(bar_x + hp_w + 10.0, 18.0)
		var dcol := Color(0.52, 0.86, 0.62, delta_alpha) if delta_is_heal else Color(0.96, 0.40, 0.34, delta_alpha)
		draw_string(font, dpos + Vector2(2.0, 2.0), delta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.03, 0.025, 0.04, delta_alpha))
		draw_string(font, dpos, delta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dcol)

	# 7. Crisp vintage "UNBROKEN" beside Acuity tip during Peak Acuity
	if acuity_active and font:
		var upos := Vector2(bar_x + acu_w + 10.0, 60.0)
		var ucol := Color(0.99, 0.94, 0.72, 1.0) if blink else Color(0.92, 0.80, 0.46, 1.0)
		draw_string(font, upos + Vector2(2.0, 2.0), "UNBROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.03, 0.025, 0.04, 1.0))
		draw_string(font, upos, "UNBROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ucol)


func _draw_ps1_bar(
	x: float, y: float, w: float, h: float,
	fill_r: float, trail_r: float,
	c_hi: Color, c_mid: Color, c_lo: Color,
	c_trail: Color, rim_hi: Color, rim_lo: Color
) -> void:
	# Quantize everything to crisp 2px PS1 pixel blocks!
	var qx := floorf(x / PX) * PX
	var qy := floorf(y / PX) * PX
	var qw := floorf(w / PX) * PX
	var qh := floorf(h / PX) * PX

	# Hard 2px pure-black drop shadow (zero soft blur)
	draw_rect(Rect2(qx + PX, qy + PX, qw, qh), Color(0.03, 0.025, 0.04, 0.90))
	# Outer 2px ink outline
	draw_rect(Rect2(qx, qy, qw, qh), Color(0.04, 0.035, 0.055, 1.0))
	# Classic 32-bit gold/bronze pixel bevel frame
	draw_rect(Rect2(qx + PX, qy + PX, qw - PX * 2.0, PX), rim_hi)
	draw_rect(Rect2(qx + PX, qy + PX, PX, qh - PX * 2.0), rim_hi)
	draw_rect(Rect2(qx + PX, qy + qh - PX * 2.0, qw - PX * 2.0, PX), rim_lo)
	draw_rect(Rect2(qx + qw - PX * 2.0, qy + PX, PX, qh - PX * 2.0), rim_lo)

	# Inner dark obsidian trough
	var ix := qx + PX * 2.0
	var iy := qy + PX * 2.0
	var iw := maxf(PX, qw - PX * 4.0)
	var ih := maxf(PX, qh - PX * 4.0)
	draw_rect(Rect2(ix, iy, iw, ih), Color(0.06, 0.055, 0.085, 1.0))

	# Stepped pixel delayed trail
	var tw := floorf((iw * trail_r) / PX) * PX
	var fw := floorf((iw * fill_r) / PX) * PX
	if tw > fw:
		draw_rect(Rect2(ix + fw, iy, tw - fw, ih), c_trail)

	# Classic PS1 3-band stepped jewel fill (top shine, mid body, bottom shade)
	if fw >= PX:
		draw_rect(Rect2(ix, iy, fw, ih), c_mid)
		draw_rect(Rect2(ix, iy, fw, PX), c_hi)
		if ih >= PX * 3.0:
			draw_rect(Rect2(ix, iy + ih - PX, fw, PX), c_lo)
		# Bright pixel vertical glint at active right edge
		if fw < iw:
			draw_rect(Rect2(ix + fw - PX, iy, PX, ih), Color(0.98, 0.96, 0.86, 1.0))

	# Crisp pixel ornamental gold end-cap stud on right tip
	var cx := qx + qw
	var cy := qy + floorf((qh * 0.5) / PX) * PX - PX
	draw_rect(Rect2(cx - PX, cy - PX, PX * 3.0, PX * 4.0), Color(0.04, 0.035, 0.055, 1.0))
	draw_rect(Rect2(cx, cy, PX, PX * 2.0), rim_hi)
