@tool
extends Node3D
class_name PsxGrassPatch

# Reusable Modular Dense 1-Triangle Swaying Knee-High PSX Grass Patch (Single Draw Call MultiMesh)
# Strictly 1 vertical triangle per flake (UV mapped to psx_grass_flake.png), varied width/length/height
# strictly capped at player knee height (max <= 0.48m), organic clumping, subtle tone shifts,
# and rolling 30 TPS wind sway via psx_grass_flake.gdshader.

@export var patch_size: Vector2 = Vector2(6.0, 6.0):
	set(v):
		patch_size = Vector2(maxf(0.5, v.x), maxf(0.5, v.y))
		_rebuild()
@export var blade_count: int = 900:
	set(v):
		blade_count = clampi(v, 24, 12000)
		_rebuild()
@export_range(0.10, 0.48) var max_height: float = 0.46:
	set(v):
		max_height = clampf(v, 0.14, PsxTexturePalette.MAX_GRASS_KNEE_HEIGHT)
		_rebuild()
@export_range(0.10, 0.38) var min_height: float = 0.17:
	set(v):
		min_height = clampf(v, 0.10, max_height)
		_rebuild()
@export var wind_strength: float = 0.11:
	set(v):
		wind_strength = clampf(v, 0.0, 0.35)
		_rebuild()
@export var patch_seed: int = 404:
	set(v):
		patch_seed = v
		_rebuild()
@export var clear_center_radius: float = 0.0:
	set(v):
		clear_center_radius = maxf(0.0, v)
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var rng := RandomNumberGenerator.new()
	rng.seed = patch_seed

	# Base 1-triangle flake normalized to height = 1.0m, width = 1.0m so per-instance scale directly
	# sets exact real-world meters (strictly capped at max_height <= 0.48m knee height!).
	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.12)
	var mat := PsxTexturePalette.make_grass_flake_material(wind_strength, 2.0)
	blade_mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade_mesh
	mm.instance_count = blade_count

	var hx := patch_size.x * 0.5
	var hz := patch_size.y * 0.5
	var placed := 0
	var attempts := 0
	var max_attempts := blade_count * 4

	# Organic tuft clumping (65% clustered tufts of 3..5 blades, 35% natural scattered fill!)
	var clump_center := Vector2.ZERO
	var clump_left := 0
	var actual_min_h := 99.0
	var actual_max_h := 0.0

	while placed < blade_count and attempts < max_attempts:
		attempts += 1
		var lx := 0.0
		var lz := 0.0
		if clump_left > 0:
			var ang := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(0.03, 0.24)
			lx = clump_center.x + cos(ang) * r
			lz = clump_center.y + sin(ang) * r
			clump_left -= 1
		else:
			lx = rng.randf_range(-hx, hx)
			lz = rng.randf_range(-hz, hz)
			if rng.randf() < 0.65:
				clump_center = Vector2(lx, lz)
				clump_left = rng.randi_range(2, 4)

		if absf(lx) > hx or absf(lz) > hz:
			continue
		if clear_center_radius > 0.01 and Vector2(lx, lz).length() < clear_center_radius:
			continue

		var yaw := rng.randf_range(0.0, TAU)
		var lean_x := rng.randf_range(-0.22, 0.24)
		var roll_z := rng.randf_range(-0.14, 0.14)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean_x) * Basis(Vector3.FORWARD, roll_z)

		# Independent width, height (strictly <= player knee 0.48m!), and curl/depth variation in LOCAL blade axes
		var h_m := rng.randf_range(min_height, max_height)
		var w_m := rng.randf_range(0.24, 0.60) * lerpf(0.75, 1.15, (h_m - min_height) / maxf(0.05, max_height - min_height))
		var d_m := rng.randf_range(0.55, 1.55)
		actual_min_h = minf(actual_min_h, h_m)
		actual_max_h = maxf(actual_max_h, h_m)
		mm.set_instance_transform(
			placed,
			Transform3D(rot.scaled_local(Vector3(w_m, h_m, d_m)), Vector3(lx, -0.02, lz))
		)
		mm.set_instance_color(placed, PsxTexturePalette.sample_natural_grass_tone(rng))
		placed += 1

	mm.visible_instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassMultiMesh"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("min_blade_height", actual_min_h)
	mmi.set_meta("max_blade_height", actual_max_h)
	add_child(mmi)
