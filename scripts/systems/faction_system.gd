extends Node
class_name FactionSystem

# Regional Faction Favor & Standing System (docs/Systems/Faction System.md)
# Core Rules:
#   - Zero negative rival penalties: helping one faction NEVER lowers favor with another.
#   - No main-story plot lockouts.
#   - Standing unlocks build-aligned utility & world perks (Hearthshore shop discount,
#     Wyrmreach spell power, Greymore defense/poise, Citadel vitality/acuity).

signal favor_changed(faction_id: String, new_favor: int, delta: int, tier_name: String)

const TIER_THRESHOLDS := [0, 20, 50, 85]
const TIER_NAMES := ["STRANGER", "KNOWN", "TRUSTED", "SWORN"]

const FACTION_ORDER := ["hearthshore", "wyrmreach", "greymore", "citadel_solvar"]

const FACTION_DB: Dictionary = {
	"hearthshore": {
		"id": "hearthshore",
		"name": "Hearthshore Compact",
		"subtitle": "Trade & Civilian Heartland",
		"color": Color(0.96, 0.82, 0.44),
		"desc": "Merchants, farmers, and wayfarers holding the coastal heartland together between Loops. High favor grants steeper merchant discounts.",
		"perk_summary": "Merchant Buy Discount: 0% / 10% / 20% / 30%",
	},
	"wyrmreach": {
		"id": "wyrmreach",
		"name": "Wyrmreach Arcanum",
		"subtitle": "Mountain Sorcerers & Dragon Lineage",
		"color": Color(0.38, 0.86, 0.98),
		"desc": "Northern mountain sorcerers preserving the dragon-born art of magic under Drael's lineage. High favor sharpens all Arcane spell damage.",
		"perk_summary": "Spell Power Bonus: +0% / +6% / +12% / +18%",
	},
	"greymore": {
		"id": "greymore",
		"name": "Greymore Vanguard",
		"subtitle": "Ironworks & Military Discipline",
		"color": Color(0.76, 0.78, 0.84),
		"desc": "Armored legionaries and siege-smiths forged in ash. High favor reinforces physical Defense and Combat Poise.",
		"perk_summary": "Defense & Poise: +0 / +3 DEF +6 Poise / +6 +12 / +10 +20",
	},
	"citadel_solvar": {
		"id": "citadel_solvar",
		"name": "Citadel of Solvar",
		"subtitle": "Lucian's Ascendant Order",
		"color": Color(0.94, 0.62, 0.46),
		"desc": "Zealots and knights sworn to the False Shepherd. High favor tempers Max HP and sharpens Acuity adaptation gain.",
		"perk_summary": "Vitality & Acuity: +0 / +10 HP +6% / +20 +12% / +35 +18%",
	},
}

var favor: Dictionary = {
	"hearthshore": 0,
	"wyrmreach": 0,
	"greymore": 0,
	"citadel_solvar": 0,
}


func get_faction_def(faction_id: String) -> Dictionary:
	return FACTION_DB.get(faction_id, {})


func get_favor(faction_id: String) -> int:
	return int(favor.get(faction_id, 0))


func get_tier_index(faction_id: String) -> int:
	var f := get_favor(faction_id)
	var idx := 0
	for i in range(TIER_THRESHOLDS.size()):
		if f >= int(TIER_THRESHOLDS[i]):
			idx = i
	return idx


func get_tier_name(faction_id: String) -> String:
	return str(TIER_NAMES[get_tier_index(faction_id)])


func get_next_tier_threshold(faction_id: String) -> int:
	var idx := get_tier_index(faction_id)
	if idx >= TIER_THRESHOLDS.size() - 1:
		return int(TIER_THRESHOLDS[TIER_THRESHOLDS.size() - 1])
	return int(TIER_THRESHOLDS[idx + 1])


func add_favor(faction_id: String, amount: int) -> int:
	# Strictly additive — zero negative rival penalties per docs/Systems/Faction System.md!
	if amount <= 0 or not FACTION_DB.has(faction_id):
		return get_favor(faction_id)
	var updated := get_favor(faction_id) + amount
	favor[faction_id] = updated
	favor_changed.emit(faction_id, updated, amount, get_tier_name(faction_id))
	return updated


func get_shop_discount_pct() -> float:
	match get_tier_index("hearthshore"):
		1:
			return 0.10
		2:
			return 0.20
		3:
			return 0.30
		_:
			return 0.0


func get_stat_bonuses() -> Dictionary:
	var wr := get_tier_index("wyrmreach")
	var gm := get_tier_index("greymore")
	var cs := get_tier_index("citadel_solvar")

	var arc_bonus := 0.06 * float(wr)
	var def_table := [0.0, 3.0, 6.0, 10.0]
	var poise_table := [0.0, 6.0, 12.0, 20.0]
	var hp_table := [0.0, 10.0, 20.0, 35.0]
	var acuity_bonus := 0.06 * float(cs)

	return {
		"arcane_dmg_mult_bonus": arc_bonus,
		"defense_bonus": float(def_table[gm]),
		"poise_bonus": float(poise_table[gm]),
		"max_hp_bonus": float(hp_table[cs]),
		"acuity_gain_mult_bonus": acuity_bonus,
		"shop_discount_pct": get_shop_discount_pct(),
	}


func get_active_perk_description(faction_id: String) -> String:
	var t := get_tier_index(faction_id)
	match faction_id:
		"hearthshore":
			var pct := int(roundf(get_shop_discount_pct() * 100.0))
			return "Active Perk: %d%% Merchant Buy Discount" % pct if pct > 0 else "Active Perk: None (reach 20 Favor for 10% Discount)"
		"wyrmreach":
			var pct := t * 6
			return "Active Perk: +%d%% Arcane Spell Power" % pct if pct > 0 else "Active Perk: None (reach 20 Favor for +6% Spell Power)"
		"greymore":
			var dt := [0, 3, 6, 10]
			var pt := [0, 6, 12, 20]
			return "Active Perk: +%d Defense, +%d Poise" % [dt[t], pt[t]] if t > 0 else "Active Perk: None (reach 20 Favor for +3 DEF / +6 Poise)"
		"citadel_solvar":
			var ht := [0, 10, 20, 35]
			var at := t * 6
			return "Active Perk: +%d Max HP, +%d%% Acuity Gain" % [ht[t], at] if t > 0 else "Active Perk: None (reach 20 Favor for +10 HP / +6% Acuity)"
		_:
			return ""
