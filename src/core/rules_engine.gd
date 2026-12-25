class_name RulesEngine
extends RefCounted

signal state_changed()
signal turn_started(player_id: int, turn_number: int)
signal phase_changed(new_phase: int)
signal battle_resolved(info: Dictionary)
signal territory_conquered(from_id: String, to_id: String, conqueror_id: int, prev_owner_id: int)
signal player_eliminated(eliminated_id: int, eliminator_id: int)
signal card_traded(player_id: int, troops_gained: int, bonus_territories: Array)
signal game_over(winner_id: int, reason: String)
signal log_added(entry: Dictionary)

var state: GameState
var rng: RandomNumberGenerator

func _init(seed_value: int = -1) -> void:
	rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	state = GameState.new()

# config:
# {
#   "players": [ { "name": String, "color": String, "is_bot": bool, "difficulty": int }, ... ],
#   "win_mode": int
# }
func start_new_game(config: Dictionary) -> void:
	state = GameState.new()
	state.win_mode = int(config.get("win_mode", WarTypes.WinMode.SECRET_OBJECTIVES))
	state.turn_number = 1
	state.current_player_index = 0
	state.phase = WarTypes.Phase.REINFORCE
	state.winner_id = -1
	state.winner_reason = ""

	var raw_players: Array = config.get("players", [])
	assert(raw_players.size() >= 2 and raw_players.size() <= 6, "Número de jogadores deve ser entre 2 e 6.")

	for i in range(raw_players.size()):
		var rp: Dictionary = raw_players[i]
		var cid := str(rp.get("color", WarTypes.COLOR_IDS[i]))
		state.players.append({
			"id": i,
			"name": str(rp.get("name", WarTypes.color_name(cid))),
			"color": cid,
			"is_bot": bool(rp.get("is_bot", i > 0)),
			"difficulty": int(rp.get("difficulty", WarTypes.AIDifficulty.MEDIUM)),
			"eliminated": false,
			"eliminated_by": -1,
			"cards": [],
			"objective": {},
			"stats": {
				"battles_won": 0,
				"battles_lost": 0,
				"territories_conquered": 0,
				"troops_lost": 0,
				"enemy_troops_destroyed": 0,
			},
		})

	# Distribui os 42 territórios aleatoriamente e de forma equilibrada
	var tids := MapData.get_territory_ids().duplicate()
	CardSystem.shuffle_array(tids, rng)
	var pcount := state.players.size()
	for idx in range(tids.size()):
		var tid: String = tids[idx]
		var owner_id := idx % pcount
		state.territories[tid] = {
			"owner": owner_id,
			"troops": 1,
			"movable_this_fortify": 0,
		}

	# Cria baralho e sorteia objetivos
	state.deck = CardSystem.create_deck(rng)
	state.discard_pile.clear()
	state.completed_trades = 0
	ObjectiveSystem.assign_objectives(state.players, state.win_mode, rng)

	var mode_name := "Objetivos Secretos" if state.win_mode == WarTypes.WinMode.SECRET_OBJECTIVES else "Dominação Total"
	_add_log("system", "Partida iniciada (%d jogadores — %s)." % [pcount, mode_name],
		"[color=#d4af37][b]Partida iniciada[/b][/color] — %d jogadores (%s)." % [pcount, mode_name])

	_begin_player_turn()

func load_state(loaded: GameState) -> void:
	state = loaded
	state_changed.emit()

func must_trade_cards(player_id: int) -> bool:
	var p := state.get_player(player_id)
	if p.is_empty():
		return false
	return p["cards"].size() >= 5 and not CardSystem.find_valid_sets(p["cards"]).is_empty()

func can_trade_cards(player_id: int) -> bool:
	if state.phase == WarTypes.Phase.GAME_OVER:
		return false
	if state.get_active_player_id() != player_id:
		return false
	if state.has_pending_occupation():
		return false
	var p := state.get_player(player_id)
	if p.is_empty():
		return false
	if state.phase == WarTypes.Phase.REINFORCE:
		return not CardSystem.find_valid_sets(p["cards"]).is_empty()
	# Durante ATAQUE, só é permitido (e obrigatório) trocar se herdou cartas de eliminação e ficou com 5+
	if state.phase == WarTypes.Phase.ATTACK and p["cards"].size() >= 5:
		return not CardSystem.find_valid_sets(p["cards"]).is_empty()
	return false

func trade_cards(player_id: int, indices: Array) -> Dictionary:
	if not can_trade_cards(player_id):
		return {"ok": false, "error": "Troca de cartas não permitida agora."}
	if indices.size() != 3:
		return {"ok": false, "error": "Selecione exatamente 3 cartas."}

	var p := state.get_player(player_id)
	var hand: Array = p["cards"]
	var unique_indices: Array[int] = []
	for raw_idx in indices:
		var idx := int(raw_idx)
		if idx < 0 or idx >= hand.size() or idx in unique_indices:
			return {"ok": false, "error": "Índices de cartas inválidos."}
		unique_indices.append(idx)

	var chosen: Array = [hand[unique_indices[0]], hand[unique_indices[1]], hand[unique_indices[2]]]
	if not CardSystem.is_valid_set(chosen):
		return {"ok": false, "error": "Combinação inválida! Use 3 símbolos iguais, 3 diferentes ou Coringa."}

	# Remove em ordem decrescente para preservar índices
	unique_indices.sort()
	unique_indices.reverse()
	for idx in unique_indices:
		var card: Dictionary = hand[idx]
		hand.remove_at(idx)
		state.discard_pile.append(card)

	var gain := CardSystem.get_trade_value(state.completed_trades)
	state.completed_trades += 1
	state.reinforcements_free += gain

	# Bônus de +2 exércitos no território da carta se pertencer ao jogador
	var bonus_territories: Array[String] = []
	for card in chosen:
		var tid := str(card.get("territory_id", ""))
		if tid != "" and state.get_owner(tid) == player_id:
			state.territories[tid]["troops"] += 2
			bonus_territories.append(tid)

	var bonus_text := ""
	if not bonus_territories.is_empty():
		var names: Array[String] = []
		for tid in bonus_territories:
			names.append(MapData.get_territory(tid)["name"])
		bonus_text = " (+2 em %s)" % ", ".join(names)

	_add_log("system",
		"%s trocou 3 cartas por +%d exércitos%s." % [p["name"], gain, bonus_text],
		"%s trocou 3 cartas por [color=#7ee787][b]+%d[/b][/color] exércitos%s." % [_fmt_player(p), gain, bonus_text])

	card_traded.emit(player_id, gain, bonus_territories)
	_check_victory(player_id)
	state_changed.emit()
	return {"ok": true, "troops_gained": gain, "bonus_territories": bonus_territories}

func place_reinforcement(player_id: int, territory_id: String, amount: int = 1) -> Dictionary:
	if state.phase == WarTypes.Phase.GAME_OVER:
		return {"ok": false, "error": "Partida encerrada."}
	if state.get_active_player_id() != player_id:
		return {"ok": false, "error": "Não é a vez deste jogador."}
	if state.has_pending_occupation():
		return {"ok": false, "error": "Conclua a ocupação do território conquistado primeiro."}
	if state.phase != WarTypes.Phase.REINFORCE and state.get_total_reinforcements_left() <= 0:
		return {"ok": false, "error": "Não há reforços para alocar."}
	if must_trade_cards(player_id):
		return {"ok": false, "error": "Você tem 5 ou mais cartas — faça a troca obrigatória primeiro."}
	if state.get_owner(territory_id) != player_id:
		return {"ok": false, "error": "Este território não pertence a você."}
	if amount <= 0:
		return {"ok": false, "error": "Quantidade inválida."}

	var tinfo := MapData.get_territory(territory_id)
	var cid := str(tinfo["continent"])
	var cont_avail := state.get_continent_reinforcements_left(cid)
	var max_here := cont_avail + state.reinforcements_free
	if max_here <= 0:
		return {"ok": false, "error": "Os reforços restantes são bônus exclusivos de outro continente."}

	var to_place := mini(amount, max_here)
	var from_cont := mini(to_place, cont_avail)
	var from_free := to_place - from_cont

	if from_cont > 0:
		state.reinforcements_continent[cid] = cont_avail - from_cont
		if int(state.reinforcements_continent[cid]) <= 0:
			state.reinforcements_continent.erase(cid)
	state.reinforcements_free -= from_free
	state.territories[territory_id]["troops"] += to_place

	var p := state.get_player(player_id)
	_add_log("system",
		"%s reforçou %s (+%d -> %d)." % [p["name"], tinfo["name"], to_place, state.get_troops(territory_id)],
		"%s reforçou [b]%s[/b] ([color=#7ee787]+%d[/color] → %d)." % [_fmt_player(p), tinfo["name"], to_place, state.get_troops(territory_id)])

	# Verifica objetivo (ex.: 18 territórios com 2+ tropas pode ser completado no reforço!)
	if not _check_victory(player_id):
		if state.phase == WarTypes.Phase.REINFORCE and state.get_total_reinforcements_left() == 0 and not must_trade_cards(player_id):
			state.phase = WarTypes.Phase.ATTACK
			phase_changed.emit(state.phase)

	state_changed.emit()
	return {"ok": true, "placed": to_place}

func can_attack(player_id: int, from_id: String, to_id: String) -> bool:
	if state.phase != WarTypes.Phase.ATTACK:
		return false
	if state.get_active_player_id() != player_id:
		return false
	if state.has_pending_occupation():
		return false
	if state.get_total_reinforcements_left() > 0 or must_trade_cards(player_id):
		return false
	if state.get_owner(from_id) != player_id:
		return false
	if state.get_owner(to_id) == player_id or state.get_owner(to_id) < 0:
		return false
	if state.get_troops(from_id) < 2:
		return false
	return MapData.are_adjacent(from_id, to_id)

func attack(player_id: int, from_id: String, to_id: String, requested_dice: int = 3) -> Dictionary:
	if not can_attack(player_id, from_id, to_id):
		return {"ok": false, "error": "Ataque inválido."}

	var defender_id := state.get_owner(to_id)
	var atk_before := state.get_troops(from_id)
	var def_before := state.get_troops(to_id)

	var res := CombatResolver.resolve_roll(atk_before, def_before, requested_dice, rng)
	if not bool(res["valid"]):
		return {"ok": false, "error": "Falha ao rolar dados."}

	var atk_losses := int(res["attacker_losses"])
	var def_losses := int(res["defender_losses"])
	state.territories[from_id]["troops"] = atk_before - atk_losses
	state.territories[to_id]["troops"] = def_before - def_losses

	var attacker := state.get_player(player_id)
	var defender := state.get_player(defender_id)
	attacker["stats"]["troops_lost"] += atk_losses
	attacker["stats"]["enemy_troops_destroyed"] += def_losses
	defender["stats"]["troops_lost"] += def_losses
	defender["stats"]["enemy_troops_destroyed"] += atk_losses
	if def_losses >= atk_losses:
		attacker["stats"]["battles_won"] += 1
		defender["stats"]["battles_lost"] += 1
	else:
		attacker["stats"]["battles_lost"] += 1
		defender["stats"]["battles_won"] += 1

	var from_name: String = MapData.get_territory(from_id)["name"]
	var to_name: String = MapData.get_territory(to_id)["name"]
	var atk_dice_str := _join_ints(res["attack_dice"])
	var def_dice_str := _join_ints(res["defense_dice"])

	_add_log("combat",
		"%s [%s %d] atacou %s [%s %d] | Dados: %s vs %s -> -%d ATQ / -%d DEF" % [
			attacker["name"], from_name, atk_before, defender["name"], to_name, def_before,
			atk_dice_str, def_dice_str, atk_losses, def_losses],
		"%s ([b]%s[/b]) atacou %s ([b]%s[/b]) | [color=#ff6b6b]▲ %s[/color] vs [color=#ffd166]🛡 %s[/color] → [color=#ff8787]-%d[/color] / [color=#7ee787]-%d[/color]" % [
			_fmt_player(attacker), from_name, _fmt_player(defender), to_name,
			atk_dice_str, def_dice_str, atk_losses, def_losses])

	var battle_info := {
		"from_id": from_id,
		"to_id": to_id,
		"attacker_id": player_id,
		"defender_id": defender_id,
		"attack_dice": res["attack_dice"],
		"defense_dice": res["defense_dice"],
		"comparisons": res["comparisons"],
		"attacker_losses": atk_losses,
		"defender_losses": def_losses,
		"conquered": bool(res["conquered"]),
	}

	if bool(res["conquered"]):
		state.territories[to_id]["owner"] = player_id
		state.territories[to_id]["troops"] = 0
		state.conquered_this_turn = true
		attacker["stats"]["territories_conquered"] += 1

		# Regra clássica confirmada: teto de até 3 tropas na ocupação pós-conquista
		var remaining_origin := state.get_troops(from_id)
		var max_move := mini(3, remaining_origin - 1)
		state.pending_occupation = {
			"from": from_id,
			"to": to_id,
			"min": 1,
			"max": maxi(1, max_move),
			"dice_used": res["attack_dice"].size(),
		}

		_add_log("conquest",
			"%s conquistou %s de %s!" % [attacker["name"], to_name, defender["name"]],
			"⚔ %s [color=#ffd166][b]conquistou %s[/b][/color] de %s!" % [
				_fmt_player(attacker), to_name, _fmt_player(defender)])

		territory_conquered.emit(from_id, to_id, player_id, defender_id)

		# Verifica eliminação do defensor
		if state.get_player_territories(defender_id).is_empty():
			_handle_elimination(defender_id, player_id)

	battle_resolved.emit(battle_info)
	state_changed.emit()
	return {"ok": true, "battle": battle_info}

func occupy_territory(player_id: int, amount: int) -> Dictionary:
	if not state.has_pending_occupation():
		return {"ok": false, "error": "Nenhuma ocupação pendente."}
	if state.get_active_player_id() != player_id:
		return {"ok": false, "error": "Não é a vez deste jogador."}

	var po := state.pending_occupation
	var from_id := str(po["from"])
	var to_id := str(po["to"])
	var min_m := int(po["min"])
	var max_m := int(po["max"])
	var clamped := clampi(amount, min_m, max_m)

	state.territories[from_id]["troops"] -= clamped
	state.territories[to_id]["troops"] += clamped
	state.pending_occupation = {}

	var p := state.get_player(player_id)
	_add_log("conquest",
		"%s avançou %d exército(s) para %s." % [p["name"], clamped, MapData.get_territory(to_id)["name"]],
		"%s ocupou [b]%s[/b] com [b]%d[/b] tropa(s)." % [_fmt_player(p), MapData.get_territory(to_id)["name"], clamped])

	_check_victory(player_id)
	state_changed.emit()
	return {"ok": true, "moved": clamped}

func enter_fortify_phase(player_id: int) -> Dictionary:
	if state.phase != WarTypes.Phase.ATTACK:
		return {"ok": false, "error": "Só é possível entrar no remanejamento a partir da fase de ataque."}
	if state.get_active_player_id() != player_id:
		return {"ok": false, "error": "Não é a vez deste jogador."}
	if state.has_pending_occupation():
		return {"ok": false, "error": "Conclua a ocupação do território conquistado primeiro."}
	if state.get_total_reinforcements_left() > 0 or must_trade_cards(player_id):
		return {"ok": false, "error": "Troque as cartas obrigatórias e aloque os reforços primeiro."}

	state.phase = WarTypes.Phase.FORTIFY
	for tid in state.territories.keys():
		var tr: int = int(state.territories[tid]["troops"])
		state.territories[tid]["movable_this_fortify"] = maxi(0, tr - 1)

	phase_changed.emit(state.phase)
	state_changed.emit()
	return {"ok": true}

func can_fortify(player_id: int, from_id: String, to_id: String) -> bool:
	if state.phase != WarTypes.Phase.FORTIFY:
		return false
	if state.get_active_player_id() != player_id:
		return false
	if from_id == to_id:
		return false
	if state.get_owner(from_id) != player_id or state.get_owner(to_id) != player_id:
		return false
	if not MapData.are_adjacent(from_id, to_id):
		return false
	return state.get_movable_troops(from_id) >= 1

func fortify(player_id: int, from_id: String, to_id: String, amount: int) -> Dictionary:
	if not can_fortify(player_id, from_id, to_id):
		return {"ok": false, "error": "Remanejamento inválido."}
	var movable := state.get_movable_troops(from_id)
	var moved := clampi(amount, 1, movable)
	state.territories[from_id]["troops"] -= moved
	state.territories[from_id]["movable_this_fortify"] = maxi(0, int(state.territories[from_id]["movable_this_fortify"]) - moved)
	state.territories[to_id]["troops"] += moved

	var p := state.get_player(player_id)
	_add_log("system",
		"%s remanejou %d tropa(s): %s -> %s." % [p["name"], moved, MapData.get_territory(from_id)["name"], MapData.get_territory(to_id)["name"]],
		"%s remanejou [b]%d[/b] tropa(s): %s → %s." % [_fmt_player(p), moved, MapData.get_territory(from_id)["name"], MapData.get_territory(to_id)["name"]])

	_check_victory(player_id)
	state_changed.emit()
	return {"ok": true, "moved": moved}

func end_turn(player_id: int) -> Dictionary:
	if state.phase == WarTypes.Phase.GAME_OVER:
		return {"ok": false, "error": "Partida encerrada."}
	if state.get_active_player_id() != player_id:
		return {"ok": false, "error": "Não é a vez deste jogador."}
	if state.has_pending_occupation():
		return {"ok": false, "error": "Conclua a ocupação antes de encerrar o turno."}
	if state.get_total_reinforcements_left() > 0 or must_trade_cards(player_id):
		return {"ok": false, "error": "Aloque todos os reforços e trocas obrigatórias antes de encerrar o turno."}

	# Entrega 1 carta se conquistou ao menos 1 território neste turno
	if state.conquered_this_turn:
		var drawn := _draw_card()
		if not drawn.is_empty():
			var p := state.get_player(player_id)
			p["cards"].append(drawn)
			_add_log("system",
				"%s recebeu 1 carta de território." % p["name"],
				"%s recebeu [color=#79c0ff]1 carta de território[/color]." % _fmt_player(p))

	# Limpa flags de turno
	state.conquered_this_turn = false
	for tid in state.territories.keys():
		state.territories[tid]["movable_this_fortify"] = 0

	# Avança para o próximo jogador vivo
	var count := state.players.size()
	var next_idx := state.current_player_index
	for _step in range(count):
		next_idx = (next_idx + 1) % count
		if next_idx == 0:
			state.turn_number += 1
		if not bool(state.players[next_idx]["eliminated"]):
			break
	state.current_player_index = next_idx

	_begin_player_turn()
	return {"ok": true}

func _begin_player_turn() -> void:
	var p := state.get_active_player()
	var pid := int(p["id"])
	state.phase = WarTypes.Phase.REINFORCE
	state.conquered_this_turn = false
	state.pending_occupation = {}
	state.reinforcements_continent.clear()

	# Cálculo clássico: floor(territórios / 2), mínimo 3
	var owned_count := state.get_player_territories(pid).size()
	state.reinforcements_free = maxi(3, owned_count / 2)

	# Bônus de continente (obrigatório alocar dentro do respectivo continente!)
	var owned_conts := state.get_player_continents(pid)
	var bonus_parts: Array[String] = []
	for cid in owned_conts:
		var cdata := MapData.get_continent(cid)
		var b := int(cdata["bonus"])
		state.reinforcements_continent[cid] = b
		bonus_parts.append("%s +%d" % [cdata["name"], b])

	var bonus_str := ""
	if not bonus_parts.is_empty():
		bonus_str = " | Continentes: %s" % ", ".join(bonus_parts)

	_add_log("system",
		"--- Turno %d: %s (+%d livres%s) ---" % [state.turn_number, p["name"], state.reinforcements_free, bonus_str],
		"[color=#8b949e]── Turno %d[/color] • %s recebeu [color=#7ee787][b]+%d[/b][/color] livres%s" % [
			state.turn_number, _fmt_player(p), state.reinforcements_free, bonus_str])

	turn_started.emit(pid, state.turn_number)
	phase_changed.emit(state.phase)
	state_changed.emit()

func _handle_elimination(eliminated_id: int, eliminator_id: int) -> void:
	var victim := state.get_player(eliminated_id)
	var killer := state.get_player(eliminator_id)
	victim["eliminated"] = true
	victim["eliminated_by"] = eliminator_id

	# Transfere cartas da vítima para o eliminador
	var stolen: Array = victim["cards"]
	var stolen_count := stolen.size()
	for card in stolen:
		killer["cards"].append(card)
	victim["cards"] = []

	var card_note := " (herdou %d carta(s))" % stolen_count if stolen_count > 0 else ""
	_add_log("conquest",
		"ELIMINAÇÃO: %s destruiu completamente %s%s!" % [killer["name"], victim["name"], card_note],
		"💀 [color=#ff6b6b][b]ELIMINAÇÃO:[/b][/color] %s destruiu %s%s!" % [
			_fmt_player(killer), _fmt_player(victim), card_note])

	# Converte objetivos de outros jogadores que miravam esta cor
	var converted := ObjectiveSystem.handle_player_eliminated(state, eliminated_id, eliminator_id)
	var hotseat_notified := false
	for cid_player in converted:
		var cp := state.get_player(cid_player)
		if not bool(cp["is_bot"]):
			if state.is_hotseat_mode():
				if not hotseat_notified:
					hotseat_notified = true
					_add_log("system",
						"Um jogador teve seu objetivo secreto atualizado para 24 territórios.",
						"[color=#ffd166][b]Aviso:[/b][/color] Um jogador teve seu objetivo secreto atualizado para 24 territórios.")
			else:
				_add_log("system",
					"Seu objetivo foi alterado para conquistar 24 territórios.",
					"[color=#ffd166][b]Aviso:[/b][/color] Seu objetivo foi alterado para conquistar 24 territórios.")

	player_eliminated.emit(eliminated_id, eliminator_id)

func _check_victory(player_id: int) -> bool:
	if state.phase == WarTypes.Phase.GAME_OVER:
		return true

	# Vitória automática se restar apenas 1 jogador vivo
	var alive := state.get_alive_players()
	if alive.size() == 1:
		var sole := alive[0]
		_declare_winner(int(sole["id"]), "Último exército restante no tabuleiro!")
		return true

	if ObjectiveSystem.check_completed(state, player_id):
		var p := state.get_player(player_id)
		var reason := str(p["objective"].get("description", "Objetivo cumprido!"))
		_declare_winner(player_id, reason)
		return true

	return false

func _declare_winner(winner_id: int, reason: String) -> void:
	state.phase = WarTypes.Phase.GAME_OVER
	state.winner_id = winner_id
	state.winner_reason = reason
	state.pending_occupation = {}

	var p := state.get_player(winner_id)
	_add_log("conquest",
		"VITÓRIA DE %s! %s" % [p["name"], reason],
		"🏆 [color=#ffd166][b]VITÓRIA DE %s![/b][/color] %s" % [_fmt_player(p), reason])

	phase_changed.emit(state.phase)
	game_over.emit(winner_id, reason)

func _draw_card() -> Dictionary:
	if state.deck.is_empty():
		if state.discard_pile.is_empty():
			return {}
		state.deck = state.discard_pile.duplicate(true)
		state.discard_pile.clear()
		CardSystem.shuffle_array(state.deck, rng)
	return state.deck.pop_back()

func _add_log(category: String, plain_text: String, bbcode_text: String) -> void:
	var entry := {
		"turn": state.turn_number,
		"category": category,
		"text": plain_text,
		"bbcode": "[color=#6e7681][T%d][/color] %s" % [state.turn_number, bbcode_text],
	}
	state.combat_log.append(entry)
	if state.combat_log.size() > 400:
		state.combat_log.pop_front()
	log_added.emit(entry)

func _fmt_player(p: Dictionary) -> String:
	var hex := WarTypes.color_hex(str(p["color"]))
	return "[color=%s][b]%s[/b][/color]" % [hex, p["name"]]

func _join_ints(arr: Array) -> String:
	var parts: Array[String] = []
	for v in arr:
		parts.append(str(v))
	return "·".join(parts)
