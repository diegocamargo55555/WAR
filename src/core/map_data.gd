class_name MapData
extends RefCounted

# Tabuleiro 24.0 x 13.0 (X: oeste->leste, Y: norte->sul mapeado para Z no 3D)
const BOARD_WIDTH: float = 25.6
const BOARD_HEIGHT: float = 12.8
const TILE_INSET: float = 0.004

# Cores dos continentes nos marcadores/callouts (idênticas à referência):
# América do Norte = Laranja | América do Sul = Verde | Europa = Ciano |
# África = Magenta/Rosa | Ásia = Amarelo | Oceania = Vermelho
const CONTINENTS: Dictionary = {
	"sa": {
		"id": "sa",
		"name": "América do Sul",
		"bonus": 2,
		"tint": Color(0.46, 0.78, 0.24, 1.0),
		"territories": ["colombia", "brasil", "chile", "argentina"],
	},
	"na": {
		"id": "na",
		"name": "América do Norte",
		"bonus": 5,
		"tint": Color(0.95, 0.44, 0.14, 1.0),
		"territories": ["alasca", "mackenzie", "vancouver", "ottawa", "labrador", "california", "nova_york", "mexico", "groenlandia"],
	},
	"eu": {
		"id": "eu",
		"name": "Europa",
		"bonus": 5,
		"tint": Color(0.14, 0.76, 0.88, 1.0),
		"territories": ["islandia", "inglaterra", "suecia", "alemanha", "franca", "polonia", "moscou"],
	},
	"af": {
		"id": "af",
		"name": "África",
		"bonus": 3,
		"tint": Color(0.92, 0.16, 0.56, 1.0),
		"territories": ["argelia", "egito", "sudao", "congo", "africa_do_sul", "madagascar"],
	},
	"as": {
		"id": "as",
		"name": "Ásia",
		"bonus": 7,
		"tint": Color(0.96, 0.80, 0.14, 1.0),
		"territories": ["oriente_medio", "aral", "omsk", "dudinka", "siberia", "vladivostok", "tchita", "mongolia", "china", "india", "vietna", "japao"],
	},
	"oc": {
		"id": "oc",
		"name": "Oceania",
		"bonus": 2,
		"tint": Color(0.90, 0.18, 0.22, 1.0),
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

	var shapes := WorldGeography.build_all_shapes()
	var defs := [
		# AMÉRICA DO NORTE (9)
		["alasca", "Alasca", "na", ["mackenzie", "vancouver", "vladivostok"]],
		["mackenzie", "Mackenzie", "na", ["alasca", "vancouver", "ottawa", "groenlandia"]],
		["vancouver", "Vancouver", "na", ["alasca", "mackenzie", "ottawa", "california"]],
		["ottawa", "Ottawa", "na", ["mackenzie", "vancouver", "labrador", "california", "nova_york"]],
		["labrador", "Labrador", "na", ["ottawa", "nova_york", "groenlandia"]],
		["california", "Califórnia", "na", ["vancouver", "ottawa", "nova_york", "mexico"]],
		["nova_york", "Nova York", "na", ["ottawa", "labrador", "california", "mexico"]],
		["mexico", "México", "na", ["california", "nova_york", "colombia"]],
		["groenlandia", "Groenlândia", "na", ["mackenzie", "labrador", "islandia"]],
		# AMÉRICA DO SUL (4)
		["colombia", "Colômbia", "sa", ["mexico", "brasil", "chile"]],
		["brasil", "Brasil", "sa", ["colombia", "chile", "argentina", "argelia"]],
		["chile", "Chile", "sa", ["colombia", "brasil", "argentina"]],
		["argentina", "Argentina", "sa", ["brasil", "chile"]],
		# EUROPA (7)
		["islandia", "Islândia", "eu", ["groenlandia", "inglaterra"]],
		["inglaterra", "Inglaterra", "eu", ["islandia", "suecia", "alemanha", "franca"]],
		["suecia", "Suécia", "eu", ["inglaterra", "moscou"]],
		["alemanha", "Alemanha", "eu", ["inglaterra", "franca", "polonia"]],
		["franca", "França", "eu", ["inglaterra", "alemanha", "polonia", "argelia", "egito"]],
		["polonia", "Polônia", "eu", ["alemanha", "franca", "moscou", "egito", "oriente_medio"]],
		["moscou", "Moscou", "eu", ["suecia", "polonia", "oriente_medio", "aral", "omsk"]],
		# ÁFRICA (6)
		["argelia", "Argélia", "af", ["brasil", "franca", "egito", "sudao", "congo"]],
		["egito", "Egito", "af", ["franca", "polonia", "argelia", "sudao", "oriente_medio"]],
		["sudao", "Sudão", "af", ["argelia", "egito", "congo", "africa_do_sul", "madagascar"]],
		["congo", "Congo", "af", ["argelia", "sudao", "africa_do_sul"]],
		["africa_do_sul", "África do Sul", "af", ["congo", "sudao", "madagascar"]],
		["madagascar", "Madagascar", "af", ["sudao", "africa_do_sul"]],
		# ÁSIA (12)
		["oriente_medio", "Oriente Médio", "as", ["polonia", "moscou", "egito", "aral", "india"]],
		["aral", "Aral", "as", ["moscou", "omsk", "china", "india", "oriente_medio"]],
		["omsk", "Omsk", "as", ["moscou", "aral", "china", "mongolia", "dudinka"]],
		["dudinka", "Dudinka", "as", ["omsk", "mongolia", "tchita", "siberia"]],
		["siberia", "Sibéria", "as", ["dudinka", "tchita", "vladivostok"]],
		["vladivostok", "Vladivostok", "as", ["siberia", "tchita", "china", "alasca", "japao"]],
		["tchita", "Tchita", "as", ["dudinka", "siberia", "vladivostok", "china", "mongolia"]],
		["mongolia", "Mongólia", "as", ["omsk", "dudinka", "tchita", "china"]],
		["china", "China", "as", ["aral", "omsk", "mongolia", "tchita", "vladivostok", "india", "vietna", "japao"]],
		["india", "Índia", "as", ["oriente_medio", "aral", "china", "vietna", "sumatra"]],
		["vietna", "Vietnã", "as", ["india", "china", "borneu"]],
		["japao", "Japão", "as", ["vladivostok", "china"]],
		# OCEANIA (4)
		["sumatra", "Sumatra", "oc", ["india", "australia"]],
		["borneu", "Bornéu", "oc", ["vietna", "nova_guine", "australia"]],
		["nova_guine", "Nova Guiné", "oc", ["borneu", "australia"]],
		["australia", "Austrália", "oc", ["sumatra", "borneu", "nova_guine"]],
	]

	for d in defs:
		var id: String = d[0]
		var shape: Dictionary = shapes[id]
		var neighbors_typed: Array[String] = []
		for n in d[3]:
			neighbors_typed.append(str(n))
		_territories_cache[id] = {
			"id": id,
			"name": d[1],
			"continent": d[2],
			"neighbors": neighbors_typed,
			"center": shape["center"],
			"polygon": shape["polygon"],
			"frontier_mask": shape.get("frontier_mask", PackedByteArray()),
		}
		_territory_ids_cache.append(id)
