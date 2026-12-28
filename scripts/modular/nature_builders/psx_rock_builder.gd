@tool
extends Object
class_name PsxRockBuilder

# All 24 Low-Poly PSX Boulders, Rocks, Pebbles & Moss-Covered Variants (Reference Image 6)
# Strict poly budget: <= 120 tris for small/med stones, <= 250 tris for large boulders & clusters.

const Lib := preload("res://scripts/modular/nature_builders/psx_nature_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		# Plain faceted boulders, rocks, pebbles & clusters (Image 6 — 12 variants)
		"rock_large_01":          {"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.10, "col_h": 1.35, "label": "Large Round Boulder"},
		"rock_large_02":          {"category": "rocks", "budget": 250, "solid": true,  "col_r": 0.96, "col_h": 1.78, "label": "Large Peaked Boulder"},
		"rock_large_03":          {"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.24, "col_h": 1.15, "label": "Large Wide Boulder"},
		"rock_med_01":            {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.62, "col_h": 0.78, "label": "Medium Angular Rock"},
		"rock_med_02":            {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.66, "col_h": 0.62, "label": "Medium Flat Rock"},
		"rock_med_03":            {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.64, "col_h": 0.82, "label": "Medium Ridge Rock"},
		"rock_small_01":          {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Pebble A"},
		"rock_small_02":          {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Pebble B"},
		"rock_small_03":          {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Stone C"},
		"rock_cluster_small":     {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Pebble Cluster"},
		"rock_cluster_med":       {"category": "rocks", "budget": 250, "solid": true,  "col_r": 0.78, "col_h": 0.72, "label": "Medium Rock Cluster"},
		"rock_cluster_large":     {"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.22, "col_h": 1.35, "label": "Large Boulder Cluster"},
		# Mossy faceted boulders, rocks, pebbles & clusters (Image 6 — 12 mirrored mossy variants!)
		"rock_moss_large_01":     {"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.10, "col_h": 1.35, "label": "Large Mossy Round Boulder"},
		"rock_moss_large_02":     {"category": "rocks", "budget": 250, "solid": true,  "col_r": 0.96, "col_h": 1.78, "label": "Large Mossy Peaked Boulder"},
		"rock_moss_large_03":     {"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.24, "col_h": 1.15, "label": "Large Mossy Wide Boulder"},
		"rock_moss_med_01":       {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.62, "col_h": 0.78, "label": "Medium Mossy Rock A"},
		"rock_moss_med_02":       {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.66, "col_h": 0.62, "label": "Medium Mossy Rock B"},
		"rock_moss_med_03":       {"category": "rocks", "budget": 120, "solid": true,  "col_r": 0.64, "col_h": 0.82, "label": "Medium Mossy Rock C"},
		"rock_moss_small_01":     {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Mossy Pebble A"},
		"rock_moss_small_02":     {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Mossy Pebble B"},
		"rock_moss_small_03":     {"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Mossy Stone C"},
		"rock_moss_cluster_small":{"category": "rocks", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0,  "label": "Small Mossy Pebble Cluster"},
		"rock_moss_cluster_med":  {"category": "rocks", "budget": 250, "solid": true,  "col_r": 0.78, "col_h": 0.72, "label": "Medium Mossy Rock Cluster"},
		"rock_moss_cluster_large":{"category": "rocks", "budget": 250, "solid": true,  "col_r": 1.22, "col_h": 1.35, "label": "Large Mossy Boulder Cluster"},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	var is_moss := asset_id.begins_with("rock_moss_")
	var base_id := asset_id.replace("rock_moss_", "rock_") if is_moss else asset_id
	# Mossy variants use a single-surface PS1 organic triplanar moss-blend shader (zero hard Minecraft grass caps!)
	var st_r: SurfaceTool = Lib.get_bucket(buckets, "rock_moss_blend" if is_moss else "rock_plain")
	var st_m: SurfaceTool = null
	var mc := 0.0

	match base_id:
		"rock_large_01":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(1.24, 0.88, 1.12), 7, 101, mc, 0.04, true)
		"rock_large_02":
			# Broad blocky outcrop boulder (blunt beveled top — never a sharp pyramid!)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(1.14, 1.06, 1.02), 7, 131, mc, 0.20, true)
		"rock_large_03":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(1.42, 0.82, 1.04), 7, 163, mc, 0.08, true)
		"rock_med_01":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.66, 0.50, 0.58), 6, 211, mc, 0.10, true)
		"rock_med_02":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.72, 0.42, 0.62), 6, 241, mc, 0.04, true)
		"rock_med_03":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.64, 0.56, 0.56), 6, 271, mc, 0.18, true)
		"rock_small_01":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.22, 0.25), 5, 311, mc, 0.08, true)
		"rock_small_02":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.34, 0.18, 0.26), 5, 337, mc, 0.04, true)
		"rock_small_03":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.24, 0.25), 5, 367, mc, 0.14, true)
		"rock_cluster_small":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(-0.18, 0.0, 0.08),  Vector3(0.22, 0.16, 0.19), 5, 401, mc, 0.08, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.18, 0.0, -0.06),  Vector3(0.18, 0.14, 0.16), 5, 419, mc, 0.06, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.02, 0.0, 0.22),   Vector3(0.14, 0.11, 0.13), 4, 439, mc, 0.06, true)
		"rock_cluster_med":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(-0.14, 0.0, -0.08), Vector3(0.58, 0.46, 0.52), 6, 503, mc, 0.12, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.46, 0.0, 0.18),   Vector3(0.38, 0.26, 0.34), 5, 523, mc, 0.06, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(-0.50, 0.0, 0.32),  Vector3(0.30, 0.22, 0.28), 5, 547, mc, 0.08, true)
		"rock_cluster_large":
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.12, 0.0, -0.08),  Vector3(1.06, 0.90, 0.96), 6, 601, mc, 0.18, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(-0.78, 0.0, 0.34),  Vector3(0.62, 0.44, 0.54), 5, 619, mc, 0.10, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(-0.46, 0.0, -0.58), Vector3(0.42, 0.30, 0.36), 5, 641, mc, 0.08, true)
			Lib.append_rock_polyhedron(st_r, st_m, Vector3(0.76, 0.0, 0.48),   Vector3(0.34, 0.24, 0.30), 5, 661, mc, 0.06, true)
