extends Control
class_name MedievalBossBar

# Minimalist Elden Ring-style Boss Health Bar (Bottom-Center):
# Thin wrought-iron & tarnished-brass double rail with ornamental diamond end-caps,
# rich beveled oxblood-crimson fill, and antique-gold damage trail.

var ratio: float = 1.0
var trail_ratio: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220.0, 14.0)


func set_ratios(p_ratio: float, p_trail: float) -> void:
	ratio = clampf(p_ratio, 0.0, 1.0)
	trail_ratio = clampf(p_trail, ratio, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 20.0 or h < 6.0:
		return

	var pad_x := 8.0
	var bar_y := 2.0
	var bar_h := h - 4.0
	var bar_x := pad_x
	var bar_w := w - pad_x * 2.0

	# Soft drop shadow
	draw_rect(Rect2(bar_x - 1.0, bar_y + 1.5, bar_w + 2.0, bar_h + 1.5), Color(0.0, 0.0, 0.0, 0.62))
	# Deep wrought-iron trough
	draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.055, 0.048, 0.042, 0.90))

	var ix := bar_x + 1.5
	var iy := bar_y + 1.5
	var iw := maxf(2.0, bar_w - 3.0)
	var ih := maxf(2.0, bar_h - 3.0)

	# Tarnished gold damage trail
	if trail_ratio > ratio + 0.001:
		draw_rect(Rect2(ix, iy, iw * trail_ratio, ih), Color(0.76, 0.58, 0.28, 0.92))

	# 3-band deep oxblood crimson beveled fill
	if ratio > 0.001:
		var fw := iw * ratio
		draw_rect(Rect2(ix, iy, fw, ih * 0.35), Color(0.68, 0.16, 0.15, 0.98))
		draw_rect(Rect2(ix, iy + ih * 0.35, fw, ih * 0.38), Color(0.48, 0.08, 0.08, 0.98))
		draw_rect(Rect2(ix, iy + ih * 0.73, fw, ih * 0.27), Color(0.30, 0.04, 0.04, 0.98))
		if ratio < 0.996:
			draw_line(Vector2(ix + fw, iy), Vector2(ix + fw, iy + ih), Color(0.95, 0.88, 0.72, 0.58), 1.2)

	# Tarnished brass frame + subtle outer iron highlight
	var rim := Color(0.64, 0.55, 0.38, 0.92)
	draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), rim, false, 1.3)
	draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w, bar_y), Color(0.86, 0.78, 0.58, 0.45), 1.0)

	# Flared ornamental diamond end-caps (Elden Ring signature)
	var cy := bar_y + bar_h * 0.5
	for end_x: float in [bar_x - 1.0, bar_x + bar_w + 1.0]:
		var outer := PackedVector2Array([
			Vector2(end_x, cy - 5.5),
			Vector2(end_x + 5.5, cy),
			Vector2(end_x, cy + 5.5),
			Vector2(end_x - 5.5, cy),
		])
		var inner := PackedVector2Array([
			Vector2(end_x, cy - 3.0),
			Vector2(end_x + 3.0, cy),
			Vector2(end_x, cy + 3.0),
			Vector2(end_x - 3.0, cy),
		])
		draw_colored_polygon(outer, Color(0.08, 0.07, 0.06, 0.94))
		draw_colored_polygon(inner, rim)
