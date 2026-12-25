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

enum PlayerSlotType {
	HUMAN,
	AI,
	NONE,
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
		"hex": "#e62e3d",
		"main": Color(0.84, 0.14, 0.22, 1.0),
		"dark": Color(0.46, 0.06, 0.10, 1.0),
		"light": Color(1.0, 0.42, 0.46, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"blue": {
		"name": "Azul",
		"hex": "#18c4df",
		"main": Color(0.08, 0.72, 0.84, 1.0),
		"dark": Color(0.04, 0.36, 0.46, 1.0),
		"light": Color(0.42, 0.90, 0.98, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"green": {
		"name": "Verde",
		"hex": "#62c430",
		"main": Color(0.36, 0.74, 0.18, 1.0),
		"dark": Color(0.18, 0.40, 0.08, 1.0),
		"light": Color(0.58, 0.92, 0.38, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"yellow": {
		"name": "Amarelo",
		"hex": "#f5cc18",
		"main": Color(0.95, 0.78, 0.08, 1.0),
		"dark": Color(0.56, 0.44, 0.04, 1.0),
		"light": Color(1.0, 0.90, 0.40, 1.0),
		"text": Color(0.08, 0.08, 0.10, 1.0),
	},
	"black": {
		"name": "Preto",
		"hex": "#8b929e",
		"main": Color(0.24, 0.25, 0.27, 1.0),
		"dark": Color(0.10, 0.11, 0.13, 1.0),
		"light": Color(0.46, 0.48, 0.52, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
	},
	"white": {
		"name": "Roxo",
		"hex": "#9c5ee6",
		"main": Color(0.42, 0.20, 0.62, 1.0),
		"dark": Color(0.22, 0.10, 0.36, 1.0),
		"light": Color(0.66, 0.42, 0.88, 1.0),
		"text": Color(1.0, 1.0, 1.0, 1.0),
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

static func slot_type_label(slot_type: int) -> String:
	match slot_type:
		PlayerSlotType.HUMAN:
			return "Humano"
		PlayerSlotType.AI:
			return "IA"
		PlayerSlotType.NONE:
			return "Não existe"
	return "?"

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
