class_name WarTypes
extends RefCounted

enum Phase {
	REINFORCE,
	ATTACK,
	FORTIFY,
	GAME_OVER,
}

enum WinMode {
	SECRET_OBJECTIVES,
	TOTAL_DOMINATION,
}

enum AIDifficulty {
	EASY,
	MEDIUM,
	HARD,
}

enum CardSymbol {
	TRIANGLE,
	SQUARE,
	CIRCLE,
	JOKER,
}

enum AISpeed {
	NORMAL = 0,   # 1x
	FAST = 1,     # 2x
	VERY_FAST = 2,# 4x
	TURBO = 3,    # Instant
}

const COLOR_IDS: Array[String] = [
	"red",
	"blue",
	"green",
	"yellow",
	"black",
	"white",
]

const COLOR_INFO: Dictionary = {
	"red": {
		"name": "Vermelho",
		"hex": "#e04848",
		"main": Color(0.84, 0.22, 0.22, 1.0),
		"dark": Color(0.48, 0.10, 0.10, 1.0),
		"light": Color(1.0, 0.45, 0.45, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"blue": {
		"name": "Azul",
		"hex": "#3d8bfd",
		"main": Color(0.18, 0.48, 0.88, 1.0),
		"dark": Color(0.09, 0.24, 0.50, 1.0),
		"light": Color(0.45, 0.72, 1.0, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"green": {
		"name": "Verde",
		"hex": "#35b868",
		"main": Color(0.18, 0.66, 0.36, 1.0),
		"dark": Color(0.09, 0.36, 0.18, 1.0),
		"light": Color(0.42, 0.88, 0.56, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"yellow": {
		"name": "Amarelo",
		"hex": "#f2c138",
		"main": Color(0.90, 0.72, 0.16, 1.0),
		"dark": Color(0.54, 0.40, 0.06, 1.0),
		"light": Color(1.0, 0.88, 0.45, 1.0),
		"text": Color(0.10, 0.10, 0.10, 1.0),
	},
	"black": {
		"name": "Preto",
		"hex": "#9aa4b2",
		"main": Color(0.22, 0.24, 0.28, 1.0),
		"dark": Color(0.10, 0.11, 0.14, 1.0),
		"light": Color(0.48, 0.52, 0.58, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"white": {
		"name": "Branco",
		"hex": "#eceff4",
		"main": Color(0.86, 0.88, 0.90, 1.0),
		"dark": Color(0.55, 0.58, 0.62, 1.0),
		"light": Color(1.0, 1.0, 1.0, 1.0),
		"text": Color(0.10, 0.12, 0.16, 1.0),
	},
}

static func phase_label(phase: int) -> String:
	match phase:
		Phase.REINFORCE:
			return "REFORÇO"
		Phase.ATTACK:
			return "ATAQUE"
		Phase.FORTIFY:
			return "REMANEJAMENTO"
		Phase.GAME_OVER:
			return "FIM DE JOGO"
	return "?"

static func difficulty_label(diff: int) -> String:
	match diff:
		AIDifficulty.EASY:
			return "Fácil"
		AIDifficulty.MEDIUM:
			return "Médio"
		AIDifficulty.HARD:
			return "Difícil"
	return "Médio"

static func symbol_label(sym: int) -> String:
	match sym:
		CardSymbol.TRIANGLE:
			return "Triângulo"
		CardSymbol.SQUARE:
			return "Quadrado"
		CardSymbol.CIRCLE:
			return "Círculo"
		CardSymbol.JOKER:
			return "Coringa"
	return "?"

static func symbol_glyph(sym: int) -> String:
	match sym:
		CardSymbol.TRIANGLE:
			return "▲"
		CardSymbol.SQUARE:
			return "■"
		CardSymbol.CIRCLE:
			return "●"
		CardSymbol.JOKER:
			return "★"
	return "?"

static func color_name(color_id: String) -> String:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["name"]
	return color_id

static func color_hex(color_id: String) -> String:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["hex"]
	return "#ffffff"

static func color_main(color_id: String) -> Color:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["main"]
	return Color.WHITE

static func color_dark(color_id: String) -> Color:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["dark"]
	return Color.GRAY

static func color_light(color_id: String) -> Color:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["light"]
	return Color.WHITE

static func color_text(color_id: String) -> Color:
	if COLOR_INFO.has(color_id):
		return COLOR_INFO[color_id]["text"]
	return Color.WHITE

static func speed_step_delay(speed: int) -> float:
	match speed:
		AISpeed.NORMAL:
			return 0.65
		AISpeed.FAST:
			return 0.28
		AISpeed.VERY_FAST:
			return 0.09
		AISpeed.TURBO:
			return 0.005
	return 0.65

static func speed_dice_duration(speed: int) -> float:
	match speed:
		AISpeed.NORMAL:
			return 0.95
		AISpeed.FAST:
			return 0.42
		AISpeed.VERY_FAST:
			return 0.14
		AISpeed.TURBO:
			return 0.0
	return 0.95
