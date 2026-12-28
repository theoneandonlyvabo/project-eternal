@tool
extends Object
class_name PsxCampLibrary

# ETERNAFALL — Complete Low-Poly PSX Medieval Wooden Camp & Palisade Pack (33 Atomic Assets)
# Facade over PsxCampPrimitives + 3 domain builders (structures/palisades, props/defenses, towers/platforms).
# Strictly obeys VISUAL_STYLE.md & AGENTS.md:
#   - 100% existing 64x64 / 64x128 Nearest PSX textures (zero new PNG files)
#   - Pure Gouraud per-vertex shading (SHADING_MODE_PER_VERTEX, SPECULAR_DISABLED, NEAREST)
#   - Strict poly budgets: small props <= 120 tris, env pieces <= 250 tris, large structures <= 550 tris
#   - Sloped-Stair Rule: zero literal step boxes on watchtowers/ramps (smooth sloped plank ramps + slope UVs)

const Prim := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")
const StructuresBuilder := preload("res://scripts/modular/camp_builders/psx_camp_structures_builder.gd")
const PropsBuilder := preload("res://scripts/modular/camp_builders/psx_camp_props_builder.gd")
const TowersBuilder := preload("res://scripts/modular/camp_builders/psx_camp_towers_builder.gd")

static var _mesh_cache: Dictionary = {}
static var _catalog_cache: Dictionary = {}


static func get_catalog() -> Dictionary:
	if not _catalog_cache.is_empty():
		return _catalog_cache
	var cat: Dictionary = {}
	for src in [
		StructuresBuilder.get_entries(),
		PropsBuilder.get_entries(),
		TowersBuilder.get_entries(),
	]:
		for k in src.keys():
			cat[k] = src[k]
	_catalog_cache = cat
	return _catalog_cache


static func get_all_asset_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in get_catalog().keys():
		ids.append(str(k))
	return ids


static func get_asset_ids_by_category(category: String) -> Array[String]:
	var ids: Array[String] = []
	var cat := get_catalog()
	for k in cat.keys():
		if str((cat[k] as Dictionary).get("category", "")) == category:
			ids.append(str(k))
	return ids


static func get_asset_meta(asset_id: String) -> Dictionary:
	var cat := get_catalog()
	if cat.has(asset_id):
		return cat[asset_id] as Dictionary
	return {}


static func clear_caches() -> void:
	Prim.clear_cache()
	_mesh_cache.clear()
	_catalog_cache.clear()


static func build_mesh(asset_id: String, wood_tint: Color = Color.WHITE, instance_color_group: String = "") -> ArrayMesh:
	var cache_key := "%s_%d_%d_%d_%s" % [
		asset_id,
		int(round(wood_tint.r * 100.0)),
		int(round(wood_tint.g * 100.0)),
		int(round(wood_tint.b * 100.0)),
		instance_color_group,
	]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh

	var meta := get_asset_meta(asset_id)
	var buckets: Dictionary = {}
	var category := str(meta.get("category", ""))
	match category:
		"palisades", "structures":
			StructuresBuilder.build(asset_id, buckets)
		"props", "defenses":
			PropsBuilder.build(asset_id, buckets)
		"towers":
			TowersBuilder.build(asset_id, buckets)
		_:
			PropsBuilder.build("barrel", buckets)

	var mesh := Prim.commit_buckets(buckets, wood_tint, instance_color_group)
	_mesh_cache[cache_key] = mesh
	return mesh


static func build_multimesh_mesh(asset_id: String, instance_color_group: String = "") -> ArrayMesh:
	return build_mesh(asset_id, Color.WHITE, instance_color_group)


static func count_mesh_triangles(mesh: ArrayMesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
		if idx_v is PackedInt32Array and not (idx_v as PackedInt32Array).is_empty():
			total += (idx_v as PackedInt32Array).size() / 3
		else:
			var verts_v: Variant = arrays[Mesh.ARRAY_VERTEX]
			if verts_v is PackedVector3Array:
				total += (verts_v as PackedVector3Array).size() / 3
	return total
