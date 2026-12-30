extends RefCounted
class_name LootTable

# Dedicated per-mob, per-enemy, per-boss, and per-NPC randomized loot tables.
# Every slain creature or person rolls its own loot pool on death and attaches
# ONE single corpse loot container (LootDrop in corpse mode) onto the fallen body,
# which opens LootPopupUI on [E / Y] so the player can inspect and loot items individually or Take All.

const LootDropScript := preload("res://scripts/world/loot_drop.gd")

static var _rng: RandomNumberGenerator = null

# Pool format:
#   pool_id -> Array of entries:
#     { "item_id": String ("" for coins/shards drop), "min": int, "max": int, "chance": float (0..1) }
#     Currency entry: { "coins_min": int, "coins_max": int, "shards_min": int, "shards_max": int, "chance": float }
const POOLS: Dictionary = {
	# === MOBS & ENEMIES ===
	"cave_spider": [
		{"item_id": "wither_essence", "min": 1, "max": 1, "chance": 0.65},
		{"item_id": "wither_leather", "min": 1, "max": 2, "chance": 0.80},
		{"coins_min": 6, "coins_max": 14, "chance": 1.0},
	],
	"wither_hound": [
		{"item_id": "hound_meat", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "wither_leather", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "wither_essence", "min": 1, "max": 1, "chance": 0.45},
	],
	"wraith": [
		{"item_id": "spectral_essence", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "tattered_shroud", "min": 1, "max": 2, "chance": 0.85},
		{"item_id": "arcane_draught", "min": 1, "max": 1, "chance": 0.35},
		{"item_id": "lucid_shard", "min": 1, "max": 1, "chance": 0.30},
	],
	"skeleton": [
		{"item_id": "bone_shard", "min": 2, "max": 4, "chance": 1.0},
		{"item_id": "rusted_iron_scrap", "min": 1, "max": 2, "chance": 0.80},
		{"item_id": "wither_essence", "min": 1, "max": 1, "chance": 0.40},
		{"item_id": "crimson_vial", "min": 1, "max": 1, "chance": 0.25},
	],
	"training_dummy": [
		{"item_id": "bone_shard", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "rusted_iron_scrap", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "wither_essence", "min": 1, "max": 1, "chance": 0.35},
	],
	"arcane_acolyte": [
		{"item_id": "arcane_dust", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "arcane_draught", "min": 1, "max": 2, "chance": 0.80},
		{"item_id": "wither_essence", "min": 1, "max": 2, "chance": 0.55},
		{"item_id": "crater_wand", "min": 1, "max": 1, "chance": 0.18},
	],
	"shield_knight": [
		{"item_id": "knight_steel_plate", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "rusted_iron_scrap", "min": 2, "max": 4, "chance": 0.90},
		{"item_id": "wither_essence", "min": 1, "max": 2, "chance": 0.65},
		{"item_id": "crimson_vial", "min": 1, "max": 2, "chance": 0.50},
		{"item_id": "greymore_plate", "min": 1, "max": 1, "chance": 0.20},
		{"item_id": "greymore_helm", "min": 1, "max": 1, "chance": 0.16},
		{"item_id": "greymore_sabatons", "min": 1, "max": 1, "chance": 0.16},
	],

	# === BOSSES ===
	"boss_shard_golem": [
		{"item_id": "colossus_essence", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "golem_stone_core", "min": 3, "max": 5, "chance": 1.0},
		{"item_id": "wither_essence", "min": 2, "max": 4, "chance": 1.0},
		{"item_id": "lucid_shard", "min": 1, "max": 2, "chance": 1.0},
	],

	# === PEOPLE / NPCS ===
	"npc_story": [
		{"item_id": "traveler_ration", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "silver_locket", "min": 1, "max": 1, "chance": 1.0},
		{"item_id": "linen_cloth", "min": 1, "max": 2, "chance": 0.85},
		{"item_id": "lucid_shard", "min": 1, "max": 1, "chance": 0.50},
		{"coins_min": 25, "coins_max": 45, "chance": 1.0},
	],
	"npc_island_keeper": [
		{"item_id": "keeper_remnant", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "wither_essence", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "silver_locket", "min": 1, "max": 1, "chance": 1.0},
		{"item_id": "tattered_shroud", "min": 1, "max": 2, "chance": 0.80},
		{"item_id": "lucid_shard", "min": 1, "max": 1, "chance": 0.65},
	],
	"npc_ambient": [
		{"item_id": "traveler_ration", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "linen_cloth", "min": 1, "max": 2, "chance": 0.85},
		{"item_id": "crimson_vial", "min": 1, "max": 1, "chance": 0.40},
		{"coins_min": 10, "coins_max": 25, "chance": 1.0},
	],
	"npc_blacksmith": [
		{"item_id": "forged_ingot", "min": 2, "max": 3, "chance": 1.0},
		{"item_id": "rusted_iron_scrap", "min": 2, "max": 4, "chance": 1.0},
		{"item_id": "iron_mace", "min": 1, "max": 1, "chance": 0.45},
		{"coins_min": 45, "coins_max": 75, "chance": 1.0},
	],
	"npc_merchant": [
		{"item_id": "merchant_ledger_pouch", "min": 1, "max": 2, "chance": 1.0},
		{"item_id": "traveler_ration", "min": 1, "max": 3, "chance": 0.90},
		{"item_id": "crimson_vial", "min": 1, "max": 2, "chance": 0.75},
		{"item_id": "arcane_draught", "min": 1, "max": 2, "chance": 0.60},
		{"item_id": "silver_locket", "min": 1, "max": 1, "chance": 0.55},
		{"coins_min": 60, "coins_max": 110, "chance": 1.0},
	],
}


static func _get_rng() -> RandomNumberGenerator:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return _rng


static func set_seed_for_testing(seed_val: int) -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = seed_val


static func resolve_enemy_pool_id(enemy: Node) -> String:
	if enemy == null:
		return "skeleton"
	if "loot_pool_id" in enemy:
		var explicit := str(enemy.get("loot_pool_id")).strip_edges()
		if not explicit.is_empty():
			return explicit
	if enemy.has_method("is_boss") and bool(enemy.is_boss()):
		return "boss_shard_golem"
	if "is_sparring_ai" in enemy and not bool(enemy.get("is_sparring_ai")):
		return "training_dummy"
	if "enemy_archetype" in enemy:
		var arch := str(enemy.get("enemy_archetype"))
		if POOLS.has(arch):
			return arch
	return "skeleton"


static func resolve_npc_pool_id(npc: Node) -> String:
	if npc == null:
		return "npc_ambient"
	if "loot_pool_id" in npc:
		var explicit := str(npc.get("loot_pool_id")).strip_edges()
		if not explicit.is_empty():
			return explicit
	var nm := str(npc.get("npc_name")).to_lower() if "npc_name" in npc else ""
	if "old man" in nm or "halvard" in nm or "keeper" in nm:
		return "npc_island_keeper"
	var role := str(npc.get("npc_role")).to_lower() if "npc_role" in npc else "ambient"
	var by_role := "npc_" + role
	if POOLS.has(by_role):
		return by_role
	return "npc_ambient"


static func resolve_entity_display_name(entity: Node, fallback_pool: String) -> String:
	if entity != null:
		for prop in ["entity_name", "boss_name", "npc_name"]:
			if prop in entity:
				var val := str(entity.get(prop)).strip_edges()
				if not val.is_empty():
					return val
		if not str(entity.name).is_empty():
			return str(entity.name).replace("_", " ")
	return fallback_pool.replace("npc_", "").replace("boss_", "").replace("_", " ").capitalize()


static func roll_pool(pool_id: String, killer_inventory: InventorySystem = null) -> Array[Dictionary]:
	var rng := _get_rng()
	var table: Array = POOLS.get(pool_id, [])
	var results: Array[Dictionary] = []

	for entry_v in table:
		var entry: Dictionary = entry_v
		var chance := float(entry.get("chance", 1.0))
		if chance < 1.0 and rng.randf() > chance:
			continue

		var iid := str(entry.get("item_id", ""))
		if not iid.is_empty():
			var min_q := maxi(1, int(entry.get("min", 1)))
			var max_q := maxi(min_q, int(entry.get("max", min_q)))
			var qty := rng.randi_range(min_q, max_q)

			# If rare unique gear is already owned by the player, convert cleanly into bonus Coins!
			var def: Dictionary = InventorySystem.ITEM_DB.get(iid, {})
			if str(def.get("category", "")) == "gear" and killer_inventory != null and killer_inventory.gear_items.has(iid):
				var fallback_coins := maxi(15, int(roundf(float(def.get("value", 60)) * 0.55)))
				results.append({
					"item_id": "",
					"name": "Coin Pouch",
					"amount": 1,
					"coins": fallback_coins,
					"shards": 0,
					"color": Color(0.98, 0.84, 0.34),
					"auto_equip": false,
				})
			else:
				results.append({
					"item_id": iid,
					"name": str(def.get("name", iid.capitalize())),
					"amount": qty,
					"coins": 0,
					"shards": 0,
					"color": def.get("color", Color(0.88, 0.84, 0.72)),
					"auto_equip": false,
				})
		else:
			var c_min := int(entry.get("coins_min", 0))
			var c_max := maxi(c_min, int(entry.get("coins_max", c_min)))
			var s_min := int(entry.get("shards_min", 0))
			var s_max := maxi(s_min, int(entry.get("shards_max", s_min)))
			var c_amt := rng.randi_range(c_min, c_max) if c_max > 0 else 0
			var s_amt := rng.randi_range(s_min, s_max) if s_max > 0 else 0
			if c_amt > 0 or s_amt > 0:
				results.append({
					"item_id": "",
					"name": "Coins" if c_amt > 0 else "Withershards",
					"amount": 1,
					"coins": c_amt,
					"shards": s_amt,
					"color": Color(0.98, 0.84, 0.34) if c_amt > 0 else Color(0.46, 0.96, 0.74),
					"auto_equip": false,
				})

	# Special anti-softlock canon drop: killing The Island Keeper before learning Conjure Light drops his spell tome!
	if pool_id == "npc_island_keeper" and killer_inventory != null and not killer_inventory.has_spell("conjure_light"):
		var tdef: Dictionary = InventorySystem.ITEM_DB.get("tome_conjure_light", {})
		results.append({
			"item_id": "tome_conjure_light",
			"name": str(tdef.get("name", "Scroll of Conjure Light")),
			"amount": 1,
			"coins": 0,
			"shards": 0,
			"color": tdef.get("color", Color(0.56, 1.0, 0.78)),
			"auto_equip": false,
		})

	# Guarantee every slain mob/person drops at least one reward
	if results.is_empty():
		var edef: Dictionary = InventorySystem.ITEM_DB.get("wither_essence", {})
		results.append({
			"item_id": "wither_essence",
			"name": str(edef.get("name", "Wither Essence")),
			"amount": 1,
			"coins": 0,
			"shards": 0,
			"color": edef.get("color", Color(0.42, 0.96, 0.72)),
			"auto_equip": false,
		})
	return results


static func _ground_point(world_3d: World3D, target_xz: Vector3, fallback_y: float) -> Vector3:
	if world_3d == null or world_3d.direct_space_state == null:
		return Vector3(target_xz.x, fallback_y, target_xz.z)
	var space := world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		Vector3(target_xz.x, fallback_y + 3.5, target_xz.z),
		Vector3(target_xz.x, fallback_y - 6.0, target_xz.z),
		1
	)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		if not (col is CharacterBody3D):
			return Vector3(target_xz.x, float(hit["position"].y) + 0.04, target_xz.z)
	return Vector3(target_xz.x, fallback_y, target_xz.z)


static func spawn_corpse_loot_for(pool_id: String, source_body: Node3D, parent: Node, killer: Node = null, display_name: String = "") -> Node3D:
	if parent == null:
		return null

	var killer_inv: InventorySystem = null
	if killer != null and is_instance_valid(killer) and "inventory" in killer:
		killer_inv = killer.get("inventory") as InventorySystem

	var rolled := roll_pool(pool_id, killer_inv)
	var corpse_title := display_name if not display_name.is_empty() else resolve_entity_display_name(source_body, pool_id)
	var origin := source_body.global_position if (source_body != null and is_instance_valid(source_body)) else Vector3.ZERO

	var world_3d: World3D = null
	if parent is Node3D:
		world_3d = (parent as Node3D).get_world_3d()
	elif source_body != null and is_instance_valid(source_body):
		world_3d = source_body.get_world_3d()
	var grounded := _ground_point(world_3d, origin, origin.y)

	var container := Node3D.new()
	container.set_script(LootDropScript)
	container.name = "CorpseLoot_%s" % corpse_title.replace(" ", "_").replace("(", "").replace(")", "")
	parent.add_child(container)
	container.global_position = grounded
	var range_m := 4.4 if pool_id == "boss_shard_golem" else 3.2
	container.call("setup_corpse_loot", corpse_title, rolled, source_body, pool_id, range_m)
	return container


static func spawn_drops_for(pool_id: String, origin: Vector3, parent: Node, killer: Node = null, source_body: Node3D = null, display_name: String = "") -> Array[Node3D]:
	# Spawns 1 single corpse loot container anchored on the slain body (holding all rolled loot for popup inspection).
	var spawned: Array[Node3D] = []
	if parent == null:
		return spawned
	if source_body != null and is_instance_valid(source_body):
		var c := spawn_corpse_loot_for(pool_id, source_body, parent, killer, display_name)
		if c != null:
			spawned.append(c)
		return spawned

	var killer_inv: InventorySystem = null
	if killer != null and is_instance_valid(killer) and "inventory" in killer:
		killer_inv = killer.get("inventory") as InventorySystem
	var rolled := roll_pool(pool_id, killer_inv)
	var corpse_title := display_name if not display_name.is_empty() else resolve_entity_display_name(null, pool_id)
	var world_3d: World3D = (parent as Node3D).get_world_3d() if parent is Node3D else null
	var grounded := _ground_point(world_3d, origin, origin.y)

	var container := Node3D.new()
	container.set_script(LootDropScript)
	container.name = "CorpseLoot_%s" % corpse_title.replace(" ", "_")
	parent.add_child(container)
	container.global_position = grounded
	var range_m := 4.4 if pool_id == "boss_shard_golem" else 3.2
	container.call("setup_corpse_loot", corpse_title, rolled, null, pool_id, range_m)
	spawned.append(container)
	return spawned
