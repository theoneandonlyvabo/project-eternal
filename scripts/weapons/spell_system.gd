extends RefCounted
class_name SpellSystem

# Executes all 5 Arcane Spell Archetypes + Path of the Shattered Edge Burst at 30 TPS:
#   1. projectile : Wither Bolt (traveling glowing orb)
#   2. area       : Crater Nova (radial AoE shockwave ring + shard pillars)
#   3. hitscan    : Soul Lance (instant piercing light beam along lock-on / camera ray)
#   4. conjure    : Wither Wisp (spawns orbiting autonomous arcane familiar)
#   5. buff       : Aegis of Ash (15s self-buff aura: +25% dmg, -25% dmg taken, +35% sta regen)

const ArcaneBoltScript := preload("res://scripts/weapons/arcane_bolt.gd")
const ConjuredWispScript := preload("res://scripts/entities/conjured_wisp.gd")
const ConjuredLightOrbScript := preload("res://scripts/entities/conjured_light_orb.gd")
const ConjuredDogScript := preload("res://scripts/entities/conjured_dog.gd")
const WitherLanternAuraScript := preload("res://scripts/entities/wither_lantern_aura.gd")


static func execute_spell(player: Node3D, spell: Dictionary, arcane_dmg_mult: float, poise_mult: float, spell_acuity_bonus: float = 0.0) -> Dictionary:
	var stype := str(spell.get("spell_type", "projectile"))
	var base_dmg := float(spell.get("base_damage", 26.0))
	var dmg := base_dmg * arcane_dmg_mult
	var poise := float(spell.get("poise_dmg", 14.0)) * poise_mult
	var col: Color = spell.get("color", Color(0.32, 0.88, 0.96))

	match stype:
		"projectile":
			return _cast_projectile(player, dmg, poise, col, 1.8 + spell_acuity_bonus)
		"area":
			var radius := float(spell.get("radius", 5.0))
			return _cast_area(player, dmg, poise, radius, col, 2.2 + spell_acuity_bonus)
		"hitscan":
			var max_range := float(spell.get("range", 22.0))
			return _cast_hitscan(player, dmg, poise, max_range, col, 2.0 + spell_acuity_bonus)
		"conjure":
			var dur_ticks := int(roundf(float(spell.get("duration_sec", 20.0)) * 30.0))
			return _cast_conjure(player, dmg, poise, dur_ticks)
		"conjure_dog":
			var dog_ticks := int(roundf(float(spell.get("duration_sec", 28.0)) * 30.0))
			return _cast_conjure_dog(player, dmg, poise, dog_ticks)
		"buff":
			var dur_ticks := int(roundf(float(spell.get("duration_sec", 15.0)) * 30.0))
			return _cast_buff(player, dur_ticks, col)
		"light":
			var light_ticks := int(roundf(float(spell.get("duration_sec", 60.0)) * 30.0))
			return _cast_conjure_light(player, light_ticks, col)
		"lantern":
			var lantern_ticks := int(roundf(float(spell.get("duration_sec", 22.0)) * 30.0))
			var l_radius := float(spell.get("radius", 4.8))
			return _cast_wither_lantern(player, dmg, l_radius, lantern_ticks, col)
		_:
			return _cast_projectile(player, dmg, poise, col, 1.8 + spell_acuity_bonus)


static func execute_shatter_burst(player: Node3D, phys_dmg_mult: float, poise_mult: float) -> Dictionary:
	# Path of the Shattered Edge (L2 replaces Parry with explosive crimson melee shockwave!)
	var dmg := 28.0 * phys_dmg_mult
	var poise := 42.0 * poise_mult
	return _cast_area(player, dmg, poise, 4.4, Color(0.98, 0.34, 0.24), 2.6)


static func _get_aim_direction(player: Node3D, spawn_pos: Vector3) -> Vector3:
	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized() if visual else Vector3.FORWARD
	if "_lock_target" in player:
		var lt: Node3D = player.get("_lock_target") as Node3D
		if lt != null and is_instance_valid(lt) and not (lt.has_method("is_dead") and bool(lt.is_dead())):
			var chest: Vector3 = lt.get_lock_on_position() if lt.has_method("get_lock_on_position") else (lt.global_position + Vector3(0.0, 1.32, 0.0))
			return (chest - spawn_pos).normalized()
	return fwd


static func _cast_projectile(player: Node3D, dmg: float, poise: float, col: Color, acuity_gain: float) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent == null:
		return {"type": "projectile", "hits": 0}
	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized() if visual else Vector3.FORWARD
	var spawn_p := player.global_position + fwd * 0.85 + Vector3(0.0, 1.25, 0.0)
	var aim_dir := _get_aim_direction(player, spawn_p)

	var bolt := Node3D.new()
	bolt.set_script(ArcaneBoltScript)
	bolt.set("direction", aim_dir)
	bolt.set("damage", dmg)
	bolt.set("poise_dmg", poise)
	bolt.set("tint_color", col)
	bolt.set("acuity_gain", acuity_gain)
	bolt.set("shooter", player)
	parent.add_child(bolt)
	bolt.global_position = spawn_p
	return {"type": "projectile", "node": bolt}


static func _cast_area(player: Node3D, dmg: float, poise: float, radius: float, col: Color, acuity_gain: float) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	var center := player.global_position + Vector3(0.0, 0.18, 0.0)
	if parent:
		_spawn_expanding_ring_vfx(parent, center, radius, col)

	var hits := 0
	var attacker_w: float = float(player.get_total_weight()) if player.has_method("get_total_weight") else 65.0
	var acuity_on: bool = bool(player.is_acuity_active()) if player.has_method("is_acuity_active") else false
	for node in player.get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var en := node as Node3D
		var enemy_rad: float = float(en.get_hurtbox_radius()) if en.has_method("get_hurtbox_radius") else 0.42
		var rel := en.global_position - player.global_position
		var horiz := Vector2(rel.x, rel.z).length()
		if horiz <= radius + enemy_rad and absf(rel.y) <= 3.6:
			var push_dir := Vector3(rel.x, 0.0, rel.z)
			push_dir = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector3.FORWARD
			var def_w: float = float(en.get_total_weight()) if en.has_method("get_total_weight") else 78.0
			var impact := CombatImpactCalculator.compute_hit_impact(attacker_w + 25.0, def_w, push_dir, "arcane", true, acuity_on, false, poise, false)
			en.take_hit(dmg, player, impact, en.global_position + Vector3(0.0, 1.15, 0.0), push_dir)
			hits += 1
	if hits > 0 and player.has_method("add_acuity"):
		player.add_acuity(acuity_gain)
	return {"type": "area", "hits": hits}


static func _cast_hitscan(player: Node3D, dmg: float, poise: float, max_range: float, col: Color, acuity_gain: float) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized() if visual else Vector3.FORWARD
	var origin := player.global_position + fwd * 0.65 + Vector3(0.0, 1.32, 0.0)
	var aim_dir := _get_aim_direction(player, origin)
	var end_p := origin + aim_dir * max_range

	# Clip end_p against static world geometry first (exclude player, enemies, and NPCs so character capsules never clip the occlusion check!)
	var space := player.get_world_3d().direct_space_state if player.get_world_3d() else null
	if space:
		var exclude: Array[RID] = []
		if player is CollisionObject3D:
			exclude.append((player as CollisionObject3D).get_rid())
		for en_node in player.get_tree().get_nodes_in_group("damageable"):
			if en_node is CollisionObject3D:
				exclude.append((en_node as CollisionObject3D).get_rid())
		for npc_node in player.get_tree().get_nodes_in_group("interactable"):
			if npc_node is CollisionObject3D:
				exclude.append((npc_node as CollisionObject3D).get_rid())
		var wall_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, end_p, 1, exclude))
		if not wall_hit.is_empty():
			end_p = wall_hit["position"]

	# Find closest damageable capsule intersecting the instant hitscan ray segment [origin -> end_p]!
	var hit_enemy: Node3D = null
	var hit_point: Vector3 = end_p
	var best_t: float = INF
	for node in player.get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var en := node as Node3D
		var e_rad: float = (float(en.get_hurtbox_radius()) if en.has_method("get_hurtbox_radius") else 0.42) + 0.34
		var is_boss_t: bool = en.has_method("is_boss") and bool(en.is_boss())
		var e_h: float = 5.40 if is_boss_t else 1.78
		var e_a := en.global_position + Vector3(0.0, minf(e_rad, e_h * 0.45), 0.0)
		var e_b := en.global_position + Vector3(0.0, maxf(e_h - e_rad, e_h * 0.55), 0.0)
		var pts := Geometry3D.get_closest_points_between_segments(origin, end_p, e_a, e_b)
		if pts[0].distance_to(pts[1]) <= e_rad:
			var dist_along := origin.distance_to(pts[0])
			if dist_along < best_t:
				best_t = dist_along
				hit_enemy = en
				hit_point = pts[0].lerp(pts[1], 0.5)

	var hits := 0
	if hit_enemy != null:
		end_p = hit_point
		var attacker_w: float = float(player.get_total_weight()) if player.has_method("get_total_weight") else 65.0
		var def_w: float = float(hit_enemy.get_total_weight()) if hit_enemy.has_method("get_total_weight") else 78.0
		var acuity_on: bool = bool(player.is_acuity_active()) if player.has_method("is_acuity_active") else false
		var impact := CombatImpactCalculator.compute_hit_impact(attacker_w, def_w, aim_dir, "arcane", true, acuity_on, false, poise, false)
		hit_enemy.take_hit(dmg, player, impact, hit_point, aim_dir)
		hits = 1
		if player.has_method("add_acuity"):
			player.add_acuity(acuity_gain)

	if parent:
		_spawn_hitscan_beam_vfx(parent, origin, end_p, col)
	return {"type": "hitscan", "hits": hits, "end_point": end_p}


static func _cast_conjure(player: Node3D, dmg: float, poise: float, duration_ticks: int) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent == null:
		return {"type": "conjure", "node": null}
	# Replace previous summon owned by this player cleanly
	for existing in player.get_tree().get_nodes_in_group("conjured_summons"):
		if is_instance_valid(existing) and "owner_player" in existing and existing.get("owner_player") == player:
			existing.queue_free()

	var wisp := Node3D.new()
	wisp.set_script(ConjuredWispScript)
	wisp.set("owner_player", player)
	wisp.set("bolt_damage", dmg)
	wisp.set("bolt_poise", poise)
	wisp.set("remaining_ticks", duration_ticks)
	parent.add_child(wisp)
	wisp.global_position = player.global_position + Vector3(0.9, 1.7, 0.4)
	return {"type": "conjure", "node": wisp}


static func _cast_conjure_dog(player: Node3D, dmg: float, poise: float, duration_ticks: int) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent == null:
		return {"type": "conjure_dog", "node": null}
	for existing in player.get_tree().get_nodes_in_group("conjured_dogs"):
		if is_instance_valid(existing) and "owner_player" in existing and existing.get("owner_player") == player:
			existing.queue_free()

	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized() if visual else Vector3.FORWARD
	var spawn_p := player.global_position + fwd * 1.9 + Vector3(0.0, 0.06, 0.0)

	var dog := CharacterBody3D.new()
	dog.name = "ConjuredKangalDog"
	dog.set_script(ConjuredDogScript)
	dog.add_to_group("conjured_dogs")
	dog.set("owner_player", player)
	dog.set("damage", dmg)
	dog.set("poise_dmg", poise)
	dog.set("lifetime_ticks", duration_ticks)
	parent.add_child(dog)
	dog.global_position = spawn_p
	_spawn_expanding_ring_vfx(parent, spawn_p + Vector3(0.0, 0.35, 0.0), 1.85, Color(0.56, 0.96, 0.72))
	return {"type": "conjure_dog", "node": dog}


static func _cast_buff(player: Node3D, duration_ticks: int, col: Color) -> Dictionary:
	if player.has_method("activate_arcane_buff"):
		player.activate_arcane_buff(duration_ticks)
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent:
		_spawn_expanding_ring_vfx(parent, player.global_position + Vector3(0.0, 0.95, 0.0), 1.45, col)
	return {"type": "buff", "duration_ticks": duration_ticks}


static func _cast_conjure_light(player: Node3D, duration_ticks: int, col: Color) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent == null:
		return {"type": "light", "node": null}
	for existing in player.get_tree().get_nodes_in_group("conjured_light_orbs"):
		if is_instance_valid(existing) and "owner_player" in existing and existing.get("owner_player") == player:
			existing.queue_free()

	var orb := Node3D.new()
	orb.set_script(ConjuredLightOrbScript)
	orb.set("owner_player", player)
	orb.set("remaining_ticks", duration_ticks)
	orb.set("light_color", col)
	parent.add_child(orb)
	orb.global_position = player.global_position + Vector3(0.45, 2.05, 0.0)
	_spawn_expanding_ring_vfx(parent, player.global_position + Vector3(0.0, 1.45, 0.0), 1.15, col)
	return {"type": "light", "node": orb}


static func _cast_wither_lantern(player: Node3D, tick_dmg: float, radius: float, duration_ticks: int, col: Color) -> Dictionary:
	var parent := player.get_tree().current_scene if player.get_tree() and player.get_tree().current_scene else player.get_parent()
	if parent == null:
		return {"type": "lantern", "node": null}
	for existing in player.get_tree().get_nodes_in_group("wither_lantern_auras"):
		if is_instance_valid(existing) and "owner_player" in existing and existing.get("owner_player") == player:
			existing.queue_free()

	var aura := Node3D.new()
	aura.set_script(WitherLanternAuraScript)
	aura.set("owner_player", player)
	aura.set("tick_damage", tick_dmg)
	aura.set("aura_radius", radius)
	aura.set("remaining_ticks", duration_ticks)
	aura.set("tint_color", col)
	parent.add_child(aura)
	aura.global_position = player.global_position
	_spawn_expanding_ring_vfx(parent, player.global_position + Vector3(0.0, 0.35, 0.0), radius, col)
	return {"type": "lantern", "node": aura}


# --- TRANSIENT 30 TPS PSX SPELL VFX HELPERS ---

static func _spawn_expanding_ring_vfx(parent: Node, center: Vector3, max_radius: float, col: Color) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.78)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.8

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 1.0
	tm.rings = 12
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = mat
	ring.scale = Vector3(0.3, 0.18, 0.3)
	root.add_child(ring)

	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 3.2
	light.omni_range = max_radius + 2.0
	root.add_child(light)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, 0.28, max_radius), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.38)
	tw.tween_property(light, "light_energy", 0.0, 0.38)
	tw.chain().tween_callback(root.queue_free)


static func _spawn_hitscan_beam_vfx(parent: Node, start_p: Vector3, end_p: Vector3, col: Color) -> void:
	var dist := start_p.distance_to(end_p)
	if dist < 0.05:
		return
	var root := Node3D.new()
	parent.add_child(root)
	var mid := start_p.lerp(end_p, 0.5)
	root.global_position = mid
	var dir := (end_p - start_p).normalized()
	if absf(dir.dot(Vector3.UP)) > 0.99:
		root.basis = Basis.IDENTITY
	else:
		root.look_at(end_p, Vector3.UP)

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.92)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0

	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.075
	cm.bottom_radius = 0.075
	cm.height = dist
	cm.radial_segments = 6
	beam.mesh = cm
	beam.rotation.x = PI * 0.5
	beam.material_override = mat
	root.add_child(beam)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(0.05, 1.0, 0.05), 0.24)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(root.queue_free)
