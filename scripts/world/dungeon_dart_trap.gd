class_name DungeonDartTrap
extends Node3D

# Grounded medieval wall-mounted shooting dart trap (replaces unrealistic giant swinging sky-axes).
# Visible recessed stone floor pressure plate triggers 3 rapid iron darts fired from carved wall slits,
# damaging careless players AND lured enemies alike at 30 TPS.

@export var corridor_width: float = 5.4
@export var fire_dir: Vector3 = Vector3(1.0, 0.0, 0.0) # Local/world horizontal direction darts shoot across corridor
@export var dart_damage: float = 16.0
@export var dart_speed: float = 19.0
@export var cooldown_ticks: int = 54 # 1.8s reload

var is_armed: bool = true
var _cooldown: int = 0
var _plate_mesh: MeshInstance3D = null
var _plate_base_y: float = 0.04
var _plate_pressed: bool = false
var _darts: Array[Dictionary] = []
var _dart_mat: StandardMaterial3D = null


func build_visuals(stone_mat: Material, iron_mat: Material) -> void:
	# Recessed floor pressure plate centered at local (0, 0, 0)
	_plate_mesh = MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.9, 0.08, 1.9)
	_plate_mesh.mesh = pm
	_plate_mesh.material_override = stone_mat
	_plate_mesh.position = Vector3(0.0, _plate_base_y, 0.0)
	_plate_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plate_mesh)

	# Carved iron wall slit emitter block mounted on the launching wall side (-fire_dir * corridor_width * 0.5)
	var dir_n := fire_dir.normalized()
	var wall_pos := -dir_n * (corridor_width * 0.48)
	var emitter := Node3D.new()
	emitter.position = wall_pos
	emitter.rotation.y = atan2(dir_n.x, dir_n.z)
	add_child(emitter)

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.5, 1.5, 0.24)
	frame.mesh = fm
	frame.material_override = iron_mat
	frame.position = Vector3(0.0, 1.15, 0.0)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.add_child(frame)

	# 3 dark dart holes clearly telegraphing trap wall to observant players
	var hole_mat := StandardMaterial3D.new()
	hole_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hole_mat.albedo_color = Color(0.06, 0.04, 0.04)
	for ox: float in [-0.42, 0.0, 0.42]:
		var hole := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.14, 0.14, 0.28)
		hole.mesh = hm
		hole.material_override = hole_mat
		hole.position = Vector3(ox, 1.15, 0.02)
		hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.add_child(hole)

	_dart_mat = StandardMaterial3D.new()
	_dart_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dart_mat.albedo_color = Color(0.95, 0.54, 0.28)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _cooldown > 0:
		_cooldown -= 1

	# Step active flying darts
	var i := _darts.size() - 1
	while i >= 0:
		var d: Dictionary = _darts[i]
		var mesh: MeshInstance3D = d["mesh"]
		var vel: Vector3 = d["vel"]
		d["dist"] = float(d["dist"]) + vel.length() * delta
		if mesh and is_instance_valid(mesh):
			mesh.global_position += vel * delta
			if _check_dart_hit(mesh.global_position, vel.normalized()) or float(d["dist"]) >= corridor_width + 0.8:
				mesh.queue_free()
				_darts.remove_at(i)
		else:
			_darts.remove_at(i)
		i -= 1

	if not is_armed:
		return

	# Check if Player or any Enemy is standing on the floor pressure plate
	var triggered := false
	var tree := get_tree()
	if tree:
		var p := tree.root.find_child("Player", true, false) as Node3D
		if p != null and _is_on_plate(p.global_position):
			triggered = true
		if not triggered:
			for en in tree.get_nodes_in_group("enemies"):
				if en is Node3D and is_instance_valid(en) and _is_on_plate((en as Node3D).global_position):
					triggered = true
					break

	_plate_pressed = triggered
	if _plate_mesh:
		_plate_mesh.position.y = _plate_base_y - (0.035 if _plate_pressed else 0.0)

	if triggered and _cooldown == 0:
		_fire_volley()
		_cooldown = cooldown_ticks


func _is_on_plate(world_pos: Vector3) -> bool:
	var rel := world_pos - global_position
	return absf(rel.x) <= 1.05 and absf(rel.z) <= 1.05 and absf(rel.y) <= 1.2


func _fire_volley() -> void:
	var dir_n := fire_dir.normalized()
	var perp := Vector3(-dir_n.z, 0.0, dir_n.x)
	var origin := global_position - dir_n * (corridor_width * 0.45) + Vector3(0.0, 1.15, 0.0)
	for ox: float in [-0.42, 0.0, 0.42]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.07, 0.56)
		mi.mesh = bm
		mi.material_override = _dart_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = origin + perp * ox
		mi.rotation.y = atan2(dir_n.x, dir_n.z)
		_darts.append({"mesh": mi, "vel": dir_n * dart_speed, "dist": 0.0})


func _check_dart_hit(dart_pos: Vector3, dir_n: Vector3) -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var p := tree.root.find_child("Player", true, false) as Node3D
	if p != null and is_instance_valid(p) and p.has_method("take_hit"):
		var rel_p := dart_pos - (p.global_position + Vector3(0.0, 1.05, 0.0))
		if Vector2(rel_p.x, rel_p.z).length() <= 0.55 and absf(rel_p.y) <= 0.85:
			p.take_hit(dart_damage, self)
			return true
	for en in tree.get_nodes_in_group("enemies"):
		if en is Node3D and is_instance_valid(en) and en.has_method("take_hit"):
			if en.has_method("is_dead") and bool(en.is_dead()):
				continue
			var rel_e := dart_pos - ((en as Node3D).global_position + Vector3(0.0, 1.05, 0.0))
			if Vector2(rel_e.x, rel_e.z).length() <= 0.65 and absf(rel_e.y) <= 0.95:
				en.take_hit(dart_damage * 1.4, self, {"hit_stop_ticks": 1, "poise_dmg": 12.0, "pushed": false}, dart_pos, dir_n)
				return true
	return false
