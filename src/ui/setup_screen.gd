class_name SetupScreen
extends Control

signal start_game_requested(config: Dictionary, initial_ai_speed: int)
signal continue_game_requested()

var _win_mode: int = WarTypes.WinMode.SECRET_OBJECTIVES
var _global_diff: int = WarTypes.AIDifficulty.MEDIUM
var _ai_speed: int = WarTypes.AISpeed.NORMAL
var _slots: Dictionary = {} # color_id -> {type, name, custom_name, difficulty}

var _mode_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _speed_btns: Dictionary = {}
var _slot_ui: Dictionary = {} # color_id -> {panel, swatch, color_lbl, type_btns, name_edit, diff_btn}
var _validation_lbl: Label
var _start_btn: Button
var _continue_btn: Button
var _syncing_name_inputs: bool = false

func _init() -> void:
	_init_default_slots()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_save_button()

func _init_default_slots() -> void:
	_slots.clear()
	for i in range(WarTypes.COLOR_IDS.size()):
		var cid := WarTypes.COLOR_IDS[i]
		var stype := WarTypes.PlayerSlotType.NONE
		var sname := WarTypes.color_name(cid)
		if i == 0:
			stype = WarTypes.PlayerSlotType.HUMAN
		elif i < 4:
			stype = WarTypes.PlayerSlotType.AI
		_slots[cid] = {
			"type": stype,
			"name": sname,
			"custom_name": false,
			"difficulty": _global_diff,
		}

func refresh_save_button() -> void:
	if _continue_btn != null:
		_continue_btn.visible = SaveManager.has_save()

func set_slot_type(color_id: String, slot_type: int) -> void:
	if not _slots.has(color_id):
		return
	var clamped := clampi(slot_type, WarTypes.PlayerSlotType.HUMAN, WarTypes.PlayerSlotType.NONE)
	var slot: Dictionary = _slots[color_id]
	slot["type"] = clamped
	if not bool(slot["custom_name"]):
		if clamped == WarTypes.PlayerSlotType.AI:
			slot["name"] = _default_name_for(color_id, WarTypes.PlayerSlotType.AI)
		elif clamped == WarTypes.PlayerSlotType.HUMAN:
			slot["name"] = _default_name_for(color_id, WarTypes.PlayerSlotType.HUMAN)
	if not _slot_ui.is_empty():
		_refresh_all()

func set_slot_name(color_id: String, new_name: String) -> void:
	if not _slots.has(color_id):
		return
	var slot: Dictionary = _slots[color_id]
	slot["name"] = new_name
	slot["custom_name"] = new_name.strip_edges() != ""
	if not _slot_ui.is_empty():
		_refresh_slot_ui(color_id)

func set_slot_difficulty(color_id: String, diff: int) -> void:
	if not _slots.has(color_id):
		return
	_slots[color_id]["difficulty"] = clampi(diff, WarTypes.AIDifficulty.EASY, WarTypes.AIDifficulty.HARD)
	if not _slot_ui.is_empty():
		_refresh_slot_ui(color_id)

func get_slot_config(color_id: String) -> Dictionary:
	if _slots.has(color_id):
		return _slots[color_id].duplicate(true)
	return {}

func get_active_slot_count() -> int:
	var count := 0
	for cid in WarTypes.COLOR_IDS:
		if int(_slots[cid]["type"]) != WarTypes.PlayerSlotType.NONE:
			count += 1
	return count

func get_human_slot_count() -> int:
	var count := 0
	for cid in WarTypes.COLOR_IDS:
		if int(_slots[cid]["type"]) == WarTypes.PlayerSlotType.HUMAN:
			count += 1
	return count

func get_ai_slot_count() -> int:
	var count := 0
	for cid in WarTypes.COLOR_IDS:
		if int(_slots[cid]["type"]) == WarTypes.PlayerSlotType.AI:
			count += 1
	return count

func build_match_config() -> Dictionary:
	var players_cfg: Array = []
	for cid in WarTypes.COLOR_IDS:
		var slot: Dictionary = _slots[cid]
		var stype := int(slot["type"])
		if stype == WarTypes.PlayerSlotType.NONE:
			continue
		var pname := str(slot["name"]).strip_edges()
		if pname == "":
			pname = _default_name_for(cid, stype)
		players_cfg.append({
			"name": pname,
			"color": cid,
			"is_bot": stype == WarTypes.PlayerSlotType.AI,
			"difficulty": int(slot["difficulty"]),
		})
	return {
		"players": players_cfg,
		"win_mode": _win_mode,
	}

func _default_name_for(color_id: String, _slot_type: int) -> String:
	return WarTypes.color_name(color_id)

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
	card.custom_minimum_size = Vector2(960, 0)
	card.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.07, 0.095, 0.145, 0.96), UITheme.BORDER_GOLD, 16, 2, 24))
	center.add_child(card)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	card.add_child(root)

	# Título
	var title := Label.new()
	title.text = "WAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	root.add_child(title)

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

	# Coluna Esquerda: Regras e controles de IA
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(280, 0)
	left.add_theme_constant_override("separation", 12)
	cols.add_child(left)

	# Modo de Vitória
	left.add_child(_section_label("CONDIÇÃO DE VITÓRIA"))
	var mode_col := VBoxContainer.new()
	mode_col.add_theme_constant_override("separation", 6)
	left.add_child(mode_col)
	for m in [
		[WarTypes.WinMode.SECRET_OBJECTIVES, "Objetivos Secretos"],
		[WarTypes.WinMode.TOTAL_DOMINATION, "Dominação Total"],
	]:
		var b := Button.new()
		b.text = m[1]
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(_on_win_mode_pressed.bind(int(m[0])))
		mode_col.add_child(b)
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
		b.pressed.connect(_on_ai_speed_pressed.bind(int(s[0])))
		spd_row.add_child(b)
		_speed_btns[int(s[0])] = b

	# Dificuldade padrão das IAs
	left.add_child(_section_label("DIFICULDADE PADRÃO DAS IAS"))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 6)
	left.add_child(diff_row)
	for d in [WarTypes.AIDifficulty.EASY, WarTypes.AIDifficulty.MEDIUM, WarTypes.AIDifficulty.HARD]:
		var b := Button.new()
		b.text = WarTypes.difficulty_label(d)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_global_diff_pressed.bind(d))
		diff_row.add_child(b)
		_diff_btns[d] = b

	# Coluna Direita: 6 slots de exércitos
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)

	right.add_child(_section_label("EXÉRCITOS DA PARTIDA (SELECIONE HUMANO, IA OU NÃO EXISTE)"))
	var roster_panel := PanelContainer.new()
	roster_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 10, 1, 10))
	right.add_child(roster_panel)

	var roster_box := VBoxContainer.new()
	roster_box.add_theme_constant_override("separation", 8)
	roster_panel.add_child(roster_box)

	for cid in WarTypes.COLOR_IDS:
		_build_slot_row(roster_box, cid)

	var rules_hint := Label.new()
	rules_hint.text = "Regras: Bônus no próprio continente • Teto 3 tropas na conquista • Remanejamento 1 fronteira"
	rules_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	rules_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_hint.add_theme_font_size_override("font_size", 11)
	rules_hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	root.add_child(rules_hint)

	_validation_lbl = Label.new()
	_validation_lbl.text = "⚠ Selecione pelo menos 2 exércitos ativos (Humano ou IA) para iniciar a partida."
	_validation_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_validation_lbl.add_theme_font_size_override("font_size", 12)
	_validation_lbl.add_theme_color_override("font_color", Color(1.0, 0.52, 0.46))
	_validation_lbl.visible = false
	root.add_child(_validation_lbl)

	# Botão Iniciar
	_start_btn = Button.new()
	_start_btn.text = "⚔  INICIAR NOVA PARTIDA"
	_start_btn.custom_minimum_size = Vector2(0, 48)
	_start_btn.add_theme_font_size_override("font_size", 17)
	UITheme.style_gold_button(_start_btn)
	_start_btn.pressed.connect(_on_start_pressed)
	root.add_child(_start_btn)

	_refresh_all()

func _build_slot_row(parent: VBoxContainer, cid: String) -> void:
	var row_panel := PanelContainer.new()
	parent.add_child(row_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row_panel.add_child(row)

	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(18, 18)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = WarTypes.color_main(cid)
	row.add_child(swatch)

	var color_lbl := Label.new()
	color_lbl.text = WarTypes.color_name(cid)
	color_lbl.custom_minimum_size = Vector2(72, 0)
	color_lbl.add_theme_font_size_override("font_size", 13)
	row.add_child(color_lbl)

	var type_row := HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 4)
	row.add_child(type_row)

	var type_btns := {}
	for t_def in [
		[WarTypes.PlayerSlotType.HUMAN, "Humano", 78],
		[WarTypes.PlayerSlotType.AI, "IA", 46],
		[WarTypes.PlayerSlotType.NONE, "Não existe", 96],
	]:
		var tb := Button.new()
		tb.text = t_def[1]
		tb.custom_minimum_size = Vector2(int(t_def[2]), 30)
		tb.add_theme_font_size_override("font_size", 12)
		tb.pressed.connect(_on_slot_type_pressed.bind(cid, int(t_def[0])))
		type_row.add_child(tb)
		type_btns[int(t_def[0])] = tb

	var name_edit := LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.custom_minimum_size = Vector2(130, 30)
	name_edit.max_length = 18
	name_edit.placeholder_text = "Nome..."
	name_edit.add_theme_stylebox_override("normal", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 6, 1, 6))
	name_edit.add_theme_stylebox_override("read_only", UITheme.panel_box(Color(0.06, 0.08, 0.11, 0.55), Color(0.18, 0.22, 0.28, 0.4), 6, 1, 6))
	name_edit.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	name_edit.add_theme_color_override("font_uneditable_color", UITheme.TEXT_MUTED)
	name_edit.text_changed.connect(_on_slot_name_changed.bind(cid))
	row.add_child(name_edit)

	var diff_btn := Button.new()
	diff_btn.custom_minimum_size = Vector2(78, 30)
	diff_btn.add_theme_font_size_override("font_size", 12)
	diff_btn.tooltip_text = "Clique para alternar a dificuldade desta IA"
	diff_btn.pressed.connect(_on_cycle_slot_diff.bind(cid))
	row.add_child(diff_btn)

	_slot_ui[cid] = {
		"panel": row_panel,
		"swatch": swatch,
		"color_lbl": color_lbl,
		"type_btns": type_btns,
		"name_edit": name_edit,
		"diff_btn": diff_btn,
	}

func _section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	return l

func _on_win_mode_pressed(m: int) -> void:
	SoundManager.play_click()
	_win_mode = m
	_refresh_all()

func _on_global_diff_pressed(d: int) -> void:
	SoundManager.play_click()
	_global_diff = d
	for cid in WarTypes.COLOR_IDS:
		_slots[cid]["difficulty"] = d
	_refresh_all()

func _on_ai_speed_pressed(s: int) -> void:
	SoundManager.play_click()
	_ai_speed = s
	_refresh_all()

func _on_slot_type_pressed(cid: String, slot_type: int) -> void:
	SoundManager.play_click()
	set_slot_type(cid, slot_type)

func _on_slot_name_changed(new_text: String, cid: String) -> void:
	if _syncing_name_inputs:
		return
	var slot: Dictionary = _slots[cid]
	slot["name"] = new_text
	slot["custom_name"] = new_text.strip_edges() != ""

func _on_cycle_slot_diff(cid: String) -> void:
	SoundManager.play_click()
	var next_diff := (int(_slots[cid]["difficulty"]) + 1) % 3
	set_slot_difficulty(cid, next_diff)

func _refresh_all() -> void:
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

	for cid in WarTypes.COLOR_IDS:
		_refresh_slot_ui(cid)

	var active := get_active_slot_count()

	if _validation_lbl != null:
		_validation_lbl.visible = active < 2
	if _start_btn != null:
		_start_btn.disabled = active < 2

func _refresh_slot_ui(cid: String) -> void:
	if not _slot_ui.has(cid):
		return
	var ui: Dictionary = _slot_ui[cid]
	var slot: Dictionary = _slots[cid]
	var stype := int(slot["type"])
	var is_none := (stype == WarTypes.PlayerSlotType.NONE)
	var is_human := (stype == WarTypes.PlayerSlotType.HUMAN)
	var is_ai := (stype == WarTypes.PlayerSlotType.AI)

	var panel: PanelContainer = ui["panel"]
	if is_human:
		panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.14, 0.17, 0.23, 0.96), UITheme.BORDER_GOLD, 8, 1, 8))
	elif is_ai:
		panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_ELEVATED, UITheme.BORDER_SUBTLE, 8, 1, 8))
	else:
		panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.07, 0.09, 0.13, 0.72), Color(0.18, 0.22, 0.29, 0.45), 8, 1, 8))

	var swatch: ColorRect = ui["swatch"]
	swatch.color = WarTypes.color_main(cid).darkened(0.55) if is_none else WarTypes.color_main(cid)

	var color_lbl: Label = ui["color_lbl"]
	color_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED if is_none else (UITheme.ACCENT_GOLD if is_human else UITheme.TEXT_PRIMARY))

	var type_btns: Dictionary = ui["type_btns"]
	for t_key in type_btns.keys():
		var tb: Button = type_btns[t_key]
		if int(t_key) == stype:
			if t_key == WarTypes.PlayerSlotType.HUMAN:
				UITheme.style_gold_button(tb)
			elif t_key == WarTypes.PlayerSlotType.AI:
				UITheme.style_button(tb, Color(0.14, 0.34, 0.46, 0.96), UITheme.ACCENT_CYAN, UITheme.TEXT_PRIMARY, 6)
			else:
				UITheme.style_button(tb, Color(0.24, 0.28, 0.35, 0.95), Color(0.52, 0.58, 0.68, 0.9), UITheme.TEXT_PRIMARY, 6)
		else:
			UITheme.style_button(tb, UITheme.BG_DARK, Color(0.20, 0.25, 0.34, 0.6), UITheme.TEXT_MUTED, 6)

	var name_edit: LineEdit = ui["name_edit"]
	_syncing_name_inputs = true
	if is_none:
		name_edit.text = "—"
		name_edit.editable = false
		name_edit.modulate.a = 0.45
	else:
		if name_edit.text != str(slot["name"]):
			name_edit.text = str(slot["name"])
		name_edit.editable = true
		name_edit.modulate.a = 1.0
	_syncing_name_inputs = false

	var diff_btn: Button = ui["diff_btn"]
	if is_ai:
		diff_btn.text = WarTypes.difficulty_label(int(slot["difficulty"]))
		diff_btn.disabled = false
		diff_btn.modulate.a = 1.0
		diff_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		UITheme.style_button(diff_btn, UITheme.BG_DARK, UITheme.BORDER_SUBTLE, UITheme.TEXT_PRIMARY, 6)
	else:
		diff_btn.text = "—"
		diff_btn.disabled = true
		diff_btn.modulate.a = 0.0
		diff_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_start_pressed() -> void:
	if get_active_slot_count() < 2:
		SoundManager.play_error()
		return
	SoundManager.play_click()
	start_game_requested.emit(build_match_config(), _ai_speed)
