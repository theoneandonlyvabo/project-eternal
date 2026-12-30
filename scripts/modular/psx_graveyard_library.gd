@tool
extends Object
class_name PsxGraveyardLibrary

# ETERNAFALL — 19-Asset Atomic PSX Graveyard & Grand Ruined Gothic Chapel Library
# Recreated 100% natively in Pure PSX low-poly chunky style inspired by Cemetery.obj + 9 Chapel refs.

const Prim := preload("res://scripts/modular/graveyard_builders/psx_graveyard_primitives.gd")
const PropsBuilder := preload("res://scripts/modular/graveyard_builders/psx_graveyard_props_builder.gd")
const ChapelBuilder := preload("res://scripts/modular/graveyard_builders/psx_grand_chapel_builder.gd")

static var _mesh_cache: Dictionary = {}
static var _catalog_cache: Dictionary = {}


static func get_catalog() -> Dictionary:
	if not _catalog_cache.is_empty():
		return _catalog_cache
	var cat: Dictionary = {}
	for src in [PropsBuilder.get_entries(), ChapelBuilder.get_entries()]:
		for k in src.keys():
			cat[k] = src[k]
	_catalog_cache = cat
	return _catalog_cache


static func get_all_asset_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in get_catalog().keys():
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


static func build_mesh(asset_id: String, stone_tint: Color = Color.WHITE) -> ArrayMesh:
	var cache_key := "%s_%d_%d_%d" % [
		asset_id,
		int(round(stone_tint.r * 100.0)),
		int(round(stone_tint.g * 100.0)),
		int(round(stone_tint.b * 100.0)),
	]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh

	var buckets: Dictionary = {}
	if asset_id == "grand_ruined_chapel":
		ChapelBuilder.build(buckets)
	else:
		PropsBuilder.build(asset_id, buckets)

	var mesh := Prim.commit_buckets(buckets, stone_tint)
	_mesh_cache[cache_key] = mesh
	return mesh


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
