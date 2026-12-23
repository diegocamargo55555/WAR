class_name AIStrategy
extends RefCounted

# Decide se deve trocar cartas agora; retorna índices [i, j, k] ou []
static func choose_card_trade(engine: RulesEngine, player_id: int) -> Array:
	if not engine.can_trade_cards(player_id):
		return []
	var state := engine.state
	var p := state.get_player(player_id)
	var hand: Array = p["cards"]
	var owned_map := {}
	for tid in state.get_player_territories(player_id):
		owned_map[tid] = true

	var best := CardSystem.pick_best_set(hand, owned_map)
	if best.is_empty():
		return []

	if engine.must_trade_cards(player_id):
		return best

	var diff := int(p["difficulty"])
	if diff == WarTypes.AIDifficulty.EASY:
		return [] # Fácil só troca quando obrigado (5 cartas)

	# Verifica se algum card dá bônus +2 em território próprio
	var has_bonus := false
	for idx in best:
		var tid := str(hand[idx].get("territory_id", ""))
		if tid != "" and owned_map.has(tid):
			has_bonus = true
			break

	if diff == WarTypes.AIDifficulty.MEDIUM:
		if hand.size() >= 4 or has_bonus or state.completed_trades >= 2:
			return best
		return []

	# HARD: troca quando há bônus +2, valor >= 8, 4+ cartas, ou em desvantagem numérica
	var trade_val := CardSystem.get_trade_value(state.completed_trades)
	if has_bonus or hand.size() >= 4 or trade_val >= 8:
		return best
	return []

# Retorna {territory_id, amount} ou {}
static func choose_reinforcement(engine: RulesEngine, player_id: int) -> Dictionary:
	var state := engine.state
	if state.get_total_reinforcements_left() <= 0:
		return {}

	var p := state.get_player(player_id)
	var diff := int(p["difficulty"])

	# 1. Primeiro aloca bônus obrigatórios de continente
	for cid in state.reinforcements_continent.keys():
		var amount := int(state.reinforcements_continent[cid])
		if amount <= 0:
			continue
		var cdata := MapData.get_continent(str(cid))
		var candidates: Array[String] = []
		for raw_tid in cdata["territories"]:
			var tid := str(raw_tid)
			if state.get_owner(tid) == player_id:
				candidates.append(tid)
		if not candidates.is_empty():
			var chosen := _pick_best_reinforce_target(engine, player_id, candidates, diff)
			return {"territory_id": chosen, "amount": amount}

	# 2. Depois aloca reforços livres
	var free_left := state.reinforcements_free
	if free_left <= 0:
		return {}

	var owned := state.get_player_territories(player_id)
	if owned.is_empty():
		return {}

	var chosen_tid := _pick_best_reinforce_target(engine, player_id, owned, diff)
	# Coloca em lotes para não demorar demais, mas permitindo distribuir entre pontos estratégicos
	var batch := free_left
	if diff == WarTypes.AIDifficulty.EASY:
		batch = mini(free_left, engine.rng.randi_range(1, maxi(1, free_left)))
	elif diff == WarTypes.AIDifficulty.MEDIUM and free_left > 3:
		batch = maxi(2, free_left / 2)
	elif diff == WarTypes.AIDifficulty.HARD:
		# Se objetivo for 18x2 e território tem 1 tropa, coloca apenas 1 nele
		var obj: Dictionary = p.get("objective", {})
		if str(obj.get("type", "")) == "territory_count" and int(obj.get("min_troops", 1)) == 2 and state.get_troops(chosen_tid) == 1:
			batch = 1
		elif free_left > 4:
			batch = maxi(2, int(ceil(float(free_left) * 0.65)))
	return {"territory_id": chosen_tid, "amount": batch}

static func _pick_best_reinforce_target(engine: RulesEngine, player_id: int, candidates: Array[String], diff: int) -> String:
	var state := engine.state
	var frontline: Array[String] = []
	for tid in candidates:
		if _has_enemy_neighbor(state, player_id, tid):
			frontline.append(tid)

	var pool := frontline if not frontline.is_empty() else candidates
	if diff == WarTypes.AIDifficulty.EASY:
		return pool[engine.rng.randi_range(0, pool.size() - 1)]

	var p := state.get_player(player_id)
	var obj: Dictionary = p.get("objective", {})
	var target_conts := _get_priority_continents(state, player_id, diff)
	var leader_id := _get_leading_opponent(state, player_id)

	var best_tid := pool[0]
	var best_score := -99999.0

	for tid in pool:
		var score := 0.0
		var my_troops := state.get_troops(tid)
		var cid := str(MapData.get_territory(tid)["continent"])
		var max_enemy := 0
		var min_enemy := 999
		var enemy_count := 0
		var borders_target_cont := false
		var borders_leader_cont := false
		var borders_obj_color := false

		for nid in MapData.get_neighbors(tid):
			var n_owner := state.get_owner(nid)
			if n_owner != player_id:
				enemy_count += 1
				var nt := state.get_troops(nid)
				max_enemy = maxi(max_enemy, nt)
				min_enemy = mini(min_enemy, nt)
				var n_cid := str(MapData.get_territory(nid)["continent"])
				if n_cid in target_conts:
					borders_target_cont = true
				if diff == WarTypes.AIDifficulty.HARD:
					if n_owner == leader_id and n_cid in state.get_player_continents(leader_id):
						borders_leader_cont = true
					if str(obj.get("type", "")) == "destroy_color":
						var np := state.get_player(n_owner)
						if str(np.get("color", "")) == str(obj.get("target_color", "")):
							borders_obj_color = true

		# Fronteira ativa
		score += float(enemy_count) * 4.0

		# Se está em desvantagem local, precisa reforçar (mas sem desperdiçar onde já tem excesso extremo)
		if my_troops < max_enemy + 2:
			score += float(max_enemy + 2 - my_troops) * 3.0
		elif my_troops > max_enemy + 6:
			score -= 6.0

		# Oportunidade de ataque rápido contra vizinho fraco
		if min_enemy <= 2 and my_troops >= 1:
			score += 8.0

		# Continente prioritário
		if cid in target_conts:
			score += 12.0
		if borders_target_cont:
			score += 14.0

		# Proteção de continente já conquistado
		if cid in state.get_player_continents(player_id) and enemy_count > 0:
			score += 16.0

		if diff == WarTypes.AIDifficulty.HARD:
			if borders_leader_cont:
				score += 22.0
			if borders_obj_color:
				score += 26.0
			# Objetivo 18 territórios com 2+ tropas
			if str(obj.get("type", "")) == "territory_count" and int(obj.get("min_troops", 1)) == 2:
				if my_troops == 1 and state.get_player_territories(player_id).size() >= 14:
					score += 40.0

		# Leve ruído para variedade
		score += engine.rng.randf_range(0.0, 2.5 if diff == WarTypes.AIDifficulty.MEDIUM else 0.8)
		if score > best_score:
			best_score = score
			best_tid = tid

	return best_tid

# Retorna {from, to, dice} ou {} para encerrar ataques
static func choose_attack(engine: RulesEngine, player_id: int) -> Dictionary:
	var state := engine.state
	if state.phase != WarTypes.Phase.ATTACK or state.has_pending_occupation():
		return {}
	if state.get_total_reinforcements_left() > 0 or engine.must_trade_cards(player_id):
		return {}

	var p := state.get_player(player_id)
	var diff := int(p["difficulty"])
	var obj: Dictionary = p.get("objective", {})
	var target_conts := _get_priority_continents(state, player_id, diff)
	var leader_id := _get_leading_opponent(state, player_id)

	var best_move := {}
	var best_score := -99999.0

	var owned := state.get_player_territories(player_id)
	for from_id in owned:
		var atk_troops := state.get_troops(from_id)
		if atk_troops < 2:
			continue
		for to_id in MapData.get_neighbors(from_id):
			var def_owner := state.get_owner(to_id)
			if def_owner == player_id or def_owner < 0:
				continue
			var def_troops := state.get_troops(to_id)
			var chance := CombatResolver.estimate_conquest_chance(atk_troops, def_troops)

			if diff == WarTypes.AIDifficulty.EASY:
				if atk_troops <= def_troops:
					continue
				if atk_troops < 3 and def_troops >= 2:
					continue
				var easy_score := float(atk_troops - def_troops) * 5.0 + engine.rng.randf_range(0.0, 12.0)
				if state.conquered_this_turn and engine.rng.randf() < 0.25:
					easy_score -= 10.0
				if easy_score > 4.0 and easy_score > best_score:
					best_score = easy_score
					best_move = {
						"from": from_id,
						"to": to_id,
						"dice": mini(3, atk_troops - 1),
					}
				continue

			# MEDIUM / HARD
			var min_chance := 0.56 if diff == WarTypes.AIDifficulty.MEDIUM else 0.52
			if not state.conquered_this_turn:
				min_chance -= 0.10 # Mais disposto a conquistar 1 território para ganhar carta

			var to_cid := str(MapData.get_territory(to_id)["continent"])
			var def_player := state.get_player(def_owner)
			var def_terr_count := state.get_player_territories(def_owner).size()

			var strategic_bonus := 0.0
			if to_cid in target_conts:
				strategic_bonus += 18.0
			if to_cid in state.get_player_continents(def_owner):
				strategic_bonus += 22.0 if def_owner == leader_id else 14.0
			if def_terr_count == 1:
				strategic_bonus += 20.0 + float(def_player["cards"].size()) * 10.0

			if diff == WarTypes.AIDifficulty.HARD:
				var obj_type := str(obj.get("type", ""))
				if obj_type == "destroy_color" and str(def_player.get("color", "")) == str(obj.get("target_color", "")):
					strategic_bonus += 32.0
				elif obj_type == "continents" and to_cid in obj.get("continents", []):
					strategic_bonus += 24.0
				elif obj_type == "territory_count":
					if owned.size() >= int(obj.get("count", 24)) - 3:
						strategic_bonus += 20.0
				# Protege contra atacar com apenas 2 tropas se objetivo for 18x2
				if obj_type == "territory_count" and int(obj.get("min_troops", 1)) == 2 and atk_troops <= 2:
					strategic_bonus -= 20.0

			# Aceita chance ligeiramente menor quando o ganho estratégico é altíssimo
			var adj_min_chance := min_chance - clampf(strategic_bonus * 0.0025, 0.0, 0.14)
			if chance < adj_min_chance:
				continue

			var score := chance * 50.0 + strategic_bonus - float(def_troops) * 1.5
			score += engine.rng.randf_range(0.0, 2.0 if diff == WarTypes.AIDifficulty.MEDIUM else 0.6)

			if score > best_score:
				best_score = score
				best_move = {
					"from": from_id,
					"to": to_id,
					"dice": mini(3, atk_troops - 1),
				}

	return best_move

# Escolhe quantas tropas mover na ocupação pós-conquista (respeitando teto clássico de 1..3)
static func choose_occupation(engine: RulesEngine, player_id: int) -> int:
	var po := engine.state.pending_occupation
	if po.is_empty():
		return 1
	var min_m := int(po["min"])
	var max_m := int(po["max"])
	if min_m >= max_m:
		return min_m

	var state := engine.state
	var p := state.get_player(player_id)
	var diff := int(p["difficulty"])
	if diff == WarTypes.AIDifficulty.EASY:
		return engine.rng.randi_range(min_m, max_m)

	var from_id := str(po["from"])
	var to_id := str(po["to"])
	var from_troops := state.get_troops(from_id)
	var from_exposed := _has_enemy_neighbor(state, player_id, from_id)
	var to_exposed := _has_enemy_neighbor(state, player_id, to_id)

	# Se origem ficou totalmente segura no interior, avança o máximo possível (até 3)
	if not from_exposed:
		return max_m
	# Se destino é fronteira e temos tropas sobrando na origem, avança máximo para manter pressão
	if to_exposed and from_troops >= max_m + 2:
		return max_m
	# Se objetivo for 18x2, tenta deixar >=2 em ambos se possível
	var obj: Dictionary = p.get("objective", {})
	if str(obj.get("type", "")) == "territory_count" and int(obj.get("min_troops", 1)) == 2:
		if from_troops >= 4 and max_m >= 2:
			return 2
	return clampi(max_m if to_exposed else min_m, min_m, max_m)

# Escolhe um deslocamento de remanejamento (1 fronteira) ou {} para encerrar
static func choose_fortify(engine: RulesEngine, player_id: int) -> Dictionary:
	var state := engine.state
	if state.phase != WarTypes.Phase.FORTIFY:
		return {}

	var p := state.get_player(player_id)
	var diff := int(p["difficulty"])
	var owned := state.get_player_territories(player_id)
	if owned.size() <= 1:
		return {}

	# Calcula distância BFS de cada território próprio até a fronteira inimiga mais próxima
	var dist := _compute_frontline_distances(state, player_id, owned)

	# Caso especial HARD: objetivo 18x2 — completar territórios com 1 tropa usando excedente adjacente
	if diff == WarTypes.AIDifficulty.HARD:
		var obj: Dictionary = p.get("objective", {})
		if str(obj.get("type", "")) == "territory_count" and int(obj.get("min_troops", 1)) == 2:
			for tid in owned:
				if state.get_troops(tid) == 1:
					for nid in MapData.get_neighbors(tid):
						if state.get_owner(nid) == player_id and state.get_movable_troops(nid) >= 1 and state.get_troops(nid) >= 3:
							return {"from": nid, "to": tid, "amount": 1}

	var best_move := {}
	var best_score := -9999.0

	for from_id in owned:
		var movable := state.get_movable_troops(from_id)
		if movable <= 0:
			continue
		var from_dist := int(dist.get(from_id, 99))
		if from_dist == 0:
			continue # Já está na fronteira

		for to_id in MapData.get_neighbors(from_id):
			if state.get_owner(to_id) != player_id:
				continue
			var to_dist := int(dist.get(to_id, 99))
			if to_dist < from_dist:
				var score := float(movable) * 5.0 + float(from_dist - to_dist) * 10.0
				if to_dist == 0:
					score += float(_count_enemy_threat(state, player_id, to_id)) * 1.5
				if diff == WarTypes.AIDifficulty.EASY:
					score += engine.rng.randf_range(0.0, 15.0)
				if score > best_score:
					best_score = score
					var move_amt := movable
					if diff == WarTypes.AIDifficulty.HARD:
						var obj2: Dictionary = p.get("objective", {})
						if str(obj2.get("type", "")) == "territory_count" and int(obj2.get("min_troops", 1)) == 2:
							move_amt = mini(movable, maxi(0, state.get_troops(from_id) - 2))
					if move_amt >= 1:
						best_move = {"from": from_id, "to": to_id, "amount": move_amt}

	return best_move

static func _has_enemy_neighbor(state: GameState, player_id: int, tid: String) -> bool:
	for nid in MapData.get_neighbors(tid):
		var o := state.get_owner(nid)
		if o != player_id and o >= 0:
			return true
	return false

static func _count_enemy_threat(state: GameState, player_id: int, tid: String) -> int:
	var threat := 0
	for nid in MapData.get_neighbors(tid):
		if state.get_owner(nid) != player_id:
			threat += state.get_troops(nid)
	return threat

static func _get_leading_opponent(state: GameState, player_id: int) -> int:
	var best_id := -1
	var best_power := -1
	for p in state.players:
		var pid := int(p["id"])
		if pid == player_id or bool(p["eliminated"]):
			continue
		var power := state.get_player_territories(pid).size() * 2 + state.get_player_total_troops(pid) + state.get_player_continents(pid).size() * 12
		if power > best_power:
			best_power = power
			best_id = pid
	return best_id

static func _get_priority_continents(state: GameState, player_id: int, diff: int) -> Array[String]:
	var result: Array[String] = []
	var p := state.get_player(player_id)
	var obj: Dictionary = p.get("objective", {})

	if diff == WarTypes.AIDifficulty.HARD and str(obj.get("type", "")) == "continents":
		for cid in obj.get("continents", []):
			result.append(str(cid))

	# Avalia o continente mais próximo de ser completado (custo-benefício)
	var best_cid := ""
	var best_ratio := 0.0
	for cid in MapData.get_continent_ids():
		var cdata := MapData.get_continent(cid)
		var total: int = cdata["territories"].size()
		var owned_in := 0
		for tid in cdata["territories"]:
			if state.get_owner(str(tid)) == player_id:
				owned_in += 1
		if owned_in == total:
			continue # já completo
		var ratio := float(owned_in) / float(total)
		# Favorece continentes menores (SA, OC, AF) pela facilidade de defesa
		var weight := ratio + (0.18 if total <= 4 else (0.08 if total <= 6 else 0.0))
		if owned_in > 0 and weight > best_ratio:
			best_ratio = weight
			best_cid = cid

	if best_cid != "" and not (best_cid in result):
		result.append(best_cid)
	return result

static func _compute_frontline_distances(state: GameState, player_id: int, owned: Array[String]) -> Dictionary:
	var dist := {}
	var queue: Array[String] = []
	for tid in owned:
		if _has_enemy_neighbor(state, player_id, tid):
			dist[tid] = 0
			queue.append(tid)

	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var cur_d := int(dist[cur])
		for nid in MapData.get_neighbors(cur):
			if state.get_owner(nid) == player_id and not dist.has(nid):
				dist[nid] = cur_d + 1
				queue.append(nid)
	return dist
