extends Node
class_name InventorySystem

signal inventory_changed
signal equipment_changed(slot: String, item_id: String)
signal currency_changed(withershards: int, coins: int, delta_shards: int, delta_coins: int)
signal stats_changed
signal quick_slots_changed
signal path_changed(path_id: String)

const SLOT_ORDER := ["head", "chest", "legs", "feet", "talisman", "main_hand"]
const SLOT_LABELS: Dictionary = {
	"head": "Headgear",
	"chest": "Chestpiece",
	"legs": "Legging",
	"feet": "Footwear",
	"talisman": "Talisman",
	"spell": "Spell",
	"main_hand": "Armament",
}

const INVENTORY_CATEGORIES := ["all", "weapon", "armory", "magic", "consumables", "materials", "key_items"]
const INVENTORY_CATEGORY_LABELS: Dictionary = {
	"all": "All",
	"weapon": "Weapon",
	"armory": "Armory",
	"magic": "Magic",
	"consumables": "Consumables",
	"materials": "Materials",
	"key_items": "Key Items",
}

const WEAPON_GRADE_RANK: Dictionary = {
	"unarmed": 0,
	"dagger": 1,
	"light_1h": 1,
	"magic_1h": 1,
	"medium": 2,
	"heavy": 3,
	"magic_2h": 3,
	"colossal": 4,
}

const MAX_WEAPON_UPGRADE: int = 10

# Master item catalog aligned with docs/Systems/Equipment & Inventory.md
# Rule: Every non-quest item has a Coin value; quest items strictly have value = 1.
const ITEM_DB: Dictionary = {
	# === 1H / DUAL-WIELD ARMAMENTS (hip sheath, 1H stance) ===
	"starter_stick": {
		"id": "starter_stick",
		"name": "Weathered Driftwood Stick",
		"short_name": "WOOD STICK",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Club / Stick",
		"weapon_grade": "light_1h",
		"grip_type": "1h",
		"sheath_mount": "hip",
		"weight": 1.4,
		"value": 8,
		"is_quest": false,
		"poise_dmg": 14.0,
		"riposte_mult": 0.95,
		"color": Color(0.66, 0.54, 0.40),
		"desc": "Salt-bleached coastal oak branch bound with frayed cord. Crude, but enough to fend off Wakeshore's wandering hounds and wraiths.",
		"stats": {"damage": 13.0, "poise": 2.0, "defense": 0.0},
	},
	"iron_dagger": {
		"id": "iron_dagger",
		"name": "Iron Dagger",
		"short_name": "DAGGER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Dagger",
		"weapon_grade": "dagger",
		"grip_type": "1h",
		"sheath_mount": "hip",
		"weight": 1.2,
		"value": 45,
		"is_quest": false,
		"poise_dmg": 12.0,
		"riposte_mult": 1.35,
		"color": Color(0.80, 0.84, 0.88),
		"desc": "Razor-fast 1H knife. Lethal on ripostes (+35% critical counter damage) with lightning recovery.",
		"stats": {"damage": 16.0, "poise": 2.0, "defense": 0.0},
	},
	"curved_falchion": {
		"id": "curved_falchion",
		"name": "Withered Falchion",
		"short_name": "FALCHION",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Falchion / Machete",
		"weapon_grade": "light_1h",
		"grip_type": "1h",
		"sheath_mount": "hip",
		"weight": 3.0,
		"value": 85,
		"is_quest": false,
		"poise_dmg": 19.0,
		"riposte_mult": 1.05,
		"color": Color(0.76, 0.72, 0.66),
		"desc": "Heavy-bellied 1H curved chopping blade. Fast relentless slashes with strong cleave damage.",
		"stats": {"damage": 22.0, "poise": 4.0, "defense": 1.0},
	},
	"duelist_saber": {
		"id": "duelist_saber",
		"name": "Cavalry Saber",
		"short_name": "SABER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Saber",
		"weapon_grade": "light_1h",
		"grip_type": "1h",
		"sheath_mount": "hip",
		"weight": 2.8,
		"value": 95,
		"is_quest": false,
		"poise_dmg": 17.0,
		"riposte_mult": 1.15,
		"color": Color(0.88, 0.84, 0.72),
		"desc": "Curved 1H duelist blade with brass knuckle-bow. Fluid sweeping combos and crisp recovery.",
		"stats": {"damage": 21.0, "poise": 4.0, "defense": 2.0},
	},
	"needle_rapier": {
		"id": "needle_rapier",
		"name": "Needle Rapier",
		"short_name": "RAPIER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Rapier",
		"weapon_grade": "light_1h",
		"grip_type": "1h",
		"sheath_mount": "hip",
		"weight": 2.4,
		"value": 100,
		"is_quest": false,
		"poise_dmg": 15.0,
		"riposte_mult": 1.28,
		"color": Color(0.86, 0.90, 0.96),
		"desc": "Slender 1H thrusting foil with swept cup hilt. Rapid lunging pierces and devastating ripostes (+28%).",
		"stats": {"damage": 19.0, "poise": 3.0, "defense": 1.0},
	},
	# === 2H MELEE ARMAMENTS (2H stance + Left-Arm IK; > medium back-sheathed, <= medium hip-sheathed) ===
	"rusted_broadsword": {
		"id": "rusted_broadsword",
		"name": "Rusted Broadsword",
		"short_name": "RUSTED SWORD",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Broadsword",
		"weapon_grade": "medium",
		"grip_type": "2h",
		"sheath_mount": "hip",
		"weight": 4.8,
		"value": 55,
		"is_quest": false,
		"poise_dmg": 22.0,
		"riposte_mult": 1.0,
		"color": Color(0.70, 0.56, 0.46),
		"desc": "Pitted, salt-rusted militia broadsword left behind when Wakeshore's settlement emptied. Heavy iron edge still bites deep.",
		"stats": {"damage": 21.0, "poise": 5.0, "defense": 1.5},
	},
	"ancient_steel_sword": {
		"id": "ancient_steel_sword",
		"name": "Ancient Steel Sword",
		"short_name": "ANCIENT STEEL",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Broadsword",
		"weapon_grade": "medium",
		"grip_type": "2h",
		"sheath_mount": "hip",
		"weight": 4.4,
		"value": 165,
		"is_quest": false,
		"poise_dmg": 29.0,
		"riposte_mult": 1.15,
		"color": Color(0.88, 0.94, 0.96),
		"desc": "Forged before the Crater struck Witherfeld. Hidden in Wakeshore's ruined bluff chapel — holds a keen, untarnished silver edge.",
		"stats": {"damage": 29.0, "poise": 9.0, "defense": 3.0},
	},
	"broadsword": {
		"id": "broadsword",
		"name": "Regular Broadsword",
		"short_name": "BROADSWORD",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Broadsword",
		"weapon_grade": "medium",
		"grip_type": "2h",
		"sheath_mount": "hip",
		"weight": 4.5,
		"value": 90,
		"is_quest": false,
		"poise_dmg": 24.0,
		"riposte_mult": 1.05,
		"color": Color(0.84, 0.86, 0.88),
		"desc": "Default balanced double-edged medium sword. Wielded two-handed with crisp swings and hip sheath.",
		"stats": {"damage": 24.0, "poise": 6.0, "defense": 2.0},
	},
	"knight_longsword": {
		"id": "knight_longsword",
		"name": "Knight's Longsword",
		"short_name": "LONGSWORD",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Longsword",
		"weapon_grade": "medium",
		"grip_type": "2h",
		"sheath_mount": "hip",
		"weight": 5.8,
		"value": 135,
		"is_quest": false,
		"poise_dmg": 28.0,
		"riposte_mult": 1.10,
		"color": Color(0.82, 0.86, 0.92),
		"desc": "Extended 2H cruciform blade offering longer reach and higher poise pressure while remaining agile.",
		"stats": {"damage": 28.0, "poise": 8.0, "defense": 3.0},
	},
	"ashen_katana": {
		"id": "ashen_katana",
		"name": "Ashen Katana",
		"short_name": "KATANA",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Katana",
		"weapon_grade": "medium",
		"grip_type": "2h",
		"sheath_mount": "hip",
		"weight": 4.2,
		"value": 150,
		"is_quest": false,
		"poise_dmg": 22.0,
		"riposte_mult": 1.18,
		"color": Color(0.90, 0.82, 0.82),
		"desc": "Razor-sharp 2H curved blade with wrapped tsuka. Fastest 2H slashes and heightened Acuity precision.",
		"stats": {"damage": 27.0, "poise": 5.0, "defense": 1.0, "acuity_gain_mult": 0.10},
	},
	"iron_mace": {
		"id": "iron_mace",
		"name": "Flanged War Mace",
		"short_name": "WAR MACE",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Mace",
		"weapon_grade": "heavy",
		"grip_type": "2h",
		"sheath_mount": "back",
		"weight": 11.5,
		"value": 155,
		"is_quest": false,
		"poise_dmg": 44.0,
		"riposte_mult": 1.10,
		"color": Color(0.74, 0.72, 0.68),
		"desc": "Heavy 2H flanged iron warhammer strapped to the back. Shatters enemy stance & poise rapidly.",
		"stats": {"damage": 33.0, "poise": 14.0, "defense": 3.0},
	},
	"greataxe": {
		"id": "greataxe",
		"name": "Bearded Greataxe",
		"short_name": "GREATAXE",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Axe",
		"weapon_grade": "heavy",
		"grip_type": "2h",
		"sheath_mount": "back",
		"weight": 13.0,
		"value": 170,
		"is_quest": false,
		"poise_dmg": 40.0,
		"riposte_mult": 1.12,
		"color": Color(0.76, 0.68, 0.62),
		"desc": "Twin-bearded 2H iron battleaxe strapped to the back. Brutal sweeping cleaves with heavy impact.",
		"stats": {"damage": 36.0, "poise": 15.0, "defense": 2.0},
	},
	"dragonslayer": {
		"id": "dragonslayer",
		"name": "Dragonslayer Greatsword",
		"short_name": "DRAGONSLAYER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Greatsword",
		"weapon_grade": "heavy",
		"grip_type": "2h",
		"sheath_mount": "back",
		"weight": 18.0,
		"value": 240,
		"is_quest": false,
		"poise_dmg": 46.0,
		"riposte_mult": 1.15,
		"color": Color(0.76, 0.84, 0.94),
		"desc": "Too thick, too heavy, and far too rough to be called a mere sword. Colossal 2H iron slab strapped across the back.",
		"stats": {"damage": 40.0, "poise": 18.0, "defense": 4.0},
	},
	# === MAGIC 1H & MAGIC 2H CATALYSTS ===
	"crater_wand": {
		"id": "crater_wand",
		"name": "Crater Wand",
		"short_name": "WAND",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Wand (Magic 1H)",
		"weapon_grade": "magic_1h",
		"grip_type": "1h_magic",
		"sheath_mount": "hip",
		"weight": 1.0,
		"value": 115,
		"is_quest": false,
		"poise_dmg": 10.0,
		"riposte_mult": 1.0,
		"color": Color(0.38, 0.90, 0.98),
		"desc": "Nimble 1H arcane focus carved from Crater stone. Boosts Spell Power (+18%) and casts slotted spells on R2.",
		"stats": {"damage": 14.0, "arcane_dmg_mult": 0.18, "max_arcane": 15.0},
	},
	"elder_staff": {
		"id": "elder_staff",
		"name": "Elder Scepter",
		"short_name": "SCEPTER",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Staff / Scepter (Magic 2H)",
		"weapon_grade": "magic_2h",
		"grip_type": "2h_magic",
		"sheath_mount": "back",
		"weight": 3.8,
		"value": 185,
		"is_quest": false,
		"poise_dmg": 22.0,
		"riposte_mult": 1.0,
		"color": Color(0.32, 0.96, 0.84),
		"desc": "Two-handed sovereign staff crowned by a live Withershard prism. Boosts Spell Power (+35%), -15% Arcane cost, casts spells on R2.",
		"stats": {"damage": 20.0, "arcane_dmg_mult": 0.35, "arcane_cost_mult": -0.15, "max_arcane": 30.0},
	},
	"shepherd_crook": {
		"id": "shepherd_crook",
		"name": "Old Shepherd's Crook",
		"short_name": "SHEPHERD CROOK",
		"slot": "main_hand",
		"category": "gear",
		"weapon_class": "Staff / Crook (Magic 2H)",
		"weapon_grade": "magic_2h",
		"grip_type": "2h_magic",
		"sheath_mount": "back",
		"weight": 3.4,
		"value": 165,
		"is_quest": false,
		"poise_dmg": 26.0,
		"riposte_mult": 1.05,
		"color": Color(0.56, 0.88, 0.66),
		"desc": "Bent ashwood crook carried for forty-five years by Wakeshore's lone shepherd. Left behind when he vanished into emerald mist (+25% Spell Power, +20 Max Arcane).",
		"stats": {"damage": 24.0, "arcane_dmg_mult": 0.25, "max_arcane": 20.0, "poise": 8.0},
	},
	# === ARMOR (head / chest / legs / feet) ===
	"spawn_cloth": {
		"id": "spawn_cloth",
		"name": "Frayed Linen Cloth",
		"short_name": "LINEN CLOTH",
		"slot": "legs",
		"category": "gear",
		"weight": 0.4,
		"value": 10,
		"shard_value": 6,
		"is_quest": false,
		"color": Color(0.86, 0.83, 0.77),
		"desc": "A single frayed sheet of bleached linen wrapped hastily around the waist when Eterna awoke in the dark.",
		"stats": {"defense": 1.0, "poise": 0.0},
	},
	"homespun_shirt": {
		"id": "homespun_shirt",
		"name": "Homespun Linen Shirt",
		"short_name": "LINEN SHIRT",
		"slot": "chest",
		"category": "gear",
		"weight": 1.1,
		"value": 24,
		"shard_value": 14,
		"is_quest": false,
		"color": Color(0.78, 0.74, 0.66),
		"desc": "Coarse plain-weave linen shirt given by Old Man Halvard against Wakeshore's salt wind.",
		"stats": {"defense": 3.0, "max_hp": 6.0, "poise": 2.0},
	},
	"homespun_trousers": {
		"id": "homespun_trousers",
		"name": "Homespun Woven Trousers",
		"short_name": "WOVEN PANTS",
		"slot": "legs",
		"category": "gear",
		"weight": 1.4,
		"value": 22,
		"shard_value": 13,
		"is_quest": false,
		"color": Color(0.46, 0.41, 0.35),
		"desc": "Rough woven earth-dyed trousers given by Old Man Halvard to replace a castaway's linen wrap.",
		"stats": {"defense": 3.0, "guard_stability": 3.0, "poise": 2.0},
	},
	"shepherd_hood": {
		"id": "shepherd_hood",
		"name": "Old Shepherd's Cowl",
		"short_name": "SHEPHERD COWL",
		"slot": "head",
		"category": "gear",
		"weight": 1.8,
		"value": 85,
		"shard_value": 50,
		"is_quest": false,
		"color": Color(0.46, 0.56, 0.48),
		"desc": "Faded moss-grey wool hood smelling of rain, hearthsmoke, and dry hay. Left neatly folded at Wakeshore's Great Bridge.",
		"stats": {"defense": 6.0, "max_arcane": 20.0},
	},
	"shepherd_cloak": {
		"id": "shepherd_cloak",
		"name": "Old Shepherd's Cloak",
		"short_name": "SHEPHERD CLOAK",
		"slot": "chest",
		"category": "gear",
		"weight": 5.2,
		"value": 120,
		"shard_value": 72,
		"is_quest": false,
		"color": Color(0.42, 0.48, 0.42),
		"desc": "Heavy storm-proof shepherd's mantle stitched against decades of Wither Storm gales.",
		"stats": {"defense": 11.0, "max_hp": 22.0, "poise": 12.0},
	},
	"shepherd_wraps": {
		"id": "shepherd_wraps",
		"name": "Old Shepherd's Legwraps",
		"short_name": "SHEPHERD WRAPS",
		"slot": "legs",
		"category": "gear",
		"weight": 3.2,
		"value": 82,
		"shard_value": 48,
		"is_quest": false,
		"color": Color(0.44, 0.40, 0.32),
		"desc": "Thick wool-bound mountain leggings stitched to withstand thorny coastal trails.",
		"stats": {"defense": 7.0, "guard_stability": 10.0, "poise": 8.0},
	},
	"shepherd_boots": {
		"id": "shepherd_boots",
		"name": "Old Shepherd's Boots",
		"short_name": "SHEPHERD BOOTS",
		"slot": "feet",
		"category": "gear",
		"weight": 2.4,
		"value": 75,
		"shard_value": 44,
		"is_quest": false,
		"color": Color(0.44, 0.36, 0.28),
		"desc": "Mud-worn leather boots braced for steep coastal cliffs and wet stone footpaths.",
		"stats": {"defense": 6.0, "guard_stability": 10.0, "poise": 8.0},
	},
	"weathered_hood": {
		"id": "weathered_hood",
		"name": "Weathered Pilgrim Hood",
		"short_name": "PILGRIM HOOD",
		"slot": "head",
		"category": "gear",
		"weight": 2.2,
		"value": 55,
		"shard_value": 32,
		"is_quest": false,
		"color": Color(0.56, 0.66, 0.64),
		"desc": "Rain-soaked cowl worn by wanderers who cross Hearthshore under stormlight.",
		"stats": {"defense": 4.0, "max_arcane": 15.0},
	},
	"greymore_helm": {
		"id": "greymore_helm",
		"name": "Greymore Iron Helm",
		"short_name": "IRON HELM",
		"slot": "head",
		"category": "gear",
		"weight": 3.8,
		"value": 95,
		"shard_value": 56,
		"is_quest": false,
		"color": Color(0.72, 0.74, 0.78),
		"desc": "Riveted iron sallet helm hammered in Greymore's frontier foundries. Shields against heavy overhead blows.",
		"stats": {"defense": 8.0, "max_hp": 10.0, "poise": 8.0},
	},
	"drifter_coat": {
		"id": "drifter_coat",
		"name": "Witherfeld Drifter Coat",
		"short_name": "DRIFTER COAT",
		"slot": "chest",
		"category": "gear",
		"weight": 6.5,
		"value": 80,
		"shard_value": 46,
		"is_quest": false,
		"color": Color(0.52, 0.56, 0.62),
		"desc": "Layered dark wool and riveted leather stitched for long marches beyond the Crater.",
		"stats": {"defense": 8.0, "max_hp": 15.0, "poise": 8.0},
	},
	"greymore_plate": {
		"id": "greymore_plate",
		"name": "Greymore Iron Cuirass",
		"short_name": "IRON CUIRASS",
		"slot": "chest",
		"category": "gear",
		"weight": 12.5,
		"value": 145,
		"shard_value": 88,
		"is_quest": false,
		"color": Color(0.76, 0.78, 0.84),
		"desc": "Riveted steel cuirass over dark chainmail forged by Greymore siege-smiths. High defense, mass, and poise.",
		"stats": {"defense": 14.0, "max_hp": 25.0, "poise": 18.0},
	},
	"drifter_trousers": {
		"id": "drifter_trousers",
		"name": "Witherfeld Drifter Trousers",
		"short_name": "DRIFTER LEGS",
		"slot": "legs",
		"category": "gear",
		"weight": 2.8,
		"value": 48,
		"shard_value": 26,
		"is_quest": false,
		"color": Color(0.42, 0.40, 0.36),
		"desc": "Rough charcoal-dyed wool trousers reinforced with stitched knee leather for ragged roads.",
		"stats": {"defense": 4.0, "guard_stability": 6.0, "poise": 5.0},
	},
	"iron_greaves": {
		"id": "iron_greaves",
		"name": "Ashen Iron Greaves",
		"short_name": "IRON GREAVES",
		"slot": "legs",
		"category": "gear",
		"weight": 5.4,
		"value": 75,
		"shard_value": 45,
		"is_quest": false,
		"color": Color(0.62, 0.64, 0.68),
		"desc": "Heavy greaves scarred by Greymore war-ash. Anchors footing and guard posture during heavy clashes.",
		"stats": {"defense": 7.0, "guard_stability": 15.0, "poise": 14.0},
	},
	"drifter_boots": {
		"id": "drifter_boots",
		"name": "Witherfeld Leather Boots",
		"short_name": "DRIFTER BOOTS",
		"slot": "feet",
		"category": "gear",
		"weight": 2.0,
		"value": 42,
		"shard_value": 24,
		"is_quest": false,
		"color": Color(0.38, 0.30, 0.23),
		"desc": "Salt-crusted leather traveling boots with hobnailed soles worn thin by miles of stone.",
		"stats": {"defense": 3.0, "guard_stability": 6.0, "poise": 4.0},
	},
	"greymore_sabatons": {
		"id": "greymore_sabatons",
		"name": "Greymore Iron Sabatons",
		"short_name": "IRON SABATONS",
		"slot": "feet",
		"category": "gear",
		"weight": 4.6,
		"value": 98,
		"shard_value": 58,
		"is_quest": false,
		"color": Color(0.68, 0.70, 0.74),
		"desc": "Articulated steel war-boots forged to keep footing unbroken amid siege shocks.",
		"stats": {"defense": 7.0, "guard_stability": 12.0, "poise": 12.0},
	},
	# === TALISMANS (inventory-only passive relics & charms, unified slot: "talisman") ===
	"iron_relic": {
		"id": "iron_relic",
		"name": "Iron Shrine Talisman",
		"short_name": "IRON TALISMAN",
		"slot": "talisman",
		"category": "gear",
		"weight": 1.4,
		"value": 95,
		"shard_value": 60,
		"is_quest": false,
		"color": Color(0.45, 0.88, 0.78),
		"desc": "Carved iron censer shard resonating with Soul Shrine flame. Fortifies guard stability and sharpens Acuity.",
		"stats": {"guard_stability": 18.0, "acuity_gain_mult": 0.14},
	},
	"wyrm_fang_talisman": {
		"id": "wyrm_fang_talisman",
		"name": "Wyrm Fang Talisman",
		"short_name": "WYRM FANG",
		"slot": "talisman",
		"category": "gear",
		"weight": 1.2,
		"value": 120,
		"shard_value": 78,
		"is_quest": false,
		"color": Color(0.96, 0.80, 0.42),
		"desc": "Warm dragon-bone splinter steeped in Drael's old Wyrmreach bloodline. Heightens Acuity buildup on clean exchanges.",
		"stats": {"acuity_gain_mult": 0.20, "damage_mult": 0.08},
	},
	"shrine_sigil": {
		"id": "shrine_sigil",
		"name": "Ancient Shrine Sigil",
		"short_name": "SHRINE SIGIL",
		"slot": "talisman",
		"category": "gear",
		"weight": 0.6,
		"value": 130,
		"shard_value": 85,
		"is_quest": false,
		"color": Color(0.92, 0.78, 0.36),
		"desc": "Tarnished seal recovered from a buried reliquary. Sharpens arcane flow and striking force.",
		"stats": {"damage_mult": 0.12, "max_arcane": 25.0, "max_hp": 10.0},
	},
	"ashen_band": {
		"id": "ashen_band",
		"name": "Ashen Vow Band",
		"short_name": "ASHEN BAND",
		"slot": "talisman",
		"category": "gear",
		"weight": 0.4,
		"value": 65,
		"shard_value": 42,
		"is_quest": false,
		"color": Color(0.84, 0.42, 0.38),
		"desc": "A brittle iron talisman-band trading vitality for lethal momentum and sharper Acuity buildup.",
		"stats": {"damage_mult": 0.10, "acuity_gain_mult": 0.16, "max_hp": -12.0},
	},
	# === WORLD INVENTORY: CONSUMABLES ===
	"crimson_vial": {
		"id": "crimson_vial",
		"name": "Crimson Vial",
		"short_name": "CRIMSON VIAL",
		"slot": "consumable",
		"category": "world",
		"max_stack": 10,
		"shrine_refill": 3,
		"value": 25,
		"is_quest": false,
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
		"value": 30,
		"is_quest": false,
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
		"value": 40,
		"is_quest": false,
		"color": Color(0.96, 0.86, 0.48),
		"desc": "Clear crystal splinter that steadies combat perception. Grants +12 Acuity immediately.",
		"effect": {"add_acuity": 12.0},
	},
	# === WORLD INVENTORY: MOB, BEAST, UNDEAD & NPC LOOT DROPS ===
	"hound_meat": {
		"id": "hound_meat",
		"name": "Hound Meat",
		"short_name": "HOUND MEAT",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 12,
		"is_quest": false,
		"color": Color(0.84, 0.30, 0.26),
		"desc": "Tough, sinewy beast flesh carved from a Wither Hound. Restores 16 HP when eaten, or sells for coin.",
		"effect": {"heal_hp": 16.0},
	},
	"wither_leather": {
		"id": "wither_leather",
		"name": "Withered Leather",
		"short_name": "LEATHER",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 16,
		"is_quest": false,
		"color": Color(0.62, 0.44, 0.28),
		"desc": "Scarred, weather-hardened hide stripped from a slain Wither Hound. Prized for bindings and trade.",
		"effect": {},
	},
	"wither_essence": {
		"id": "wither_essence",
		"name": "Wither Essence",
		"short_name": "WITHER ESS.",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 35,
		"is_quest": false,
		"color": Color(0.36, 0.96, 0.68),
		"desc": "Condensed emerald-black vapour left behind by slain anomalous creatures. Consume to imbue +35 Withershards.",
		"effect": {"add_withershards": 35},
	},
	"spectral_essence": {
		"id": "spectral_essence",
		"name": "Wraith Essence",
		"short_name": "WRAITH ESS.",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 48,
		"is_quest": false,
		"color": Color(0.46, 1.0, 0.80),
		"desc": "Cold emerald smoke left when a Wraith dissolves. Consume to imbue +55 Withershards and restore 20 Arcane.",
		"effect": {"add_withershards": 55, "restore_arcane": 20.0},
	},
	"tattered_shroud": {
		"id": "tattered_shroud",
		"name": "Tattered Shroud",
		"short_name": "SHROUD",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 20,
		"is_quest": false,
		"color": Color(0.46, 0.52, 0.52),
		"desc": "Threadbare burial cloth steeped in storm-mist from a slain Wraith.",
		"effect": {},
	},
	"bone_shard": {
		"id": "bone_shard",
		"name": "Weathered Bone Shard",
		"short_name": "BONE SHARD",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 10,
		"is_quest": false,
		"color": Color(0.86, 0.82, 0.72),
		"desc": "Brittle marrow-dry bone splinter recovered from a fallen skeleton.",
		"effect": {},
	},
	"rusted_iron_scrap": {
		"id": "rusted_iron_scrap",
		"name": "Rusted Iron Scrap",
		"short_name": "IRON SCRAP",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 14,
		"is_quest": false,
		"color": Color(0.64, 0.54, 0.48),
		"desc": "Pitted rivets and iron filings salvaged from fallen enemies and smithies.",
		"effect": {},
	},
	"arcane_dust": {
		"id": "arcane_dust",
		"name": "Arcane Ash",
		"short_name": "ARCANE ASH",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 24,
		"is_quest": false,
		"color": Color(0.56, 0.72, 0.98),
		"desc": "Faintly luminous Crater-dust gathered from an Arcane Acolyte's vestments.",
		"effect": {},
	},
	"knight_steel_plate": {
		"id": "knight_steel_plate",
		"name": "Tempered Plate Scrap",
		"short_name": "PLATE SCRAP",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 32,
		"is_quest": false,
		"color": Color(0.76, 0.80, 0.86),
		"desc": "Heavy riveted steel plating pried off a fallen Iron Shield Knight.",
		"effect": {},
	},
	"golem_stone_core": {
		"id": "golem_stone_core",
		"name": "Living Stone Fragment",
		"short_name": "STONE CORE",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 65,
		"is_quest": false,
		"color": Color(0.46, 0.78, 0.68),
		"desc": "Dense basalt veined with glowing Withershard filaments shattered from the Shard Golem.",
		"effect": {},
	},
	"colossus_essence": {
		"id": "colossus_essence",
		"name": "Colossus Essence",
		"short_name": "COLOSSUS ESS.",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 120,
		"is_quest": false,
		"color": Color(0.50, 1.0, 0.72),
		"desc": "A heavy, humming remnant of a fallen colossus. Consume to imbue +180 Withershards into your spirit.",
		"effect": {"add_withershards": 180},
	},
	"traveler_ration": {
		"id": "traveler_ration",
		"name": "Traveler's Ration",
		"short_name": "RATION",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 18,
		"is_quest": false,
		"color": Color(0.84, 0.68, 0.44),
		"desc": "Dried bread, salted fish, and waxed cheese wrapped in linen. Restores 22 HP.",
		"effect": {"heal_hp": 22.0},
	},
	"linen_cloth": {
		"id": "linen_cloth",
		"name": "Woven Linen Cloth",
		"short_name": "LINEN CLOTH",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 14,
		"is_quest": false,
		"color": Color(0.82, 0.78, 0.70),
		"desc": "Clean stitched tunic cloth salvaged from a fallen traveler.",
		"effect": {},
	},
	"silver_locket": {
		"id": "silver_locket",
		"name": "Tarnished Keepsake",
		"short_name": "KEEPSAKE",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 45,
		"is_quest": false,
		"color": Color(0.86, 0.88, 0.94),
		"desc": "A scratched pewter locket carried close to the chest. Fetches solid coin from merchants.",
		"effect": {},
	},
	"forged_ingot": {
		"id": "forged_ingot",
		"name": "Forged Iron Ingot",
		"short_name": "IRON INGOT",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 38,
		"is_quest": false,
		"color": Color(0.74, 0.78, 0.84),
		"desc": "Heavy bar of clean furnace-worked iron carried by a smith.",
		"effect": {},
	},
	"merchant_ledger_pouch": {
		"id": "merchant_ledger_pouch",
		"name": "Merchant's Coin Purse",
		"short_name": "COIN PURSE",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 65,
		"is_quest": false,
		"color": Color(0.98, 0.82, 0.34),
		"desc": "A stitched leather purse clinking with assorted mainland coins. Consume to pocket +65 Coins.",
		"effect": {"add_coins": 65},
	},
	"keeper_remnant": {
		"id": "keeper_remnant",
		"name": "Envoy's Withershard Remnant",
		"short_name": "ENVOY SHARD",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 90,
		"is_quest": false,
		"color": Color(0.46, 0.98, 0.74),
		"desc": "A resonant emerald shard left where The Island Keeper fell, humming with a forty-five-year vow. Consume to imbue +120 Withershards.",
		"effect": {"add_withershards": 120},
	},
	"tome_conjure_light": {
		"id": "tome_conjure_light",
		"name": "Book of Conjure Light",
		"short_name": "LIGHT TOME",
		"slot": "consumable",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.86, 0.98, 0.72),
		"desc": "A weathered pastoral prayer-book handed down by the Old Shepherd. Read it to learn Conjure Light — traditional magic distinct from Withershards.",
		"effect": {"learn_spell": "conjure_light"},
	},
	"tome_conjure_dog": {
		"id": "tome_conjure_dog",
		"name": "Book of Conjure Dog",
		"short_name": "KANGAL TOME",
		"slot": "consumable",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.62, 0.96, 0.76),
		"desc": "The Old Shepherd's farewell spellbook. Read it to learn Conjure Dog — summoning a loyal spectral Kangal companion to fight beside you.",
		"effect": {"learn_spell": "conjure_dog"},
	},
	"tome_wither_lantern": {
		"id": "tome_wither_lantern",
		"name": "Grimoire of the Wither Lantern",
		"short_name": "LANTERN TOME",
		"slot": "consumable",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.32, 0.96, 0.58),
		"desc": "Hidden beneath the Old Shepherd's floorboard. Teaches Wither Lantern — an eerie lantern aura inflicting continuous area decay DPS.",
		"effect": {"learn_spell": "wither_lantern"},
	},
	"tome_fireball": {
		"id": "tome_fireball",
		"name": "Scorched Fireball Tome",
		"short_name": "FIREBALL TOME",
		"slot": "consumable",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(1.0, 0.52, 0.22),
		"desc": "Charred spellbook abandoned inside Wakeshore's catacombs. Teaches Fireball.",
		"effect": {"learn_spell": "fireball"},
	},
	# === SCATTERED RPG WORLD CLUTTER / MUNDANE LOOT ===
	"weathered_skull": {
		"id": "weathered_skull",
		"name": "Weathered Skull",
		"short_name": "SKULL",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 8,
		"is_quest": false,
		"color": Color(0.86, 0.82, 0.74),
		"desc": "Bleached skull left behind in Wakeshore's collapsed ruins and catacombs.",
		"effect": {},
	},
	"dry_herb_bundle": {
		"id": "dry_herb_bundle",
		"name": "Dried Meadow Herbs",
		"short_name": "DRY HERBS",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 9,
		"is_quest": false,
		"color": Color(0.56, 0.72, 0.44),
		"desc": "Bitter wild coastal sage bundled by shepherds. Restores 12 HP.",
		"effect": {"heal_hp": 12.0},
	},
	"cracked_urn_shard": {
		"id": "cracked_urn_shard",
		"name": "Cracked Clay Urn",
		"short_name": "CLAY URN",
		"slot": "material",
		"category": "world",
		"max_stack": 99,
		"value": 6,
		"is_quest": false,
		"color": Color(0.68, 0.56, 0.46),
		"desc": "Ordinary household clayware left in a ruined cottage.",
		"effect": {},
	},
	"tarnished_coin_pouch": {
		"id": "tarnished_coin_pouch",
		"name": "Old Coin Pouch",
		"short_name": "OLD COINS",
		"slot": "consumable",
		"category": "world",
		"max_stack": 99,
		"value": 15,
		"is_quest": false,
		"color": Color(0.94, 0.80, 0.36),
		"desc": "A handful of tarnished island coins. Consume to pocket +18 Coins.",
		"effect": {"add_coins": 18},
	},
	"sanctum_key": {
		"id": "sanctum_key",
		"name": "Catacomb Sanctum Key",
		"short_name": "SANCTUM KEY",
		"slot": "key",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.92, 0.82, 0.44),
		"desc": "Heavy iron key forged by Wakeshore's desperate quarry diggers to lock the deepest experiment chamber. Quest item (Value: 1).",
		"effect": {},
	},
	"graveyard_key": {
		"id": "graveyard_key",
		"name": "Graveyard Gate Key",
		"short_name": "GRAVE KEY",
		"slot": "key",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.76, 0.82, 0.78),
		"desc": "Heavy rusted wrought-iron gate key recovered from Northwest Bay Hamlet (Village B). Unlocks the southern cemetery gate below the Southeast Quarry. Quest item (Value: 1).",
		"effect": {},
	},
	# === WORLD INVENTORY: QUEST / KEY ITEMS (STRICT VALUE = 1!) ===
	"shrine_bell": {
		"id": "shrine_bell",
		"name": "Weathered Shrine Key",
		"short_name": "SHRINE KEY",
		"slot": "key",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.60, 0.90, 0.74),
		"desc": "An old bronze ward kept by pilgrims of the unnamed wanderer. Quest relic (Value: 1).",
		"effect": {},
	},
	"glowing_withershard": {
		"id": "glowing_withershard",
		"name": "Glowing Withershard",
		"short_name": "WITHERSHARD",
		"slot": "key",
		"category": "world",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.42, 0.98, 0.72),
		"desc": "A pulsing emerald-green stone clutched in your hand when you awoke from the Wither Storm. Not mere magic — it whispers of past and future reality.",
		"effect": {},
	},
	"golem_heart": {
		"id": "golem_heart",
		"name": "Shard Golem Heart",
		"short_name": "GOLEM HEART",
		"category": "world",
		"slot": "quest",
		"max_stack": 1,
		"value": 1,
		"is_quest": true,
		"color": Color(0.44, 1.0, 0.72),
		"desc": "The luminous emerald Withershard core wrenched from the Shard Golem inside Wakeshore's mountain dungeon. Channels enough power to break the Mainland Bridge seal. Quest item (Value: 1).",
		"effect": {},
	},
}

# Distinct Arcane Spell Archetypes: Utility Light, Projectile, Area, Hitscan Cast, Conjure (Spawn), Buff (Self)
const SPELL_DB := [
	{
		"id": "conjure_light",
		"name": "Conjure Light",
		"short_name": "CONJ. LIGHT",
		"spell_type": "light",
		"type_tag": "UTIL",
		"arcane_cost": 14.0,
		"base_damage": 0.0,
		"poise_dmg": 0.0,
		"duration_sec": 60.0,
		"color": Color(0.86, 0.96, 0.72),
		"desc": "[Utility] Summons a hovering emerald-gold orb of light above your shoulder for 60s to illuminate pitch-dark catacombs.",
	},
	{
		"id": "conjure_dog",
		"name": "Conjure Dog",
		"short_name": "CONJ. DOG",
		"spell_type": "conjure_dog",
		"type_tag": "CONJ",
		"arcane_cost": 22.0,
		"base_damage": 22.0,
		"poise_dmg": 26.0,
		"duration_sec": 28.0,
		"color": Color(0.56, 0.96, 0.74),
		"desc": "[Conjure] Projects the Old Shepherd's spectral Kangal hound for 28s to rush hostile foes, bite for high stagger, and guard your flank.",
	},
	{
		"id": "wither_lantern",
		"name": "Wither Lantern",
		"short_name": "WITHER LANTERN",
		"spell_type": "lantern",
		"type_tag": "AREA",
		"arcane_cost": 26.0,
		"base_damage": 8.0,
		"poise_dmg": 3.0,
		"radius": 4.8,
		"duration_sec": 22.0,
		"color": Color(0.32, 0.96, 0.58),
		"desc": "[Decay Aura] Ignites a haunting spirit lantern for 22s that illuminates the dark and inflicts continuous decay DPS to all nearby foes.",
	},
	{
		"id": "fireball",
		"name": "Fireball",
		"short_name": "FIREBALL",
		"spell_type": "projectile",
		"type_tag": "PROJ",
		"arcane_cost": 22.0,
		"base_damage": 34.0,
		"poise_dmg": 20.0,
		"color": Color(1.0, 0.46, 0.16),
		"desc": "[Projectile] Hurls a blazing sphere of flame forged from forgotten catacomb lore.",
	},
	{
		"id": "wither_bolt",
		"name": "Wither Bolt",
		"short_name": "WITHER BOLT",
		"spell_type": "projectile",
		"type_tag": "PROJ",
		"arcane_cost": 20.0,
		"base_damage": 26.0,
		"poise_dmg": 14.0,
		"color": Color(0.32, 0.88, 0.96),
		"desc": "[Projectile] Fires a condensed bolt of Crater-born arcane resonance.",
	},
	{
		"id": "crater_nova",
		"name": "Crater Nova",
		"short_name": "CRATER NOVA",
		"spell_type": "area",
		"type_tag": "AREA",
		"arcane_cost": 30.0,
		"base_damage": 34.0,
		"poise_dmg": 34.0,
		"radius": 5.0,
		"color": Color(0.46, 0.98, 0.76),
		"desc": "[Area] Erupts a 5m shockwave ring of Withershard spikes around you, breaking nearby enemy stance.",
	},
	{
		"id": "soul_lance",
		"name": "Soul Lance",
		"short_name": "SOUL LANCE",
		"spell_type": "hitscan",
		"type_tag": "CAST",
		"arcane_cost": 24.0,
		"base_damage": 32.0,
		"poise_dmg": 20.0,
		"range": 22.0,
		"color": Color(0.76, 0.94, 1.0),
		"desc": "[Cast / Hitscan] Instant piercing lance of pale light along camera/lock-on line of sight.",
	},
	{
		"id": "conjure_wisp",
		"name": "Wither Wisp",
		"short_name": "CONJ. WISP",
		"spell_type": "conjure",
		"type_tag": "CONJ",
		"arcane_cost": 35.0,
		"base_damage": 15.0,
		"poise_dmg": 8.0,
		"duration_sec": 20.0,
		"color": Color(0.68, 0.56, 1.0),
		"desc": "[Conjure] Summons an autonomous arcane familiar for 20s that fires bolts at hostile foes.",
	},
	{
		"id": "aegis_of_ash",
		"name": "Aegis of Ash",
		"short_name": "AEGIS BUFF",
		"spell_type": "buff",
		"type_tag": "BUFF",
		"arcane_cost": 28.0,
		"base_damage": 0.0,
		"poise_dmg": 0.0,
		"duration_sec": 15.0,
		"color": Color(0.98, 0.84, 0.44),
		"desc": "[Self Buff] Wraps you in Crater light for 15s: +25% damage, -25% damage taken, +40 Poise & Guard Stability.",
	},
]

# Core RPG Stats (locked 4-stat structure in docs/Systems/Core Stats.md)
var vitality: int = 10
var endurance: int = 10
var strength: int = 10
var magicka: int = 10

# Active Roleplay/Combat Path (docs/Systems/Path System.md)
var active_path_id: String = "unbound"
var paths_unlocked: bool = true
var skills_unlocked: bool = true

# Dual Currency (starting sandbox coins/shards let player test Shrine leveling, Blacksmith & Shop immediately)
var withershards: int = 120
var coins: int = 200

# Weapon upgrade levels: weapon_id -> int (0..MAX_WEAPON_UPGRADE)
var weapon_upgrades: Dictionary = {}

# Equipped item IDs per slot ("" = empty)
var equipped: Dictionary = {
	"head": "",
	"chest": "",
	"legs": "",
	"feet": "",
	"talisman": "",
	"main_hand": "",
}

# Gear Inventory: owned unique gear IDs (in acquisition order)
var gear_items: Array[String] = []
# World Inventory: item_id -> count
var world_items: Dictionary = {}

# Active Quick-Belt consumable & Arcane spell indices
var active_consumable_id: String = "crimson_vial"
var active_spell_idx: int = 0
# Learned spell IDs (empty means no spells learned yet; sandbox defaults to all combat spells learned)
var learned_spells: Array[String] = []
var restrict_to_learned_spells: bool = false


func _ready() -> void:
	_init_starter_loadout()


func _init_starter_loadout() -> void:
	# Default sandbox loadout (SandboxGym / UI tests): Broadsword + full drifter armor + combat spells
	learned_spells = ["wither_bolt", "crater_nova", "soul_lance", "conjure_wisp", "aegis_of_ash", "conjure_light"]
	restrict_to_learned_spells = false
	paths_unlocked = true
	skills_unlocked = true
	active_spell_idx = 4 # Wither Bolt in sandbox tests

	add_gear("broadsword", true)
	add_gear("drifter_coat", true)
	add_gear("drifter_trousers", true)
	add_gear("drifter_boots", true)
	add_gear("weathered_hood", false)
	add_gear("ashen_band", false)
	add_gear("iron_relic", false)

	# Starter consumables (refilled on Soul Shrine rest), materials & 1 quest key (value = 1)
	add_world_item("crimson_vial", 3)
	add_world_item("arcane_draught", 2)
	add_world_item("lucid_shard", 1)
	add_world_item("wither_leather", 2)
	add_world_item("shrine_bell", 1)
	active_consumable_id = "crimson_vial"


func apply_wakeshore_cold_open_loadout() -> void:
	# Canon Wakeshore Chapter 1 opening: unarmed, bare battered torso, barefoot, wearing ONLY the pure 1-layer
	# Frayed Linen Cloth (spawn_cloth) as leggings. Zero spells, ZERO skills & ZERO Paths until leaving Wakeshore
	# (Old Man Halvard gifts shirt, trousers, boots, potions & Conjure Light in Area 3)!
	gear_items.clear()
	world_items.clear()
	weapon_upgrades.clear()
	for slot in SLOT_ORDER:
		equipped[slot] = ""
	withershards = 0
	coins = 0
	learned_spells.clear()
	restrict_to_learned_spells = true
	paths_unlocked = false
	skills_unlocked = false
	active_path_id = "unbound"
	active_spell_idx = 0

	add_gear("spawn_cloth", true)
	add_world_item("glowing_withershard", 1)
	active_consumable_id = ""
	equipment_changed.emit("head", "")
	equipment_changed.emit("chest", "")
	equipment_changed.emit("legs", "spawn_cloth")
	equipment_changed.emit("feet", "")
	equipment_changed.emit("main_hand", "")
	currency_changed.emit(withershards, coins, 0, 0)
	stats_changed.emit()
	inventory_changed.emit()
	quick_slots_changed.emit()


func learn_spell(spell_id: String, select_immediately: bool = true) -> bool:
	var found_idx := -1
	for i in range(SPELL_DB.size()):
		if str(SPELL_DB[i].get("id", "")) == spell_id:
			found_idx = i
			break
	if found_idx < 0:
		return false
	var already := learned_spells.has(spell_id)
	if not already:
		learned_spells.append(spell_id)
	if select_immediately:
		active_spell_idx = found_idx
	quick_slots_changed.emit()
	inventory_changed.emit()
	return not already


func has_spell(spell_id: String) -> bool:
	if not restrict_to_learned_spells:
		return true
	return learned_spells.has(spell_id)


func get_item_def(item_id: String) -> Dictionary:
	return ITEM_DB.get(item_id, {})


func get_item_display_name(item_id: String) -> String:
	var def := get_item_def(item_id)
	if def.is_empty():
		return item_id
	var base_name := str(def.get("name", item_id))
	var lvl := get_weapon_upgrade_level(item_id)
	return "%s +%d" % [base_name, lvl] if lvl > 0 else base_name


func get_item_value(item_id: String) -> int:
	var def := get_item_def(item_id)
	if def.is_empty():
		return 0
	if bool(def.get("is_quest", false)) or str(def.get("slot", "")) == "key":
		return 1
	var base_val := maxi(1, int(def.get("value", 20)))
	var lvl := get_weapon_upgrade_level(item_id)
	return base_val + lvl * 20


func get_item_shard_value(item_id: String) -> int:
	var def := get_item_def(item_id)
	if def.is_empty():
		return 0
	var effect: Dictionary = def.get("effect", {})
	if effect.has("add_withershards"):
		return maxi(1, int(effect["add_withershards"]))
	if bool(def.get("is_quest", false)) or str(def.get("slot", "")) == "key" or str(def.get("slot", "")) == "quest":
		if def.has("shard_value"):
			return maxi(1, int(def["shard_value"]))
		return 1
	if def.has("shard_value"):
		var lvl := get_weapon_upgrade_level(item_id)
		return maxi(1, int(def["shard_value"]) + lvl * 14)
	return maxi(1, int(roundf(float(get_item_value(item_id)) * 0.60)))


func get_spell_def(spell_id: String) -> Dictionary:
	for sp in SPELL_DB:
		if str(sp.get("id", "")) == spell_id:
			return sp
	return {}


func get_spell_coin_value(spell_id: String) -> int:
	var sp := get_spell_def(spell_id)
	if sp.is_empty():
		return 0
	return maxi(15, int(roundf(float(sp.get("arcane_cost", 20.0)) * 3.5)))


func get_spell_shard_value(spell_id: String) -> int:
	var sp := get_spell_def(spell_id)
	if sp.is_empty():
		return 0
	return maxi(10, int(roundf(float(sp.get("arcane_cost", 20.0)) * 2.5)))


func get_available_spells() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sp in SPELL_DB:
		var sid := str(sp.get("id", ""))
		if not restrict_to_learned_spells or learned_spells.has(sid):
			out.append(sp)
	return out


func select_spell_by_id(spell_id: String) -> Dictionary:
	for i in range(SPELL_DB.size()):
		if str(SPELL_DB[i].get("id", "")) == spell_id:
			if restrict_to_learned_spells and not learned_spells.has(spell_id):
				return {}
			active_spell_idx = i
			quick_slots_changed.emit()
			inventory_changed.emit()
			return SPELL_DB[i]
	return {}


func item_matches_category(item_id: String, cat: String) -> bool:
	var def := get_item_def(item_id)
	if def.is_empty():
		return false
	if cat == "all":
		return true
	var slot := str(def.get("slot", ""))
	var effect: Dictionary = def.get("effect", {})
	var is_tome := effect.has("learn_spell")
	match cat:
		"weapon":
			return slot == "main_hand"
		"armory":
			return slot == "head" or slot == "chest" or slot == "legs" or slot == "feet" or slot == "talisman"
		"magic":
			return is_weapon_magic_catalyst(item_id) or is_tome
		"consumables":
			return slot == "consumable" and not is_tome
		"materials":
			return slot == "material"
		"key_items":
			return is_quest_item(item_id) or slot == "key" or slot == "quest"
	return false


func is_quest_item(item_id: String) -> bool:
	var def := get_item_def(item_id)
	return bool(def.get("is_quest", false)) or str(def.get("slot", "")) == "key" or str(def.get("slot", "")) == "quest"


func get_buy_price(item_id: String, discount_pct: float = 0.0) -> int:
	var def := get_item_def(item_id)
	if def.is_empty():
		return 0
	var base := maxi(1, int(def.get("value", 25)))
	var mult := clampf(1.0 - discount_pct, 0.50, 1.0)
	return maxi(1, int(roundf(float(base) * mult)))


func get_sell_price(item_id: String) -> int:
	if is_quest_item(item_id):
		return 1
	return maxi(1, int(roundf(float(get_item_value(item_id)) * 0.55)))


func get_shop_catalog() -> Array[String]:
	return [
		"iron_dagger", "curved_falchion", "duelist_saber", "needle_rapier",
		"broadsword", "knight_longsword", "ashen_katana", "iron_mace", "greataxe", "dragonslayer",
		"crater_wand", "elder_staff",
		"crimson_vial", "arcane_draught", "lucid_shard",
		"greymore_helm", "greymore_plate", "iron_greaves", "greymore_sabatons",
		"drifter_trousers", "drifter_boots",
		"iron_relic", "wyrm_fang_talisman", "shrine_sigil", "ashen_band",
	]


func buy_item(item_id: String, discount_pct: float = 0.0) -> bool:
	var def := get_item_def(item_id)
	if def.is_empty():
		return false
	var cat := str(def.get("category", ""))
	if cat == "gear" and gear_items.has(item_id):
		return false # Already owned unique gear
	var price := get_buy_price(item_id, discount_pct)
	if coins < price:
		return false
	if cat == "world":
		var max_s := int(def.get("max_stack", 99))
		if get_item_count(item_id) >= max_s:
			return false
		add_coins(-price)
		add_world_item(item_id, 1)
		return true
	elif cat == "gear":
		add_coins(-price)
		add_gear(item_id, false)
		return true
	return false


func sell_item(item_id: String) -> bool:
	if is_quest_item(item_id):
		return false # Quest items have value 1 and stay protected from accidental soft-lock
	var def := get_item_def(item_id)
	if def.is_empty():
		return false
	var sell_val := get_sell_price(item_id)
	var cat := str(def.get("category", ""))
	if cat == "gear":
		if not gear_items.has(item_id):
			return false
		var slot := str(def.get("slot", ""))
		if str(equipped.get(slot, "")) == item_id:
			unequip_slot(slot)
		gear_items.erase(item_id)
		weapon_upgrades.erase(item_id)
		add_coins(sell_val)
		inventory_changed.emit()
		quick_slots_changed.emit()
		return true
	elif cat == "world":
		var cnt := get_item_count(item_id)
		if cnt <= 0:
			return false
		var next_cnt := cnt - 1
		if next_cnt <= 0 and int(def.get("shrine_refill", 0)) <= 0:
			world_items.erase(item_id)
			if active_consumable_id == item_id:
				var owned_c := get_owned_consumables()
				active_consumable_id = owned_c[0] if not owned_c.is_empty() else ""
		else:
			world_items[item_id] = next_cnt
		add_coins(sell_val)
		inventory_changed.emit()
		quick_slots_changed.emit()
		return true
	return false


# --- BLACKSMITH WEAPON UPGRADES (COINS) ---

func get_owned_weapons() -> Array[String]:
	var res: Array[String] = []
	for gid in gear_items:
		var def := get_item_def(gid)
		if str(def.get("slot", "")) == "main_hand":
			res.append(gid)
	return res


func get_weapon_upgrade_level(weapon_id: String) -> int:
	return int(weapon_upgrades.get(weapon_id, 0))


func get_weapon_upgrade_cost(weapon_id: String) -> int:
	var lvl := get_weapon_upgrade_level(weapon_id)
	if lvl >= MAX_WEAPON_UPGRADE:
		return -1
	return 35 + lvl * 35 + lvl * lvl * 10


func get_weapon_damage_mult(weapon_id: String) -> float:
	if weapon_id.is_empty():
		return 1.0
	return 1.0 + float(get_weapon_upgrade_level(weapon_id)) * 0.14


func upgrade_weapon(weapon_id: String) -> bool:
	if not gear_items.has(weapon_id):
		return false
	var def := get_item_def(weapon_id)
	if str(def.get("slot", "")) != "main_hand":
		return false
	var lvl := get_weapon_upgrade_level(weapon_id)
	if lvl >= MAX_WEAPON_UPGRADE:
		return false
	var cost := get_weapon_upgrade_cost(weapon_id)
	if coins < cost:
		return false
	add_coins(-cost)
	weapon_upgrades[weapon_id] = lvl + 1
	stats_changed.emit()
	inventory_changed.emit()
	quick_slots_changed.emit()
	return true


# --- SOUL SHRINE CORE STAT LEVELING (WITHERSHARDS) ---

func get_character_level() -> int:
	return maxi(1, (vitality + endurance + strength + magicka) - 39)


func get_level_up_cost() -> int:
	var lvl := get_character_level()
	return 40 + (lvl - 1) * 25


func level_up_stat(stat_name: String) -> bool:
	var cost := get_level_up_cost()
	if withershards < cost:
		return false
	match stat_name:
		"vitality":
			vitality += 1
		"endurance":
			endurance += 1
		"strength":
			strength += 1
		"magicka":
			magicka += 1
		_:
			return false
	add_withershards(-cost)
	stats_changed.emit()
	inventory_changed.emit()
	return true


# --- PATH SYSTEM ---

func set_active_path(path_id: String) -> bool:
	if not paths_unlocked and path_id != "unbound":
		return false
	if not PathSystem.PATH_DB.has(path_id):
		return false
	if active_path_id == path_id:
		return true
	active_path_id = path_id
	path_changed.emit(active_path_id)
	stats_changed.emit()
	inventory_changed.emit()
	return true


func get_path_mods() -> Dictionary:
	if not paths_unlocked:
		return PathSystem.get_path_mods("unbound")
	return PathSystem.get_path_mods(active_path_id)


# --- WEAPON GRADE / GRIP / SHEATH QUERIES ---

static func get_weapon_grade(weapon_id: String) -> String:
	if weapon_id.is_empty():
		return "unarmed"
	var def: Dictionary = ITEM_DB.get(weapon_id, {})
	return str(def.get("weapon_grade", "medium"))


static func get_weapon_grade_rank(weapon_id: String) -> int:
	return int(WEAPON_GRADE_RANK.get(get_weapon_grade(weapon_id), 0))


static func get_weapon_grip_type(weapon_id: String) -> String:
	if weapon_id.is_empty():
		return "unarmed"
	var def: Dictionary = ITEM_DB.get(weapon_id, {})
	return str(def.get("grip_type", "2h"))


static func is_weapon_two_handed(weapon_id: String) -> bool:
	var g := get_weapon_grip_type(weapon_id)
	return g == "2h" or g == "2h_magic"


static func is_weapon_one_handed(weapon_id: String) -> bool:
	if weapon_id.is_empty():
		return false
	var g := get_weapon_grip_type(weapon_id)
	return g == "1h" or g == "1h_magic"


static func is_weapon_magic_catalyst(weapon_id: String) -> bool:
	var g := get_weapon_grip_type(weapon_id)
	return g == "1h_magic" or g == "2h_magic"


static func is_dual_wield_paired(main_id: String, off_id: String) -> bool:
	if main_id.is_empty() or off_id.is_empty():
		return false
	if get_weapon_grip_type(main_id) != "1h" or get_weapon_grip_type(off_id) != "1h":
		return false
	var mdef: Dictionary = ITEM_DB.get(main_id, {})
	var odef: Dictionary = ITEM_DB.get(off_id, {})
	return str(mdef.get("weapon_class", "")) == str(odef.get("weapon_class", ""))


func is_dual_wielding() -> bool:
	var m := str(equipped.get("main_hand", ""))
	var o := str(equipped.get("off_hand", ""))
	return is_weapon_one_handed(m) and is_weapon_one_handed(o)


func is_powerstancing() -> bool:
	return is_dual_wield_paired(str(equipped.get("main_hand", "")), str(equipped.get("off_hand", "")))


func equip_offhand_weapon(item_id: String) -> bool:
	if not ITEM_DB.has(item_id) or not gear_items.has(item_id):
		return false
	if not is_weapon_one_handed(item_id):
		return false
	if str(equipped.get("off_hand", "")) == item_id:
		unequip_slot("off_hand")
		return false
	equipped["off_hand"] = item_id
	equipment_changed.emit("off_hand", item_id)
	stats_changed.emit()
	inventory_changed.emit()
	quick_slots_changed.emit()
	return true


static func is_weapon_back_sheathed(weapon_id: String) -> bool:
	if weapon_id.is_empty():
		return false
	var def: Dictionary = ITEM_DB.get(weapon_id, {})
	if def.has("sheath_mount"):
		return str(def["sheath_mount"]) == "back"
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
	var next_cnt := count - 1
	if next_cnt <= 0 and int(def.get("shrine_refill", 0)) <= 0:
		world_items.erase(item_id)
		if active_consumable_id == item_id:
			var owned_c := get_owned_consumables()
			active_consumable_id = owned_c[0] if not owned_c.is_empty() else ""
	else:
		world_items[item_id] = next_cnt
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


func cycle_talisman() -> String:
	var pool: Array[String] = [""]
	for gid in gear_items:
		var def := get_item_def(gid)
		if str(def.get("slot", "")) == "talisman":
			pool.append(gid)
	var cur := str(equipped.get("talisman", ""))
	if pool.size() <= 1:
		return cur
	var idx := pool.find(cur)
	var next_id := pool[(idx + 1) % pool.size()]
	if next_id.is_empty():
		unequip_slot("talisman")
	else:
		equip_gear(next_id)
	return next_id


func cycle_relic() -> String:
	return cycle_talisman()


func get_active_spell() -> Dictionary:
	if SPELL_DB.is_empty():
		return {}
	if restrict_to_learned_spells:
		if learned_spells.is_empty():
			return {}
		var cur_def: Dictionary = SPELL_DB[active_spell_idx % SPELL_DB.size()]
		if learned_spells.has(str(cur_def.get("id", ""))):
			return cur_def
		for i in range(SPELL_DB.size()):
			if learned_spells.has(str(SPELL_DB[i].get("id", ""))):
				active_spell_idx = i
				return SPELL_DB[i]
		return {}
	return SPELL_DB[active_spell_idx % SPELL_DB.size()]


func cycle_spell() -> Dictionary:
	if SPELL_DB.is_empty():
		return {}
	if restrict_to_learned_spells:
		if learned_spells.is_empty():
			return {}
		for step in range(1, SPELL_DB.size() + 1):
			var cand := (active_spell_idx + step) % SPELL_DB.size()
			if learned_spells.has(str(SPELL_DB[cand].get("id", ""))):
				active_spell_idx = cand
				break
		quick_slots_changed.emit()
		return get_active_spell()
	active_spell_idx = (active_spell_idx + 1) % SPELL_DB.size()
	quick_slots_changed.emit()
	return get_active_spell()


func select_spell(idx: int) -> Dictionary:
	if SPELL_DB.is_empty():
		return {}
	active_spell_idx = posmod(idx, SPELL_DB.size())
	quick_slots_changed.emit()
	return get_active_spell()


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


func get_effective_stats(acuity_active: bool = false, buff_active: bool = false) -> Dictionary:
	var bonus_hp := 0.0
	var bonus_arc := 0.0
	var bonus_def := 0.0
	var bonus_poise := 0.0
	var bonus_guard_stab := 0.0
	var bonus_dmg_mult := 0.0
	var bonus_arc_dmg_mult := 0.0
	var bonus_arc_cost_mult := 0.0
	var bonus_acuity_gain := 0.0

	for slot in SLOT_ORDER:
		var iid := str(equipped.get(slot, ""))
		if iid.is_empty():
			continue
		var stats: Dictionary = get_item_def(iid).get("stats", {})
		bonus_hp += float(stats.get("max_hp", 0.0))
		bonus_arc += float(stats.get("max_arcane", 0.0))
		bonus_def += float(stats.get("defense", 0.0))
		bonus_poise += float(stats.get("poise", 0.0))
		bonus_guard_stab += float(stats.get("guard_stability", 0.0))
		bonus_dmg_mult += float(stats.get("damage_mult", 0.0))
		bonus_arc_dmg_mult += float(stats.get("arcane_dmg_mult", 0.0))
		bonus_arc_cost_mult += float(stats.get("arcane_cost_mult", 0.0))
		bonus_acuity_gain += float(stats.get("acuity_gain_mult", 0.0))

	var pmods := get_path_mods()
	var main_id := str(equipped.get("main_hand", ""))
	var upg_mult := get_weapon_damage_mult(main_id)

	var max_hp := maxf(40.0, (80.0 + float(vitality) * 2.0 + bonus_hp) * float(pmods.get("max_hp_mult", 1.0)))
	var max_arcane := maxf(30.0, 40.0 + float(magicka) * 4.0 + bonus_arc)
	var defense := float(endurance) * 0.8 + bonus_def
	var poise := float(endurance) * 1.5 + bonus_poise
	var max_stamina := maxf(80.0, 80.0 + float(endurance) * 4.0 + bonus_guard_stab * 0.65)
	var max_guard_posture := max_stamina
	var stamina_regen_mult := 1.0
	var phys_dmg_mult := (1.0 + float(strength - 10) * 0.04 + bonus_dmg_mult + float(pmods.get("phys_dmg_mult", 0.0))) * upg_mult
	var arcane_dmg_mult := (1.0 + float(magicka - 10) * 0.05 + bonus_dmg_mult + bonus_arc_dmg_mult + float(pmods.get("arcane_dmg_mult", 0.0))) * (upg_mult if is_weapon_magic_catalyst(main_id) else 1.0)
	var arcane_cost_mult := maxf(0.45, float(pmods.get("arcane_cost_mult", 1.0)) + bonus_arc_cost_mult)
	var guard_cost_mult := float(pmods.get("guard_cost_mult", 1.0))
	var damage_taken_mult := maxf(0.35, 1.0 - defense * 0.012)
	var move_speed_mult := float(pmods.get("move_speed_mult", 1.0))
	var acuity_gain_mult := 1.0 + bonus_acuity_gain
	var poise_dmg_mult := float(pmods.get("poise_dmg_mult", 1.0))
	var riposte_mult := 2.60 + float(pmods.get("riposte_mult_bonus", 0.0))

	# Active Self Buff Spell (Aegis of Ash): +25% damage, -25% damage taken, +35% Stamina Regen & +40 Poise!
	if buff_active:
		phys_dmg_mult *= 1.25
		arcane_dmg_mult *= 1.25
		damage_taken_mult *= 0.75
		poise += 40.0
		stamina_regen_mult *= 1.35

	# PEAK ACUITY (UNBROKEN): Purely mini-staggers enemies on every hit & grants attack hyper-armor (NEVER opens Riposte!)
	if acuity_active:
		poise += 60.0

	return {
		"max_hp": max_hp,
		"max_stamina": max_stamina,
		"stamina_regen_mult": stamina_regen_mult,
		"max_arcane": max_arcane,
		"defense": defense,
		"poise": poise,
		"max_guard_posture": max_guard_posture,
		"phys_dmg_mult": phys_dmg_mult,
		"arcane_dmg_mult": arcane_dmg_mult,
		"arcane_cost_mult": arcane_cost_mult,
		"guard_cost_mult": guard_cost_mult,
		"damage_taken_mult": damage_taken_mult,
		"move_speed_mult": move_speed_mult,
		"acuity_gain_mult": acuity_gain_mult,
		"poise_dmg_mult": poise_dmg_mult,
		"riposte_mult": riposte_mult,
		"parry_enabled": bool(pmods.get("parry_enabled", true)),
		"parry_burst_replace": bool(pmods.get("parry_burst_replace", false)),
		"parry_window_bonus": int(pmods.get("parry_window_bonus", 0)),
		"spell_acuity_bonus": float(pmods.get("spell_acuity_bonus", 0.0)),
		"equip_load": get_equip_load(),
		"max_equip_load": get_max_equip_load(),
		"total_weight": CombatImpactCalculator.get_player_total_weight(self),
		"acuity_active": acuity_active,
		"buff_active": buff_active,
		"path_id": active_path_id,
	}


func get_hud_quick_slot_state() -> Dictionary:
	var main_id := str(equipped.get("main_hand", ""))
	var main_def := get_item_def(main_id)
	var upg := get_weapon_upgrade_level(main_id)
	var main_short := str(main_def.get("short_name", "UNARMED")) if not main_def.is_empty() else "UNARMED"
	if upg > 0:
		main_short = "%s +%d" % [main_short, upg]
	var tal_id := str(equipped.get("talisman", ""))
	var tal_def := get_item_def(tal_id)
	var tal_short := str(tal_def.get("short_name", "NONE")) if not tal_def.is_empty() else "NONE"
	var cons_def := get_item_def(active_consumable_id)
	var spell := get_active_spell()
	return {
		"main_hand_id": main_id,
		"main_hand_name": main_short,
		"main_hand_color": main_def.get("color", Color(0.76, 0.74, 0.68)) if not main_def.is_empty() else Color(0.76, 0.74, 0.68),
		"talisman_id": tal_id,
		"talisman_name": tal_short,
		"talisman_color": tal_def.get("color", Color(0.62, 0.58, 0.48)) if not tal_def.is_empty() else Color(0.46, 0.50, 0.52),
		"off_hand_id": tal_id,
		"off_hand_name": tal_short,
		"off_hand_is_weapon": false,
		"is_dual_wield": false,
		"is_paired_dual": false,
		"off_hand_color": tal_def.get("color", Color(0.46, 0.50, 0.52)) if not tal_def.is_empty() else Color(0.46, 0.50, 0.52),
		"consumable_id": active_consumable_id,
		"consumable_name": str(cons_def.get("short_name", "NONE")) if not cons_def.is_empty() else "NONE",
		"consumable_count": get_item_count(active_consumable_id),
		"consumable_color": cons_def.get("color", Color(0.86, 0.30, 0.28)) if not cons_def.is_empty() else Color(0.50, 0.50, 0.50),
		"spell_id": str(spell.get("id", "")),
		"spell_name": str(spell.get("short_name", "NONE")),
		"spell_type_tag": str(spell.get("type_tag", "ARC")),
		"spell_cost": float(spell.get("arcane_cost", 20.0)),
		"spell_color": spell.get("color", Color(0.32, 0.88, 0.96)),
	}
