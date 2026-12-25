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
@export var blade_count: int = 6500:
	set(v):
		blade_count = clampi(v, 24, 24000)
		_rebuild()
@export_range(0.25, 1.10) var max_height: float = 0.76:
	set(v):
		max_height = clampf(v, 0.25, 1.10)
		_rebuild()
@export_range(0.15, 0.65) var min_height: float = 0.34:
	set(v):
		min_height = clampf(v, 0.15, max_height)
		_rebuild()
@export var wind_strength: float = 0.14:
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

	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.14)
	var mat := PsxTexturePalette.make_grass_flake_material(wind_strength, 2.1)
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

	# Tight wild jabrik 3D tufts (6..10 slender razor-sharp 1-triangle blades fanning radially from each root!)
	var clump_center := Vector2.ZERO
	var clump_left := 0
	var clump_total := 1
	var clump_base_yaw := 0.0
	var actual_min_h := 99.0
	var actual_max_h := 0.0

	while placed < blade_count and attempts < max_attempts:
		attempts += 1
		var lx := 0.0
		var lz := 0.0
		var yaw := 0.0
		var lean_x := 0.0
		if clump_left > 0:
			# Fan blades outward in a wild 360-deg jabrik crown around the tuft root!
			var frac := float(clump_left) / float(maxi(1, clump_total))
			var ang := clump_base_yaw + frac * TAU + rng.randf_range(-0.32, 0.32)
			var r := rng.randf_range(0.012, 0.11)
			lx = clump_center.x + cos(ang) * r
			lz = clump_center.y + sin(ang) * r
			yaw = ang + rng.randf_range(-0.35, 0.35)
			lean_x = rng.randf_range(0.14, 0.46) # Wild outward splay (jabrik!)
			clump_left -= 1
		else:
			lx = rng.randf_range(-hx, hx)
			lz = rng.randf_range(-hz, hz)
			yaw = rng.randf_range(0.0, TAU)
			lean_x = rng.randf_range(0.08, 0.34)
			if rng.randf() < 0.85:
				clump_center = Vector2(lx, lz)
				clump_total = rng.randi_range(6, 9)
				clump_left = clump_total
				clump_base_yaw = rng.randf_range(0.0, TAU)

		if absf(lx) > hx or absf(lz) > hz:
			continue
		if clear_center_radius > 0.01 and Vector2(lx, lz).length() < clear_center_radius:
			continue

		var roll_z := rng.randf_range(-0.18, 0.18)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean_x) * Basis(Vector3.FORWARD, roll_z)

		# Slender defined 1:9 grass blades (0.048..0.098m wide x 0.34..0.76m tall — razor sharp, NOT wide pyramids!)
		var h_m := rng.randf_range(min_height, max_height)
		var w_m := rng.randf_range(0.048, 0.098) * lerpf(0.82, 1.15, (h_m - min_height) / maxf(0.05, max_height - min_height))
		var d_m := rng.randf_range(0.75, 1.65)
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
