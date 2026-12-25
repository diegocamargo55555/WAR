class_name GameState
extends RefCounted

var turn_number: int = 1
var current_player_index: int = 0
var phase: int = WarTypes.Phase.REINFORCE
var win_mode: int = WarTypes.WinMode.SECRET_OBJECTIVES
var winner_id: int = -1
var winner_reason: String = ""

# Lista de jogadores: {id, name, color, is_bot, difficulty, eliminated, eliminated_by, cards, objective, stats}
var players: Array[Dictionary] = []

# Por territory_id: {owner: int, troops: int, arrived_this_fortify: int}
var territories: Dictionary = {}

# Reforços pendentes do jogador ativo
var reinforcements_free: int = 0
var reinforcements_continent: Dictionary = {} # continent_id -> int

# Estado de turno
var conquered_this_turn: bool = false
var pending_occupation: Dictionary = {} # {} ou {from, to, min, max, dice_used}

# Cartas
var deck: Array[Dictionary] = []
var discard_pile: Array[Dictionary] = []
var completed_trades: int = 0

# Log estruturado de eventos/combate
# Cada entrada: {turn, category ("combat"|"conquest"|"system"), text, bbcode}
var combat_log: Array[Dictionary] = []

func get_active_player() -> Dictionary:
	if current_player_index >= 0 and current_player_index < players.size():
		return players[current_player_index]
	return {}

func get_active_player_id() -> int:
	var p := get_active_player()
	return int(p.get("id", -1))

func get_player(player_id: int) -> Dictionary:
	for p in players:
		if int(p["id"]) == player_id:
			return p
	return {}

func get_player_by_color(color_id: String) -> Dictionary:
	for p in players:
		if str(p["color"]) == color_id:
			return p
	return {}

func get_human_player() -> Dictionary:
	for p in players:
		if not bool(p["is_bot"]):
			return p
	return {}

func get_human_players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in players:
		if not bool(p["is_bot"]):
			out.append(p)
	return out

func get_alive_human_players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in players:
		if not bool(p["is_bot"]) and not bool(p["eliminated"]):
			out.append(p)
	return out

func get_human_count() -> int:
	return get_human_players().size()

func is_hotseat_mode() -> bool:
	return get_human_count() >= 2

func is_spectator_mode() -> bool:
	return get_human_count() == 0

func get_hud_subject_player() -> Dictionary:
	var humans := get_human_players()
	if humans.is_empty():
		return {}
	if humans.size() == 1:
		return humans[0]
	var active := get_active_player()
	if not active.is_empty() and not bool(active["is_bot"]) and not bool(active["eliminated"]):
		return active
	return {}

func get_owner(territory_id: String) -> int:
	if territories.has(territory_id):
		return int(territories[territory_id]["owner"])
	return -1

func get_troops(territory_id: String) -> int:
	if territories.has(territory_id):
		return int(territories[territory_id]["troops"])
	return 0

func get_movable_troops(territory_id: String) -> int:
	if not territories.has(territory_id):
		return 0
	var t: Dictionary = territories[territory_id]
	var total := int(t["troops"])
	var movable := int(t.get("movable_this_fortify", 0))
	return maxi(0, mini(total - 1, movable))

func get_player_territories(player_id: int) -> Array[String]:
	var out: Array[String] = []
	for tid in MapData.get_territory_ids():
		if get_owner(tid) == player_id:
			out.append(tid)
	return out

func get_player_total_troops(player_id: int) -> int:
	var total := 0
	for tid in MapData.get_territory_ids():
		if get_owner(tid) == player_id:
			total += get_troops(tid)
	return total

func get_player_continents(player_id: int) -> Array[String]:
	var owned: Array[String] = []
	for cid in MapData.get_continent_ids():
		var cdata := MapData.get_continent(cid)
		var owns_all := true
		for tid in cdata["territories"]:
			if get_owner(str(tid)) != player_id:
				owns_all = false
				break
		if owns_all:
			owned.append(cid)
	return owned

func get_total_reinforcements_left() -> int:
	var total := reinforcements_free
	for cid in reinforcements_continent.keys():
		total += int(reinforcements_continent[cid])
	return total

func get_continent_reinforcements_left(continent_id: String) -> int:
	return int(reinforcements_continent.get(continent_id, 0))

func get_max_placeable_on(player_id: int, territory_id: String) -> int:
	if get_owner(territory_id) != player_id:
		return 0
	var tinfo := MapData.get_territory(territory_id)
	if tinfo.is_empty():
		return 0
	var cid := str(tinfo["continent"])
	return reinforcements_free + get_continent_reinforcements_left(cid)

func get_alive_players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in players:
		if not bool(p["eliminated"]):
			out.append(p)
	return out

func has_pending_occupation() -> bool:
	return not pending_occupation.is_empty()

func to_dict() -> Dictionary:
	return {
		"version": 1,
		"turn_number": turn_number,
		"current_player_index": current_player_index,
		"phase": phase,
		"win_mode": win_mode,
		"winner_id": winner_id,
		"winner_reason": winner_reason,
		"players": players.duplicate(true),
		"territories": territories.duplicate(true),
		"reinforcements_free": reinforcements_free,
		"reinforcements_continent": reinforcements_continent.duplicate(true),
		"conquered_this_turn": conquered_this_turn,
		"pending_occupation": pending_occupation.duplicate(true),
		"deck": deck.duplicate(true),
		"discard_pile": discard_pile.duplicate(true),
		"completed_trades": completed_trades,
		"combat_log": combat_log.slice(maxi(0, combat_log.size() - 250)),
	}

static func from_dict(data: Dictionary) -> GameState:
	var s := GameState.new()
	s.turn_number = int(data.get("turn_number", 1))
	s.current_player_index = int(data.get("current_player_index", 0))
	s.phase = int(data.get("phase", WarTypes.Phase.REINFORCE))
	s.win_mode = int(data.get("win_mode", WarTypes.WinMode.SECRET_OBJECTIVES))
	s.winner_id = int(data.get("winner_id", -1))
	s.winner_reason = str(data.get("winner_reason", ""))

	s.players.clear()
	for p_raw in data.get("players", []):
		var p: Dictionary = p_raw.duplicate(true)
		p["id"] = int(p["id"])
		p["difficulty"] = int(p.get("difficulty", WarTypes.AIDifficulty.MEDIUM))
		p["eliminated_by"] = int(p.get("eliminated_by", -1))
		# Normaliza símbolos de cartas para int
		var cards_clean: Array = []
		for c in p.get("cards", []):
			var cd: Dictionary = c.duplicate(true)
			cd["symbol"] = int(cd.get("symbol", 0))
			cards_clean.append(cd)
		p["cards"] = cards_clean
		s.players.append(p)

	s.territories.clear()
	var t_raw: Dictionary = data.get("territories", {})
	for tid in t_raw.keys():
		var td: Dictionary = t_raw[tid]
		s.territories[str(tid)] = {
			"owner": int(td["owner"]),
			"troops": int(td["troops"]),
			"movable_this_fortify": int(td.get("movable_this_fortify", 0)),
		}

	s.reinforcements_free = int(data.get("reinforcements_free", 0))
	s.reinforcements_continent.clear()
	var rc_raw: Dictionary = data.get("reinforcements_continent", {})
	for cid in rc_raw.keys():
		s.reinforcements_continent[str(cid)] = int(rc_raw[cid])

	s.conquered_this_turn = bool(data.get("conquered_this_turn", false))
	s.pending_occupation = data.get("pending_occupation", {}).duplicate(true)
	if not s.pending_occupation.is_empty():
		s.pending_occupation["min"] = int(s.pending_occupation.get("min", 1))
		s.pending_occupation["max"] = int(s.pending_occupation.get("max", 1))
		s.pending_occupation["dice_used"] = int(s.pending_occupation.get("dice_used", 1))

	s.deck.clear()
	for c in data.get("deck", []):
		var cd: Dictionary = c.duplicate(true)
		cd["symbol"] = int(cd.get("symbol", 0))
		s.deck.append(cd)

	s.discard_pile.clear()
	for c in data.get("discard_pile", []):
		var cd: Dictionary = c.duplicate(true)
		cd["symbol"] = int(cd.get("symbol", 0))
		s.discard_pile.append(cd)

	s.completed_trades = int(data.get("completed_trades", 0))

	s.combat_log.clear()
	for entry in data.get("combat_log", []):
		var ed: Dictionary = entry.duplicate(true)
		ed["turn"] = int(ed.get("turn", 1))
		s.combat_log.append(ed)

	return s
