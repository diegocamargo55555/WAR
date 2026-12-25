extends Node

var board_3d: Board3D
var engine: RulesEngine
var ai_controller: AIController
var setup_screen: SetupScreen
var hud: GameHUD

var _last_config: Dictionary = {}
var _selected_from: String = ""
var _selected_to: String = ""
var _reinforce_step: int = 1
var _blitz_running: bool = false
var _in_match: bool = false

func _ready() -> void:
	# Tabuleiro 3D sempre presente (serve inclusive de fundo vivo no menu de setup)
	board_3d = Board3D.new()
	add_child(board_3d)
	board_3d.territory_clicked.connect(_on_territory_clicked)
	board_3d.territory_hovered.connect(_on_territory_hovered)

	# Controlador de IA
	ai_controller = AIController.new()
	add_child(ai_controller)
	ai_controller.ai_action_highlight.connect(_on_ai_action_highlight)

	# Camada de UI
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	hud = GameHUD.new()
	hud.visible = false
	ui_layer.add_child(hud)
	_connect_hud_signals()

	setup_screen = SetupScreen.new()
	ui_layer.add_child(setup_screen)
	setup_screen.start_game_requested.connect(_start_new_match)
	setup_screen.continue_game_requested.connect(_continue_saved_match)

	# Inicializa um estado decorativo no fundo 3D enquanto está na tela de Setup
	_init_preview_board()

func _process(_delta: float) -> void:
	if board_3d != null:
		var over_ui := setup_screen.visible or hud.is_modal_open() or (get_viewport().gui_get_hovered_control() != null)
		board_3d.set_pointer_over_ui(over_ui)

func _init_preview_board() -> void:
	var preview_engine := RulesEngine.new(777)
	preview_engine.start_new_game({
		"players": [
			{"name": "A", "color": "red", "is_bot": true, "difficulty": 1},
			{"name": "B", "color": "blue", "is_bot": true, "difficulty": 1},
			{"name": "C", "color": "green", "is_bot": true, "difficulty": 1},
			{"name": "D", "color": "yellow", "is_bot": true, "difficulty": 1},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	})
	board_3d.sync_from_state(preview_engine.state, {})

func _connect_hud_signals() -> void:
	hud.ai_speed_changed.connect(func(spd: int): ai_controller.set_speed(spd))
	hud.ai_pause_toggled.connect(func(p: bool): ai_controller.set_paused(p))
	hud.map_mode_toggled.connect(func(use_cont: bool): board_3d.set_continent_color_mode(use_cont))
	hud.reset_camera_requested.connect(func(): board_3d.camera_rig.reset_view())
	hud.save_requested.connect(_manual_save)
	hud.menu_return_setup_requested.connect(_return_to_setup)
	hud.menu_restart_requested.connect(func():
		if not _last_config.is_empty():
			_start_new_match(_last_config, ai_controller.ai_speed)
	)
	hud.reinforce_step_changed.connect(func(step: int): _reinforce_step = step)
	hud.attack_requested.connect(_on_human_attack)
	hud.blitz_requested.connect(_on_human_blitz)
	hud.clear_selection_requested.connect(_clear_selection)
	hud.enter_fortify_requested.connect(_on_human_enter_fortify)
	hud.occupy_confirmed.connect(_on_human_occupy)
	hud.fortify_requested.connect(_on_human_fortify)
	hud.end_turn_requested.connect(_on_human_end_turn)
	hud.trade_cards_requested.connect(_on_human_trade_cards)
	hud.turn_handoff_confirmed.connect(_on_turn_handoff_confirmed)

func _attach_engine(new_engine: RulesEngine) -> void:
	engine = new_engine
	ai_controller.setup(engine)
	engine.state_changed.connect(_on_state_changed)
	engine.turn_started.connect(_on_turn_started)
	engine.battle_resolved.connect(_on_battle_resolved)
	engine.territory_conquered.connect(_on_territory_conquered)
	engine.card_traded.connect(_on_card_traded)
	engine.game_over.connect(_on_game_over)
	engine.log_added.connect(func(entry: Dictionary): hud.combat_log.append_entry(entry))

func _start_new_match(config: Dictionary, initial_speed: int) -> void:
	_last_config = config.duplicate(true)
	_selected_from = ""
	_selected_to = ""
	_blitz_running = false
	_in_match = true

	ai_controller.stop()
	ai_controller.set_paused(false)
	ai_controller.set_speed(initial_speed)
	hud.set_ai_paused_ui(false)
	hud.set_ai_speed_ui(initial_speed)
	hud.reset_turn_privacy()
	hud._close_all_modals()
	hud.combat_log.clear_log()

	setup_screen.visible = false
	hud.visible = true
	board_3d.camera_rig.reset_view()

	var new_engine := RulesEngine.new()
	_attach_engine(new_engine)
	engine.start_new_game(config)

	_sync_all()
	SaveManager.save_game(engine.state)

func _continue_saved_match() -> void:
	var loaded := SaveManager.load_game()
	if loaded == null:
		hud.show_toast("Não foi possível carregar o save.", true)
		return

	_selected_from = ""
	_selected_to = ""
	_blitz_running = false
	_in_match = true

	ai_controller.stop()
	ai_controller.set_paused(false)
	hud.set_ai_paused_ui(false)
	hud.reset_turn_privacy()
	hud._close_all_modals()

	var new_engine := RulesEngine.new()
	_attach_engine(new_engine)
	engine.load_state(loaded)
	hud.combat_log.set_entries(loaded.combat_log)

	setup_screen.visible = false
	hud.visible = true
	board_3d.camera_rig.reset_view()

	var active := engine.state.get_active_player()
	if engine.state.phase != WarTypes.Phase.GAME_OVER and not active.is_empty():
		if bool(active["is_bot"]):
			ai_controller.call_deferred("start_bot_turn_if_needed")
		elif engine.state.get_alive_human_players().size() >= 2:
			hud.open_handoff_modal(active, engine.state.turn_number)

	_sync_all()

func _return_to_setup() -> void:
	_in_match = false
	_blitz_running = false
	ai_controller.stop()
	if engine != null and engine.state.phase != WarTypes.Phase.GAME_OVER:
		SaveManager.save_game(engine.state)
	hud.visible = false
	setup_screen.refresh_save_button()
	setup_screen.visible = true

func _manual_save() -> void:
	if engine == null:
		return
	if SaveManager.save_game(engine.state):
		SoundManager.play_click()
		hud.show_toast("Partida salva com sucesso!")
	else:
		hud.show_toast("Erro ao salvar partida.", true)

# ===================== INTERAÇÃO HUMANA NO TABULEIRO =====================

func _on_territory_hovered(tid: String) -> void:
	if not _in_match or engine == null:
		return
	hud.update_hover_tooltip(engine.state, tid)

func _on_territory_clicked(tid: String) -> void:
	if not _in_match or engine == null or _blitz_running or hud.is_modal_open():
		return
	var state := engine.state
	if state.phase == WarTypes.Phase.GAME_OVER or state.has_pending_occupation():
		return
	var active := state.get_active_player()
	if active.is_empty() or bool(active["is_bot"]):
		return

	var hid := int(active["id"])

	# Troca obrigatória bloqueia cliques no mapa
	if engine.must_trade_cards(hid):
		SoundManager.play_error()
		hud.show_toast("Troque suas cartas obrigatórias (5+) primeiro!", true)
		hud.open_cards_modal()
		return

	# FASE REFORÇO (ou reforços de troca forçada durante ataque)
	if state.phase == WarTypes.Phase.REINFORCE or state.get_total_reinforcements_left() > 0:
		if state.get_owner(tid) != hid:
			SoundManager.play_error()
			hud.show_toast("Escolha um território seu para posicionar tropas.", true)
			return
		var max_here := state.get_max_placeable_on(hid, tid)
		if max_here <= 0:
			SoundManager.play_error()
			hud.show_toast("Os reforços restantes são bônus exclusivos de outro continente!", true)
			return
		var amt := max_here if _reinforce_step < 0 else mini(_reinforce_step, max_here)
		var res := engine.place_reinforcement(hid, tid, amt)
		if bool(res["ok"]):
			SoundManager.play_place_troop()
			board_3d.show_reinforce_fx(tid, int(res["placed"]), WarTypes.AISpeed.NORMAL)
		else:
			SoundManager.play_error()
			hud.show_toast(str(res.get("error", "Erro")), true)
		return

	# FASE ATAQUE
	if state.phase == WarTypes.Phase.ATTACK:
		var owner_id := state.get_owner(tid)
		if owner_id == hid:
			if state.get_troops(tid) < 2:
				SoundManager.play_error()
				hud.show_toast("Precisa de pelo menos 2 tropas para atacar.", true)
				return
			SoundManager.play_click()
			_selected_from = tid
			_selected_to = ""
			_sync_all()
		else:
			if _selected_from != "" and engine.can_attack(hid, _selected_from, tid):
				SoundManager.play_click()
				_selected_to = tid
				_sync_all()
			else:
				SoundManager.play_error()
				hud.show_toast("Selecione primeiro um território seu (2+ tropas) adjacente a este alvo.", true)
		return

	# FASE REMANEJAMENTO
	if state.phase == WarTypes.Phase.FORTIFY:
		if state.get_owner(tid) != hid:
			SoundManager.play_error()
			hud.show_toast("No remanejamento, selecione apenas territórios seus.", true)
			return
		if _selected_from == "":
			if state.get_movable_troops(tid) < 1:
				SoundManager.play_error()
				hud.show_toast("Este território não tem tropas disponíveis para mover neste turno.", true)
				return
			SoundManager.play_click()
			_selected_from = tid
			_selected_to = ""
			_sync_all()
		elif tid == _selected_from:
			_clear_selection()
		elif engine.can_fortify(hid, _selected_from, tid):
			SoundManager.play_click()
			_selected_to = tid
			_sync_all()
		elif state.get_movable_troops(tid) >= 1:
			# Troca a origem selecionada
			SoundManager.play_click()
			_selected_from = tid
			_selected_to = ""
			_sync_all()
		else:
			SoundManager.play_error()
			hud.show_toast("Selecione um território aliado diretamente adjacente à origem.", true)

func _on_human_attack(dice_count: int) -> void:
	if engine == null or _selected_from == "" or _selected_to == "":
		return
	var hid := engine.state.get_active_player_id()
	var res := engine.attack(hid, _selected_from, _selected_to, dice_count)
	if not bool(res["ok"]):
		SoundManager.play_error()
		hud.show_toast(str(res.get("error", "Ataque inválido")), true)
		return
	if engine.state.get_troops(_selected_from) < 2 and not engine.state.has_pending_occupation():
		_selected_from = ""
		_selected_to = ""
	_sync_all()

func _on_human_blitz(dice_count: int) -> void:
	if engine == null or _blitz_running or _selected_from == "" or _selected_to == "":
		return
	_blitz_running = true
	var hid := engine.state.get_active_player_id()
	var from_id := _selected_from
	var to_id := _selected_to

	while _blitz_running and is_inside_tree():
		if engine.state.phase != WarTypes.Phase.ATTACK or engine.state.has_pending_occupation():
			break
		if not engine.can_attack(hid, from_id, to_id):
			break
		var max_d := mini(dice_count, mini(3, engine.state.get_troops(from_id) - 1))
		var res := engine.attack(hid, from_id, to_id, max_d)
		if not bool(res["ok"]) or bool(res["battle"]["conquered"]):
			break
		await get_tree().create_timer(0.22).timeout

	_blitz_running = false
	if engine.state.get_troops(_selected_from) < 2 and not engine.state.has_pending_occupation():
		_selected_from = ""
		_selected_to = ""
	_sync_all()

func _on_human_occupy(amount: int) -> void:
	if engine == null:
		return
	var hid := engine.state.get_active_player_id()
	var po := engine.state.pending_occupation.duplicate()
	var res := engine.occupy_territory(hid, amount)
	if bool(res["ok"]):
		# Se destino ficou com 2+ tropas, já seleciona como possível nova origem de ataque!
		var to_id := str(po.get("to", ""))
		if engine.state.get_troops(to_id) >= 2:
			_selected_from = to_id
			_selected_to = ""
		else:
			_selected_from = ""
			_selected_to = ""
		_sync_all()

func _on_human_enter_fortify() -> void:
	if engine == null:
		return
	SoundManager.play_click()
	_selected_from = ""
	_selected_to = ""
	var res := engine.enter_fortify_phase(engine.state.get_active_player_id())
	if not bool(res["ok"]):
		SoundManager.play_error()
		hud.show_toast(str(res.get("error", "")), true)

func _on_human_fortify(amount: int) -> void:
	if engine == null or _selected_from == "" or _selected_to == "":
		return
	var hid := engine.state.get_active_player_id()
	var f := _selected_from
	var t := _selected_to
	var res := engine.fortify(hid, f, t, amount)
	if bool(res["ok"]):
		SoundManager.play_place_troop()
		board_3d.show_fortify_fx(f, t, int(res["moved"]), WarTypes.AISpeed.NORMAL)
		if engine.state.get_movable_troops(f) <= 0:
			_selected_from = ""
			_selected_to = ""
		else:
			_selected_to = ""
		_sync_all()
	else:
		SoundManager.play_error()
		hud.show_toast(str(res.get("error", "")), true)

func _on_human_end_turn() -> void:
	if engine == null:
		return
	SoundManager.play_click()
	_selected_from = ""
	_selected_to = ""
	var res := engine.end_turn(engine.state.get_active_player_id())
	if not bool(res["ok"]):
		SoundManager.play_error()
		hud.show_toast(str(res.get("error", "")), true)

func _on_human_trade_cards(indices: Array) -> void:
	if engine == null:
		return
	var hid := engine.state.get_active_player_id()
	var res := engine.trade_cards(hid, indices)
	if not bool(res["ok"]):
		SoundManager.play_error()
		hud.show_toast(str(res.get("error", "Erro na troca")), true)

func _clear_selection() -> void:
	_selected_from = ""
	_selected_to = ""
	_sync_all()

# ===================== EVENTOS DA ENGINE & IA =====================

func _on_state_changed() -> void:
	if _in_match:
		_sync_all()

func _on_turn_started(player_id: int, turn_number: int) -> void:
	_selected_from = ""
	_selected_to = ""
	hud.reset_turn_privacy()
	var p := engine.state.get_player(player_id)
	if not p.is_empty():
		if bool(p["is_bot"]):
			ai_controller.call_deferred("start_bot_turn_if_needed")
		else:
			SaveManager.save_game(engine.state)
			if engine.state.get_alive_human_players().size() >= 2:
				hud.open_handoff_modal(p, turn_number)
			else:
				hud.show_toast("Sua vez! Aloque seus reforços.")

func _on_turn_handoff_confirmed() -> void:
	if engine == null:
		return
	_sync_all()
	var active := engine.state.get_active_player()
	if not active.is_empty():
		hud.show_toast("Vez de %s! Aloque seus reforços." % active["name"])

func _on_battle_resolved(info: Dictionary) -> void:
	var attacker := engine.state.get_player(int(info["attacker_id"]))
	var is_bot := bool(attacker.get("is_bot", false))
	var eff_speed := ai_controller.ai_speed if is_bot else WarTypes.AISpeed.NORMAL

	if eff_speed != WarTypes.AISpeed.TURBO:
		SoundManager.play_dice()
		var from_id := str(info["from_id"])
		var to_id := str(info["to_id"])
		board_3d.show_attack_fx(
			from_id, to_id, str(attacker["color"]),
			int(info["attacker_losses"]), int(info["defender_losses"]),
			bool(info["conquered"]), eff_speed
		)
		var hold := 1.05 if not is_bot else WarTypes.speed_dice_duration(eff_speed)
		hud.dice_overlay.show_battle(
			info,
			MapData.get_territory(from_id)["name"],
			MapData.get_territory(to_id)["name"],
			hold
		)

func _on_territory_conquered(_from_id: String, _to_id: String, conqueror_id: int, _prev_owner: int) -> void:
	var p := engine.state.get_player(conqueror_id)
	var is_bot := bool(p.get("is_bot", false))
	if not is_bot or ai_controller.ai_speed <= WarTypes.AISpeed.FAST:
		SoundManager.play_conquest()

func _on_card_traded(player_id: int, troops_gained: int, _bonus_territories: Array) -> void:
	var p := engine.state.get_player(player_id)
	if not bool(p.get("is_bot", false)) or ai_controller.ai_speed <= WarTypes.AISpeed.FAST:
		SoundManager.play_card_trade()
	if not bool(p.get("is_bot", false)):
		if engine.state.is_hotseat_mode():
			hud.show_toast("%s trocou cartas: +%d exércitos!" % [p["name"], troops_gained])
		else:
			hud.show_toast("Troca realizada: +%d exércitos!" % troops_gained)

func _on_game_over(_winner_id: int, _reason: String) -> void:
	_blitz_running = false
	ai_controller.stop()
	SoundManager.play_victory()
	SaveManager.delete_save()
	_sync_all()

func _on_ai_action_highlight(from_id: String, to_id: String, action_type: String) -> void:
	if ai_controller.ai_speed == WarTypes.AISpeed.TURBO:
		return
	if action_type == "reinforce" and from_id != "":
		board_3d.show_reinforce_fx(from_id, 1, ai_controller.ai_speed)
	elif action_type == "fortify" and from_id != "" and to_id != "":
		board_3d.show_fortify_fx(from_id, to_id, 1, ai_controller.ai_speed)

func _sync_all() -> void:
	if engine == null:
		return
	var highlights := _compute_highlights()
	board_3d.sync_from_state(engine.state, highlights)
	hud.sync(engine, _selected_from, _selected_to)

func _compute_highlights() -> Dictionary:
	var h := {}
	if engine == null:
		return h
	var state := engine.state
	var active := state.get_active_player()
	if active.is_empty() or bool(active["is_bot"]) or state.phase == WarTypes.Phase.GAME_OVER or hud.is_handoff_open():
		return h

	var hid := int(active["id"])
	if state.phase == WarTypes.Phase.REINFORCE or state.get_total_reinforcements_left() > 0:
		for tid in state.get_player_territories(hid):
			if state.get_max_placeable_on(hid, tid) > 0:
				h[tid] = Territory3D.HighlightState.REINFORCE_TARGET
		return h

	if state.phase == WarTypes.Phase.ATTACK:
		if _selected_from != "":
			h[_selected_from] = Territory3D.HighlightState.SELECTED
			for nid in MapData.get_neighbors(_selected_from):
				if engine.can_attack(hid, _selected_from, nid):
					h[nid] = Territory3D.HighlightState.ATTACK_TARGET
		if _selected_to != "":
			h[_selected_to] = Territory3D.HighlightState.ATTACK_TARGET
		return h

	if state.phase == WarTypes.Phase.FORTIFY:
		if _selected_from != "":
			h[_selected_from] = Territory3D.HighlightState.SELECTED
			for nid in MapData.get_neighbors(_selected_from):
				if engine.can_fortify(hid, _selected_from, nid):
					h[nid] = Territory3D.HighlightState.FORTIFY_TARGET
		return h

	return h
