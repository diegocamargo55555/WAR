extends SceneTree

var passed: int = 0
var failed: int = 0

func _init() -> void:
	print("=== WAR OFFLINE 3D — SUÍTE DE TESTES HEADLESS ===")
	_run("Mapa: 42 territórios, 6 continentes, simetria e conectividade", _test_map_graph)
	_run("Mapa: polígonos válidos, sem sobreposição, âncoras internas e inset", _test_map_geometry)
	_run("Combate 3v3: limites de dados e empate favorece defesa", _test_combat)
	_run("Cartas: 44 cartas, trincas, coringa, progressão e bônus +2", _test_cards)
	_run("Reforços: bônus de continente obrigatório no próprio continente", _test_continent_reinforcement)
	_run("Ocupação: teto clássico de 3 tropas pós-conquista", _test_occupation_ceiling)
	_run("Remanejamento: múltiplos deslocamentos de 1 fronteira sem mover 2x", _test_fortify_classic)
	_run("Objetivos Secretos: 14 objetivos e fallback de destruição de cor", _test_objectives)
	_run("Save/Load JSON: ida e volta preservando estado", _test_save_load)
	_run("Modos de Jogadores: Solo, Hotseat (2+ humanos) e Espectador (0 humanos)", _test_player_modes_and_privacy)
	_run("Simulação Bot vs Bot (2, 4 e 6 jogadores — Objetivos e Dominação)", _test_ai_simulations)

	print("\n=== RESULTADO: %d passou(ram), %d falhou(ram) ===" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _run(name: String, fn: Callable) -> void:
	var err := str(fn.call())
	if err == "":
		passed += 1
		print("[OK]   %s" % name)
	else:
		failed += 1
		printerr("[FAIL] %s -> %s" % [name, err])

func _test_map_graph() -> String:
	var territories := MapData.get_territories()
	if territories.size() != 42:
		return "Esperado 42 territórios, obtido %d" % territories.size()

	var cont_total := 0
	var expected_bonus := {"sa": 2, "na": 5, "eu": 5, "af": 3, "as": 7, "oc": 2}
	for cid in expected_bonus.keys():
		var c := MapData.get_continent(cid)
		if int(c["bonus"]) != expected_bonus[cid]:
			return "Bônus incorreto em %s" % cid
		cont_total += c["territories"].size()
		for tid in c["territories"]:
			if not territories.has(tid):
				return "Território %s no continente %s não existe" % [tid, cid]
			if territories[tid]["continent"] != cid:
				return "Inconsistência de continente para %s" % tid
	if cont_total != 42:
		return "Soma dos continentes != 42 (%d)" % cont_total

	# Simetria e sem self-loops
	for tid in territories.keys():
		var neighbors: Array = territories[tid]["neighbors"]
		if neighbors.is_empty():
			return "Território isolado: %s" % tid
		for nid in neighbors:
			if nid == tid:
				return "Self-loop em %s" % tid
			if not territories.has(nid):
				return "Vizinho inexistente %s em %s" % [nid, tid]
			if not (tid in territories[nid]["neighbors"]):
				return "Aresta assimétrica: %s -> %s" % [tid, nid]

	# Conectividade (BFS)
	var visited := {}
	var q: Array[String] = ["brasil"]
	visited["brasil"] = true
	while not q.is_empty():
		var cur: String = q.pop_front()
		for nid in MapData.get_neighbors(cur):
			if not visited.has(nid):
				visited[nid] = true
				q.append(nid)
	if visited.size() != 42:
		return "Grafo desconexo: alcançou apenas %d/42 territórios" % visited.size()

	# Verifica se rotas marítimas são adjacências reais
	for route in MapData.SEA_ROUTES:
		if not MapData.are_adjacent(str(route[0]), str(route[1])):
			return "Rota marítima %s <-> %s não consta como adjacência" % [route[0], route[1]]

	return ""

func _test_map_geometry() -> String:
	var tids := MapData.get_territory_ids()
	var inset_polys := {}

	for tid in tids:
		var t := MapData.get_territory(tid)
		var poly: PackedVector2Array = t["polygon"]
		if poly.size() < 3:
			return "Polígono inválido em %s" % tid
		var tris := Geometry2D.triangulate_polygon(poly)
		if tris.is_empty():
			return "Falha ao triangular polígono bruto de %s" % tid

		var offset := Geometry2D.offset_polygon(poly, -MapData.TILE_INSET)
		if offset.is_empty():
			return "Falha no inset de %s" % tid
		var inset_poly: PackedVector2Array = offset[0]
		if Geometry2D.triangulate_polygon(inset_poly).is_empty():
			return "Falha ao triangular polígono com inset de %s" % tid
		inset_polys[tid] = inset_poly

		var center: Vector2 = t["center"]
		if not Geometry2D.is_point_in_polygon(center, inset_poly):
			return "Âncora %s está fora do polígono de %s" % [str(center), tid]

	# Verifica ausência de sobreposições entre territórios distintos
	for i in range(tids.size()):
		for j in range(i + 1, tids.size()):
			var a := tids[i]
			var b := tids[j]
			var inter := Geometry2D.intersect_polygons(inset_polys[a], inset_polys[b])
			for p in inter:
				if _polygon_area(p) > 0.01:
					return "Sobreposição detectada entre %s e %s (área %.3f)" % [a, b, _polygon_area(p)]

	return ""

func _polygon_area(poly: PackedVector2Array) -> float:
	var area := 0.0
	var n := poly.size()
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	return absf(area) * 0.5

func _test_combat() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	# Verifica limites de dados 3v3
	var r := CombatResolver.resolve_roll(10, 8, 3, rng)
	if r["attack_dice"].size() != 3 or r["defense_dice"].size() != 3:
		return "Esperado 3 dados contra 3"
	if int(r["attacker_losses"]) + int(r["defender_losses"]) != 3:
		return "Soma de perdas em 3v3 deve ser 3"

	# Verifica que atacante com 2 tropas só usa 1 dado mesmo pedindo 3
	var r2 := CombatResolver.resolve_roll(2, 5, 3, rng)
	if r2["attack_dice"].size() != 1 or r2["defense_dice"].size() != 3:
		return "Atacante com 2 tropas deveria usar 1 dado contra 3"

	# Verifica empate favorece defesa em várias rolagens
	for _i in range(50):
		var rr := CombatResolver.resolve_roll(5, 5, 3, rng)
		for cmp in rr["comparisons"]:
			if int(cmp["attack"]) == int(cmp["defense"]) and bool(cmp["attacker_won"]):
				return "Empate deu vitória ao atacante!"
			if int(cmp["attack"]) > int(cmp["defense"]) and not bool(cmp["attacker_won"]):
				return "Dado maior do atacante não venceu!"
	return ""

func _test_cards() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var deck := CardSystem.create_deck(rng)
	if deck.size() != 44:
		return "Baralho deve ter 44 cartas (42 + 2 coringas), tem %d" % deck.size()

	# Progressão clássica
	var expected := [4, 6, 8, 10, 12, 15, 20, 25, 30]
	for i in range(expected.size()):
		if CardSystem.get_trade_value(i) != expected[i]:
			return "Progressão incorreta no índice %d" % i

	# Trincas válidas e inválidas
	var c_t := {"symbol": WarTypes.CardSymbol.TRIANGLE}
	var c_s := {"symbol": WarTypes.CardSymbol.SQUARE}
	var c_c := {"symbol": WarTypes.CardSymbol.CIRCLE}
	var c_j := {"symbol": WarTypes.CardSymbol.JOKER}
	if not CardSystem.is_valid_set([c_t, c_t, c_t]):
		return "3 triângulos deveria ser válido"
	if not CardSystem.is_valid_set([c_t, c_s, c_c]):
		return "3 símbolos diferentes deveria ser válido"
	if not CardSystem.is_valid_set([c_t, c_t, c_j]):
		return "2 iguais + coringa deveria ser válido"
	if CardSystem.is_valid_set([c_t, c_t, c_s]):
		return "2 iguais + 1 diferente não deveria ser válido"

	# Bônus +2 em território próprio na engine
	var engine := _make_2p_engine(10)
	var p0 := engine.state.get_player(0)
	var owned0 := engine.state.get_player_territories(0)[0]
	var troops_before := engine.state.get_troops(owned0)
	p0["cards"] = [
		{"id": owned0, "territory_id": owned0, "name": "X", "symbol": WarTypes.CardSymbol.TRIANGLE},
		{"id": "j0", "territory_id": "", "name": "Coringa", "symbol": WarTypes.CardSymbol.JOKER},
		{"id": "j1", "territory_id": "", "name": "Coringa", "symbol": WarTypes.CardSymbol.JOKER},
	]
	var res := engine.trade_cards(0, [0, 1, 2])
	if not bool(res["ok"]):
		return "Troca válida recusada: %s" % str(res)
	if engine.state.get_troops(owned0) != troops_before + 2:
		return "Bônus +2 no território próprio não aplicado"
	return ""

func _test_continent_reinforcement() -> String:
	var engine := _make_2p_engine(20)
	# Dá toda a América do Sul ao jogador 0 e inicia turno dele
	for tid in MapData.get_continent("sa")["territories"]:
		engine.state.territories[tid]["owner"] = 0
	engine.state.territories["alasca"]["owner"] = 0
	engine.state.reinforcements_free = 0
	engine.state.reinforcements_continent = {"sa": 2}
	engine.state.phase = WarTypes.Phase.REINFORCE

	# Tentar colocar bônus da América do Sul no Alasca deve falhar!
	var bad := engine.place_reinforcement(0, "alasca", 1)
	if bool(bad["ok"]):
		return "Permitiu alocar bônus da América do Sul fora do continente!"

	# Colocar no Brasil deve funcionar e consumir o bônus da SA
	var good := engine.place_reinforcement(0, "brasil", 2)
	if not bool(good["ok"]):
		return "Recusou alocar bônus da América do Sul no Brasil"
	if engine.state.get_continent_reinforcements_left("sa") != 0:
		return "Saldo de continente não zerou"
	return ""

func _test_occupation_ceiling() -> String:
	var engine := _make_2p_engine(30)
	engine.state.phase = WarTypes.Phase.ATTACK
	engine.state.reinforcements_free = 0
	engine.state.reinforcements_continent.clear()
	engine.state.territories["brasil"]["owner"] = 0
	engine.state.territories["brasil"]["troops"] = 12
	engine.state.territories["argentina"]["owner"] = 1
	engine.state.territories["argentina"]["troops"] = 1

	# Ataca até conquistar a Argentina
	var conquered := false
	for _i in range(30):
		var r := engine.attack(0, "brasil", "argentina", 3)
		if bool(r["ok"]) and bool(r["battle"]["conquered"]):
			conquered = true
			break
	if not conquered:
		return "Não conquistou Argentina com 12 vs 1 em 30 tentativas"

	var po := engine.state.pending_occupation
	if int(po["max"]) != 3:
		return "Teto clássico deveria ser 3, obtido %d" % int(po["max"])

	# Tentar mover 8 tropas deve ser limitado ao teto clássico de 3
	var occ := engine.occupy_territory(0, 8)
	if not bool(occ["ok"]) or int(occ["moved"]) != 3:
		return "Ocupação não aplicou teto de 3 (moveu %s)" % str(occ)
	if engine.state.get_troops("argentina") != 3:
		return "Argentina deveria ter 3 tropas após ocupação máxima"
	return ""

func _test_fortify_classic() -> String:
	var engine := _make_2p_engine(40)
	engine.state.phase = WarTypes.Phase.ATTACK
	engine.state.reinforcements_free = 0
	engine.state.reinforcements_continent.clear()
	engine.state.territories["argentina"]["owner"] = 0
	engine.state.territories["argentina"]["troops"] = 5
	engine.state.territories["brasil"]["owner"] = 0
	engine.state.territories["brasil"]["troops"] = 3
	engine.state.territories["colombia"]["owner"] = 0
	engine.state.territories["colombia"]["troops"] = 1
	engine.enter_fortify_phase(0)

	# Move 4 da Argentina -> Brasil (deixa 1 na Argentina)
	var m1 := engine.fortify(0, "argentina", "brasil", 4)
	if not bool(m1["ok"]) or int(m1["moved"]) != 4:
		return "Primeiro remanejamento falhou"
	# No Brasil havia 3 tropas (2 excedentes) + 4 recém-chegadas.
	# Apenas as 2 excedentes originais podem avançar para a Colômbia neste turno!
	if engine.state.get_movable_troops("brasil") != 2:
		return "Esperado 2 tropas móveis no Brasil, obtido %d" % engine.state.get_movable_troops("brasil")

	var m2 := engine.fortify(0, "brasil", "colombia", 5)
	if not bool(m2["ok"]) or int(m2["moved"]) != 2:
		return "Segundo remanejamento deveria limitar a 2 tropas não-movidas, moveu %s" % str(m2)
	if engine.state.get_movable_troops("colombia") != 0:
		return "Tropas recém-chegadas à Colômbia não deveriam poder mover novamente"
	return ""

func _test_objectives() -> String:
	var all := ObjectiveSystem.get_all_objectives()
	if all.size() != 14:
		return "Esperado 14 objetivos clássicos, obtido %d" % all.size()

	var engine := _make_3p_engine(50)
	# Jogador 0 tem objetivo de destruir cor do Jogador 2 (green)
	engine.state.players[0]["objective"] = {
		"id": "destroy_green",
		"type": "destroy_color",
		"target_color": "green",
		"description": "Destruir Verde",
	}
	# Mas Jogador 1 elimina Jogador 2 -> objetivo do Jogador 0 deve virar 24 territórios!
	engine.state.players[2]["eliminated"] = true
	engine.state.players[2]["eliminated_by"] = 1
	var converted := ObjectiveSystem.handle_player_eliminated(engine.state, 2, 1)
	if not (0 in converted):
		return "Fallback de destruição de cor não converteu objetivo do jogador 0"
	if str(engine.state.players[0]["objective"]["type"]) != "territory_count":
		return "Objetivo convertido deveria ser territory_count (24)"
	return ""

func _test_save_load() -> String:
	var engine := _make_3p_engine(60)
	engine.place_reinforcement(0, engine.state.get_player_territories(0)[0], 2)
	var test_path := "user://test_war_save.json"
	if not SaveManager.save_game(engine.state, test_path):
		return "Falha ao gravar save JSON"
	var loaded := SaveManager.load_game(test_path)
	SaveManager.delete_save(test_path)
	if loaded == null:
		return "Falha ao carregar save JSON"
	if loaded.turn_number != engine.state.turn_number or loaded.reinforcements_free != engine.state.reinforcements_free:
		return "Estado carregado diverge do original"
	for tid in MapData.get_territory_ids():
		if loaded.get_owner(tid) != engine.state.get_owner(tid) or loaded.get_troops(tid) != engine.state.get_troops(tid):
			return "Território %s divergiu após load" % tid
	return ""

func _test_player_modes_and_privacy() -> String:
	# 1. Modo Espectador (0 humanos)
	var spec := RulesEngine.new(70)
	spec.start_new_game({
		"players": [
			{"name": "IA 1", "color": "red", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "IA 2", "color": "blue", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	})
	if not spec.state.is_spectator_mode() or spec.state.is_hotseat_mode():
		return "Flags incorretas no modo espectador"
	if not spec.state.get_hud_subject_player().is_empty():
		return "HUD subject deveria ser vazio no modo espectador"

	# 2. Modo Solo (1 humano)
	var solo := _make_2p_engine(71)
	if solo.state.is_spectator_mode() or solo.state.is_hotseat_mode():
		return "Flags incorretas no modo solo"
	solo.state.current_player_index = 1 # turno do bot
	if int(solo.state.get_hud_subject_player().get("id", -1)) != 0:
		return "No modo solo, HUD subject deve continuar sendo o humano durante turno da IA"

	# 3. Modo Hotseat (2 humanos + 1 bot)
	var hot := RulesEngine.new(72)
	hot.start_new_game({
		"players": [
			{"name": "Ana", "color": "red", "is_bot": false, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bruno", "color": "blue", "is_bot": false, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Verde", "color": "green", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	})
	if not hot.state.is_hotseat_mode() or hot.state.is_spectator_mode():
		return "Flags incorretas no modo hotseat"
	if int(hot.state.get_hud_subject_player().get("id", -1)) != 0:
		return "No turno de Ana, HUD subject deveria ser Ana (id 0)"
	hot.state.current_player_index = 1
	if int(hot.state.get_hud_subject_player().get("id", -1)) != 1:
		return "No turno de Bruno, HUD subject deveria ser Bruno (id 1)"
	hot.state.current_player_index = 2
	if not hot.state.get_hud_subject_player().is_empty():
		return "Durante turno de IA em hotseat, HUD subject deveria ser vazio para proteger privacidade"

	# Verifica privacidade de log ao converter objetivo de eliminação em hotseat
	hot.state.players[0]["objective"] = {
		"id": "destroy_green",
		"type": "destroy_color",
		"target_color": "green",
		"description": "Destruir Verde",
	}
	hot._handle_elimination(2, 1)
	var last_log := str(hot.state.combat_log[-1]["text"])
	if last_log.find("Seu objetivo") != -1 or last_log.find("Ana") != -1:
		return "Log de eliminação em hotseat vazou identidade do jogador: %s" % last_log
	if last_log.find("Um jogador teve seu objetivo secreto atualizado") == -1:
		return "Log neutro de atualização de objetivo não encontrado em hotseat: %s" % last_log

	return ""

func _test_ai_simulations() -> String:
	var scenarios := [
		{"count": 2, "mode": WarTypes.WinMode.SECRET_OBJECTIVES, "seed": 101},
		{"count": 4, "mode": WarTypes.WinMode.SECRET_OBJECTIVES, "seed": 202},
		{"count": 6, "mode": WarTypes.WinMode.SECRET_OBJECTIVES, "seed": 303},
		{"count": 3, "mode": WarTypes.WinMode.TOTAL_DOMINATION, "seed": 404},
	]
	var diffs := [WarTypes.AIDifficulty.EASY, WarTypes.AIDifficulty.MEDIUM, WarTypes.AIDifficulty.HARD]

	for sc in scenarios:
		var engine := RulesEngine.new(int(sc["seed"]))
		var players_cfg: Array = []
		for i in range(int(sc["count"])):
			players_cfg.append({
				"name": "Bot %d" % (i + 1),
				"color": WarTypes.COLOR_IDS[i],
				"is_bot": true,
				"difficulty": diffs[i % 3],
			})
		engine.start_new_game({"players": players_cfg, "win_mode": int(sc["mode"])})

		var max_actions := 18000
		var actions := 0
		var attacks_in_turn := 0
		var fortifies_in_turn := 0
		var last_active := -1

		while engine.state.phase != WarTypes.Phase.GAME_OVER and actions < max_actions:
			actions += 1
			var pid := engine.state.get_active_player_id()
			if pid != last_active:
				last_active = pid
				attacks_in_turn = 0
				fortifies_in_turn = 0

			if engine.can_trade_cards(pid):
				var trade := AIStrategy.choose_card_trade(engine, pid)
				if not trade.is_empty():
					var tr := engine.trade_cards(pid, trade)
					if not bool(tr["ok"]):
						return "Bot falhou ao trocar cartas: %s" % str(tr)
					continue

			if engine.state.get_total_reinforcements_left() > 0:
				var reinf := AIStrategy.choose_reinforcement(engine, pid)
				var rr := engine.place_reinforcement(pid, str(reinf["territory_id"]), int(reinf["amount"]))
				if not bool(rr["ok"]):
					return "Bot falhou ao reforçar: %s" % str(rr)
				continue

			if engine.state.has_pending_occupation():
				var amt := AIStrategy.choose_occupation(engine, pid)
				var oc := engine.occupy_territory(pid, amt)
				if not bool(oc["ok"]):
					return "Bot falhou ao ocupar: %s" % str(oc)
				continue

			if engine.state.phase == WarTypes.Phase.ATTACK:
				if attacks_in_turn < 40:
					var atk := AIStrategy.choose_attack(engine, pid)
					if not atk.is_empty():
						attacks_in_turn += 1
						var ar := engine.attack(pid, str(atk["from"]), str(atk["to"]), int(atk["dice"]))
						if not bool(ar["ok"]):
							return "Bot falhou ao atacar: %s" % str(ar)
						continue
				var ef := engine.enter_fortify_phase(pid)
				if not bool(ef["ok"]):
					return "Bot falhou ao entrar em fortify: %s" % str(ef)
				continue

			if engine.state.phase == WarTypes.Phase.FORTIFY:
				if fortifies_in_turn < 10:
					var ft := AIStrategy.choose_fortify(engine, pid)
					if not ft.is_empty():
						fortifies_in_turn += 1
						engine.fortify(pid, str(ft["from"]), str(ft["to"]), int(ft["amount"]))
						continue
				var et := engine.end_turn(pid)
				if not bool(et["ok"]):
					return "Bot falhou ao encerrar turno: %s" % str(et)
				continue

		if engine.state.phase != WarTypes.Phase.GAME_OVER or engine.state.winner_id < 0:
			return "Simulação (%d bots, modo %d) não terminou em %d ações (turno %d)" % [
				sc["count"], sc["mode"], max_actions, engine.state.turn_number]

	return ""

func _make_2p_engine(seed_val: int) -> RulesEngine:
	var e := RulesEngine.new(seed_val)
	e.start_new_game({
		"players": [
			{"name": "Você", "color": "red", "is_bot": false, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Azul", "color": "blue", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	})
	return e

func _make_3p_engine(seed_val: int) -> RulesEngine:
	var e := RulesEngine.new(seed_val)
	e.start_new_game({
		"players": [
			{"name": "Você", "color": "red", "is_bot": false, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Azul", "color": "blue", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Verde", "color": "green", "is_bot": true, "difficulty": WarTypes.AIDifficulty.HARD},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	})
	return e
