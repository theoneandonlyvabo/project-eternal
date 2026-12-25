extends RefCounted
class_name PathSystem

# Path System (docs/Systems/Path System.md):
# Roleplay identity tied directly to build-altering combat rules.
# Paths can be sworn/switched at any Soul Shrine without locking out main-story progression.

const PATH_ORDER := ["unbound", "shattered_edge", "iron_sentinel", "crater_conduit"]

const PATH_DB: Dictionary = {
	"unbound": {
		"id": "unbound",
		"name": "Path of the Unbound",
		"short_name": "UNBOUND",
		"faction_tie": "Hearthshore / Free Wanderer",
		"color": Color(0.84, 0.86, 0.78),
		"summary": "Balanced neutral combat rules. Full access to real-time Parry, Riposte, Arcane, and Acuity.",
		"rule_note": "Standard Parry (8f) · Standard Riposte (2.6x) · No stat penalties.",
		"mods": {
			"parry_enabled": true,
			"parry_burst_replace": false,
			"parry_window_bonus": 0,
			"phys_dmg_mult": 0.0,
			"arcane_dmg_mult": 0.0,
			"arcane_cost_mult": 1.0,
			"poise_dmg_mult": 1.0,
			"riposte_mult_bonus": 0.0,
			"guard_cost_mult": 1.0,
			"max_hp_mult": 1.0,
			"move_speed_mult": 1.0,
			"spell_acuity_bonus": 0.0,
		},
	},
	"shattered_edge": {
		"id": "shattered_edge",
		"name": "Path of the Shattered Edge",
		"short_name": "SHATTERED",
		"faction_tie": "Greymore Vanguard",
		"color": Color(0.96, 0.44, 0.28),
		"summary": "Abandons defensive parrying for relentless aggression. Trades L2 Parry for an explosive Shatter Burst.",
		"rule_note": "NO PARRY (L2 = Shatter Burst AoE) · +30% Physical Damage · +35% Stance Break.",
		"mods": {
			"parry_enabled": false,
			"parry_burst_replace": true,
			"parry_window_bonus": 0,
			"phys_dmg_mult": 0.30,
			"arcane_dmg_mult": 0.0,
			"arcane_cost_mult": 1.0,
			"poise_dmg_mult": 1.35,
			"riposte_mult_bonus": 0.0,
			"guard_cost_mult": 1.15,
			"max_hp_mult": 1.0,
			"move_speed_mult": 1.04,
			"spell_acuity_bonus": 0.0,
		},
	},
	"iron_sentinel": {
		"id": "iron_sentinel",
		"name": "Path of the Iron Sentinel",
		"short_name": "SENTINEL",
		"faction_tie": "Citadel of Solvar",
		"color": Color(0.92, 0.78, 0.42),
		"summary": "Unshakable counter-fighter. Forgiving parries, firmer guard stability, and devastating ripostes.",
		"rule_note": "Wider Parry (+3f) · +40% Riposte Crit · -25% Guard Posture Loss · -8% Move Speed.",
		"mods": {
			"parry_enabled": true,
			"parry_burst_replace": false,
			"parry_window_bonus": 3,
			"phys_dmg_mult": 0.0,
			"arcane_dmg_mult": 0.0,
			"arcane_cost_mult": 1.0,
			"poise_dmg_mult": 1.15,
			"riposte_mult_bonus": 0.40,
			"guard_cost_mult": 0.75,
			"max_hp_mult": 1.08,
			"move_speed_mult": 0.92,
			"spell_acuity_bonus": 0.0,
		},
	},
	"crater_conduit": {
		"id": "crater_conduit",
		"name": "Path of the Crater Conduit",
		"short_name": "CONDUIT",
		"faction_tie": "Dreadcoast Arcanists",
		"color": Color(0.34, 0.88, 0.98),
		"summary": "Channels raw Crater resonance through wands and staves. Cheaper, deadlier spells at the cost of fragility.",
		"rule_note": "-25% Spell Arcane Cost · +28% Spell Power · +3 Spell Acuity · -15% Max HP.",
		"mods": {
			"parry_enabled": true,
			"parry_burst_replace": false,
			"parry_window_bonus": 0,
			"phys_dmg_mult": -0.08,
			"arcane_dmg_mult": 0.28,
			"arcane_cost_mult": 0.75,
			"poise_dmg_mult": 1.0,
			"riposte_mult_bonus": 0.0,
			"guard_cost_mult": 1.10,
			"max_hp_mult": 0.85,
			"move_speed_mult": 1.0,
			"spell_acuity_bonus": 3.0,
		},
	},
}


static func get_path_def(path_id: String) -> Dictionary:
	return PATH_DB.get(path_id, PATH_DB["unbound"])


static func get_path_mods(path_id: String) -> Dictionary:
	var def: Dictionary = get_path_def(path_id)
	return def.get("mods", PATH_DB["unbound"]["mods"])
