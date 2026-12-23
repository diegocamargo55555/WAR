class_name GameHUD
extends Control

signal ai_speed_changed(speed: int)
signal ai_pause_toggled(paused: bool)
signal map_mode_toggled(use_continents: bool)
signal reset_camera_requested()
signal save_requested()
signal menu_return_setup_requested()
signal menu_restart_requested()
signal reinforce_step_changed(step: int) # 1, 3, 5, -1 (max)
signal attack_requested(dice_count: int)
signal blitz_requested(dice_count: int)
signal clear_selection_requested()
signal enter_fortify_requested()
signal occupy_confirmed(amount: int)
signal fortify_requested(amount: int)
signal end_turn_requested()
signal trade_cards_requested(indices: Array)

var combat_log: CombatLogPanel
var dice_overlay: DiceOverlay

# Top bar
var _turn_lbl: Label
var _active_dot: ColorRect
var _active_name_lbl: Label
var _phase_pills: Dictionary = {}
var _speed_btns: Dictionary = {}
var _pause_btn: Button
var _map_mode_btn: Button
var _mute_btn: Button
var _continent_mode: bool = false

# Left column
var _players_box: VBoxContainer
var _objective_body: VBoxContainer
var _objective_desc: Label
var _objective_prog: Label
var _obj_toggle_btn: Button
var _cards_btn: Button

# Bottom action bar
var _action_panel: PanelContainer
var _action_box: VBoxContainer
var _toast_lbl: Label
var _tooltip_panel: PanelContainer
var _tooltip_lbl: Label

# Modals
var _modal_backdrop: ColorRect
var _occupation_modal: PanelContainer
var _occ_title: Label
var _occ_desc: Label
var _occ_slider: HSlider
var _occ_val_lbl: Label
var _occ_quick_row: HBoxContainer
var _occ_confirm_btn: Button

var _cards_modal: PanelContainer
var _cards_info_lbl: Label
var _cards_grid: GridContainer
var _cards_trade_btn: Button
var _cards_auto_btn: Button
var _cards_close_btn: Button
var _selected_card_indices: Array[int] = []

var _victory_modal: PanelContainer
var _victory_title: Label
var _victory_reason: Label
var _victory_stats: VBoxContainer

var _menu_modal: PanelContainer

# Estado UI local
var _reinforce_step: int = 1
var _selected_dice: int = 3
var _fortify_amount: int = 1
var _last_state: GameState
var _last_engine: RulesEngine
var _selected_from: String = ""
var _selected_to: String = ""
var _ai_speed: int = WarTypes.AISpeed.NORMAL
var _ai_paused: bool = false
var _obj_collapsed: bool = false
var _toast_tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layout()
	_build_modals()

func is_modal_open() -> bool:
	return _modal_backdrop != null and _modal_backdrop.visible

func set_ai_speed_ui(speed: int) -> void:
	_ai_speed = speed
	for s in _speed_btns.keys():
		if s == speed:
			UITheme.style_gold_button(_speed_btns[s])
		else:
			UITheme.style_button(_speed_btns[s], UITheme.BG_CARD, UITheme.BORDER_SUBTLE, UITheme.TEXT_MUTED, 6)

func show_toast(msg: String, is_error: bool = false) -> void:
	if _toast_lbl == null:
		return
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if is_error else UITheme.ACCENT_GOLD)
	_toast_lbl.visible = true
	_toast_lbl.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func(): _toast_lbl.visible = false)

func update_hover_tooltip(state: GameState, tid: String) -> void:
	if tid == "" or state == null:
		_tooltip_panel.visible = false
		return
	var tinfo := MapData.get_territory(tid)
	if tinfo.is_empty():
		_tooltip_panel.visible = false
		return
	var cinfo := MapData.get_continent(str(tinfo["continent"]))
	var owner := state.get_player(state.get_owner(tid))
	var troops := state.get_troops(tid)
	var extra := ""
	if state.phase == WarTypes.Phase.FORTIFY and state.get_owner(tid) == state.get_active_player_id():
		extra = " | Móveis: %d" % state.get_movable_troops(tid)
	_tooltip_lbl.text = "%s (%s +%d)\nDono: %s • Tropas: %d%s" % [
		tinfo["name"], cinfo["name"], int(cinfo["bonus"]),
		str(owner.get("name", "?")), troops, extra
	]
	_tooltip_panel.visible = true

func sync(engine: RulesEngine, selected_from: String, selected_to: String) -> void:
	_last_engine = engine
	_last_state = engine.state
	_selected_from = selected_from
	_selected_to = selected_to

	var state := engine.state
	var active := state.get_active_player()
	var human := state.get_human_player()
	var is_human_turn := not active.is_empty() and not bool(active["is_bot"]) and state.phase != WarTypes.Phase.GAME_OVER

	# Top bar
	_turn_lbl.text = "TURNO %d" % state.turn_number
	if not active.is_empty():
		_active_dot.color = WarTypes.color_main(str(active["color"]))
		var tag := "SUA VEZ" if not bool(active["is_bot"]) else "BOT • %s" % WarTypes.difficulty_label(int(active["difficulty"]))
		_active_name_lbl.text = "%s (%s)" % [active["name"], tag]

	for ph in _phase_pills.keys():
		var pill: PanelContainer = _phase_pills[ph]
		var is_cur: bool = (ph == state.phase)
		var bg := Color(0.76, 0.58, 0.16, 0.95) if is_cur else UITheme.BG_CARD
		var border := UITheme.ACCENT_GOLD if is_cur else UITheme.BORDER_SUBTLE
		pill.add_theme_stylebox_override("panel", UITheme.panel_box(bg, border, 7, 1, 6))
		var l: Label = pill.get_child(0)
		l.add_theme_color_override("font_color", Color(0.08, 0.08, 0.10) if is_cur else UITheme.TEXT_MUTED)

	# Placar
	_rebuild_scoreboard(state)

	# Objetivo & Cartas do humano
	if not human.is_empty():
		var hid := int(human["id"])
		var obj: Dictionary = human.get("objective", {})
		_objective_desc.text = str(obj.get("description", ""))
		_objective_prog.text = "Progresso: %s" % ObjectiveSystem.get_progress_text(state, hid)

		var hand: Array = human["cards"]
		var can_trade := engine.can_trade_cards(hid)
		var must_trade := engine.must_trade_cards(hid)
		_cards_btn.text = "🃏 Cartas (%d)%s" % [hand.size(), " — TROCA OBRIGATÓRIA!" if must_trade else (" — Troca disponível!" if can_trade else "")]
		if must_trade:
			UITheme.style_danger_button(_cards_btn)
		elif can_trade:
			UITheme.style_gold_button(_cards_btn)
		else:
			UITheme.style_button(_cards_btn)

	# Barra contextual inferior
	_rebuild_action_bar(engine, is_human_turn)

	# Modal de ocupação (se pendente no turno humano)
	if is_human_turn and state.has_pending_occupation():
		_open_occupation_modal(state.pending_occupation)
	elif _occupation_modal.visible:
		_close_all_modals()

	# Modal de vitória
	if state.phase == WarTypes.Phase.GAME_OVER:
		_open_victory_modal(state)

func open_cards_modal() -> void:
	if _last_engine == null:
		return
	var human := _last_state.get_human_player()
	if human.is_empty():
		return
	_selected_card_indices.clear()
	_refresh_cards_modal()
	_show_modal(_cards_modal)

func _build_layout() -> void:
	# ========== BARRA SUPERIOR ==========
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 12
	top_bar.offset_right = -12
	top_bar.offset_top = 10
	top_bar.offset_bottom = 62
	top_bar.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 10, 1, 8))
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_row)

	_turn_lbl = Label.new()
	_turn_lbl.text = "TURNO 1"
	_turn_lbl.add_theme_font_size_override("font_size", 14)
	_turn_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	top_row.add_child(_turn_lbl)

	_active_dot = ColorRect.new()
	_active_dot.custom_minimum_size = Vector2(16, 16)
	_active_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(_active_dot)

	_active_name_lbl = Label.new()
	_active_name_lbl.text = "Você"
	_active_name_lbl.add_theme_font_size_override("font_size", 15)
	_active_name_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	top_row.add_child(_active_name_lbl)

	var spacer1 := Control.new()
	spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer1)

	# Stepper de fases
	var phase_row := HBoxContainer.new()
	phase_row.add_theme_constant_override("separation", 6)
	top_row.add_child(phase_row)
	for ph_def in [
		[WarTypes.Phase.REINFORCE, "1. REFORÇO"],
		[WarTypes.Phase.ATTACK, "2. ATAQUE"],
		[WarTypes.Phase.FORTIFY, "3. REMANEJAMENTO"],
	]:
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 7, 1, 6))
		var pl := Label.new()
		pl.text = ph_def[1]
		pl.add_theme_font_size_override("font_size", 12)
		pill.add_child(pl)
		phase_row.add_child(pill)
		_phase_pills[int(ph_def[0])] = pill

	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer2)

	# Velocidade IA ao vivo
	var spd_lbl := Label.new()
	spd_lbl.text = "IA:"
	spd_lbl.add_theme_font_size_override("font_size", 12)
	spd_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	top_row.add_child(spd_lbl)

	for s_def in [
		[WarTypes.AISpeed.NORMAL, "1x"],
		[WarTypes.AISpeed.FAST, "2x"],
		[WarTypes.AISpeed.VERY_FAST, "4x"],
		[WarTypes.AISpeed.TURBO, "⚡"],
	]:
		var b := Button.new()
		b.text = s_def[1]
		b.custom_minimum_size = Vector2(36, 30)
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			SoundManager.play_click()
			set_ai_speed_ui(int(s_def[0]))
			ai_speed_changed.emit(int(s_def[0]))
		)
		top_row.add_child(b)
		_speed_btns[int(s_def[0])] = b
	set_ai_speed_ui(WarTypes.AISpeed.NORMAL)

	_pause_btn = Button.new()
	_pause_btn.text = "⏸"
	_pause_btn.tooltip_text = "Pausar / Retomar turnos da IA"
	_pause_btn.custom_minimum_size = Vector2(36, 30)
	UITheme.style_button(_pause_btn)
	_pause_btn.pressed.connect(func():
		SoundManager.play_click()
		_ai_paused = not _ai_paused
		_pause_btn.text = "▶" if _ai_paused else "⏸"
		if _ai_paused:
			UITheme.style_danger_button(_pause_btn)
		else:
			UITheme.style_button(_pause_btn)
		ai_pause_toggled.emit(_ai_paused)
	)
	top_row.add_child(_pause_btn)

	# Alternador de Modo de Mapa: Exércitos (padrão da referência) vs Continentes
	_map_mode_btn = Button.new()
	_map_mode_btn.text = "⚑ Exércitos"
	_map_mode_btn.tooltip_text = "Alternar cor do mapa: Exércitos (padrão) ou Continentes"
	_map_mode_btn.custom_minimum_size = Vector2(114, 30)
	_map_mode_btn.add_theme_font_size_override("font_size", 12)
	UITheme.style_button(_map_mode_btn)
	_map_mode_btn.pressed.connect(func():
		SoundManager.play_click()
		_continent_mode = not _continent_mode
		_map_mode_btn.text = "🗺 Continentes" if _continent_mode else "⚑ Exércitos"
		map_mode_toggled.emit(_continent_mode)
	)
	top_row.add_child(_map_mode_btn)

	# Botões utilitários
	var cam_btn := Button.new()
	cam_btn.text = "🗺"
	cam_btn.tooltip_text = "Centralizar Câmera (R)"
	cam_btn.custom_minimum_size = Vector2(36, 30)
	UITheme.style_button(cam_btn)
	cam_btn.pressed.connect(func():
		SoundManager.play_click()
		reset_camera_requested.emit()
	)
	top_row.add_child(cam_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "🔊"
	_mute_btn.tooltip_text = "Ativar / Silenciar Som"
	_mute_btn.custom_minimum_size = Vector2(36, 30)
	UITheme.style_button(_mute_btn)
	_mute_btn.pressed.connect(func():
		var m := SoundManager.toggle_mute()
		_mute_btn.text = "🔇" if m else "🔊"
	)
	top_row.add_child(_mute_btn)

	var menu_btn := Button.new()
	menu_btn.text = "☰ Menu"
	menu_btn.custom_minimum_size = Vector2(78, 30)
	menu_btn.add_theme_font_size_override("font_size", 12)
	UITheme.style_button(menu_btn)
	menu_btn.pressed.connect(func():
		SoundManager.play_click()
		_show_modal(_menu_modal)
	)
	top_row.add_child(menu_btn)

	# ========== COLUNA ESQUERDA (PLACAR + OBJETIVO + CARTAS) ==========
	var left_col := VBoxContainer.new()
	left_col.anchor_left = 0.0
	left_col.anchor_top = 0.0
	left_col.anchor_bottom = 0.85
	left_col.offset_left = 12
	left_col.offset_top = 72
	left_col.offset_right = 232
	left_col.offset_bottom = 0
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_theme_constant_override("separation", 8)
	add_child(left_col)

	var score_panel := PanelContainer.new()
	score_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 10, 1, 10))
	left_col.add_child(score_panel)

	var score_v := VBoxContainer.new()
	score_v.add_theme_constant_override("separation", 6)
	score_panel.add_child(score_v)

	var sh := Label.new()
	sh.text = "EXÉRCITOS"
	sh.add_theme_font_size_override("font_size", 12)
	sh.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	score_v.add_child(sh)

	_players_box = VBoxContainer.new()
	_players_box.add_theme_constant_override("separation", 4)
	score_v.add_child(_players_box)

	# Cartão de objetivo secreto
	var obj_panel := PanelContainer.new()
	obj_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_GOLD, 10, 1, 10))
	left_col.add_child(obj_panel)

	var obj_v := VBoxContainer.new()
	obj_v.add_theme_constant_override("separation", 6)
	obj_panel.add_child(obj_v)

	var obj_hdr := HBoxContainer.new()
	obj_v.add_child(obj_hdr)
	var obj_t := Label.new()
	obj_t.text = "🎯 SEU OBJETIVO"
	obj_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obj_t.add_theme_font_size_override("font_size", 12)
	obj_t.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	obj_hdr.add_child(obj_t)

	_obj_toggle_btn = Button.new()
	_obj_toggle_btn.text = "−"
	_obj_toggle_btn.custom_minimum_size = Vector2(26, 22)
	UITheme.style_button(_obj_toggle_btn)
	_obj_toggle_btn.pressed.connect(func():
		_obj_collapsed = not _obj_collapsed
		_objective_body.visible = not _obj_collapsed
		_obj_toggle_btn.text = "+" if _obj_collapsed else "−"
	)
	obj_hdr.add_child(_obj_toggle_btn)

	_objective_body = VBoxContainer.new()
	_objective_body.add_theme_constant_override("separation", 4)
	obj_v.add_child(_objective_body)

	_objective_desc = Label.new()
	_objective_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_objective_desc.add_theme_font_size_override("font_size", 12)
	_objective_desc.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_objective_body.add_child(_objective_desc)

	_objective_prog = Label.new()
	_objective_prog.autowrap_mode = TextServer.AUTOWRAP_WORD
	_objective_prog.add_theme_font_size_override("font_size", 11)
	_objective_prog.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
	_objective_body.add_child(_objective_prog)

	# Botão de Cartas
	_cards_btn = Button.new()
	_cards_btn.text = "🃏 Cartas (0)"
	_cards_btn.custom_minimum_size = Vector2(0, 38)
	_cards_btn.add_theme_font_size_override("font_size", 13)
	UITheme.style_button(_cards_btn)
	_cards_btn.pressed.connect(func():
		SoundManager.play_click()
		open_cards_modal()
	)
	left_col.add_child(_cards_btn)

	# Tooltip de território (canto inferior esquerdo)
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.anchor_left = 0.0
	_tooltip_panel.anchor_top = 1.0
	_tooltip_panel.anchor_bottom = 1.0
	_tooltip_panel.offset_left = 12
	_tooltip_panel.offset_top = -84
	_tooltip_panel.offset_right = 310
	_tooltip_panel.offset_bottom = -14
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 8, 1, 10))
	add_child(_tooltip_panel)

	_tooltip_lbl = Label.new()
	_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_lbl.add_theme_font_size_override("font_size", 12)
	_tooltip_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_tooltip_panel.add_child(_tooltip_lbl)

	# ========== PAINEL DIREITO: LOG DE COMBATE ==========
	combat_log = CombatLogPanel.new()
	combat_log.anchor_left = 1.0
	combat_log.anchor_right = 1.0
	combat_log.anchor_top = 0.0
	combat_log.anchor_bottom = 1.0
	combat_log.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	combat_log.offset_right = -12
	combat_log.offset_top = 72
	combat_log.offset_bottom = -14
	add_child(combat_log)

	# ========== BANDEJA DE DADOS FLUTUANTE ==========
	var dice_holder := CenterContainer.new()
	dice_holder.anchor_left = 0.0
	dice_holder.anchor_right = 1.0
	dice_holder.anchor_top = 0.0
	dice_holder.anchor_bottom = 0.0
	dice_holder.offset_top = 74
	dice_holder.offset_bottom = 220
	dice_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dice_holder)

	dice_overlay = DiceOverlay.new()
	dice_holder.add_child(dice_overlay)

	# ========== TOAST + BARRA DE AÇÕES INFERIOR ==========
	var bottom_anchor := VBoxContainer.new()
	bottom_anchor.anchor_left = 0.22
	bottom_anchor.anchor_right = 0.76
	bottom_anchor.anchor_top = 1.0
	bottom_anchor.anchor_bottom = 1.0
	bottom_anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_anchor.offset_bottom = -14
	bottom_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_anchor.add_theme_constant_override("separation", 6)
	add_child(bottom_anchor)

	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.visible = false
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_anchor.add_child(_toast_lbl)

	_action_panel = PanelContainer.new()
	_action_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_GOLD, 12, 1, 12))
	bottom_anchor.add_child(_action_panel)

	_action_box = VBoxContainer.new()
	_action_box.add_theme_constant_override("separation", 8)
	_action_panel.add_child(_action_box)

func _rebuild_scoreboard(state: GameState) -> void:
	for c in _players_box.get_children():
		c.queue_free()

	var active_id := state.get_active_player_id()
	for p in state.players:
		var pid := int(p["id"])
		var elim := bool(p["eliminated"])
		var is_act := (pid == active_id and state.phase != WarTypes.Phase.GAME_OVER)

		var row_panel := PanelContainer.new()
		var bg := UITheme.BG_ELEVATED if is_act else Color(0.08, 0.10, 0.14, 0.75)
		var border := UITheme.ACCENT_GOLD if is_act else Color(0.20, 0.25, 0.33, 0.5)
		row_panel.add_theme_stylebox_override("panel", UITheme.panel_box(bg, border, 6, 1, 6))
		_players_box.add_child(row_panel)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		row_panel.add_child(h)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = WarTypes.color_main(str(p["color"])) if not elim else Color(0.3, 0.3, 0.3)
		h.add_child(dot)

		var nm := Label.new()
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.text = str(p["name"]) + (" ☠" if elim else "")
		nm.add_theme_font_size_override("font_size", 12)
		nm.add_theme_color_override("font_color", UITheme.TEXT_MUTED if elim else (UITheme.ACCENT_GOLD if is_act else UITheme.TEXT_PRIMARY))
		h.add_child(nm)

		if not elim:
			var t_cnt := state.get_player_territories(pid).size()
			var tr_cnt := state.get_player_total_troops(pid)
			var c_cnt: int = p["cards"].size()
			var stats := Label.new()
			stats.text = "🗺%d  ⚔%d  🃏%d" % [t_cnt, tr_cnt, c_cnt]
			stats.add_theme_font_size_override("font_size", 11)
			stats.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
			h.add_child(stats)

func _rebuild_action_bar(engine: RulesEngine, is_human_turn: bool) -> void:
	for c in _action_box.get_children():
		c.queue_free()

	var state := engine.state
	if state.phase == WarTypes.Phase.GAME_OVER:
		var lbl := Label.new()
		lbl.text = "Partida encerrada!"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_action_box.add_child(lbl)
		return

	if not is_human_turn:
		var bot := state.get_active_player()
		var lbl := Label.new()
		lbl.text = "🤖 Turno de %s (%s) — Fase: %s   |   Use os controles 1x / 2x / 4x / ⚡ no topo" % [
			bot["name"], WarTypes.difficulty_label(int(bot["difficulty"])), WarTypes.phase_label(state.phase)
		]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_action_box.add_child(lbl)
		return

	var hid := state.get_active_player_id()

	# Troca obrigatória de cartas (início do turno ou após eliminar inimigo durante ataque)
	if engine.must_trade_cards(hid):
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		_action_box.add_child(row)
		var warn := Label.new()
		warn.text = "⚠ Você possui 5 ou mais cartas! Faça uma troca obrigatória antes de continuar."
		warn.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48))
		row.add_child(warn)
		var btn := Button.new()
		btn.text = "🃏 Abrir Cartas para Trocar"
		UITheme.style_gold_button(btn)
		btn.pressed.connect(open_cards_modal)
		row.add_child(btn)
		return

	# FASE DE REFORÇO (ou reforços recebidos de troca forçada durante ataque)
	if state.phase == WarTypes.Phase.REINFORCE or state.get_total_reinforcements_left() > 0:
		var info_row := HBoxContainer.new()
		info_row.alignment = BoxContainer.ALIGNMENT_CENTER
		info_row.add_theme_constant_override("separation", 10)
		_action_box.add_child(info_row)

		var free_lbl := Label.new()
		free_lbl.text = "Reforços Livres: %d" % state.reinforcements_free
		free_lbl.add_theme_font_size_override("font_size", 14)
		free_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GREEN if state.reinforcements_free > 0 else UITheme.TEXT_MUTED)
		info_row.add_child(free_lbl)

		for cid in state.reinforcements_continent.keys():
			var amt := int(state.reinforcements_continent[cid])
			if amt > 0:
				var cdata := MapData.get_continent(str(cid))
				var cl := Label.new()
				cl.text = "• %s: +%d (no continente)" % [cdata["name"], amt]
				cl.add_theme_font_size_override("font_size", 13)
				cl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
				info_row.add_child(cl)

		var ctrl_row := HBoxContainer.new()
		ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
		ctrl_row.add_theme_constant_override("separation", 8)
		_action_box.add_child(ctrl_row)

		var hint := Label.new()
		hint.text = "Clique em um território destacado para reforçar | Lote:"
		hint.add_theme_font_size_override("font_size", 12)
		hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		ctrl_row.add_child(hint)

		for step_def in [[1, "+1"], [3, "+3"], [5, "+5"], [-1, "Máx"]]:
			var sb := Button.new()
			sb.text = step_def[1]
			sb.custom_minimum_size = Vector2(48, 30)
			if _reinforce_step == int(step_def[0]):
				UITheme.style_gold_button(sb)
			else:
				UITheme.style_button(sb)
			sb.pressed.connect(func():
				SoundManager.play_click()
				_reinforce_step = int(step_def[0])
				reinforce_step_changed.emit(_reinforce_step)
				_rebuild_action_bar(engine, true)
			)
			ctrl_row.add_child(sb)
		return

	# FASE DE ATAQUE
	if state.phase == WarTypes.Phase.ATTACK:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		_action_box.add_child(row)

		if _selected_from == "":
			var l := Label.new()
			l.text = "Selecione um território seu com 2+ tropas para iniciar um ataque."
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
			row.add_child(l)
		elif _selected_to == "":
			var fname: String = MapData.get_territory(_selected_from)["name"]
			var ft := state.get_troops(_selected_from)
			var l := Label.new()
			l.text = "Origem: %s (%d tropas) → Clique em um território inimigo vizinho (em vermelho)." % [fname, ft]
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
			row.add_child(l)
			var clr := Button.new()
			clr.text = "Cancelar"
			UITheme.style_button(clr)
			clr.pressed.connect(func(): clear_selection_requested.emit())
			row.add_child(clr)
		else:
			var fname: String = MapData.get_territory(_selected_from)["name"]
			var tname: String = MapData.get_territory(_selected_to)["name"]
			var ft := state.get_troops(_selected_from)
			var tt := state.get_troops(_selected_to)
			var max_dice := clampi(ft - 1, 1, 3)
			_selected_dice = clampi(_selected_dice, 1, max_dice)
			var chance := int(round(CombatResolver.estimate_conquest_chance(ft, tt) * 100.0))

			var l := Label.new()
			l.text = "%s (%d)  ⚔  %s (%d)  •  ~%d%%" % [fname, ft, tname, tt, chance]
			l.add_theme_font_size_override("font_size", 14)
			l.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
			row.add_child(l)

			for d in range(1, max_dice + 1):
				var db := Button.new()
				db.text = "%d🎲" % d
				db.custom_minimum_size = Vector2(46, 32)
				if _selected_dice == d:
					UITheme.style_gold_button(db)
				else:
					UITheme.style_button(db)
				db.pressed.connect(func():
					_selected_dice = d
					_rebuild_action_bar(engine, true)
				)
				row.add_child(db)

			var atk_btn := Button.new()
			atk_btn.text = "⚔ Atacar"
			UITheme.style_danger_button(atk_btn)
			atk_btn.pressed.connect(func(): attack_requested.emit(_selected_dice))
			row.add_child(atk_btn)

			var blitz_btn := Button.new()
			blitz_btn.text = "⚡ Blitz"
			blitz_btn.tooltip_text = "Atacar automaticamente até conquistar ou restar 1 tropa"
			UITheme.style_gold_button(blitz_btn)
			blitz_btn.pressed.connect(func(): blitz_requested.emit(_selected_dice))
			row.add_child(blitz_btn)

		var next_btn := Button.new()
		next_btn.text = "➡ Remanejar"
		UITheme.style_button(next_btn, Color(0.14, 0.34, 0.46, 0.95), UITheme.ACCENT_CYAN)
		next_btn.pressed.connect(func(): enter_fortify_requested.emit())
		row.add_child(next_btn)
		return

	# FASE DE REMANEJAMENTO
	if state.phase == WarTypes.Phase.FORTIFY:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		_action_box.add_child(row)

		if _selected_from == "":
			var l := Label.new()
			l.text = "Remanejamento (1 fronteira por tropa): selecione uma origem sua ou finalize o turno."
			l.add_theme_font_size_override("font_size", 13)
			row.add_child(l)
		elif _selected_to == "":
			var fname: String = MapData.get_territory(_selected_from)["name"]
			var mov := state.get_movable_troops(_selected_from)
			var l := Label.new()
			l.text = "Origem: %s (%d móveis) → Clique em um território aliado vizinho (em ciano)." % [fname, mov]
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
			row.add_child(l)
			var clr := Button.new()
			clr.text = "Cancelar"
			UITheme.style_button(clr)
			clr.pressed.connect(func(): clear_selection_requested.emit())
			row.add_child(clr)
		else:
			var fname: String = MapData.get_territory(_selected_from)["name"]
			var tname: String = MapData.get_territory(_selected_to)["name"]
			var mov := state.get_movable_troops(_selected_from)
			_fortify_amount = clampi(_fortify_amount, 1, maxi(1, mov))

			var l := Label.new()
			l.text = "%s → %s:" % [fname, tname]
			l.add_theme_font_size_override("font_size", 13)
			row.add_child(l)

			var minus_b := Button.new()
			minus_b.text = "−"
			minus_b.custom_minimum_size = Vector2(32, 30)
			UITheme.style_button(minus_b)
			minus_b.pressed.connect(func():
				_fortify_amount = maxi(1, _fortify_amount - 1)
				_rebuild_action_bar(engine, true)
			)
			row.add_child(minus_b)

			var val_l := Label.new()
			val_l.text = " %d / %d " % [_fortify_amount, mov]
			val_l.add_theme_font_size_override("font_size", 14)
			val_l.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
			row.add_child(val_l)

			var plus_b := Button.new()
			plus_b.text = "+"
			plus_b.custom_minimum_size = Vector2(32, 30)
			UITheme.style_button(plus_b)
			plus_b.pressed.connect(func():
				_fortify_amount = mini(mov, _fortify_amount + 1)
				_rebuild_action_bar(engine, true)
			)
			row.add_child(plus_b)

			var all_b := Button.new()
			all_b.text = "Todos"
			UITheme.style_button(all_b)
			all_b.pressed.connect(func():
				_fortify_amount = mov
				_rebuild_action_bar(engine, true)
			)
			row.add_child(all_b)

			var mv_btn := Button.new()
			mv_btn.text = "🛡 Mover"
			UITheme.style_success_button(mv_btn)
			mv_btn.pressed.connect(func(): fortify_requested.emit(_fortify_amount))
			row.add_child(mv_btn)

		var end_btn := Button.new()
		end_btn.text = "✓ Finalizar Turno"
		UITheme.style_gold_button(end_btn)
		end_btn.pressed.connect(func(): end_turn_requested.emit())
		row.add_child(end_btn)

# ===================== MODAIS =====================

func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.02, 0.03, 0.06, 0.72)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	# --- MODAL DE OCUPAÇÃO ---
	_occupation_modal = PanelContainer.new()
	_occupation_modal.visible = false
	_occupation_modal.custom_minimum_size = Vector2(440, 0)
	_occupation_modal.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_GOLD, 14, 2, 22))
	center.add_child(_occupation_modal)

	var occ_v := VBoxContainer.new()
	occ_v.add_theme_constant_override("separation", 12)
	_occupation_modal.add_child(occ_v)

	_occ_title = Label.new()
	_occ_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_occ_title.add_theme_font_size_override("font_size", 20)
	_occ_title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	occ_v.add_child(_occ_title)

	_occ_desc = Label.new()
	_occ_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_occ_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_occ_desc.add_theme_font_size_override("font_size", 13)
	_occ_desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	occ_v.add_child(_occ_desc)

	_occ_val_lbl = Label.new()
	_occ_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_occ_val_lbl.add_theme_font_size_override("font_size", 26)
	_occ_val_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	occ_v.add_child(_occ_val_lbl)

	_occ_slider = HSlider.new()
	_occ_slider.min_value = 1
	_occ_slider.max_value = 3
	_occ_slider.step = 1
	_occ_slider.value_changed.connect(func(v: float): _occ_val_lbl.text = "%d tropa(s)" % int(v))
	occ_v.add_child(_occ_slider)

	_occ_quick_row = HBoxContainer.new()
	_occ_quick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_occ_quick_row.add_theme_constant_override("separation", 8)
	occ_v.add_child(_occ_quick_row)

	_occ_confirm_btn = Button.new()
	_occ_confirm_btn.text = "Confirmar Ocupação"
	_occ_confirm_btn.custom_minimum_size = Vector2(0, 42)
	UITheme.style_gold_button(_occ_confirm_btn)
	_occ_confirm_btn.pressed.connect(func():
		SoundManager.play_place_troop()
		occupy_confirmed.emit(int(_occ_slider.value))
	)
	occ_v.add_child(_occ_confirm_btn)

	# --- MODAL DE CARTAS ---
	_cards_modal = PanelContainer.new()
	_cards_modal.visible = false
	_cards_modal.custom_minimum_size = Vector2(640, 0)
	_cards_modal.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_GOLD, 14, 2, 22))
	center.add_child(_cards_modal)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	_cards_modal.add_child(cv)

	var ct := Label.new()
	ct.text = "🃏 SUAS CARTAS DE TERRITÓRIO"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_font_size_override("font_size", 20)
	ct.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	cv.add_child(ct)

	_cards_info_lbl = Label.new()
	_cards_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cards_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_cards_info_lbl.add_theme_font_size_override("font_size", 13)
	_cards_info_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	cv.add_child(_cards_info_lbl)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 3
	_cards_grid.add_theme_constant_override("h_separation", 10)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	cv.add_child(_cards_grid)

	var c_btns := HBoxContainer.new()
	c_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	c_btns.add_theme_constant_override("separation", 10)
	cv.add_child(c_btns)

	_cards_auto_btn = Button.new()
	_cards_auto_btn.text = "✨ Trocar Melhor Trinca"
	UITheme.style_success_button(_cards_auto_btn)
	_cards_auto_btn.pressed.connect(_on_auto_trade_pressed)
	c_btns.add_child(_cards_auto_btn)

	_cards_trade_btn = Button.new()
	_cards_trade_btn.text = "Trocar Selecionadas"
	UITheme.style_gold_button(_cards_trade_btn)
	_cards_trade_btn.pressed.connect(func():
		if _selected_card_indices.size() == 3:
			trade_cards_requested.emit(_selected_card_indices.duplicate())
			_close_all_modals()
	)
	c_btns.add_child(_cards_trade_btn)

	_cards_close_btn = Button.new()
	_cards_close_btn.text = "Fechar"
	UITheme.style_button(_cards_close_btn)
	_cards_close_btn.pressed.connect(_close_all_modals)
	c_btns.add_child(_cards_close_btn)

	# --- MODAL DE VITÓRIA ---
	_victory_modal = PanelContainer.new()
	_victory_modal.visible = false
	_victory_modal.custom_minimum_size = Vector2(540, 0)
	_victory_modal.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_GOLD, 16, 2, 24))
	center.add_child(_victory_modal)

	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 12)
	_victory_modal.add_child(vv)

	_victory_title = Label.new()
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 28)
	_victory_title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	vv.add_child(_victory_title)

	_victory_reason = Label.new()
	_victory_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reason.autowrap_mode = TextServer.AUTOWRAP_WORD
	_victory_reason.add_theme_font_size_override("font_size", 15)
	vv.add_child(_victory_reason)

	_victory_stats = VBoxContainer.new()
	_victory_stats.add_theme_constant_override("separation", 6)
	vv.add_child(_victory_stats)

	var v_btns := HBoxContainer.new()
	v_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	v_btns.add_theme_constant_override("separation", 12)
	vv.add_child(v_btns)

	var again_b := Button.new()
	again_b.text = "🔁 Jogar Novamente"
	UITheme.style_gold_button(again_b)
	again_b.pressed.connect(func():
		_close_all_modals()
		menu_restart_requested.emit()
	)
	v_btns.add_child(again_b)

	var setup_b := Button.new()
	setup_b.text = "⚙ Nova Configuração"
	UITheme.style_button(setup_b)
	setup_b.pressed.connect(func():
		_close_all_modals()
		menu_return_setup_requested.emit()
	)
	v_btns.add_child(setup_b)

	# --- MODAL DE MENU / PAUSA ---
	_menu_modal = PanelContainer.new()
	_menu_modal.visible = false
	_menu_modal.custom_minimum_size = Vector2(360, 0)
	_menu_modal.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_CARD, UITheme.BORDER_GOLD, 14, 2, 22))
	center.add_child(_menu_modal)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	_menu_modal.add_child(mv)

	var mt := Label.new()
	mt.text = "MENU DA PARTIDA"
	mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mt.add_theme_font_size_override("font_size", 20)
	mt.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	mv.add_child(mt)

	_add_menu_button(mv, "▶ Continuar", "gold", _close_all_modals)
	_add_menu_button(mv, "💾 Salvar Partida Agora", "success", _on_menu_save)
	_add_menu_button(mv, "🔁 Reiniciar Partida", "normal", _on_menu_restart)
	_add_menu_button(mv, "⚙ Voltar para Configuração", "normal", _on_menu_return_setup)
	_add_menu_button(mv, "✕ Sair do Jogo", "danger", _on_menu_quit)

func _add_menu_button(parent: VBoxContainer, label: String, style_kind: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 40)
	match style_kind:
		"gold":
			UITheme.style_gold_button(b)
		"success":
			UITheme.style_success_button(b)
		"danger":
			UITheme.style_danger_button(b)
		_:
			UITheme.style_button(b)
	b.pressed.connect(cb)
	parent.add_child(b)

func _on_menu_save() -> void:
	save_requested.emit()
	_close_all_modals()

func _on_menu_restart() -> void:
	_close_all_modals()
	menu_restart_requested.emit()

func _on_menu_return_setup() -> void:
	_close_all_modals()
	menu_return_setup_requested.emit()

func _on_menu_quit() -> void:
	get_tree().quit()

func _show_modal(modal: PanelContainer) -> void:
	_occupation_modal.visible = false
	_cards_modal.visible = false
	_victory_modal.visible = false
	_menu_modal.visible = false
	modal.visible = true
	_modal_backdrop.visible = true

func _close_all_modals() -> void:
	_modal_backdrop.visible = false
	_occupation_modal.visible = false
	_cards_modal.visible = false
	_victory_modal.visible = false
	_menu_modal.visible = false

func _open_occupation_modal(po: Dictionary) -> void:
	var from_name: String = MapData.get_territory(str(po["from"]))["name"]
	var to_name: String = MapData.get_territory(str(po["to"]))["name"]
	var min_m := int(po["min"])
	var max_m := int(po["max"])

	_occ_title.text = "⚔ %s CONQUISTADO!" % to_name.to_upper()
	_occ_desc.text = "Escolha quantas tropas mover de %s para %s (teto clássico: até 3 tropas)." % [from_name, to_name]
	_occ_slider.min_value = min_m
	_occ_slider.max_value = max_m
	_occ_slider.value = max_m
	_occ_val_lbl.text = "%d tropa(s)" % max_m

	for c in _occ_quick_row.get_children():
		c.queue_free()
	for v in range(min_m, max_m + 1):
		var qb := Button.new()
		qb.text = "Mover %d" % v
		qb.custom_minimum_size = Vector2(96, 36)
		UITheme.style_button(qb)
		qb.pressed.connect(func():
			SoundManager.play_place_troop()
			occupy_confirmed.emit(v)
		)
		_occ_quick_row.add_child(qb)

	_show_modal(_occupation_modal)

func _refresh_cards_modal() -> void:
	for c in _cards_grid.get_children():
		c.queue_free()

	var human := _last_state.get_human_player()
	var hid := int(human["id"])
	var hand: Array = human["cards"]
	var next_val := CardSystem.get_trade_value(_last_state.completed_trades)
	var can_trade := _last_engine.can_trade_cards(hid)
	var must_trade := _last_engine.must_trade_cards(hid)

	_cards_info_lbl.text = "Próxima troca vale +%d exércitos (+2 extras em territórios seus).\nCombinação: 3 símbolos iguais, 3 diferentes ou com Coringa." % next_val
	_cards_close_btn.disabled = must_trade

	if hand.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Você ainda não possui cartas. Conquiste ao menos 1 território no turno para ganhar 1 carta."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		_cards_grid.add_child(empty_l)

	for i in range(hand.size()):
		var card: Dictionary = hand[i]
		var sym := int(card["symbol"])
		var tid := str(card.get("territory_id", ""))
		var owns := tid != "" and _last_state.get_owner(tid) == hid
		var selected := i in _selected_card_indices

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 92)
		var bonus_tag := "\n★ +2 bônus (seu!)" if owns else ""
		btn.text = "%s  %s\n%s%s" % [WarTypes.symbol_glyph(sym), WarTypes.symbol_label(sym), card["name"], bonus_tag]
		btn.add_theme_font_size_override("font_size", 13)
		if selected:
			UITheme.style_gold_button(btn)
		elif owns:
			UITheme.style_button(btn, Color(0.11, 0.24, 0.16, 0.95), UITheme.ACCENT_GREEN)
		else:
			UITheme.style_button(btn)
		btn.pressed.connect(_on_card_clicked.bind(i))
		_cards_grid.add_child(btn)

	var valid_sel := false
	if _selected_card_indices.size() == 3:
		valid_sel = CardSystem.is_valid_set([
			hand[_selected_card_indices[0]],
			hand[_selected_card_indices[1]],
			hand[_selected_card_indices[2]],
		])
	_cards_trade_btn.disabled = not (can_trade and valid_sel)
	_cards_trade_btn.text = "Trocar Selecionadas (+%d)" % next_val
	_cards_auto_btn.disabled = not can_trade

func _on_card_clicked(idx: int) -> void:
	SoundManager.play_click()
	if idx in _selected_card_indices:
		_selected_card_indices.erase(idx)
	elif _selected_card_indices.size() < 3:
		_selected_card_indices.append(idx)
	_refresh_cards_modal()

func _on_auto_trade_pressed() -> void:
	if _last_engine == null:
		return
	var human := _last_state.get_human_player()
	var hid := int(human["id"])
	var owned_map := {}
	for tid in _last_state.get_player_territories(hid):
		owned_map[tid] = true
	var best := CardSystem.pick_best_set(human["cards"], owned_map)
	if not best.is_empty():
		trade_cards_requested.emit(best)
		_close_all_modals()

func _open_victory_modal(state: GameState) -> void:
	var winner := state.get_player(state.winner_id)
	_victory_title.text = "🏆 VITÓRIA DE %s!" % str(winner.get("name", "?")).to_upper()
	_victory_reason.text = "Turno %d • %s" % [state.turn_number, state.winner_reason]

	for c in _victory_stats.get_children():
		c.queue_free()

	for p in state.players:
		var st: Dictionary = p["stats"]
		var pid := int(p["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_victory_stats.add_child(row)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = WarTypes.color_main(str(p["color"]))
		row.add_child(dot)

		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text = "%s — Territórios: %d | Conquistas: %d | Batalhas vencidas: %d" % [
			p["name"], state.get_player_territories(pid).size(),
			int(st["territories_conquered"]), int(st["battles_won"])
		]
		l.add_theme_font_size_override("font_size", 12)
		row.add_child(l)

	_show_modal(_victory_modal)
