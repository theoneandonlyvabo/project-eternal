extends RefCounted
class_name CombatImpactCalculator

# Deterministic melee impact calculator (30 TPS):
#   1. Hit-stop freeze duration (strictly 1..5 frames @ 30 TPS) scaled by weapon weight & strike heaviness.
#   2. Mass/weight pushback rule:
#        total_attacker_weight = player_base_weight + equipped armor + equipped weapon + relic + accessory
#        if total_attacker_weight > total_defender_weight -> light grounded pushback ("push back tipis")
#        if total_attacker_weight <= total_defender_weight -> zero pushback (defender stands firm)

const PLAYER_BASE_BODY_WEIGHT_KG: float = 65.0
const MIN_HIT_STOP_FRAMES: int = 1
const MAX_HIT_STOP_FRAMES: int = 5


static func get_player_total_weight(inventory: InventorySystem, base_body_weight: float = PLAYER_BASE_BODY_WEIGHT_KG) -> float:
	var gear_load: float = inventory.get_equip_load() if inventory != null else 0.0
	return base_body_weight + gear_load


static func get_weapon_weight(inventory: InventorySystem, weapon_id: String) -> float:
	if weapon_id.is_empty():
		return 0.0
	if inventory != null:
		var def := inventory.get_item_def(weapon_id)
		if def.has("weight"):
			return float(def["weight"])
	match weapon_id:
		"broadsword":
			return 4.5
		"dragonslayer":
			return 18.0
		_:
			return 0.0


static func get_weapon_damage_type(weapon_id: String) -> String:
	match weapon_id:
		"", "unarmed", "starter_stick", "iron_mace", "shepherd_crook":
			return "blunt"
		"iron_dagger", "needle_rapier":
			return "pierce"
		"crater_wand", "elder_staff", "arcane":
			return "arcane"
		"true":
			return "true"
		_:
			return "slash"


static func get_weapon_swing_speed_mult(weapon_weight: float) -> float:
	# Heavier weapons swing deliberately slower for palpable Soulslike weight (0kg -> 1.00x, 4.5kg -> 0.91x, 18kg -> 0.68x)
	return clampf(1.0 - weapon_weight * 0.018, 0.60, 1.0)


static func get_weapon_hit_stop_frames(weapon_id: String, is_heavy_or_jump: bool, acuity_active: bool = false, is_killing_blow: bool = false) -> int:
	var frames: int = 1
	match weapon_id:
		"dragonslayer", "greataxe", "iron_mace":
			frames = 4 if is_heavy_or_jump else 3
		"broadsword", "knight_longsword", "ashen_katana", "elder_staff":
			frames = 3 if is_heavy_or_jump else 2
		"curved_falchion", "duelist_saber", "needle_rapier":
			frames = 2 if is_heavy_or_jump else 2
		"iron_dagger", "crater_wand", "arcane":
			frames = 2 if is_heavy_or_jump else 1
		_:
			frames = 2 if is_heavy_or_jump else 1
	if acuity_active or is_killing_blow:
		frames += 1
	return clampi(frames, MIN_HIT_STOP_FRAMES, MAX_HIT_STOP_FRAMES)


static func compute_hit_impact(
	attacker_total_weight: float,
	defender_total_weight: float,
	strike_dir: Vector3,
	weapon_id: String,
	is_heavy_or_jump: bool = false,
	acuity_active: bool = false,
	is_killing_blow: bool = false,
	poise_damage: float = 18.0,
	is_riposte: bool = false
) -> Dictionary:
	var hit_stop := 5 if is_riposte else get_weapon_hit_stop_frames(weapon_id, is_heavy_or_jump, acuity_active, is_killing_blow)
	var delta_w := attacker_total_weight - defender_total_weight
	# Outmassed enemies always knock back; heavy/riposte/acuity strikes also shove non-boss heavy enemies (<200 kg)
	var pushes_back := (delta_w > 0.0) or ((is_heavy_or_jump or is_riposte or acuity_active) and defender_total_weight < 200.0)

	var push_vel := Vector3.ZERO
	var push_ticks := 0
	if pushes_back:
		var flat_dir := Vector3(strike_dir.x, 0.0, strike_dir.z)
		if flat_dir.length_squared() < 0.0001:
			flat_dir = Vector3.FORWARD
		else:
			flat_dir = flat_dir.normalized()

		# Clear, punchy grounded knockback slide (~0.50m..1.25m over 8..10 damped 30 TPS ticks)
		var mass_ratio := clampf(maxf(0.0, delta_w) / maxf(12.0, defender_total_weight), 0.0, 0.85)
		var speed := lerpf(3.4, 6.2, clampf(mass_ratio * 1.45, 0.0, 1.0))
		if is_heavy_or_jump or is_riposte:
			speed *= 1.28
		if acuity_active:
			speed *= 1.12
		if is_killing_blow:
			speed *= 1.15
		push_vel = flat_dir * minf(speed, 7.6)
		push_ticks = 9 if (is_heavy_or_jump or is_riposte) else 8

	return {
		"hit_stop_frames": hit_stop,
		"pushes_back": pushes_back,
		"pushback_velocity": push_vel,
		"pushback_ticks": push_ticks,
		"mini_stagger": acuity_active,
		"poise_damage": poise_damage,
		"is_riposte": is_riposte,
		"damage_type": "true" if is_riposte else get_weapon_damage_type(weapon_id),
		"attacker_weight": attacker_total_weight,
		"defender_weight": defender_total_weight,
		"weight_delta": delta_w,
	}
