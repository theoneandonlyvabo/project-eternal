extends Control
class_name MedievalBossBar

# Vintage PS1 32-bit Boss Health Bar (Bottom-Center):
# Strict 2px pixel-beveled gold/bronze frame, pixel diamond end-caps,
# stepped 3-band ruby-crimson fill, and golden damage trail.

const PX: float = 2.0

var ratio: float = 1.0
var trail_ratio: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(220.0, 18.0)


func set_ratios(p_ratio: float, p_trail: float) -> void:
	ratio = clampf(p_ratio, 0.0, 1.0)
	trail_ratio = clampf(p_trail, ratio, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := floorf(size.x / PX) * PX
	var h := floorf(size.y / PX) * PX
	if w < 32.0 or h < 10.0:
		return

	var pad_x := 10.0
	var bx := pad_x
	var by := PX
	var bw := w - pad_x * 2.0
	var bh := h - PX * 2.0

	# Hard 2px black drop shadow + ink border
	draw_rect(Rect2(bx + PX, by + PX, bw, bh), Color(0.03, 0.025, 0.04, 0.92))
	draw_rect(Rect2(bx, by, bw, bh), Color(0.04, 0.035, 0.055, 1.0))

	# Gold/bronze 2px pixel bevel
	var rim_hi := Color(0.92, 0.82, 0.50, 1.0)
	var rim_lo := Color(0.48, 0.35, 0.14, 1.0)
	draw_rect(Rect2(bx + PX, by + PX, bw - PX * 2.0, PX), rim_hi)
	draw_rect(Rect2(bx + PX, by + PX, PX, bh - PX * 2.0), rim_hi)
	draw_rect(Rect2(bx + PX, by + bh - PX * 2.0, bw - PX * 2.0, PX), rim_lo)
	draw_rect(Rect2(bx + bw - PX * 2.0, by + PX, PX, bh - PX * 2.0), rim_lo)

	# Dark inner trough
	var ix := bx + PX * 2.0
	var iy := by + PX * 2.0
	var iw := maxf(PX, bw - PX * 4.0)
	var ih := maxf(PX, bh - PX * 4.0)
	draw_rect(Rect2(ix, iy, iw, ih), Color(0.06, 0.055, 0.085, 1.0))

	# Stepped golden trail & 3-band ruby fill
	var tw := floorf((iw * trail_ratio) / PX) * PX
	var fw := floorf((iw * ratio) / PX) * PX
	if tw > fw:
		draw_rect(Rect2(ix + fw, iy, tw - fw, ih), Color(0.88, 0.70, 0.28, 1.0))
	if fw >= PX:
		draw_rect(Rect2(ix, iy, fw, ih), Color(0.68, 0.12, 0.12, 1.0))
		draw_rect(Rect2(ix, iy, fw, PX), Color(0.92, 0.32, 0.28, 1.0))
		if ih >= PX * 3.0:
			draw_rect(Rect2(ix, iy + ih - PX, fw, PX), Color(0.38, 0.05, 0.07, 1.0))
		if fw < iw:
			draw_rect(Rect2(ix + fw - PX, iy, PX, ih), Color(0.98, 0.94, 0.78, 1.0))

	# Crisp pixel diamond end-caps on both ends
	var cy := by + floorf((bh * 0.5) / PX) * PX
	for ex: float in [bx, bx + bw]:
		draw_rect(Rect2(ex - PX * 3.0, cy - PX * 2.0, PX * 6.0, PX * 4.0), Color(0.04, 0.035, 0.055, 1.0))
		draw_rect(Rect2(ex - PX * 2.0, cy - PX * 3.0, PX * 4.0, PX * 6.0), Color(0.04, 0.035, 0.055, 1.0))
		draw_rect(Rect2(ex - PX * 2.0, cy - PX, PX * 4.0, PX * 2.0), Color(0.74, 0.58, 0.26, 1.0))
		draw_rect(Rect2(ex - PX, cy - PX * 2.0, PX * 2.0, PX * 4.0), rim_hi)
		draw_rect(Rect2(ex - PX, cy - PX, PX, PX), Color(0.98, 0.94, 0.74, 1.0))
