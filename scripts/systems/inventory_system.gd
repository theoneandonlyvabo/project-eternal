extends Node
class_name InventorySystem

signal inventory_changed
signal equipment_changed(slot: String, item_id: String)
signal currency_changed(withershards: int, coins: int, delta_shards: int, delta_coins: int)
signal stats_changed
signal quick_slots_changed

const SLOT_ORDER := ["head", "chest", "legs", "main_hand", "off_hand", "accessory"]
const SLOT_LABELS: Dictionary = {
	"head": "Headpiece",
	"chest": "Chestpiece",
	"legs": "Legpiece",
	"main_hand": "Armament",
	"off_hand": "Relic",
	"accessory": "Accessory",
}

const WEAPON_GRADE_RANK: Dictionary = {
	"unarmed": 0,
	"dagger": 1,
	"medium": 2,
	"heavy": 3,
	"colossal": 4,
}

# Master item catalog aligned with docs/Systems/Equipment & Inventory.md
const ITEM_DB: Dictionary = {
	# --- ARMAMENTS (main_hand) ---
	"broadsword": {
		"id": "broadsword",
		"name": "Regular Broadsword",
		"short_name": "BROADSWORD",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Straight Sword",
		"weapon_grade": "medium",
		"weight": 4.5,
		"color": Color(0.84, 0.86, 0.88),
		"desc": "Balanced double-edged steel medium sword. Wielded two-handed with crisp swings and hip sheath.",
		"stats": {"damage": 24.0, "poise": 6.0, "defense": 2.0},
	},
	"dragonslayer": {
		"id": "dragonslayer",
		"name": "Dragonslayer Greatsword",
		"short_name": "DRAGONSLAYER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Greatsword",
		"weapon_grade": "heavy",
		"weight": 18.0,
		"color": Color(0.76, 0.84, 0.94),
		"desc": "Too thick, too heavy, and far too rough to be called a mere sword. Two-handed iron slab strapped across the back.",
		"stats": {"damage": 38.0, "poise": 18.0, "defense": 4.0},
	},
	# --- ARMOR (head / chest / legs) ---
	"weathered_hood": {
		"id": "weathered_hood",
		"name": "Weathered Pilgrim Hood",
		"short_name": "PILGRIM HOOD",
		"slot": "head",
		"category": "gear",
		"weight": 2.2,
		"color": Color(0.56, 0.66, 0.64),
		"desc": "Rain-soaked cowl worn by wanderers who cross Hearthshore under stormlight.",
		"stats": {"defense": 4.0, "max_arcane": 15.0},
	},
	"drifter_coat": {
		"id": "drifter_coat",
		"name": "Witherfeld Drifter Coat",
		"short_name": "DRIFTER COAT",
		"slot": "chest",
		"category": "gear",
		"weight": 6.5,
		"color": Color(0.52, 0.56, 0.62),
		"desc": "Layered dark wool and riveted leather stitched for long marches beyond the Crater.",
		"stats": {"defense": 8.0, "max_hp": 15.0, "poise": 8.0},
	},
	"iron_greaves": {
		"id": "iron_greaves",
		"name": "Ashen Iron Greaves",
		"short_name": "IRON GREAVES",
		"slot": "legs",
		"category": "gear",
		"weight": 5.4,
		"color": Color(0.62, 0.64, 0.68),
		"desc": "Heavy greaves scarred by Greymore war-ash. Anchors footing during heavy swings.",
		"stats": {"defense": 6.0, "max_stamina": 12.0, "poise": 10.0},
	},
	# --- RELICS (off_hand) ---
	"iron_relic": {
		"id": "iron_relic",
		"name": "Iron Shrine Relic",
		"short_name": "IRON RELIC",
		"slot": "off_hand",
		"category": "gear",
		"weight": 1.8,
		"color": Color(0.45, 0.88, 0.78),
		"desc": "A carved iron censer shard resonating with Soul Shrine flame. Quickens breath and sharpens combat Acuity.",
		"stats": {"stamina_regen_mult": 0.20, "acuity_gain_mult": 0.12},
	},
	"ember_talisman": {
		"id": "ember_talisman",
		"name": "Cinder Fang Talisman",
		"short_name": "CINDER FANG",
		"slot": "off_hand",
		"category": "gear",
		"weight": 1.4,
		"color": Color(0.96, 0.80, 0.42),
		"desc": "Warm dragon-bone splinter steeped in Drael's old bloodline. Heightens Acuity buildup on clean exchanges.",
		"stats": {"acuity_gain_mult": 0.20, "damage_mult": 0.08},
	},
	# --- ACCESSORIES (accessory) ---
	"shrine_sigil": {
		"id": "shrine_sigil",
		"name": "Ancient Shrine Sigil",
		"short_name": "SHRINE SIGIL",
		"slot": "accessory",
		"category": "gear",
		"weight": 0.6,
		"color": Color(0.92, 0.78, 0.36),
		"desc": "Tarnished seal recovered from a buried reliquary. Sharpens arcane flow and striking force.",
		"stats": {"damage_mult": 0.12, "max_arcane": 25.0, "max_hp": 10.0},
	},
	"ashen_band": {
		"id": "ashen_band",
		"name": "Ashen Vow Band",
		"short_name": "ASHEN BAND",
		"slot": "accessory",
		"category": "gear",
		"weight": 0.4,
		"color": Color(0.84, 0.42, 0.38),
		"desc": "A brittle iron ring trading vitality for relentless endurance.",
		"stats": {"max_stamina": 24.0, "stamina_regen_mult": 0.15, "max_hp": -10.0},
	},
	# --- WORLD INVENTORY: CONSUMABLES ---
	"crimson_vial": {
		"id": "crimson_vial",
		"name": "Crimson Vial",
		"short_name": "CRIMSON VIAL",
		"slot": "consumable",
		"category": "world",
		"max_stack": 10,
		"shrine_refill": 3,
		"color": Color(0.92, 0.26, 0.28),
		"desc": "Alchemical blood-tincture distilled at Hearthshore. Restores 35 HP. Refills to 3 at Soul Shrines.",
		"effect": {"heal_hp": 35.0},
	},
	"arcane_draught": {
		"id": "arcane_draught",
		"name": "Arcane Draught",
		"short_name": "ARC. DRAUGHT",
		"slot": "consumable",
		"category": "world",
		"max_stack": 10,
		"shrine_refill": 2,
		"color": Color(0.32, 0.76, 0.96),
		"desc": "Pale distilled Crater-dew. Restores 40 Arcane energy. Refills to 2 at Soul Shrines.",
		"effect": {"restore_arcane": 40.0},
	},
	"lucid_shard": {
		"id": "lucid_shard",
		"name": "Lucid Shard",
		"short_name": "LUCID SHARD",
		"slot": "consumable",
		"category": "world",
		"max_stack": 5,
		"shrine_refill": 1,
		"color": Color(0.96, 0.86, 0.48),
		"desc": "Clear crystal splinter that steadies combat perception. Grants +18 Acuity immediately.",
		"effect": {"add_acuity": 18.0},
	},
	# --- WORLD INVENTORY: KEY ITEMS ---
	"shrine_bell": {
		"id": "shrine_bell",
		"name": "Weathered Shrine Key",
		"short_name": "SHRINE KEY",
		"slot": "key",
		"category": "world",
		"max_stack": 1,
		"color": Color(0.60, 0.90, 0.74),
		"desc": "An old bronze ward kept by pilgrims of the unnamed wanderer.",
		"effect": {},
	},
}

# Arcane spells slotted into HUD Top (D-Pad Up / 1)
const SPELL_DB := [
	{
		"id": "wither_bolt",
		"name": "Wither Bolt",
		"short_name": "WITHER BOLT",
		"arcane_cost": 20.0,
		"base_damage": 26.0,
		"color": Color(0.32, 0.88, 0.96),
		"desc": "Fires a condensed bolt of Crater-born arcane resonance.",
	},
]

# Core RPG Stats (locked 4-stat structure in docs/Systems/Core Stats.md)
var vitality: int = 10
var endurance: int = 10
var strength: int = 10
var magicka: int = 10

# Dual Currency
var withershards: int = 0
var coins: int = 50

# Equipped item IDs per slot ("" = empty)
var equipped: Dictionary = {
	"head": "",
	"chest": "",
	"legs": "",
	"main_hand": "",
	"off_hand": "",
	"accessory": "",
}

# Gear Inventory: owned unique gear IDs (in acquisition order)
var gear_items: Array[String] = []
# World Inventory: item_id -> count
var world_items: Dictionary = {}

# Active Quick-Belt consumable & Arcane spell indices
var active_consumable_id: String = "crimson_vial"
var active_spell_idx: int = 0


func _ready() -> void:
	_init_starter_loadout()


func _init_starter_loadout() -> void:
	# Starter armor pieces in inventory so Equipment menu is immediately playable
	add_gear("drifter_coat", true)
	add_gear("weathered_hood", false)
	add_gear("ashen_band", false)

	# Starter consumables (refilled on Soul Shrine rest)
	add_world_item("crimson_vial", 3)
	add_world_item("arcane_draught", 2)
	add_world_item("lucid_shard", 1)
	add_world_item("shrine_bell", 1)
	active_consumable_id = "crimson_vial"


func get_item_def(item_id: String) -> Dictionary:
	return ITEM_DB.get(item_id, {})


static func get_weapon_grade(weapon_id: String) -> String:
	if weapon_id.is_empty():
		return "unarmed"
	var def: Dictionary = ITEM_DB.get(weapon_id, {})
	return str(def.get("weapon_grade", "medium"))


static func get_weapon_grade_rank(weapon_id: String) -> int:
	return int(WEAPON_GRADE_RANK.get(get_weapon_grade(weapon_id), 0))


static func is_weapon_two_handed(weapon_id: String) -> bool:
	# Every sword graded above Dagger (medium, heavy, colossal) is held with two hands!
	return get_weapon_grade_rank(weapon_id) > int(WEAPON_GRADE_RANK["dagger"])


static func is_weapon_back_sheathed(weapon_id: String) -> bool:
	# Swords graded above Broadsword / Medium (heavy, colossal) sheathe across the back; <= medium at the hip!
	return get_weapon_grade_rank(weapon_id) > int(WEAPON_GRADE_RANK["medium"])


func add_gear(item_id: String, auto_equip_if_empty: bool = false) -> bool:
	if not ITEM_DB.has(item_id):
		return false
	var def: Dictionary = ITEM_DB[item_id]
	if str(def.get("category", "")) != "gear":
		return false
	if not gear_items.has(item_id):
		gear_items.append(item_id)
	var slot := str(def.get("slot", ""))
	if auto_equip_if_empty and equipped.has(slot) and str(equipped[slot]).is_empty():
		equip_gear(item_id)
	else:
		inventory_changed.emit()
		quick_slots_changed.emit()
	return true


func equip_gear(item_id: String) -> bool:
	if not ITEM_DB.has(item_id) or not gear_items.has(item_id):
		return false
	var def: Dictionary = ITEM_DB[item_id]
	var slot := str(def.get("slot", ""))
	if not equipped.has(slot):
		return false
	if str(equipped[slot]) == item_id:
		return true
	equipped[slot] = item_id
	equipment_changed.emit(slot, item_id)
	stats_changed.emit()
	inventory_changed.emit()
	quick_slots_changed.emit()
	return true


func unequip_slot(slot: String) -> void:
	if not equipped.has(slot) or str(equipped[slot]).is_empty():
		return
	equipped[slot] = ""
	equipment_changed.emit(slot, "")
	stats_changed.emit()
	inventory_changed.emit()
	quick_slots_changed.emit()


func toggle_equip_gear(item_id: String) -> bool:
	var def := get_item_def(item_id)
	if def.is_empty():
		return false
	var slot := str(def.get("slot", ""))
	if str(equipped.get(slot, "")) == item_id:
		unequip_slot(slot)
		return false
	return equip_gear(item_id)


func add_world_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not ITEM_DB.has(item_id):
		return false
	var def: Dictionary = ITEM_DB[item_id]
	if str(def.get("category", "")) != "world":
		return false
	var max_stack := int(def.get("max_stack", 99))
	var cur := int(world_items.get(item_id, 0))
	world_items[item_id] = mini(max_stack, cur + amount)
	if str(def.get("slot", "")) == "consumable" and active_consumable_id.is_empty():
		active_consumable_id = item_id
	inventory_changed.emit()
	quick_slots_changed.emit()
	return true


func get_item_count(item_id: String) -> int:
	return int(world_items.get(item_id, 0))


func consume_item(item_id: String) -> Dictionary:
	var def := get_item_def(item_id)
	if def.is_empty() or str(def.get("slot", "")) != "consumable":
		return {}
	var count := get_item_count(item_id)
	if count <= 0:
		return {}
	world_items[item_id] = count - 1
	inventory_changed.emit()
	quick_slots_changed.emit()
	return def.get("effect", {})


func refill_shrine_consumables() -> void:
	var changed := false
	for item_id in ITEM_DB.keys():
		var def: Dictionary = ITEM_DB[item_id]
		var refill := int(def.get("shrine_refill", 0))
		if refill > 0:
			var cur := int(world_items.get(item_id, 0))
			if cur < refill:
				world_items[item_id] = refill
				changed = true
	if changed:
		inventory_changed.emit()
		quick_slots_changed.emit()


func add_withershards(amount: int) -> void:
	if amount == 0:
		return
	withershards = maxi(0, withershards + amount)
	currency_changed.emit(withershards, coins, amount, 0)


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	coins = maxi(0, coins + amount)
	currency_changed.emit(withershards, coins, 0, amount)


func get_owned_consumables() -> Array[String]:
	var result: Array[String] = []
	for item_id in ["crimson_vial", "arcane_draught", "lucid_shard"]:
		if world_items.has(item_id):
			result.append(item_id)
	for k in world_items.keys():
		var s := str(k)
		if result.has(s):
			continue
		var def := get_item_def(s)
		if str(def.get("slot", "")) == "consumable":
			result.append(s)
	return result


func cycle_consumable() -> String:
	var list := get_owned_consumables()
	if list.is_empty():
		return ""
	var idx := list.find(active_consumable_id)
	idx = (idx + 1) % list.size()
	active_consumable_id = list[idx]
	quick_slots_changed.emit()
	return active_consumable_id


func cycle_armament() -> String:
	var pool: Array[String] = [""] # Always allow cycling to Unarmed!
	for gid in gear_items:
		var def := get_item_def(gid)
		if str(def.get("slot", "")) == "main_hand":
			pool.append(gid)
	if pool.size() <= 1:
		return str(equipped["main_hand"])
	var cur := str(equipped["main_hand"])
	var idx := pool.find(cur)
	var next_id := pool[(idx + 1) % pool.size()]
	if next_id.is_empty():
		unequip_slot("main_hand")
	else:
		equip_gear(next_id)
	return next_id


func cycle_relic() -> String:
	var pool: Array[String] = [""]
	for gid in gear_items:
		var def := get_item_def(gid)
		if str(def.get("slot", "")) == "off_hand":
			pool.append(gid)
	if pool.size() <= 1:
		return str(equipped["off_hand"])
	var cur := str(equipped["off_hand"])
	var idx := pool.find(cur)
	var next_id := pool[(idx + 1) % pool.size()]
	if next_id.is_empty():
		unequip_slot("off_hand")
	else:
		equip_gear(next_id)
	return next_id


func get_active_spell() -> Dictionary:
	if SPELL_DB.is_empty():
		return {}
	return SPELL_DB[active_spell_idx % SPELL_DB.size()]


func get_equip_load() -> float:
	var total := 0.0
	for slot in SLOT_ORDER:
		var iid := str(equipped.get(slot, ""))
		if not iid.is_empty():
			var def := get_item_def(iid)
			total += float(def.get("weight", 0.0))
	return total


func get_max_equip_load() -> float:
	return 32.0 + float(endurance) * 2.4


func get_effective_stats(acuity_active: bool = false) -> Dictionary:
	var bonus_hp := 0.0
	var bonus_sta := 0.0
	var bonus_arc := 0.0
	var bonus_def := 0.0
	var bonus_poise := 0.0
	var bonus_dmg_mult := 0.0
	var bonus_sta_regen := 0.0
	var bonus_acuity_gain := 0.0

	for slot in SLOT_ORDER:
		var iid := str(equipped.get(slot, ""))
		if iid.is_empty():
			continue
		var stats: Dictionary = get_item_def(iid).get("stats", {})
		bonus_hp += float(stats.get("max_hp", 0.0))
		bonus_sta += float(stats.get("max_stamina", 0.0))
		bonus_arc += float(stats.get("max_arcane", 0.0))
		bonus_def += float(stats.get("defense", 0.0))
		bonus_poise += float(stats.get("poise", 0.0))
		bonus_dmg_mult += float(stats.get("damage_mult", 0.0))
		bonus_sta_regen += float(stats.get("stamina_regen_mult", 0.0))
		bonus_acuity_gain += float(stats.get("acuity_gain_mult", 0.0))

	var max_hp := maxf(40.0, 80.0 + float(vitality) * 2.0 + bonus_hp)
	var max_stamina := maxf(40.0, 70.0 + float(endurance) * 3.0 + bonus_sta)
	var max_arcane := maxf(30.0, 40.0 + float(magicka) * 4.0 + bonus_arc)
	var defense := float(endurance) * 0.5 + bonus_def
	var poise := float(endurance) * 1.0 + bonus_poise
	var phys_dmg_mult := 1.0 + float(strength - 10) * 0.04 + bonus_dmg_mult
	var arcane_dmg_mult := 1.0 + float(magicka - 10) * 0.05 + bonus_dmg_mult
	var stamina_regen_mult := 1.0 + bonus_sta_regen
	var stamina_cost_mult := 1.0
	var damage_taken_mult := maxf(0.40, 1.0 - defense * 0.012)
	var move_speed_mult := 1.0
	var acuity_gain_mult := 1.0 + bonus_acuity_gain

	# PEAK ACUITY (UNBROKEN): Every attack mini-staggers enemies & attacks cannot be canceled/interrupted!
	if acuity_active:
		poise += 60.0

	return {
		"max_hp": max_hp,
		"max_stamina": max_stamina,
		"max_arcane": max_arcane,
		"defense": defense,
		"poise": poise,
		"phys_dmg_mult": phys_dmg_mult,
		"arcane_dmg_mult": arcane_dmg_mult,
		"stamina_regen_mult": stamina_regen_mult,
		"stamina_cost_mult": stamina_cost_mult,
		"damage_taken_mult": damage_taken_mult,
		"move_speed_mult": move_speed_mult,
		"acuity_gain_mult": acuity_gain_mult,
		"equip_load": get_equip_load(),
		"max_equip_load": get_max_equip_load(),
		"total_weight": CombatImpactCalculator.get_player_total_weight(self),
		"acuity_active": acuity_active,
	}


func get_hud_quick_slot_state() -> Dictionary:
	var main_id := str(equipped.get("main_hand", ""))
	var main_def := get_item_def(main_id)
	var relic_id := str(equipped.get("off_hand", ""))
	var relic_def := get_item_def(relic_id)
	var cons_def := get_item_def(active_consumable_id)
	var spell := get_active_spell()
	return {
		"main_hand_id": main_id,
		"main_hand_name": str(main_def.get("short_name", "UNARMED")) if not main_def.is_empty() else "UNARMED",
		"main_hand_color": main_def.get("color", Color(0.76, 0.74, 0.68)) if not main_def.is_empty() else Color(0.76, 0.74, 0.68),
		"off_hand_id": relic_id,
		"off_hand_name": str(relic_def.get("short_name", "EMPTY")) if not relic_def.is_empty() else "NONE",
		"off_hand_color": relic_def.get("color", Color(0.46, 0.50, 0.52)) if not relic_def.is_empty() else Color(0.46, 0.50, 0.52),
		"consumable_id": active_consumable_id,
		"consumable_name": str(cons_def.get("short_name", "EMPTY")) if not cons_def.is_empty() else "NONE",
		"consumable_count": get_item_count(active_consumable_id),
		"consumable_color": cons_def.get("color", Color(0.86, 0.30, 0.28)) if not cons_def.is_empty() else Color(0.50, 0.50, 0.50),
		"spell_id": str(spell.get("id", "")),
		"spell_name": str(spell.get("short_name", "NONE")),
		"spell_cost": float(spell.get("arcane_cost", 20.0)),
		"spell_color": spell.get("color", Color(0.32, 0.88, 0.96)),
	}
