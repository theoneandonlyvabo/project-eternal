@tool
extends Node3D
class_name DynamicGrassBubble

# Reusable Coding-Quests-style Player-Centered Moving Grass Bubble (for any large open-world region!):
#   - Inner ~66m x 66m lush dense 3D grass rug centered around the player (quantized world-cell hashed so
#     blades NEVER jump or flicker while walking — they stay locked to exact world ground coordinates!)
#   - Outer ring (33m..106m) of thinner, slightly taller transition blades fading organically into
#     distant painted green ground (exploiting shallow grazing camera angle beyond ~100m!)
#   - Only 2 GPU draw calls total (InnerGrassRug + OuterGrassRing) regardless of world size!

@export var inner_radius: float = 22.0
@export var inner_cell_step: float = 1.45
@export var blades_per_inner_cell: int = 6
@export var outer_radius: float = 52.0
@export var outer_cell_step: float = 4.2
@export var blades_per_outer_cell: int = 2
@export var resnap_distance: float = 7.5
@export var max_grass_altitude: float = 56.0
@export var min_grass_altitude: float = 2.0
@export var min_slope_y: float = 0.84

const MAX_INNER_CAP: int = 26000
const MAX_OUTER_CAP: int = 13500

var _height_fn: Callable
var _slope_fn: Callable
var _valid_fn: Callable
var _target_node: Node3D = null
var _last_center: Vector2 = Vector2(999999.0, 999999.0)

var _inner_mmi: MultiMeshInstance3D = null
var _outer_mmi: MultiMeshInstance3D = null
var _configured: bool = false


func configure(height_fn: Callable, slope_fn: Callable, valid_fn: Callable, target_node: Node3D = null, initial_center: Vector2 = Vector2.ZERO) -> void:
	_height_fn = height_fn
	_slope_fn = slope_fn
	_valid_fn = valid_fn
	_target_node = target_node
	_configured = true
	_ensure_multimeshes()
	_rebuild_around(initial_center)


func _ensure_multimeshes() -> void:
	if _inner_mmi != null and is_instance_valid(_inner_mmi):
		return
	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.10)
	blade_mesh.surface_set_material(0, PsxTexturePalette.make_grass_flake_material(0.14, 2.15))

	var inner_cells := int(ceilf((inner_radius * 2.0) / inner_cell_step)) + 2
	var inner_cap := maxi(MAX_INNER_CAP, inner_cells * inner_cells * blades_per_inner_cell)
	var inner_mm := MultiMesh.new()
	inner_mm.transform_format = MultiMesh.TRANSFORM_3D
	inner_mm.use_colors = true
	inner_mm.mesh = blade_mesh
	inner_mm.instance_count = inner_cap
	inner_mm.visible_instance_count = 0
	_inner_mmi = MultiMeshInstance3D.new()
	_inner_mmi.name = "InnerLushGrassRug"
	_inner_mmi.multimesh = inner_mm
	_inner_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_inner_mmi)

	var outer_cells := int(ceilf((outer_radius * 2.0) / outer_cell_step)) + 2
	var outer_cap := maxi(MAX_OUTER_CAP, outer_cells * outer_cells * blades_per_outer_cell)
	var outer_mm := MultiMesh.new()
	outer_mm.transform_format = MultiMesh.TRANSFORM_3D
	outer_mm.use_colors = true
	outer_mm.mesh = blade_mesh
	outer_mm.instance_count = outer_cap
	outer_mm.visible_instance_count = 0
	_outer_mmi = MultiMeshInstance3D.new()
	_outer_mmi.name = "OuterThinGrassRing"
	_outer_mmi.multimesh = outer_mm
	_outer_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_outer_mmi)


func apply_graphics_preset(preset: Dictionary) -> void:
	inner_radius = float(preset.get("grass_inner_radius", 22.0))
	inner_cell_step = float(preset.get("grass_inner_step", 1.45))
	blades_per_inner_cell = int(preset.get("grass_inner_blades", 6))
	outer_radius = float(preset.get("grass_outer_radius", 52.0))
	outer_cell_step = float(preset.get("grass_outer_step", 4.2))
	blades_per_outer_cell = int(preset.get("grass_outer_blades", 2))
	if _configured and _inner_mmi != null and is_instance_valid(_inner_mmi):
		var c := _last_center
		if _target_node != null and is_instance_valid(_target_node):
			c = Vector2(_target_node.global_position.x, _target_node.global_position.z)
		_rebuild_around(c)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _configured:
		return
	if _target_node == null or not is_instance_valid(_target_node):
		return
	var p2 := Vector2(_target_node.global_position.x, _target_node.global_position.z)
	if p2.distance_squared_to(_last_center) >= resnap_distance * resnap_distance:
		_rebuild_around(p2)


func _rebuild_around(center: Vector2) -> void:
	if not _configured or _inner_mmi == null or _outer_mmi == null:
		return
	_last_center = center

	# 1. Inner ~68m lush grass rug (quantized world-grid cells -> zero blade jitter while walking!)
	var imm := _inner_mmi.multimesh
	var max_inner := imm.instance_count
	var cx0 := int(floor((center.x - inner_radius) / inner_cell_step))
	var cx1 := int(ceil((center.x + inner_radius) / inner_cell_step))
	var cz0 := int(floor((center.y - inner_radius) / inner_cell_step))
	var cz1 := int(ceil((center.y + inner_radius) / inner_cell_step))
	var r2_in := inner_radius * inner_radius
	var placed := 0

	for gx in range(cx0, cx1 + 1):
		var bx := float(gx) * inner_cell_step
		var dx_c := bx - center.x
		for gz in range(cz0, cz1 + 1):
			var bz := float(gz) * inner_cell_step
			var dz_c := bz - center.y
			if dx_c * dx_c + dz_c * dz_c > r2_in:
				continue
			if placed + blades_per_inner_cell > max_inner:
				break
			var base_x := bx + _hash_f(gx, gz, 1) * inner_cell_step
			var base_z := bz + _hash_f(gx, gz, 2) * inner_cell_step
			if not bool(_valid_fn.call(base_x, base_z)):
				continue
			var y: float = float(_height_fn.call(base_x, base_z))
			if y < min_grass_altitude or y > max_grass_altitude:
				continue
			if float(_slope_fn.call(base_x, base_z)) < min_slope_y:
				continue

			# Natural tight grass tuft cluster inside each valid cell (strictly keeping dirt roads clean!)
			for k in range(blades_per_inner_cell):
				var ang := _hash_f(gx, gz, 10 + k * 3) * TAU
				var rad := _hash_f(gx, gz, 11 + k * 3) * 0.68
				var x := base_x + cos(ang) * rad
				var z := base_z + sin(ang) * rad
				if not bool(_valid_fn.call(x, z)):
					continue
				var by: float = float(_height_fn.call(x, z))
				var yaw := _hash_f(gx, gz, 12 + k * 3) * TAU
				var tilt := (_hash_f(gx, gz, 40 + k) - 0.5) * 0.44
				var h_m := lerpf(PsxTexturePalette.MIN_GRASS_HEIGHT, PsxTexturePalette.MAX_GRASS_HEIGHT, _hash_f(gx, gz, 60 + k)) * 1.15
				var w_m := lerpf(0.62, 1.28, _hash_f(gx, gz, 80 + k))
				var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
				imm.set_instance_transform(placed, Transform3D(rot.scaled_local(Vector3(w_m, h_m, 1.0)), Vector3(x, by - 0.04, z)))
				imm.set_instance_color(placed, _grass_tone(gx, gz, k, x, z))
				placed += 1
	imm.visible_instance_count = placed

	# 2. Outer thinning ring (inner_radius..outer_radius) blending into distant ground paint
	var omm := _outer_mmi.multimesh
	var max_outer := omm.instance_count
	var ox0 := int(floor((center.x - outer_radius) / outer_cell_step))
	var ox1 := int(ceil((center.x + outer_radius) / outer_cell_step))
	var oz0 := int(floor((center.y - outer_radius) / outer_cell_step))
	var oz1 := int(ceil((center.y + outer_radius) / outer_cell_step))
	var r2_min := (inner_radius - 3.0) * (inner_radius - 3.0)
	var r2_out := outer_radius * outer_radius
	var o_placed := 0

	for gx in range(ox0, ox1 + 1):
		var bx := float(gx) * outer_cell_step
		var dx_c := bx - center.x
		for gz in range(oz0, oz1 + 1):
			var bz := float(gz) * outer_cell_step
			var dz_c := bz - center.y
			var d2 := dx_c * dx_c + dz_c * dz_c
			if d2 < r2_min or d2 > r2_out:
				continue
			if o_placed + blades_per_outer_cell > max_outer:
				break
			# Soft radial thinning out toward outer_radius
			var t_dist := clampf((sqrt(d2) - inner_radius) / maxf(1.0, outer_radius - inner_radius), 0.0, 1.0)
			if _hash_f(gx, gz, 99) < t_dist * 0.65:
				continue
			var base_x := bx + _hash_f(gx, gz, 3) * outer_cell_step
			var base_z := bz + _hash_f(gx, gz, 4) * outer_cell_step
			if not bool(_valid_fn.call(base_x, base_z)):
				continue
			var y: float = float(_height_fn.call(base_x, base_z))
			if y < min_grass_altitude or y > max_grass_altitude:
				continue
			if float(_slope_fn.call(base_x, base_z)) < min_slope_y:
				continue

			for k in range(blades_per_outer_cell):
				var ang := _hash_f(gx, gz, 110 + k * 2) * TAU
				var rad := _hash_f(gx, gz, 111 + k * 2) * 1.1
				var x := base_x + cos(ang) * rad
				var z := base_z + sin(ang) * rad
				var by: float = float(_height_fn.call(x, z))
				var yaw := _hash_f(gx, gz, 130 + k) * TAU
				var h_m := lerpf(0.75, 1.25, _hash_f(gx, gz, 150 + k)) * lerpf(1.15, 0.72, t_dist)
				var w_m := lerpf(1.05, 1.85, _hash_f(gx, gz, 170 + k))
				var rot := Basis(Vector3.UP, yaw)
				omm.set_instance_transform(o_placed, Transform3D(rot.scaled_local(Vector3(w_m, h_m, 1.0)), Vector3(x, by - 0.05, z)))
				omm.set_instance_color(o_placed, _grass_tone(gx, gz, k + 7, x, z))
				o_placed += 1
	omm.visible_instance_count = o_placed


func get_active_blade_count() -> int:
	var n := 0
	if _inner_mmi and _inner_mmi.multimesh:
		n += _inner_mmi.multimesh.visible_instance_count
	if _outer_mmi and _outer_mmi.multimesh:
		n += _outer_mmi.multimesh.visible_instance_count
	return n


static func _hash_f(ix: int, iz: int, salt: int) -> float:
	var n: int = (ix * 374761393 + iz * 668265263 + salt * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float(n & 0xFFFF) / 65535.0


static func _grass_tone(ix: int, iz: int, k: int, wx: float = 0.0, wz: float = 0.0) -> Color:
	var t := _hash_f(ix, iz, 200 + k)
	# Southern Graveyard Zone (Z >= 104, X in [-260..520]): weathered desaturated greyish/dead ash-olive stalks!
	if wz >= 104.0 and wx >= -260.0 and wx <= 520.0:
		if t < 0.25:
			return Color(0.50, 0.49, 0.43) # Pale dead ash-straw
		elif t < 0.65:
			return Color(0.40, 0.42, 0.37) # Weathered greyish-olive grass
		return Color(0.28, 0.31, 0.28) # Cold graveyard slate-moss shadow
	# Locked Wakeshore Limgrave meadow palette (#A3A64B sunlit olive, #667357 sage-moss, #BFB582 dry gold, #2F402D pine-shadow)
	if t < 0.18:
		return Color(0.75, 0.70, 0.46) # Warm dry khaki-gold stalks (#BFB582)
	elif t < 0.56:
		return Color(0.62, 0.64, 0.29) # Sunlit Limgrave olive-yellow grass (#A3A64B)
	elif t < 0.84:
		return Color(0.40, 0.46, 0.32) # Muted sage-moss meadow (#667357)
	return Color(0.23, 0.32, 0.21) # Deep pine-moss shadow (#2F402D)
