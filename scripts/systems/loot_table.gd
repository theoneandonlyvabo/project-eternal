extends RefCounted
class_name LootTable

# Dedicated per-mob, per-enemy, per-boss, and per-NPC randomized loot tables.
# Every creature and person in Witherfeld rolls its own pool on death and spawns
# physical LootDrop pickups scattered onto the ground around the corpse.

const LootDropScript := preload("res://scripts/world/loot_drop.gd")

static var _rng: RandomNumberGenerator = null

# Pool format:
#   pool_id -> Array of entries:
#     { "item_id": String ("" for coins/shards drop), "min": int, "max": int, "chance": float (0..1) }
#     Currency entry: { "coins_min": int, "coins_max": int, "shards_min": int, "shards_max": int, "chance": float }
const POOLS: Dictionary = {
	# === MOBS & ENEMIES ===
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
	if "old man" in nm or "keeper" in nm:
		return "npc_island_keeper"
	var role := str(npc.get("npc_role")).to_lower() if "npc_role" in npc else "ambient"
	var by_role := "npc_" + role
	if POOLS.has(by_role):
		return by_role
	return "npc_ambient"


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
				results.append({"item_id": "", "amount": 1, "coins": fallback_coins, "shards": 0})
			else:
				results.append({"item_id": iid, "amount": qty, "coins": 0, "shards": 0})
		else:
			var c_min := int(entry.get("coins_min", 0))
			var c_max := maxi(c_min, int(entry.get("coins_max", c_min)))
			var s_min := int(entry.get("shards_min", 0))
			var s_max := maxi(s_min, int(entry.get("shards_max", s_min)))
			var c_amt := rng.randi_range(c_min, c_max) if c_max > 0 else 0
			var s_amt := rng.randi_range(s_min, s_max) if s_max > 0 else 0
			if c_amt > 0 or s_amt > 0:
				results.append({"item_id": "", "amount": 1, "coins": c_amt, "shards": s_amt})

	# Special anti-softlock canon drop: killing The Island Keeper before learning Conjure Light drops his spell tome!
	if pool_id == "npc_island_keeper" and killer_inventory != null and not killer_inventory.has_spell("conjure_light"):
		results.append({"item_id": "tome_conjure_light", "amount": 1, "coins": 0, "shards": 0})

	# Guarantee every slain mob/person drops at least one reward even if custom pool had all low chances
	if results.is_empty():
		results.append({"item_id": "wither_essence", "amount": 1, "coins": 0, "shards": 0})
	return results


static func _visual_kind_for_item(item_id: String, def: Dictionary, is_coin: bool) -> String:
	if is_coin:
		return "coin"
	var id_low := item_id.to_lower()
	if id_low.contains("meat") or id_low.contains("ration"):
		return "meat"
	if id_low.contains("leather"):
		return "leather"
	if id_low.contains("shroud") or id_low.contains("cloth"):
		return "cloth"
	if id_low.contains("essence") or id_low.contains("remnant") or id_low.contains("shard") or id_low.contains("dust"):
		return "essence"
	if id_low.contains("bone"):
		return "bone"
	if id_low.contains("iron") or id_low.contains("ingot") or id_low.contains("plate") or id_low.contains("stone") or id_low.contains("locket"):
		return "iron"
	if id_low.contains("pouch") or id_low.contains("coin"):
		return "coin"
	if id_low.contains("tome") or id_low.contains("scroll"):
		return "scroll"
	var cat := str(def.get("category", ""))
	if cat == "gear":
		return "gear"
	if str(def.get("slot", "")) == "consumable":
		return "consumable"
	return "material"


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


static func spawn_drops_for(pool_id: String, origin: Vector3, parent: Node, killer: Node = null) -> Array[Node3D]:
	var spawned: Array[Node3D] = []
	if parent == null:
		return spawned

	var killer_inv: InventorySystem = null
	if killer != null and is_instance_valid(killer) and "inventory" in killer:
		killer_inv = killer.get("inventory") as InventorySystem

	var rolled := roll_pool(pool_id, killer_inv)
	var rng := _get_rng()
	var base_angle := rng.randf_range(0.0, TAU)
	var count := rolled.size()
	var world_3d: World3D = null
	if parent is Node3D:
		world_3d = (parent as Node3D).get_world_3d()
	elif killer is Node3D:
		world_3d = (killer as Node3D).get_world_3d()

	var is_boss_drop := (pool_id == "boss_shard_golem")
	var spread_min := 1.45 if is_boss_drop else 0.72
	var spread_max := 2.60 if is_boss_drop else 1.42

	for i in range(count):
		var entry: Dictionary = rolled[i]
		var iid := str(entry.get("item_id", ""))
		var amt := int(entry.get("amount", 1))
		var coins_amt := int(entry.get("coins", 0))
		var shards_amt := int(entry.get("shards", 0))
		var def: Dictionary = InventorySystem.ITEM_DB.get(iid, {}) if not iid.is_empty() else {}

		var drop := Node3D.new()
		drop.set_script(LootDropScript)
		drop.name = "LootDrop_%s_%d" % [iid if not iid.is_empty() else "coins", i]
		drop.set("item_id", iid)
		drop.set("item_name", str(def.get("name", iid.capitalize())) if not def.is_empty() else ("Coin Pouch" if coins_amt > 0 else "Withershard"))
		drop.set("amount", amt)
		drop.set("grant_coins", coins_amt)
		drop.set("grant_withershards", shards_amt)
		drop.set("auto_equip_gear", false)

		var is_coin_only := iid.is_empty() and coins_amt > 0
		var vkind := _visual_kind_for_item(iid, def, is_coin_only)
		drop.set("drop_visual_kind", vkind)
		var col: Color = def.get("color", Color(0.98, 0.82, 0.30) if is_coin_only else Color(0.42, 0.96, 0.72))
		drop.set("glow_color", col)

		var ang := base_angle + (TAU / float(maxi(1, count))) * float(i) + rng.randf_range(-0.28, 0.28)
		var dist := rng.randf_range(spread_min, spread_max)
		var target_xz := origin + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		var land_pos := _ground_point(world_3d, target_xz, origin.y)
		var launch_pos := origin + Vector3(0.0, 0.95 if not is_boss_drop else 1.85, 0.0)

		parent.add_child(drop)
		drop.call("setup_arc", launch_pos, land_pos, rng.randf_range(0.62, 0.95), rng.randi_range(10, 14))
		spawned.append(drop)

	return spawned
