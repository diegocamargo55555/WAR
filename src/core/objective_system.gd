class_name ObjectiveSystem
extends RefCounted

# 14 objetivos clássicos do War
static func get_all_objectives() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		{
			"id": "conquer_na_af",
			"type": "continents",
			"continents": ["na", "af"],
			"extra_continent": false,
			"description": "Conquistar na totalidade a América do Norte e a África.",
		},
		{
			"id": "conquer_na_oc",
			"type": "continents",
			"continents": ["na", "oc"],
			"extra_continent": false,
			"description": "Conquistar na totalidade a América do Norte e a Oceania.",
		},
		{
			"id": "conquer_as_sa",
			"type": "continents",
			"continents": ["as", "sa"],
			"extra_continent": false,
			"description": "Conquistar na totalidade a Ásia e a América do Sul.",
		},
		{
			"id": "conquer_as_af",
			"type": "continents",
			"continents": ["as", "af"],
			"extra_continent": false,
			"description": "Conquistar na totalidade a Ásia e a África.",
		},
		{
			"id": "conquer_eu_sa_plus1",
			"type": "continents",
			"continents": ["eu", "sa"],
			"extra_continent": true,
			"description": "Conquistar na totalidade a Europa, a América do Sul e mais um continente à sua escolha.",
		},
		{
			"id": "conquer_eu_oc_plus1",
			"type": "continents",
			"continents": ["eu", "oc"],
			"extra_continent": true,
			"description": "Conquistar na totalidade a Europa, a Oceania e mais um continente à sua escolha.",
		},
		{
			"id": "conquer_24",
			"type": "territory_count",
			"count": 24,
			"min_troops": 1,
			"description": "Conquistar 24 territórios à sua escolha.",
		},
		{
			"id": "conquer_18_x2",
			"type": "territory_count",
			"count": 18,
			"min_troops": 2,
			"description": "Conquistar 18 territórios e ocupar cada um deles com pelo menos 2 exércitos.",
		},
	]
	for color_id in WarTypes.COLOR_IDS:
		var cname := WarTypes.color_name(color_id)
		list.append({
			"id": "destroy_%s" % color_id,
			"type": "destroy_color",
			"target_color": color_id,
			"description": "Destruir totalmente os exércitos da cor %s. Se já forem seus ou outro jogador destruí-los, conquistar 24 territórios." % cname,
		})
	return list

static func get_fallback_24_objective() -> Dictionary:
	return {
		"id": "conquer_24_fallback",
		"type": "territory_count",
		"count": 24,
		"min_troops": 1,
		"description": "Conquistar 24 territórios à sua escolha (objetivo alternativo ativado).",
	}

static func get_domination_objective() -> Dictionary:
	return {
		"id": "total_domination",
		"type": "domination",
		"description": "Conquistar todos os 42 territórios do mundo.",
	}

static func assign_objectives(players: Array, win_mode: int, rng: RandomNumberGenerator) -> void:
	if win_mode == WarTypes.WinMode.TOTAL_DOMINATION:
		for p in players:
			p["objective"] = get_domination_objective().duplicate(true)
		return

	var active_colors: Array[String] = []
	for p in players:
		active_colors.append(str(p["color"]))

	# Filtra objetivos de cores que não estão na partida
	var pool: Array[Dictionary] = []
	for obj in get_all_objectives():
		if obj["type"] == "destroy_color":
			if str(obj["target_color"]) in active_colors:
				pool.append(obj.duplicate(true))
		else:
			pool.append(obj.duplicate(true))

	CardSystem.shuffle_array(pool, rng)

	for p in players:
		var p_color: String = str(p["color"])
		var picked_idx := -1
		for i in range(pool.size()):
			var candidate: Dictionary = pool[i]
			if candidate["type"] == "destroy_color" and str(candidate["target_color"]) == p_color:
				continue
			picked_idx = i
			break
		if picked_idx >= 0:
			p["objective"] = pool[picked_idx]
			pool.remove_at(picked_idx)
		else:
			p["objective"] = get_fallback_24_objective().duplicate(true)

static func check_completed(state: GameState, player_id: int) -> bool:
	var player := state.get_player(player_id)
	if player.is_empty() or player["eliminated"]:
		return false
	var obj: Dictionary = player.get("objective", {})
	if obj.is_empty():
		return false

	var owned := state.get_player_territories(player_id)
	match str(obj["type"]):
		"domination":
			return owned.size() >= MapData.get_territory_ids().size()
		"territory_count":
			var req_count := int(obj.get("count", 24))
			var min_troops := int(obj.get("min_troops", 1))
			if min_troops <= 1:
				return owned.size() >= req_count
			var qualifying := 0
			for tid in owned:
				if state.get_troops(tid) >= min_troops:
					qualifying += 1
			return qualifying >= req_count
		"continents":
			var owned_continents := state.get_player_continents(player_id)
			var req_list: Array = obj.get("continents", [])
			for cid in req_list:
				if not (str(cid) in owned_continents):
					return false
			if bool(obj.get("extra_continent", false)):
				return owned_continents.size() >= req_list.size() + 1
			return true
		"destroy_color":
			var target_color := str(obj.get("target_color", ""))
			var target := state.get_player_by_color(target_color)
			if target.is_empty():
				return owned.size() >= 24
			return bool(target["eliminated"]) and int(target.get("eliminated_by", -1)) == player_id
	return false

# Converte objetivos de "destruir cor X" para "24 territórios" quando outro jogador elimina X
static func handle_player_eliminated(state: GameState, eliminated_player_id: int, eliminator_id: int) -> Array[int]:
	var converted_players: Array[int] = []
	var elim := state.get_player(eliminated_player_id)
	if elim.is_empty():
		return converted_players
	var elim_color := str(elim["color"])
	for p in state.players:
		var pid := int(p["id"])
		if bool(p["eliminated"]) or pid == eliminator_id:
			continue
		var obj: Dictionary = p.get("objective", {})
		if str(obj.get("type", "")) == "destroy_color" and str(obj.get("target_color", "")) == elim_color:
			p["objective"] = get_fallback_24_objective().duplicate(true)
			converted_players.append(pid)
	return converted_players

static func get_progress_text(state: GameState, player_id: int) -> String:
	var player := state.get_player(player_id)
	if player.is_empty():
		return ""
	var obj: Dictionary = player.get("objective", {})
	var owned := state.get_player_territories(player_id)
	match str(obj.get("type", "")):
		"domination":
			return "%d / %d territórios" % [owned.size(), MapData.get_territory_ids().size()]
		"territory_count":
			var req_count := int(obj.get("count", 24))
			var min_troops := int(obj.get("min_troops", 1))
			if min_troops <= 1:
				return "%d / %d territórios" % [owned.size(), req_count]
			var qualifying := 0
			for tid in owned:
				if state.get_troops(tid) >= min_troops:
					qualifying += 1
			return "%d / %d territórios com 2+ tropas" % [qualifying, req_count]
		"continents":
			var owned_conts := state.get_player_continents(player_id)
			var parts: Array[String] = []
			for cid in obj.get("continents", []):
				var cdata := MapData.get_continent(str(cid))
				var owned_in_c := 0
				for tid in cdata["territories"]:
					if state.get_owner(str(tid)) == player_id:
						owned_in_c += 1
				parts.append("%s (%d/%d)" % [cdata["name"], owned_in_c, cdata["territories"].size()])
			if bool(obj.get("extra_continent", false)):
				var extra_done := 0
				for oc in owned_conts:
					if not (oc in obj["continents"]):
						extra_done += 1
				parts.append("+1 extra (%d/1)" % mini(1, extra_done))
			return " | ".join(parts)
		"destroy_color":
			var target := state.get_player_by_color(str(obj.get("target_color", "")))
			if target.is_empty():
				return "%d / 24 territórios" % owned.size()
			var t_count := state.get_player_territories(int(target["id"])).size()
			return "%s: %d territórios restantes" % [WarTypes.color_name(str(target["color"])), t_count]
	return ""
