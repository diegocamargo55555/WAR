class_name SetupScreen
extends Control

signal start_game_requested(config: Dictionary, initial_ai_speed: int)
signal continue_game_requested()

var _player_count: int = 4
var _human_color: String = "red"
var _win_mode: int = WarTypes.WinMode.SECRET_OBJECTIVES
var _global_diff: int = WarTypes.AIDifficulty.MEDIUM
var _ai_speed: int = WarTypes.AISpeed.NORMAL
var _bot_difficulties: Array[int] = [
	WarTypes.AIDifficulty.MEDIUM,
	WarTypes.AIDifficulty.MEDIUM,
	WarTypes.AIDifficulty.MEDIUM,
	WarTypes.AIDifficulty.MEDIUM,
	WarTypes.AIDifficulty.MEDIUM,
]

var _name_input: LineEdit
var _count_btns: Dictionary = {}
var _color_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _speed_btns: Dictionary = {}
var _roster_box: VBoxContainer
var _continue_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_save_button()

func refresh_save_button() -> void:
	if _continue_btn != null:
		_continue_btn.visible = SaveManager.has_save()

func _build_ui() -> void:
	# Fundo semitransparente deixando o tabuleiro 3D visível atrás
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.09, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.07, 0.095, 0.145, 0.96), UITheme.BORDER_GOLD, 16, 2, 24))
	center.add_child(card)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	card.add_child(root)

	# Título
	var title := Label.new()
	title.text = "WAR OFFLINE 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Estratégia Clássica • Solo vs Bots • 42 Territórios"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	root.add_child(subtitle)

	_continue_btn = Button.new()
	_continue_btn.text = "▶  CONTINUAR PARTIDA SALVA"
	_continue_btn.custom_minimum_size = Vector2(0, 42)
	_continue_btn.add_theme_font_size_override("font_size", 15)
	UITheme.style_success_button(_continue_btn)
	_continue_btn.pressed.connect(func():
		SoundManager.play_click()
		continue_game_requested.emit()
	)
	root.add_child(_continue_btn)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	root.add_child(cols)

	# Coluna Esquerda: Configurações principais
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	cols.add_child(left)

	# Nome
	left.add_child(_section_label("SEU NOME"))
	_name_input = LineEdit.new()
	_name_input.text = "Você"
	_name_input.max_length = 18
	_name_input.add_theme_stylebox_override("normal", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 8, 1, 8))
	_name_input.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	left.add_child(_name_input)

	# Jogadores (2 a 6)
	left.add_child(_section_label("TOTAL DE JOGADORES (2 A 6)"))
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 6)
	left.add_child(count_row)
	for n in range(2, 7):
		var b := Button.new()
		b.text = str(n)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_player_count.bind(n))
		count_row.add_child(b)
		_count_btns[n] = b

	# Escolha de cor
	left.add_child(_section_label("SUA COR DE EXÉRCITO"))
	var color_grid := GridContainer.new()
	color_grid.columns = 3
	color_grid.add_theme_constant_override("h_separation", 6)
	color_grid.add_theme_constant_override("v_separation", 6)
	left.add_child(color_grid)
	for cid in WarTypes.COLOR_IDS:
		var b := Button.new()
		b.text = WarTypes.color_name(cid)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_human_color.bind(cid))
		color_grid.add_child(b)
		_color_btns[cid] = b

	# Modo de Vitória
	left.add_child(_section_label("CONDIÇÃO DE VITÓRIA"))
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	left.add_child(mode_row)
	for m in [
		[WarTypes.WinMode.SECRET_OBJECTIVES, "Objetivos Secretos"],
		[WarTypes.WinMode.TOTAL_DOMINATION, "Dominação Total"],
	]:
		var b := Button.new()
		b.text = m[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_win_mode.bind(int(m[0])))
		mode_row.add_child(b)
		_mode_btns[int(m[0])] = b

	# Velocidade inicial da IA
	left.add_child(_section_label("VELOCIDADE INICIAL DA IA"))
	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 6)
	left.add_child(spd_row)
	for s in [
		[WarTypes.AISpeed.NORMAL, "1x"],
		[WarTypes.AISpeed.FAST, "2x"],
		[WarTypes.AISpeed.VERY_FAST, "4x"],
		[WarTypes.AISpeed.TURBO, "Turbo ⚡"],
	]:
		var b := Button.new()
		b.text = s[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_ai_speed.bind(int(s[0])))
		spd_row.add_child(b)
		_speed_btns[int(s[0])] = b

	# Coluna Direita: Dificuldade e Lista de Jogadores
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	cols.add_child(right)

	right.add_child(_section_label("DIFICULDADE GERAL DOS BOTS"))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 6)
	right.add_child(diff_row)
	for d in [WarTypes.AIDifficulty.EASY, WarTypes.AIDifficulty.MEDIUM, WarTypes.AIDifficulty.HARD]:
		var b := Button.new()
		b.text = WarTypes.difficulty_label(d)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_global_diff.bind(d))
		diff_row.add_child(b)
		_diff_btns[d] = b

	right.add_child(_section_label("PARTICIPANTES DA PARTIDA"))
	var roster_panel := PanelContainer.new()
	roster_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 10, 1, 10))
	right.add_child(roster_panel)

	_roster_box = VBoxContainer.new()
	_roster_box.add_theme_constant_override("separation", 6)
	roster_panel.add_child(_roster_box)

	var rules_hint := Label.new()
	rules_hint.text = "Regras: Bônus no próprio continente • Teto 3 tropas na conquista • Remanejamento 1 fronteira"
	rules_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	rules_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_hint.add_theme_font_size_override("font_size", 11)
	rules_hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	root.add_child(rules_hint)

	# Botão Iniciar
	var start_btn := Button.new()
	start_btn.text = "⚔  INICIAR NOVA PARTIDA"
	start_btn.custom_minimum_size = Vector2(0, 48)
	start_btn.add_theme_font_size_override("font_size", 17)
	UITheme.style_gold_button(start_btn)
	start_btn.pressed.connect(_on_start_pressed)
	root.add_child(start_btn)

	_refresh_all()

func _section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	return l

func _set_player_count(n: int) -> void:
	SoundManager.play_click()
	_player_count = n
	_refresh_all()

func _set_human_color(cid: String) -> void:
	SoundManager.play_click()
	_human_color = cid
	_refresh_all()

func _set_win_mode(m: int) -> void:
	SoundManager.play_click()
	_win_mode = m
	_refresh_all()

func _set_global_diff(d: int) -> void:
	SoundManager.play_click()
	_global_diff = d
	for i in range(_bot_difficulties.size()):
		_bot_difficulties[i] = d
	_refresh_all()

func _set_ai_speed(s: int) -> void:
	SoundManager.play_click()
	_ai_speed = s
	_refresh_all()

func _cycle_bot_diff(bot_idx: int) -> void:
	SoundManager.play_click()
	_bot_difficulties[bot_idx] = (_bot_difficulties[bot_idx] + 1) % 3
	_rebuild_roster()

func _refresh_all() -> void:
	for n in _count_btns.keys():
		if n == _player_count:
			UITheme.style_gold_button(_count_btns[n])
		else:
			UITheme.style_button(_count_btns[n])

	for cid in _color_btns.keys():
		var b: Button = _color_btns[cid]
		var col := WarTypes.color_main(cid)
		var txt := WarTypes.color_text(cid)
		if cid == _human_color:
			UITheme.style_button(b, col, UITheme.ACCENT_GOLD, txt, 8)
			var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
			sb.set_border_width_all(3)
			b.add_theme_stylebox_override("normal", sb)
		else:
			UITheme.style_button(b, col.darkened(0.35), col.darkened(0.15), Color.WHITE, 8)

	for m in _mode_btns.keys():
		if m == _win_mode:
			UITheme.style_gold_button(_mode_btns[m])
		else:
			UITheme.style_button(_mode_btns[m])

	for d in _diff_btns.keys():
		if d == _global_diff:
			UITheme.style_gold_button(_diff_btns[d])
		else:
			UITheme.style_button(_diff_btns[d])

	for s in _speed_btns.keys():
		if s == _ai_speed:
			UITheme.style_gold_button(_speed_btns[s])
		else:
			UITheme.style_button(_speed_btns[s])

	_rebuild_roster()

func _get_assigned_colors() -> Array[String]:
	var list: Array[String] = [_human_color]
	for cid in WarTypes.COLOR_IDS:
		if list.size() >= _player_count:
			break
		if cid != _human_color:
			list.append(cid)
	return list

func _rebuild_roster() -> void:
	for c in _roster_box.get_children():
		c.queue_free()

	var colors := _get_assigned_colors()
	for i in range(colors.size()):
		var cid := colors[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_roster_box.add_child(row)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(18, 18)
		swatch.color = WarTypes.color_main(cid)
		row.add_child(swatch)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == 0:
			var nm := _name_input.text.strip_edges()
			if nm == "":
				nm = "Você"
			lbl.text = "%s (Humano • %s)" % [nm, WarTypes.color_name(cid)]
			lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
		else:
			lbl.text = "Bot %s" % WarTypes.color_name(cid)
			lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		row.add_child(lbl)

		if i > 0:
			var bot_idx := i - 1
			var db := Button.new()
			db.text = WarTypes.difficulty_label(_bot_difficulties[bot_idx])
			db.custom_minimum_size = Vector2(86, 28)
			db.add_theme_font_size_override("font_size", 12)
			UITheme.style_button(db, UITheme.BG_ELEVATED, UITheme.BORDER_SUBTLE, UITheme.TEXT_PRIMARY, 6)
			db.pressed.connect(_cycle_bot_diff.bind(bot_idx))
			row.add_child(db)

func _on_start_pressed() -> void:
	SoundManager.play_click()
	var colors := _get_assigned_colors()
	var human_name := _name_input.text.strip_edges()
	if human_name == "":
		human_name = "Você"

	var players_cfg: Array = []
	for i in range(colors.size()):
		var cid := colors[i]
		if i == 0:
			players_cfg.append({
				"name": human_name,
				"color": cid,
				"is_bot": false,
				"difficulty": WarTypes.AIDifficulty.MEDIUM,
			})
		else:
			players_cfg.append({
				"name": "Bot %s" % WarTypes.color_name(cid),
				"color": cid,
				"is_bot": true,
				"difficulty": _bot_difficulties[i - 1],
			})

	start_game_requested.emit({
		"players": players_cfg,
		"win_mode": _win_mode,
	}, _ai_speed)
