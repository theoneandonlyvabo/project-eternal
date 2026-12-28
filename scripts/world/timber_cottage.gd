@tool
extends Node3D

const GENERATED_NAME := "_GeneratedCottage"
const DOOR_SCRIPT: Script = preload("res://scripts/world/interactable_door.gd")


func _ready() -> void:
	_rebuild_house()


func _rebuild_house() -> void:
	var existing := get_node_or_null(GENERATED_NAME)
	if existing:
		remove_child(existing)
		existing.queue_free()

	var root := Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)

	# Local space convention:
	#   +Z = Front (Porch & Garden facing outward)
	#   -Z = Back of cottage
	#   X  = Left (-X) / Right (+X)
	#   Y  = Up (ground = 0.0, floor interior = 0.48)
	var mats := _create_materials()
	_build_structure(root, mats)
	_build_roof_and_chimney(root, mats)
	_build_porch_and_door(root, mats)
	_build_furnished_interior(root, mats)
	_build_front_garden(root, mats)


func _create_materials() -> Dictionary:
	return {
		"stone_base": PsxTexturePalette.make_psx_material(Color(1.55, 1.52, 1.44), "psx_mossy_cobble", 0.55),
		"stone_light": PsxTexturePalette.make_psx_material(Color(1.75, 1.72, 1.64), "psx_cracked_ashlar", 0.50),
		"plaster": PsxTexturePalette.make_psx_material(Color(1.18, 1.14, 1.06), "psx_cracked_plaster", 0.45),
		"timber_dark": PsxTexturePalette.make_psx_material(Color(1.45, 1.34, 1.22), "psx_dark_planks", 0.52),
		"wood_mid": PsxTexturePalette.make_psx_material(Color(1.18, 1.10, 1.02), "psx_medieval_wood", 0.54),
		"wood_floor": PsxTexturePalette.make_psx_material(Color(0.98, 0.92, 0.84), "psx_old_planks", 0.52),
		"door_medieval": PsxTexturePalette.make_psx_prop_material(Color.WHITE, "door_medieval"),
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.86, 0.88, 0.92), "roof", 0.54),
		"iron": PsxTexturePalette.make_psx_material(Color(1.38, 1.42, 1.50), "psx_riveted_iron", 0.58),
		"brick": PsxTexturePalette.make_psx_material(Color(1.10, 1.02, 0.96), "psx_dirty_brick", 0.54),
		"rug": PsxTexturePalette.make_psx_material(Color(1.22, 1.06, 1.02), "psx_ornate_rug", 0.52),
		"blanket": PsxTexturePalette.make_psx_material(Color(0.86, 0.94, 1.12), "psx_worn_curtain", 0.56),
		"pillow": PsxTexturePalette.make_psx_material(Color(0.96, 0.94, 0.88), "psx_stained_linen", 0.58),
		"brass": _mat(Color(0.72, 0.58, 0.28), 1.0, 0.0),
		"foliage_dark": PsxTexturePalette.make_psx_material(Color(0.68, 0.84, 0.66), "leaves", 0.52),
		"foliage_mid": PsxTexturePalette.make_psx_material(Color(0.86, 0.96, 0.72), "leaves", 0.52),
		"flower_red": _mat(Color(0.68, 0.18, 0.20), 1.0),
		"flower_gold": _mat(Color(0.84, 0.66, 0.22), 1.0),
		"flower_pale": _mat(Color(0.84, 0.82, 0.76), 1.0),
		"water": _mat(Color(0.18, 0.34, 0.36), 1.0),
		"glass_warm": _window_mat(),
		"ember": _emissive_mat(Color(1.0, 0.56, 0.18), Color(1.0, 0.44, 0.10), 2.8),
		"book_a": _mat(Color(0.48, 0.16, 0.16), 1.0),
		"book_b": _mat(Color(0.18, 0.30, 0.22), 1.0),
		"book_c": _mat(Color(0.22, 0.24, 0.38), 1.0),
		"book_page": _mat(Color(0.84, 0.80, 0.69), 1.0),
	}


# ---------------------------------------------------------------------------
# 1. STONE FOUNDATION, HALF-TIMBERED WALLS & WINDOWS
# ---------------------------------------------------------------------------

func _build_structure(parent: Node3D, m: Dictionary) -> void:
	var st := Node3D.new()
	st.name = "Structure"
	parent.add_child(st)

	# Raised stone foundation & wooden interior floor (house width 8.4m x depth 6.8m)
	_static_box(st, Vector3(0.0, 0.24, 0.0), Vector3(8.6, 0.48, 7.0), m["stone_base"])
	_mesh_box(st, Vector3(0.0, 0.49, 0.0), Vector3(8.1, 0.04, 6.5), m["wood_floor"])

	# Ceiling / attic floor at y = 4.05 (3.55m interior headroom for comfortable 3rd-person camera!)
	_static_box(st, Vector3(0.0, 4.10, 0.0), Vector3(8.4, 0.16, 6.8), m["timber_dark"])
	for bx in [-2.8, 0.0, 2.8]:
		_mesh_box(st, Vector3(bx, 3.92, 0.0), Vector3(0.24, 0.24, 6.5), m["timber_dark"])

	# Back wall (-Z = -3.3)
	_static_box(st, Vector3(0.0, 2.28, -3.30), Vector3(8.4, 3.60, 0.28), m["plaster"])

	# Left wall (-X = -4.15) with framed window
	_static_box(st, Vector3(-4.15, 2.28, -1.95), Vector3(0.28, 3.60, 2.7), m["plaster"])
	_static_box(st, Vector3(-4.15, 2.28, 1.95), Vector3(0.28, 3.60, 2.7), m["plaster"])
	_static_box(st, Vector3(-4.15, 0.98, 0.0), Vector3(0.28, 1.00, 1.4), m["plaster"])
	_static_box(st, Vector3(-4.15, 3.53, 0.0), Vector3(0.28, 1.10, 1.4), m["plaster"])
	_build_window_frame(st, Vector3(-4.15, 2.23, 0.0), Vector3(0.0, PI * 0.5, 0.0), 1.35, 1.5, m)

	# Right wall (+X = +4.15) — solid around chimney hearth
	_static_box(st, Vector3(4.15, 2.28, 0.0), Vector3(0.28, 3.60, 6.8), m["plaster"])

	# Front wall (+Z = +3.30) with wide open doorway (width 1.40m, height 2.38m) + 2 front windows
	# Center doorway gap: x in [-0.70, +0.70], y in [0.48, 2.86]
	_static_box(st, Vector3(0.0, 3.47, 3.30), Vector3(1.50, 1.22, 0.28), m["plaster"]) # Header above door
	# Left front wall section (x in [-4.2, -0.70]) with window at x = -2.45
	_static_box(st, Vector3(-1.20, 2.28, 3.30), Vector3(1.00, 3.60, 0.28), m["plaster"])
	_static_box(st, Vector3(-3.65, 2.28, 3.30), Vector3(1.10, 3.60, 0.28), m["plaster"])
	_static_box(st, Vector3(-2.40, 0.98, 3.30), Vector3(1.45, 1.00, 0.28), m["plaster"])
	_static_box(st, Vector3(-2.40, 3.53, 3.30), Vector3(1.45, 1.10, 0.28), m["plaster"])
	_build_window_frame(st, Vector3(-2.40, 2.23, 3.30), Vector3.ZERO, 1.40, 1.5, m)
	# Right front wall section (x in [+0.70, +4.2]) with window at x = +2.45
	_static_box(st, Vector3(1.20, 2.28, 3.30), Vector3(1.00, 3.60, 0.28), m["plaster"])
	_static_box(st, Vector3(3.65, 2.28, 3.30), Vector3(1.10, 3.60, 0.28), m["plaster"])
	_static_box(st, Vector3(2.40, 0.98, 3.30), Vector3(1.45, 1.00, 0.28), m["plaster"])
	_static_box(st, Vector3(2.40, 3.53, 3.30), Vector3(1.45, 1.10, 0.28), m["plaster"])
	_build_window_frame(st, Vector3(2.40, 2.23, 3.30), Vector3.ZERO, 1.40, 1.5, m)

	# Dark Tudor half-timber beams along corners, horizontal rails & diagonal braces (Images #1 & #3)
	for cx in [-4.22, 4.22]:
		for cz in [-3.36, 3.36]:
			_mesh_box(st, Vector3(cx, 2.28, cz), Vector3(0.28, 3.68, 0.28), m["timber_dark"])
	for z_face in [-3.42, 3.42]:
		_mesh_box(st, Vector3(0.0, 0.60, z_face), Vector3(8.56, 0.22, 0.14), m["timber_dark"])
		_mesh_box(st, Vector3(0.0, 3.96, z_face), Vector3(8.56, 0.24, 0.14), m["timber_dark"])
		for px in [-3.15, -1.65, 1.65, 3.15]:
			_mesh_box(st, Vector3(px, 2.28, z_face), Vector3(0.18, 3.50, 0.12), m["timber_dark"])
	for x_face in [-4.26, 4.26]:
		_mesh_box(st, Vector3(x_face, 0.60, 0.0), Vector3(0.14, 0.22, 6.84), m["timber_dark"])
		_mesh_box(st, Vector3(x_face, 2.28, 0.0), Vector3(0.14, 0.18, 6.84), m["timber_dark"])
		_mesh_box(st, Vector3(x_face, 3.96, 0.0), Vector3(0.14, 0.24, 6.84), m["timber_dark"])
		for pz in [-2.2, -0.8, 0.8, 2.2]:
			_mesh_box(st, Vector3(x_face, 2.28, pz), Vector3(0.12, 3.50, 0.18), m["timber_dark"])


func _build_window_frame(parent: Node3D, pos: Vector3, rot: Vector3, w: float, h: float, m: Dictionary) -> void:
	var wf := Node3D.new()
	wf.position = pos
	wf.rotation = rot
	parent.add_child(wf)
	# Glowing warm glass pane + dark gothic wooden mullions
	_mesh_box(wf, Vector3.ZERO, Vector3(w - 0.12, h - 0.12, 0.06), m["glass_warm"])
	_mesh_box(wf, Vector3(0.0, h * 0.5, 0.0), Vector3(w + 0.14, 0.14, 0.34), m["timber_dark"])
	_mesh_box(wf, Vector3(0.0, -h * 0.5, 0.0), Vector3(w + 0.22, 0.14, 0.38), m["timber_dark"])
	_mesh_box(wf, Vector3(-w * 0.5, 0.0, 0.0), Vector3(0.14, h, 0.34), m["timber_dark"])
	_mesh_box(wf, Vector3(w * 0.5, 0.0, 0.0), Vector3(0.14, h, 0.34), m["timber_dark"])
	# Cross mullions
	_mesh_box(wf, Vector3(0.0, 0.0, 0.0), Vector3(0.07, h - 0.12, 0.14), m["timber_dark"])
	_mesh_box(wf, Vector3(0.0, 0.12, 0.0), Vector3(w - 0.12, 0.07, 0.14), m["timber_dark"])
	_mesh_box(wf, Vector3(0.0, -0.28, 0.0), Vector3(w - 0.12, 0.07, 0.14), m["timber_dark"])
	# Authentic PS1 Fake Window Light-Shaft pouring warm amber glow outward into twilight (3xiled4ever + Howl's warmth!)
	var beam := PsxLightShaft.new()
	beam.name = "WindowLightShaft"
	beam.shaft_shape = "frustum"
	beam.light_color = Color(1.0, 0.78, 0.42, 1.0)
	beam.beam_alpha = 0.16
	beam.length = 2.6
	beam.top_size = Vector2(w - 0.18, h - 0.22)
	beam.bottom_size = Vector2(w * 1.45, h * 1.30)
	beam.spawn_dust_motes = false
	beam.position = Vector3(0.0, 0.0, 0.10)
	beam.rotation = Vector3(-1.12, 0.0, 0.0) # Angles outward (+Z) and softly downward
	wf.add_child(beam)


# ---------------------------------------------------------------------------
# 2. STEEP GOTHIC SLATE ROOF, FRONT DORMER GABLE, FINIALS & BRICK CHIMNEY
# ---------------------------------------------------------------------------

func _build_roof_and_chimney(parent: Node3D, m: Dictionary) -> void:
	var rf := Node3D.new()
	rf.name = "RoofAndChimney"
	parent.add_child(rf)

	# Steep main gable roof (ridge along X axis, sloping down front +Z and back -Z)
	# Pitch ~50 deg -> steep dark-fantasy silhouette like Image #1 & #4
	_static_box(rf, Vector3(0.0, 5.75, 2.05), Vector3(9.4, 0.22, 5.4), m["roof_slate"], Vector3(0.84, 0.0, 0.0))
	_static_box(rf, Vector3(0.0, 5.75, -2.05), Vector3(9.4, 0.22, 5.4), m["roof_slate"], Vector3(-0.84, 0.0, 0.0))
	# Ridge beam & gothic finials
	_mesh_box(rf, Vector3(0.0, 7.68, 0.0), Vector3(9.6, 0.26, 0.28), m["timber_dark"])
	for fx in [-4.55, 4.55]:
		_mesh_box(rf, Vector3(fx, 8.25, 0.0), Vector3(0.14, 1.15, 0.14), m["iron"])
		_mesh_box(rf, Vector3(fx, 8.65, 0.0), Vector3(0.32, 0.08, 0.32), m["iron"])

	# Left & Right triangular gable walls closing the attic cleanly
	_build_gable_prism(rf, Vector3(-4.15, 4.05, 0.0), 6.8, 3.65, 0.28, true, m["plaster"])
	_build_gable_prism(rf, Vector3(4.15, 4.05, 0.0), 6.8, 3.65, 0.28, true, m["plaster"])

	# Prominent Front Attic Gable / Dormer Window facing +Z (exact signature of Image #1!)
	_mesh_box(rf, Vector3(0.0, 5.25, 2.25), Vector3(3.3, 2.2, 2.6), m["roof_slate"])
	_build_gable_prism(rf, Vector3(0.0, 6.25, 3.45), 3.4, 1.85, 0.24, false, m["timber_dark"])
	_mesh_box(rf, Vector3(-1.05, 7.05, 2.25), Vector3(2.55, 0.18, 3.1), m["roof_slate"], Vector3(0.0, 0.0, 0.82))
	_mesh_box(rf, Vector3(1.05, 7.05, 2.25), Vector3(2.55, 0.18, 3.1), m["roof_slate"], Vector3(0.0, 0.0, -0.82))
	# Front dormer peak finial
	_mesh_box(rf, Vector3(0.0, 8.35, 3.55), Vector3(0.12, 1.0, 0.12), m["iron"])
	# Glowing upper dormer window
	_build_window_frame(rf, Vector3(0.0, 5.40, 3.52), Vector3.ZERO, 1.25, 1.30, m)

	# Tall Brick/Stone Chimney rising up the right side (+X, aligned with interior fireplace!)
	_static_box(rf, Vector3(4.52, 4.2, -0.4), Vector3(1.15, 8.4, 1.25), m["brick"])
	_mesh_box(rf, Vector3(4.52, 8.50, -0.4), Vector3(1.35, 0.24, 1.45), m["stone_base"])
	_mesh_box(rf, Vector3(4.52, 8.80, -0.4), Vector3(0.85, 0.45, 0.95), m["brick"])


func _build_gable_prism(parent: Node3D, base_pos: Vector3, span: float, height: float, thick: float, along_z: bool, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := span * 0.5
	var ht := thick * 0.5
	# Build simple extruded triangle prism
	var pts_front: Array[Vector3]
	var pts_back: Array[Vector3]
	if along_z:
		pts_front = [Vector3(ht, 0.0, -hs), Vector3(ht, 0.0, hs), Vector3(ht, height, 0.0)]
		pts_back = [Vector3(-ht, 0.0, -hs), Vector3(-ht, 0.0, hs), Vector3(-ht, height, 0.0)]
	else:
		pts_front = [Vector3(-hs, 0.0, ht), Vector3(hs, 0.0, ht), Vector3(0.0, height, ht)]
		pts_back = [Vector3(-hs, 0.0, -ht), Vector3(hs, 0.0, -ht), Vector3(0.0, height, -ht)]

	_tri(st, pts_front[0], pts_front[1], pts_front[2])
	_tri(st, pts_back[0], pts_back[2], pts_back[1])
	for i in range(3):
		var j := (i + 1) % 3
		_tri(st, pts_front[i], pts_back[i], pts_back[j])
		_tri(st, pts_front[i], pts_back[j], pts_front[j])

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = base_pos
	parent.add_child(mi)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


# ---------------------------------------------------------------------------
# 3. COVERED FRONT PORCH, STEPS, LANTERNS & INTERACTABLE HINGED DOOR
# ---------------------------------------------------------------------------

func _build_porch_and_door(parent: Node3D, m: Dictionary) -> void:
	var pr := Node3D.new()
	pr.name = "PorchAndDoor"
	parent.add_child(pr)

	# Porch wooden deck extending +1.8m in front of front wall (z in [3.3, 5.1])
	_static_box(pr, Vector3(0.0, 0.24, 4.25), Vector3(8.5, 0.48, 1.85), m["wood_floor"])
	# Porch stone/wood steps leading smoothly down to ground y = 0.0
	_static_box(pr, Vector3(0.0, 0.34, 5.32), Vector3(2.4, 0.16, 0.36), m["timber_dark"])
	_static_box(pr, Vector3(0.0, 0.20, 5.66), Vector3(2.5, 0.16, 0.36), m["timber_dark"])
	_static_box(pr, Vector3(0.0, 0.07, 6.00), Vector3(2.6, 0.14, 0.36), m["timber_dark"])

	# Porch columns & railings (leave center 2.2m open for steps!)
	for px in [-4.05, -1.25, 1.25, 4.05]:
		_static_box(pr, Vector3(px, 2.05, 5.02), Vector3(0.18, 3.2, 0.18), m["timber_dark"])
	# Porch beam + sloping overhang porch roof
	_mesh_box(pr, Vector3(0.0, 3.68, 5.02), Vector3(8.5, 0.22, 0.22), m["timber_dark"])
	_static_box(pr, Vector3(0.0, 3.92, 4.30), Vector3(8.8, 0.16, 2.15), m["roof_slate"], Vector3(0.24, 0.0, 0.0))
	# Side railings
	_static_box(pr, Vector3(-2.65, 1.15, 5.02), Vector3(2.65, 0.12, 0.12), m["timber_dark"])
	_static_box(pr, Vector3(2.65, 1.15, 5.02), Vector3(2.65, 0.12, 0.12), m["timber_dark"])

	# Potted porch plants beside the front door (Image #1!)
	for ppos in [Vector3(-1.05, 0.48, 3.85), Vector3(1.05, 0.48, 3.85), Vector3(-2.2, 0.0, 5.65), Vector3(2.2, 0.0, 5.65)]:
		_build_potted_plant(pr, ppos, m)

	# Two warm wall lanterns flanking the front door (Image #1!)
	for lx in [-0.96, 0.96]:
		var lpos := Vector3(lx, 2.38, 3.55)
		_mesh_box(pr, lpos + Vector3(0.0, 0.18, -0.06), Vector3(0.06, 0.06, 0.18), m["iron"])
		_mesh_box(pr, lpos, Vector3(0.18, 0.26, 0.18), m["glass_warm"])
		_mesh_box(pr, lpos + Vector3(0.0, 0.16, 0.0), Vector3(0.24, 0.06, 0.24), m["iron"])
	var porch_light := OmniLight3D.new()
	porch_light.position = Vector3(0.0, 2.55, 4.05)
	porch_light.light_color = Color(1.0, 0.78, 0.45)
	porch_light.light_energy = 1.9
	porch_light.omni_range = 8.5
	pr.add_child(porch_light)

	# Door Frame surrounding doorway (x in [-0.70, +0.70], y in [0.48, 2.86])
	_mesh_box(pr, Vector3(-0.72, 1.67, 3.30), Vector3(0.10, 2.40, 0.34), m["timber_dark"])
	_mesh_box(pr, Vector3(0.72, 1.67, 3.30), Vector3(0.10, 2.40, 0.34), m["timber_dark"])
	_mesh_box(pr, Vector3(0.0, 2.88, 3.30), Vector3(1.56, 0.12, 0.34), m["timber_dark"])

	# INTERACTABLE HINGED DOOR (pivots cleanly at left jamb x = -0.66, opens inward -Z!)
	var door_pivot := Node3D.new()
	door_pivot.name = "FrontDoorPivot"
	door_pivot.position = Vector3(-0.66, 0.48, 3.30)
	door_pivot.set_script(DOOR_SCRIPT)
	pr.add_child(door_pivot)

	var door_body := StaticBody3D.new()
	door_body.name = "DoorPanelBody"
	door_body.position = Vector3(0.66, 1.18, 0.0)
	door_pivot.add_child(door_body)

	# Solid medieval oak door panel (64x128 detailed micro-component PSX texture!) + physical brass ring handle
	_mesh_box(door_body, Vector3.ZERO, Vector3(1.30, 2.34, 0.10), m["door_medieval"])
	_mesh_box(door_body, Vector3(0.36, -0.05, 0.08), Vector3(0.08, 0.11, 0.07), m["brass"])
	_mesh_box(door_body, Vector3(0.36, -0.05, -0.08), Vector3(0.08, 0.11, 0.07), m["brass"])

	var dcol := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(1.30, 2.34, 0.14)
	dcol.shape = dshape
	door_body.add_child(dcol)


# ---------------------------------------------------------------------------
# 4. FURNISHED WARM DARK-FANTASY INTERIOR
# ---------------------------------------------------------------------------

func _build_furnished_interior(parent: Node3D, m: Dictionary) -> void:
	var furn := Node3D.new()
	furn.name = "InteriorFurniture"
	parent.add_child(furn)

	var fy := 0.50 # Interior floor top surface

	# Cozy ambient interior warm light + fireplace light
	var room_light := OmniLight3D.new()
	room_light.position = Vector3(0.0, 3.45, 0.0)
	room_light.light_color = Color(1.0, 0.80, 0.50)
	room_light.light_energy = 2.0
	room_light.omni_range = 10.5
	furn.add_child(room_light)

	# Hanging wrought-iron chandelier in ceiling center
	_mesh_box(furn, Vector3(0.0, 3.72, 0.0), Vector3(0.05, 0.65, 0.05), m["iron"])
	_mesh_box(furn, Vector3(0.0, 3.38, 0.0), Vector3(1.05, 0.06, 0.10), m["iron"])
	_mesh_box(furn, Vector3(0.0, 3.38, 0.0), Vector3(0.10, 0.06, 1.05), m["iron"])
	for cpos in [Vector3(0.46, 3.48, 0.0), Vector3(-0.46, 3.48, 0.0), Vector3(0.0, 3.48, 0.46), Vector3(0.0, 3.48, -0.46)]:
		_mesh_box(furn, cpos, Vector3(0.06, 0.14, 0.06), m["glass_warm"])

	# Center woven dark-crimson rug
	_mesh_box(furn, Vector3(-0.1, fy + 0.015, 0.15), Vector3(3.4, 0.03, 2.5), m["rug"])

	# 1. STONE FIREPLACE / HEARTH along Right wall (+X = +3.55, directly under chimney!)
	_static_box(furn, Vector3(3.55, fy + 0.12, -0.4), Vector3(1.0, 0.24, 2.2), m["stone_base"])
	_static_box(furn, Vector3(3.65, fy + 0.90, -1.25), Vector3(0.75, 1.40, 0.46), m["stone_light"])
	_static_box(furn, Vector3(3.65, fy + 0.90, 0.45), Vector3(0.75, 1.40, 0.46), m["stone_light"])
	_static_box(furn, Vector3(3.60, fy + 1.72, -0.4), Vector3(0.92, 0.26, 2.35), m["wood_mid"]) # Mantle
	_static_box(furn, Vector3(3.75, fy + 2.65, -0.4), Vector3(0.65, 1.65, 1.65), m["stone_base"]) # Chimney breast
	# Glowing firewood & embers
	_mesh_box(furn, Vector3(3.60, fy + 0.34, -0.4), Vector3(0.42, 0.22, 0.92), m["ember"])
	var fire_light := OmniLight3D.new()
	fire_light.position = Vector3(3.10, fy + 0.72, -0.4)
	fire_light.light_color = Color(1.0, 0.58, 0.22)
	fire_light.light_energy = 2.6
	fire_light.omni_range = 7.5
	furn.add_child(fire_light)

	# 2. WOODEN TABLE + 2 CHAIRS + CANDLE + OPEN BOOK (center-left)
	var tbl_pos := Vector3(-0.3, fy, -0.1)
	_static_box(furn, tbl_pos + Vector3(0.0, 0.78, 0.0), Vector3(1.85, 0.10, 1.05), m["wood_mid"])
	for lx in [-0.78, 0.78]:
		for lz in [-0.40, 0.40]:
			_mesh_box(furn, tbl_pos + Vector3(lx, 0.38, lz), Vector3(0.10, 0.76, 0.10), m["timber_dark"])
	# Items on table: open book, candle, brass mug
	_mesh_box(furn, tbl_pos + Vector3(-0.32, 0.86, 0.05), Vector3(0.42, 0.05, 0.30), m["book_page"])
	_mesh_box(furn, tbl_pos + Vector3(0.38, 0.92, -0.14), Vector3(0.07, 0.18, 0.07), m["glass_warm"])
	_mesh_box(furn, tbl_pos + Vector3(0.15, 0.89, 0.22), Vector3(0.11, 0.14, 0.11), m["brass"])
	# Two chairs
	_build_chair(furn, tbl_pos + Vector3(-0.45, 0.0, 0.82), PI, m)
	_build_chair(furn, tbl_pos + Vector3(0.45, 0.0, -0.82), 0.0, m)

	# 3. WOODEN BED (Back-Left corner: x = -2.8, z = -2.15)
	var bed_pos := Vector3(-2.75, fy, -2.05)
	_static_box(furn, bed_pos + Vector3(0.0, 0.26, 0.0), Vector3(1.45, 0.32, 2.15), m["timber_dark"])
	_mesh_box(furn, bed_pos + Vector3(0.0, 0.48, 0.05), Vector3(1.34, 0.22, 1.98), m["pillow"]) # Mattress
	_mesh_box(furn, bed_pos + Vector3(0.0, 0.52, 0.32), Vector3(1.38, 0.20, 1.42), m["blanket"]) # Blanket
	_mesh_box(furn, bed_pos + Vector3(0.0, 0.64, -0.68), Vector3(0.95, 0.16, 0.40), m["pillow"]) # Pillow
	_static_box(furn, bed_pos + Vector3(0.0, 0.68, -1.04), Vector3(1.50, 1.15, 0.12), m["wood_mid"]) # Headboard

	# 4. TALL BOOKSHELF lined with low-poly books (Back wall center-right: x = 0.85, z = -2.92)
	var bs_pos := Vector3(0.85, fy, -2.90)
	_static_box(furn, bs_pos + Vector3(0.0, 1.15, 0.0), Vector3(1.85, 2.30, 0.48), m["wood_mid"])
	var book_mats := [m["book_a"], m["book_b"], m["book_c"]]
	for shelf_y in [0.45, 0.98, 1.52, 2.02]:
		_mesh_box(furn, bs_pos + Vector3(0.0, shelf_y - 0.12, 0.06), Vector3(1.74, 0.06, 0.40), m["timber_dark"])
		for bi in range(7):
			var bx := -0.68 + bi * 0.22
			var bh := 0.24 + (bi % 3) * 0.04
			_mesh_box(furn, bs_pos + Vector3(bx, shelf_y + bh * 0.5 - 0.09, 0.12), Vector3(0.14, bh, 0.24), book_mats[(bi + int(shelf_y * 3)) % 3])

	# 5. STORAGE CHEST + BARREL + NIGHTSTAND
	_static_box(furn, Vector3(-3.45, fy + 0.34, 1.75), Vector3(0.75, 0.68, 1.25), m["wood_mid"])
	_mesh_box(furn, Vector3(-3.45, fy + 0.68, 1.75), Vector3(0.79, 0.08, 1.29), m["iron"])
	_mesh_box(furn, Vector3(-3.06, fy + 0.54, 1.75), Vector3(0.06, 0.14, 0.16), m["brass"])
	# Nightstand by bed
	_static_box(furn, Vector3(-1.55, fy + 0.32, -2.75), Vector3(0.62, 0.64, 0.58), m["wood_mid"])
	_mesh_box(furn, Vector3(-1.55, fy + 0.72, -2.75), Vector3(0.07, 0.18, 0.07), m["glass_warm"])
	# Corner storage barrel (front-right corner)
	_static_box(furn, Vector3(3.35, fy + 0.45, 2.35), Vector3(0.68, 0.90, 0.68), m["timber_dark"])


func _build_chair(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	parent.add_child(ch)
	_static_box(ch, Vector3(0.0, 0.46, 0.0), Vector3(0.52, 0.08, 0.52), m["wood_mid"])
	_static_box(ch, Vector3(0.0, 0.84, -0.22), Vector3(0.52, 0.70, 0.08), m["wood_mid"])
	for lx in [-0.20, 0.20]:
		for lz in [-0.20, 0.20]:
			_mesh_box(ch, Vector3(lx, 0.22, lz), Vector3(0.07, 0.44, 0.07), m["timber_dark"])


# ---------------------------------------------------------------------------
# 5. FRONT GARDEN (Iron Fence, Flagstone Path, Tiered Fountain, Bushes & Flowers)
# ---------------------------------------------------------------------------

func _build_front_garden(parent: Node3D, m: Dictionary) -> void:
	var gd := Node3D.new()
	gd.name = "FrontGarden"
	parent.add_child(gd)

	# Garden extends +Z from porch steps (z = 6.0) out to z = 11.4, x in [-4.5, +4.5]
	# 1. Flagstone walkway from front gate (z = 11.4) straight to porch steps (z = 6.0)
	var slabs := [
		Vector3(0.0, 0.03, 6.55), Vector3(-0.22, 0.03, 7.35), Vector3(0.24, 0.03, 8.15),
		Vector3(-0.15, 0.03, 9.05), Vector3(0.18, 0.03, 9.85), Vector3(0.0, 0.03, 10.70),
		Vector3(0.0, 0.03, 11.45),
	]
	for sp in slabs:
		_mesh_box(gd, sp, Vector3(1.25, 0.06, 0.62), m["stone_light"], Vector3(0.0, (sp.z * 0.27) - 2.0, 0.0) * 0.08)

	# 2. Wrought-Iron & Stone Pillar Garden Fence (with open center entrance gate!)
	# Front fence line at z = 11.2 (left & right wings leaving 2.6m gate opening)
	_build_fence_run(gd, Vector3(-4.5, 0.0, 11.2), Vector3(-1.35, 0.0, 11.2), m)
	_build_fence_run(gd, Vector3(1.35, 0.0, 11.2), Vector3(4.5, 0.0, 11.2), m)
	# Side fence lines connecting back to porch corners
	_build_fence_run(gd, Vector3(-4.5, 0.0, 5.1), Vector3(-4.5, 0.0, 11.2), m)
	_build_fence_run(gd, Vector3(4.5, 0.0, 5.1), Vector3(4.5, 0.0, 11.2), m)

	# Stone corner & gate pillars
	for gp in [Vector3(-4.5, 0.0, 11.2), Vector3(-1.35, 0.0, 11.2), Vector3(1.35, 0.0, 11.2), Vector3(4.5, 0.0, 11.2)]:
		_static_box(gd, gp + Vector3(0.0, 0.62, 0.0), Vector3(0.42, 1.24, 0.42), m["stone_base"])
		_mesh_box(gd, gp + Vector3(0.0, 1.30, 0.0), Vector3(0.50, 0.14, 0.50), m["stone_light"])

	# 3. Tiered Low-Poly Stone Garden Fountain on right garden bed (Image #4!)
	var fp := Vector3(2.85, 0.0, 8.65)
	var basin_rim := CylinderMesh.new()
	basin_rim.top_radius = 1.15
	basin_rim.bottom_radius = 1.25
	basin_rim.height = 0.42
	basin_rim.radial_segments = 8
	var f_body := StaticBody3D.new()
	f_body.position = fp
	gd.add_child(f_body)
	var f_mi := MeshInstance3D.new()
	f_mi.mesh = basin_rim
	f_mi.material_override = m["stone_base"]
	f_mi.position.y = 0.21
	f_body.add_child(f_mi)
	var f_col := CollisionShape3D.new()
	var f_cyl := CylinderShape3D.new()
	f_cyl.radius = 1.2
	f_cyl.height = 1.8
	f_col.shape = f_cyl
	f_col.position.y = 0.9
	f_body.add_child(f_col)
	# Water disc + central pedestal + upper bowl
	var w_disc := CylinderMesh.new()
	w_disc.top_radius = 0.98
	w_disc.bottom_radius = 0.98
	w_disc.height = 0.06
	w_disc.radial_segments = 8
	var w_mi := MeshInstance3D.new()
	w_mi.mesh = w_disc
	w_mi.material_override = m["water"]
	w_mi.position.y = 0.40
	f_body.add_child(w_mi)
	_mesh_box(f_body, Vector3(0.0, 0.92, 0.0), Vector3(0.32, 1.05, 0.32), m["stone_light"])
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.58
	bowl.bottom_radius = 0.24
	bowl.height = 0.22
	bowl.radial_segments = 8
	var b_mi := MeshInstance3D.new()
	b_mi.mesh = bowl
	b_mi.material_override = m["stone_light"]
	b_mi.position.y = 1.38
	f_body.add_child(b_mi)
	_mesh_box(f_body, Vector3(0.0, 1.66, 0.0), Vector3(0.18, 0.38, 0.18), m["stone_base"])

	# 4. Raised Left Flower Bed + Garden Bushes & Dark-Fantasy Blooms (crimson, gold, pale)
	_static_box(gd, Vector3(-2.85, 0.16, 8.45), Vector3(2.2, 0.32, 3.2), m["stone_base"])
	_mesh_box(gd, Vector3(-2.85, 0.33, 8.45), Vector3(1.96, 0.06, 2.96), m["wood_floor"])
	var bush_spots := [
		Vector3(-2.85, 0.35, 7.6), Vector3(-2.6, 0.35, 8.6), Vector3(-3.1, 0.35, 9.3),
		Vector3(-3.8, 0.0, 6.2), Vector3(3.8, 0.0, 6.2),
		Vector3(-3.6, 0.0, 10.4), Vector3(3.6, 0.0, 10.4),
		Vector3(1.8, 0.0, 6.8), Vector3(-1.7, 0.0, 6.8),
	]
	var flower_mats := [m["flower_red"], m["flower_gold"], m["flower_pale"]]
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.52
	bush_mesh.height = 0.78
	bush_mesh.radial_segments = 6
	bush_mesh.rings = 2
	for idx in range(bush_spots.size()):
		var bp: Vector3 = bush_spots[idx]
		var bm := MeshInstance3D.new()
		bm.mesh = bush_mesh
		bm.material_override = m["foliage_dark"] if idx % 2 == 0 else m["foliage_mid"]
		bm.position = bp + Vector3(0.0, 0.28, 0.0)
		bm.scale = Vector3(1.1, 0.85, 1.1)
		gd.add_child(bm)
		# Small colorful blossoms on the shrubs
		for fi in range(3):
			var off := Vector3((fi - 1) * 0.28, 0.52 + (fi % 2) * 0.10, ((idx + fi) % 2 - 0.5) * 0.32)
			_mesh_box(gd, bp + off, Vector3(0.14, 0.14, 0.14), flower_mats[(idx + fi) % 3])


func _build_fence_run(parent: Node3D, a: Vector3, b: Vector3, m: Dictionary) -> void:
	var delta := b - a
	var length := delta.length()
	var mid := (a + b) * 0.5
	var yaw := atan2(delta.x, delta.z)
	var run := Node3D.new()
	run.position = mid
	run.rotation.y = yaw
	parent.add_child(run)

	# Low stone curb + open wrought-iron top/bottom rails + vertical picket bars + collision
	_static_box(run, Vector3(0.0, 0.14, 0.0), Vector3(0.24, 0.28, length), m["stone_base"])
	_mesh_box(run, Vector3(0.0, 0.36, 0.0), Vector3(0.06, 0.05, length), m["iron"])
	_mesh_box(run, Vector3(0.0, 1.06, 0.0), Vector3(0.07, 0.06, length), m["iron"])
	var fcol_body := StaticBody3D.new()
	fcol_body.position = Vector3(0.0, 0.70, 0.0)
	run.add_child(fcol_body)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(0.14, 0.90, length)
	fcol.shape = fbox
	fcol_body.add_child(fcol)
	var pickets := int(length / 0.34)
	for i in range(pickets):
		var pz := -length * 0.5 + (i + 0.5) * (length / maxf(1.0, float(pickets)))
		_mesh_box(run, Vector3(0.0, 0.74, pz), Vector3(0.045, 0.98, 0.045), m["iron"])


func _build_potted_plant(parent: Node3D, pos: Vector3, m: Dictionary) -> void:
	_mesh_box(parent, pos + Vector3(0.0, 0.18, 0.0), Vector3(0.32, 0.36, 0.32), m["brick"])
	var leaf := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.28
	sp.height = 0.45
	sp.radial_segments = 5
	sp.rings = 2
	leaf.mesh = sp
	leaf.material_override = m["foliage_mid"]
	leaf.position = pos + Vector3(0.0, 0.48, 0.0)
	parent.add_child(leaf)


# ---------------------------------------------------------------------------
# HELPERS
# ---------------------------------------------------------------------------

func _mat(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	return mat


func _emissive_mat(col: Color, _em: Color, _strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	return mat


func _window_mat() -> StandardMaterial3D:
	# Dedicated 64x64 Nearest leaded diamond-pane warm cottage window texture (unshaded warm glow, zero dither!)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1.0, 0.96, 0.88)
	mat.albedo_texture = PsxTexturePalette.get_texture("window_medieval")
	return mat


func _mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	_mesh_box(sb, Vector3.ZERO, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
