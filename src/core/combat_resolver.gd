class_name CombatResolver
extends RefCounted

# Resolve uma rolagem clássica do War: até 3 dados de ataque vs até 3 dados de defesa.
# Empate favorece a defesa.
static func resolve_roll(attacker_troops: int, defender_troops: int, requested_attack_dice: int, rng: RandomNumberGenerator) -> Dictionary:
	var max_atk := clampi(attacker_troops - 1, 0, 3)
	var atk_dice_count := clampi(requested_attack_dice, 1, max_atk) if max_atk > 0 else 0
	var def_dice_count := clampi(defender_troops, 0, 3)

	if atk_dice_count <= 0 or def_dice_count <= 0:
		return {
			"valid": false,
			"attack_dice": [],
			"defense_dice": [],
			"comparisons": [],
			"attacker_losses": 0,
			"defender_losses": 0,
			"conquered": false,
		}

	var attack_dice: Array[int] = []
	for _i in range(atk_dice_count):
		attack_dice.append(rng.randi_range(1, 6))
	attack_dice.sort()
	attack_dice.reverse()

	var defense_dice: Array[int] = []
	for _i in range(def_dice_count):
		defense_dice.append(rng.randi_range(1, 6))
	defense_dice.sort()
	defense_dice.reverse()

	var pairs := mini(attack_dice.size(), defense_dice.size())
	var atk_losses := 0
	var def_losses := 0
	var comparisons: Array[Dictionary] = []

	for i in range(pairs):
		var a := attack_dice[i]
		var d := defense_dice[i]
		var attacker_won := a > d  # empate favorece a defesa
		if attacker_won:
			def_losses += 1
		else:
			atk_losses += 1
		comparisons.append({
			"attack": a,
			"defense": d,
			"attacker_won": attacker_won,
		})

	var conquered := (defender_troops - def_losses) <= 0
	return {
		"valid": true,
		"attack_dice": attack_dice,
		"defense_dice": defense_dice,
		"comparisons": comparisons,
		"attacker_losses": atk_losses,
		"defender_losses": def_losses,
		"conquered": conquered,
	}

# Estima probabilidade aproximada de conquistar um território em ataques sucessivos (War 3v3).
# No War 3v3 a defesa tem ligeira vantagem por ter até 3 dados e vencer empates.
static func estimate_conquest_chance(attacker_troops: int, defender_troops: int) -> float:
	var usable_atk := attacker_troops - 1
	if usable_atk <= 0:
		return 0.0
	if defender_troops <= 0:
		return 1.0
	# Razão ajustada: em 3v3 War, o atacante perde ~1.54 tropas para cada ~1.46 do defensor (~1.06x).
	var effective_ratio := float(usable_atk) / maxf(1.0, float(defender_troops) * 1.12)
	# Curva logística suave centrada em ratio = 1.0
	var x := (effective_ratio - 1.0) * 3.2
	return clampf(1.0 / (1.0 + exp(-x)), 0.02, 0.99)
