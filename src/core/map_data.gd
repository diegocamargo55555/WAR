class_name MapData
extends RefCounted

# Tabuleiro 24.0 x 13.0 (X: oeste->leste, Y: norte->sul mapeado para Z no 3D)
const BOARD_WIDTH: float = 24.0
const BOARD_HEIGHT: float = 13.0
const TILE_INSET: float = 0.045

const CONTINENTS: Dictionary = {
	"sa": {
		"id": "sa",
		"name": "América do Sul",
		"bonus": 2,
		"tint": Color(0.26, 0.72, 0.42, 1.0),
		"territories": ["colombia", "brasil", "chile", "argentina"],
	},
	"na": {
		"id": "na",
		"name": "América do Norte",
		"bonus": 5,
		"tint": Color(0.86, 0.62, 0.24, 1.0),
		"territories": ["alasca", "mackenzie", "vancouver", "ottawa", "labrador", "california", "nova_york", "mexico", "groenlandia"],
	},
	"eu": {
		"id": "eu",
		"name": "Europa",
		"bonus": 5,
		"tint": Color(0.32, 0.56, 0.86, 1.0),
		"territories": ["islandia", "inglaterra", "suecia", "alemanha", "franca", "polonia", "moscou"],
	},
	"af": {
		"id": "af",
		"name": "África",
		"bonus": 3,
		"tint": Color(0.76, 0.44, 0.24, 1.0),
		"territories": ["argelia", "egito", "sudao", "congo", "africa_do_sul", "madagascar"],
	},
	"as": {
		"id": "as",
		"name": "Ásia",
		"bonus": 7,
		"tint": Color(0.74, 0.30, 0.48, 1.0),
		"territories": ["oriente_medio", "aral", "omsk", "dudinka", "siberia", "vladivostok", "tchita", "mongolia", "china", "india", "vietna", "japao"],
	},
	"oc": {
		"id": "oc",
		"name": "Oceania",
		"bonus": 2,
		"tint": Color(0.56, 0.36, 0.78, 1.0),
		"territories": ["sumatra", "borneu", "nova_guine", "australia"],
	},
}

# Conexões marítimas (para desenhar arcos tracejados 3D sobre o oceano)
const SEA_ROUTES: Array = [
	["alasca", "vladivostok", true],  # wrap-around transpacífico
	["mackenzie", "groenlandia", false],
	["labrador", "groenlandia", false],
	["groenlandia", "islandia", false],
	["islandia", "inglaterra", false],
	["inglaterra", "suecia", false],
	["inglaterra", "alemanha", false],
	["inglaterra", "franca", false],
	["brasil", "argelia", false],
	["franca", "argelia", false],
	["franca", "egito", false],
	["polonia", "egito", false],
	["polonia", "oriente_medio", false],
	["sudao", "madagascar", false],
	["africa_do_sul", "madagascar", false],
	["vladivostok", "japao", false],
	["china", "japao", false],
	["india", "sumatra", false],
	["vietna", "borneu", false],
	["sumatra", "australia", false],
	["borneu", "australia", false],
	["borneu", "nova_guine", false],
	["nova_guine", "australia", false],
]

static var _territories_cache: Dictionary = {}
static var _territory_ids_cache: Array[String] = []

static func get_territories() -> Dictionary:
	if _territories_cache.is_empty():
		_build_territories()
	return _territories_cache

static func get_territory_ids() -> Array[String]:
	if _territory_ids_cache.is_empty():
		get_territories()
	return _territory_ids_cache

static func get_territory(id: String) -> Dictionary:
	return get_territories().get(id, {})

static func get_continent(id: String) -> Dictionary:
	return CONTINENTS.get(id, {})

static func get_continent_ids() -> Array[String]:
	return ["sa", "na", "eu", "af", "as", "oc"]

static func are_adjacent(a: String, b: String) -> bool:
	var t := get_territory(a)
	if t.is_empty():
		return false
	return b in t["neighbors"]

static func get_neighbors(id: String) -> Array[String]:
	var t := get_territory(id)
	if t.is_empty():
		return []
	var result: Array[String] = []
	for n in t["neighbors"]:
		result.append(str(n))
	return result

static func _add(id: String, display_name: String, continent: String, neighbors: Array, center: Vector2, raw_pts: Array) -> void:
	var poly := PackedVector2Array()
	for p in raw_pts:
		poly.append(Vector2(p[0], p[1]))
	var neighbors_typed: Array[String] = []
	for n in neighbors:
		neighbors_typed.append(str(n))
	_territories_cache[id] = {
		"id": id,
		"name": display_name,
		"continent": continent,
		"neighbors": neighbors_typed,
		"center": center,
		"polygon": poly,
	}
	_territory_ids_cache.append(id)

static func _build_territories() -> void:
	_territories_cache.clear()
	_territory_ids_cache.clear()

	# ==================== AMÉRICA DO NORTE (9) ====================
	_add("alasca", "Alasca", "na",
		["mackenzie", "vancouver", "vladivostok"],
		Vector2(-10.4, -4.0),
		[[-11.4, -4.7], [-9.4, -4.8], [-9.4, -3.2], [-10.6, -3.2], [-11.4, -3.6]])

	_add("mackenzie", "Mackenzie", "na",
		["alasca", "vancouver", "ottawa", "groenlandia"],
		Vector2(-8.1, -4.05),
		[[-9.4, -4.8], [-6.8, -4.9], [-6.6, -3.2], [-9.4, -3.2]])

	_add("vancouver", "Vancouver", "na",
		["alasca", "mackenzie", "ottawa", "california"],
		Vector2(-9.25, -2.5),
		[[-10.6, -3.2], [-8.0, -3.2], [-8.0, -1.8], [-10.3, -1.8]])

	_add("ottawa", "Ottawa", "na",
		["mackenzie", "vancouver", "labrador", "california", "nova_york"],
		Vector2(-7.25, -2.5),
		[[-8.0, -3.2], [-6.6, -3.2], [-6.3, -1.8], [-8.0, -1.8]])

	_add("labrador", "Labrador", "na",
		["ottawa", "nova_york", "groenlandia"],
		Vector2(-5.75, -2.6),
		[[-6.6, -3.2], [-5.2, -3.4], [-4.9, -2.0], [-6.3, -1.8]])

	_add("california", "Califórnia", "na",
		["vancouver", "ottawa", "nova_york", "mexico"],
		Vector2(-8.75, -1.05),
		[[-10.3, -1.8], [-7.4, -1.8], [-7.6, -0.3], [-9.6, -0.3]])

	_add("nova_york", "Nova York", "na",
		["ottawa", "labrador", "california", "mexico"],
		Vector2(-6.35, -1.15),
		[[-7.4, -1.8], [-4.9, -2.0], [-5.4, -0.5], [-7.6, -0.3]])

	_add("mexico", "México", "na",
		["california", "nova_york", "colombia"],
		Vector2(-8.2, 0.25),
		[[-9.6, -0.3], [-6.8, -0.4], [-7.0, 0.9], [-8.5, 0.9], [-9.5, 0.3]])

	_add("groenlandia", "Groenlândia", "na",
		["mackenzie", "labrador", "islandia"],
		Vector2(-4.55, -4.8),
		[[-5.6, -5.6], [-3.5, -5.7], [-3.4, -4.1], [-5.0, -3.8], [-5.8, -4.6]])

	# ==================== AMÉRICA DO SUL (4) ====================
	_add("colombia", "Colômbia", "sa",
		["mexico", "brasil", "chile"],
		Vector2(-7.15, 1.55),
		[[-8.0, 0.9], [-6.8, 0.9], [-6.0, 1.5], [-6.6, 2.2], [-8.2, 2.0]])

	_add("brasil", "Brasil", "sa",
		["colombia", "chile", "argentina", "argelia"],
		Vector2(-5.55, 2.9),
		[[-6.0, 1.5], [-4.4, 2.2], [-4.7, 3.8], [-6.4, 4.0], [-6.6, 2.2]])

	_add("chile", "Chile", "sa",
		["colombia", "brasil", "argentina"],
		Vector2(-7.35, 3.1),
		[[-8.2, 2.0], [-6.6, 2.2], [-6.4, 4.0], [-7.5, 4.2], [-8.3, 3.2]])

	_add("argentina", "Argentina", "sa",
		["brasil", "chile"],
		Vector2(-6.45, 4.8),
		[[-7.5, 4.2], [-6.4, 4.0], [-5.2, 4.1], [-6.2, 5.6], [-7.3, 5.5]])

	# ==================== EUROPA (7) ====================
	_add("islandia", "Islândia", "eu",
		["groenlandia", "inglaterra"],
		Vector2(-2.05, -4.6),
		[[-2.7, -5.0], [-1.4, -5.0], [-1.4, -4.2], [-2.6, -4.2]])

	_add("inglaterra", "Inglaterra", "eu",
		["islandia", "suecia", "alemanha", "franca"],
		Vector2(-1.65, -2.9),
		[[-2.3, -3.5], [-1.1, -3.5], [-1.0, -2.3], [-2.2, -2.3]])

	_add("suecia", "Suécia", "eu",
		["inglaterra", "moscou"],
		Vector2(0.5, -4.35),
		[[-0.3, -5.2], [1.3, -5.2], [1.3, -3.5], [-0.3, -3.5]])

	_add("alemanha", "Alemanha", "eu",
		["inglaterra", "franca", "polonia"],
		Vector2(0.05, -2.45),
		[[-0.5, -3.0], [0.6, -3.0], [0.6, -1.9], [-0.5, -1.9]])

	_add("franca", "França", "eu",
		["inglaterra", "alemanha", "polonia", "argelia", "egito"],
		Vector2(-0.65, -1.45),
		[[-1.9, -1.9], [0.6, -1.9], [0.6, -1.0], [-1.9, -1.0]])

	_add("polonia", "Polônia", "eu",
		["alemanha", "franca", "moscou", "egito", "oriente_medio"],
		Vector2(1.2, -2.05),
		[[0.6, -3.0], [1.8, -3.0], [1.8, -1.1], [0.6, -1.1]])

	_add("moscou", "Moscou", "eu",
		["suecia", "polonia", "oriente_medio", "aral", "omsk"],
		Vector2(2.4, -3.5),
		[[1.3, -5.2], [3.1, -5.2], [3.1, -1.5], [1.8, -1.5], [1.8, -3.5], [1.3, -3.5]])

	# ==================== ÁFRICA (6) ====================
	_add("argelia", "Argélia", "af",
		["brasil", "franca", "egito", "sudao", "congo"],
		Vector2(-0.95, 1.25),
		[[-2.2, 0.3], [0.2, 0.3], [0.2, 2.2], [-1.8, 2.2], [-2.3, 1.3]])

	_add("egito", "Egito", "af",
		["franca", "polonia", "argelia", "sudao", "oriente_medio"],
		Vector2(1.15, 0.9),
		[[0.2, 0.3], [2.1, 0.3], [2.1, 1.5], [0.2, 1.5]])

	_add("sudao", "Sudão", "af",
		["argelia", "egito", "congo", "africa_do_sul", "madagascar"],
		Vector2(1.1, 2.55),
		[[0.2, 1.5], [2.2, 1.5], [1.8, 3.6], [0.2, 3.6]])

	_add("congo", "Congo", "af",
		["argelia", "sudao", "africa_do_sul"],
		Vector2(-0.5, 2.9),
		[[-1.2, 2.2], [0.2, 2.2], [0.2, 3.6], [-1.1, 3.6]])

	_add("africa_do_sul", "África do Sul", "af",
		["congo", "sudao", "madagascar"],
		Vector2(0.25, 4.45),
		[[-1.1, 3.6], [1.6, 3.6], [1.0, 5.4], [-0.4, 5.4]])

	_add("madagascar", "Madagascar", "af",
		["sudao", "africa_do_sul"],
		Vector2(2.45, 4.25),
		[[2.1, 3.5], [2.9, 3.5], [2.7, 5.0], [2.0, 5.0]])

	# ==================== ÁSIA (12) ====================
	_add("oriente_medio", "Oriente Médio", "as",
		["polonia", "moscou", "egito", "aral", "india"],
		Vector2(3.15, -0.25),
		[[2.1, -1.5], [4.2, -1.5], [4.2, 1.0], [2.1, 1.0]])

	_add("aral", "Aral", "as",
		["moscou", "omsk", "china", "india", "oriente_medio"],
		Vector2(3.95, -2.25),
		[[3.1, -3.0], [4.8, -3.0], [4.8, -1.5], [3.1, -1.5]])

	_add("omsk", "Omsk", "as",
		["moscou", "aral", "china", "mongolia", "dudinka"],
		Vector2(4.35, -4.1),
		[[3.1, -5.2], [5.6, -5.2], [5.6, -3.0], [3.1, -3.0]])

	_add("dudinka", "Dudinka", "as",
		["omsk", "mongolia", "tchita", "siberia"],
		Vector2(6.6, -4.6),
		[[5.6, -5.2], [7.6, -5.2], [7.6, -4.0], [5.6, -4.0]])

	_add("siberia", "Sibéria", "as",
		["dudinka", "tchita", "vladivostok"],
		Vector2(8.5, -4.6),
		[[7.6, -5.2], [9.4, -5.2], [9.4, -4.0], [7.6, -4.0]])

	_add("vladivostok", "Vladivostok", "as",
		["siberia", "tchita", "china", "alasca", "japao"],
		Vector2(10.25, -4.05),
		[[9.4, -5.2], [11.3, -5.0], [11.1, -3.0], [9.1, -3.0], [9.1, -4.0], [9.4, -4.0]])

	_add("tchita", "Tchita", "as",
		["dudinka", "siberia", "vladivostok", "china", "mongolia"],
		Vector2(8.15, -3.5),
		[[7.2, -4.0], [9.1, -4.0], [9.1, -3.0], [7.2, -3.0]])

	_add("mongolia", "Mongólia", "as",
		["omsk", "dudinka", "tchita", "china"],
		Vector2(6.4, -3.5),
		[[5.6, -4.0], [7.2, -4.0], [7.2, -3.0], [5.6, -3.0]])

	_add("china", "China", "as",
		["aral", "omsk", "mongolia", "tchita", "vladivostok", "india", "vietna", "japao"],
		Vector2(7.4, -2.25),
		[[4.8, -3.0], [10.1, -3.0], [9.8, -1.5], [4.8, -1.5]])

	_add("india", "Índia", "as",
		["oriente_medio", "aral", "china", "vietna", "sumatra"],
		Vector2(5.5, -0.25),
		[[4.2, -1.5], [6.8, -1.5], [6.8, 1.0], [4.2, 1.0]])

	_add("vietna", "Vietnã", "as",
		["india", "china", "borneu"],
		Vector2(7.7, -0.2),
		[[6.8, -1.5], [8.7, -1.5], [8.4, 1.2], [6.8, 1.0]])

	_add("japao", "Japão", "as",
		["vladivostok", "china"],
		Vector2(10.9, -1.85),
		[[10.5, -2.6], [11.4, -2.5], [11.2, -1.1], [10.4, -1.3]])

	# ==================== OCEANIA (4) ====================
	_add("sumatra", "Sumatra", "oc",
		["india", "australia"],
		Vector2(6.1, 2.85),
		[[5.3, 2.3], [6.9, 2.4], [6.8, 3.4], [5.4, 3.3]])

	_add("borneu", "Bornéu", "oc",
		["vietna", "nova_guine", "australia"],
		Vector2(8.3, 2.55),
		[[7.5, 2.0], [9.1, 2.0], [9.0, 3.1], [7.6, 3.1]])

	_add("nova_guine", "Nova Guiné", "oc",
		["borneu", "australia"],
		Vector2(10.5, 3.05),
		[[9.7, 2.5], [11.3, 2.6], [11.2, 3.6], [9.8, 3.5]])

	_add("australia", "Austrália", "oc",
		["sumatra", "borneu", "nova_guine"],
		Vector2(8.75, 4.7),
		[[7.1, 3.9], [10.3, 3.9], [10.6, 5.4], [7.3, 5.5], [6.9, 4.6]])
