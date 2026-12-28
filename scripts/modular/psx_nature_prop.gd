@tool
extends Node3D
class_name PsxNatureProp

# Reusable drag-and-drop PSX Low-Poly Nature Asset prefab node (powered by PsxNatureLibrary).
# Works live in Godot Editor and at runtime with pure Gouraud PSX shading & existing 64x64 textures.

@export var asset_id: String = "pine_med_01":
	set(v):
		asset_id = v
		_rebuild()

@export_range(0.25, 4.0, 0.05) var prop_scale: float = 1.0:
	set(v):
		prop_scale = clampf(v, 0.25, 4.0)
		_rebuild()

@export var foliage_tint: Color = Color.WHITE:
	set(v):
		foliage_tint = v
		_rebuild()

@export var enable_collision: bool = true:
	set(v):
		enable_collision = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	var meta := PsxNatureLibrary.get_asset_meta(asset_id)
	var mesh := PsxNatureLibrary.build_mesh(asset_id, foliage_tint)
	var cat := str(meta.get("category", "rocks"))

	var mi := MeshInstance3D.new()
	# Naming prefix integrates cleanly with PsxRenderPipeline:
	#   Foliage_* & Bark_* keep clean organic Gouraud without box-AABB edge darkening,
	#   while BoulderMesh receives architectural rock edge depth like ModularBoulder.
	if cat == "rocks":
		mi.name = "BoulderMesh"
	elif cat == "wood":
		mi.name = "Bark_" + asset_id
	else:
		mi.name = "Foliage_" + asset_id
	mi.mesh = mesh
	mi.scale = Vector3.ONE * prop_scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	if not enable_collision or not bool(meta.get("solid", false)):
		return

	var body := StaticBody3D.new()
	body.name = "Collider"
	add_child(body)

	var col := CollisionShape3D.new()
	if cat == "rocks" and mesh != null:
		# Exact-fit impenetrable solid rock collider matching low-poly facets!
		col.shape = mesh.create_convex_shape(true, true)
		col.scale = Vector3.ONE * prop_scale
	elif meta.has("col_box"):
		var bsize: Vector3 = (meta["col_box"] as Vector3) * prop_scale
		var box := BoxShape3D.new()
		box.size = bsize
		col.shape = box
		col.position.y = bsize.y * 0.5
	else:
		var r := float(meta.get("col_r", 0.35)) * prop_scale
		var h := float(meta.get("col_h", 1.0)) * prop_scale
		if r > 0.01 and h > 0.01:
			var cyl := CylinderShape3D.new()
			cyl.radius = r
			cyl.height = h
			col.shape = cyl
			col.position.y = h * 0.5
		else:
			body.queue_free()
			return
	body.add_child(col)
