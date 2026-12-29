extends Control
class_name MedievalBossBar

# HD Battle-Worn Boss Health Bar (Bottom-Center, Elden Ring / Dark Souls style):
# Sleek razor-thin tarnished bronze-iron frame, tapered etched end finials,
# dried arterial crimson fill, and pale dusty bone-ochre damage trail.

var ratio: float = 1.0
var trail_ratio: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(220.0, 14.0)


func set_ratios(p_ratio: float, p_trail: float) -> void:
	ratio = clampf(p_ratio, 0.0, 1.0)
	trail_ratio = clampf(p_trail, ratio, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 32.0 or h < 8.0:
		return

	var pad_x := 10.0
	var bx := pad_x
	var by := 2.0
	var bw := w - pad_x * 2.0
	var bh := h - 4.0
	var cy := by + bh * 0.5

	# Soft dark drop shadow beneath floating boss bar
	draw_rect(Rect2(bx + 1.0, by + 2.0, bw + 1.0, bh + 1.0), Color(0.015, 0.014, 0.013, 0.58))
	# Outer dark charcoal border
	draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0.03, 0.028, 0.026, 0.92))
	# Inner smoked soot trough
	draw_rect(Rect2(bx, by, bw, bh), Color(0.055, 0.052, 0.048, 0.95))

	var ix := bx + 1.5
	var iy := by + 1.5
	var iw := maxf(1.0, bw - 3.0)
	var ih := maxf(1.0, bh - 3.0)

	# Pale dusty bone-ochre damage trail
	var tw := iw * trail_ratio
	var fw := iw * ratio
	if tw > fw + 0.4:
		draw_rect(Rect2(ix + fw, iy, tw - fw, ih), Color(0.66, 0.57, 0.40, 0.92))

	# Battle-worn dried arterial crimson fill
	if fw >= 0.8:
		draw_rect(Rect2(ix, iy, fw, ih), Color(0.45, 0.16, 0.15, 1.0))
		var sheen_h := minf(2.0, ih * 0.34)
		draw_rect(Rect2(ix, iy, fw, sheen_h), Color(0.58, 0.25, 0.23, 1.0))
		if ih >= 4.0:
			var shade_h := minf(2.0, ih * 0.30)
			draw_rect(Rect2(ix, iy + ih - shade_h, fw, shade_h), Color(0.27, 0.085, 0.085, 1.0))
		if fw < iw - 1.0:
			draw_rect(Rect2(ix + fw - 1.4, iy, 1.4, ih), Color(0.86, 0.82, 0.74, 0.68))

	# Razor-thin 1px tarnished antique-bronze bevel
	var rim_hi := Color(0.56, 0.50, 0.40, 0.92)
	var rim_lo := Color(0.28, 0.25, 0.20, 0.92)
	draw_line(Vector2(bx, by), Vector2(bx + bw, by), rim_hi, 1.0, true)
	draw_line(Vector2(bx, by), Vector2(bx, by + bh), rim_hi, 1.0, true)
	draw_line(Vector2(bx, by + bh), Vector2(bx + bw, by + bh), rim_lo, 1.0, true)
	draw_line(Vector2(bx + bw, by), Vector2(bx + bw, by + bh), rim_lo, 1.0, true)

	# Delicate tapered tarnished-brass end-cap diamonds on both ends
	for ex: float in [bx, bx + bw]:
		var outer := PackedVector2Array([
			Vector2(ex, cy - 5.5),
			Vector2(ex + 5.5, cy),
			Vector2(ex, cy + 5.5),
			Vector2(ex - 5.5, cy),
		])
		draw_colored_polygon(outer, Color(0.03, 0.028, 0.026, 0.94))
		var mid := PackedVector2Array([
			Vector2(ex, cy - 4.0),
			Vector2(ex + 4.0, cy),
			Vector2(ex, cy + 4.0),
			Vector2(ex - 4.0, cy),
		])
		draw_colored_polygon(mid, rim_hi)
		var core := PackedVector2Array([
			Vector2(ex, cy - 1.6),
			Vector2(ex + 1.6, cy),
			Vector2(ex, cy + 1.6),
			Vector2(ex - 1.6, cy),
		])
		draw_colored_polygon(core, Color(0.82, 0.78, 0.68, 0.92))
