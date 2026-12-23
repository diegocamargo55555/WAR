class_name CardSystem
extends RefCounted

const JOKER_COUNT: int = 2

# Progressão clássica do War: 4, 6, 8, 10, 12, 15, 20, 25, 30...
static func get_trade_value(completed_trades: int) -> int:
	match completed_trades:
		0:
			return 4
		1:
			return 6
		2:
			return 8
		3:
			return 10
		4:
			return 12
		5:
			return 15
		_:
			return 15 + (completed_trades - 5) * 5

static func create_deck(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	var ids := MapData.get_territory_ids()
	var symbols := [WarTypes.CardSymbol.TRIANGLE, WarTypes.CardSymbol.SQUARE, WarTypes.CardSymbol.CIRCLE]
	for i in range(ids.size()):
		var tid := ids[i]
		deck.append({
			"id": tid,
			"territory_id": tid,
			"name": MapData.get_territory(tid)["name"],
			"symbol": symbols[i % 3],
		})
	for j in range(JOKER_COUNT):
		deck.append({
			"id": "joker_%d" % j,
			"territory_id": "",
			"name": "Coringa",
			"symbol": WarTypes.CardSymbol.JOKER,
		})
	shuffle_array(deck, rng)
	return deck

static func shuffle_array(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func is_valid_set(cards: Array) -> bool:
	if cards.size() != 3:
		return false
	var non_jokers: Array[int] = []
	var jokers := 0
	for c in cards:
		var sym := int(c["symbol"])
		if sym == WarTypes.CardSymbol.JOKER:
			jokers += 1
		else:
			non_jokers.append(sym)
	if jokers >= 2:
		return true
	if jokers == 1:
		# Com 1 coringa, qualquer par (igual ou diferente) forma trinca válida
		return true
	# Sem coringa: 3 iguais ou 3 diferentes
	var a := non_jokers[0]
	var b := non_jokers[1]
	var c_sym := non_jokers[2]
	if a == b and b == c_sym:
		return true
	if a != b and b != c_sym and a != c_sym:
		return true
	return false

# Retorna todas as combinações válidas de 3 índices na mão
static func find_valid_sets(hand: Array) -> Array[Array]:
	var sets: Array[Array] = []
	var n := hand.size()
	if n < 3:
		return sets
	for i in range(n - 2):
		for j in range(i + 1, n - 1):
			for k in range(j + 1, n):
				var trio := [hand[i], hand[j], hand[k]]
				if is_valid_set(trio):
					sets.append([i, j, k])
	return sets

# Escolhe a melhor combinação para um jogador (prioriza cartas de territórios próprios para bônus +2 e evita gastar coringa à toa)
static func pick_best_set(hand: Array, owned_territories: Dictionary) -> Array:
	var sets := find_valid_sets(hand)
	if sets.is_empty():
		return []
	var best_set: Array = sets[0]
	var best_score := -999
	for s in sets:
		var score := 0
		for idx in s:
			var card: Dictionary = hand[idx]
			var tid: String = str(card.get("territory_id", ""))
			if tid != "" and owned_territories.has(tid):
				score += 10
			if int(card.get("symbol", 0)) == WarTypes.CardSymbol.JOKER:
				score -= 4
		if score > best_score:
			best_score = score
			best_set = s
	return best_set
