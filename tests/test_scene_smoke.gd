extends Node

func _ready() -> void:
	print("=== SMOKE TEST: CENA COMPLETA Main.tscn (3D + HUD + IA + Autoloads) ===")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	if packed == null:
		printerr("[FAIL] Não foi possível carregar res://scenes/Main.tscn")
		get_tree().quit(1)
		return

	var main_node := packed.instantiate()
	add_child(main_node)
	call_deferred("_verify_scene", main_node)

func _verify_scene(main_node: Node) -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	if main_node.board_3d == null or main_node.board_3d.territories.size() != 42:
		printerr("[FAIL] Board3D não instanciou os 42 territórios 3D!")
		get_tree().quit(1)
		return
	print("[OK]   Board3D instanciou os 42 territórios 3D extrudados + colisores")

	# Simula início de partida vindo do SetupScreen (4 jogadores, humano azul, IA Turbo)
	main_node.setup_screen.start_game_requested.emit({
		"players": [
			{"name": "Comandante", "color": "blue", "is_bot": false, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Vermelho", "color": "red", "is_bot": true, "difficulty": WarTypes.AIDifficulty.EASY},
			{"name": "Bot Verde", "color": "green", "is_bot": true, "difficulty": WarTypes.AIDifficulty.MEDIUM},
			{"name": "Bot Preto", "color": "black", "is_bot": true, "difficulty": WarTypes.AIDifficulty.HARD},
		],
		"win_mode": WarTypes.WinMode.SECRET_OBJECTIVES,
	}, WarTypes.AISpeed.TURBO)

	await get_tree().process_frame
	if main_node.engine == null or not main_node.hud.visible or main_node.setup_screen.visible:
		printerr("[FAIL] Transição Setup -> Partida não ocorreu corretamente!")
		get_tree().quit(1)
		return
	print("[OK]   Transição SetupScreen -> Partida ativa (HUD visível, Setup oculto)")

	# Simula jogador humano alocando todos os reforços, entrando em fortify e encerrando turno
	var hid: int = main_node.engine.state.get_active_player_id()
	var safety := 0
	while main_node.engine.state.get_total_reinforcements_left() > 0 and safety < 30:
		safety += 1
		for tid in main_node.engine.state.get_player_territories(hid):
			if main_node.engine.state.get_max_placeable_on(hid, tid) > 0:
				main_node._on_territory_clicked(tid)
				break

	if main_node.engine.state.phase != WarTypes.Phase.ATTACK:
		printerr("[FAIL] Após alocar reforços, fase esperada era ATTACK, obtida: %d" % main_node.engine.state.phase)
		get_tree().quit(1)
		return
	print("[OK]   Interação humana de reforço via clique no tabuleiro 3D funcionou")

	# Passa para remanejamento e encerra turno -> bots devem jogar automaticamente em Turbo!
	main_node._on_human_enter_fortify()
	main_node._on_human_end_turn()

	# Aguarda bots completarem a rodada e devolverem a vez ao humano (ou vencerem)
	var frames := 0
	while frames < 400:
		await get_tree().process_frame
		frames += 1
		if main_node.engine.state.phase == WarTypes.Phase.GAME_OVER:
			break
		if main_node.engine.state.get_active_player_id() == hid and main_node.engine.state.turn_number >= 2:
			break

	if main_node.engine.state.turn_number < 2 and main_node.engine.state.phase != WarTypes.Phase.GAME_OVER:
		printerr("[FAIL] Bots não concluíram o turno em Turbo (turno atual: %d, ativo: %d)" % [
			main_node.engine.state.turn_number, main_node.engine.state.get_active_player_id()])
		get_tree().quit(1)
		return

	print("[OK]   Todos os 3 Bots (Fácil/Médio/Difícil) jogaram em Turbo e devolveram o Turno %d ao humano" % main_node.engine.state.turn_number)
	print("[OK]   Log de Combate registrou %d entradas" % main_node.engine.state.combat_log.size())

	# Testa abrir modal de cartas e fechar sem erros
	main_node.hud.open_cards_modal()
	await get_tree().process_frame
	main_node.hud._close_all_modals()
	print("[OK]   Modais de UI (Cartas / Menu) abriram e fecharam sem erros")

	# ========== CENÁRIO 2: HOTSEAT (2 HUMANOS + 1 IA) VIA SetupScreen ==========
	main_node._return_to_setup()
	await get_tree().process_frame

	# Valida configuração padrão do SetupScreen (1 Humano + 3 IAs + 2 Não existe)
	if main_node.setup_screen.get_active_slot_count() != 4 or main_node.setup_screen.get_human_slot_count() != 1 or main_node.setup_screen.get_ai_slot_count() != 3:
		printerr("[FAIL] Configuração padrão do SetupScreen divergente!")
		get_tree().quit(1)
		return
	var default_players: Array = main_node.setup_screen.build_match_config()["players"]
	for dp in default_players:
		if str(dp["name"]) != WarTypes.color_name(str(dp["color"])):
			printerr("[FAIL] Nome padrão deveria ser apenas a cor (%s), obtido: %s" % [WarTypes.color_name(str(dp["color"])), str(dp["name"])])
			get_tree().quit(1)
			return
	print("[OK]   SetupScreen iniciou com 4 exércitos ativos (1 Humano, 3 IAs, 2 Não existe) nomeados apenas pela cor")

	# Testa bloqueio quando há apenas 1 exército ativo
	for cid in WarTypes.COLOR_IDS:
		main_node.setup_screen.set_slot_type(cid, WarTypes.PlayerSlotType.NONE)
	main_node.setup_screen.set_slot_type("red", WarTypes.PlayerSlotType.HUMAN)
	if not main_node.setup_screen._start_btn.disabled:
		printerr("[FAIL] Botão iniciar deveria estar desabilitado com apenas 1 jogador ativo!")
		get_tree().quit(1)
		return
	print("[OK]   SetupScreen bloqueou início com menos de 2 jogadores ativos")

	# Configura 2 humanos (Vermelho + Azul) e 1 IA Difícil (Verde) e valida build_match_config()
	main_node.setup_screen.set_slot_name("red", "Ana")
	main_node.setup_screen.set_slot_type("blue", WarTypes.PlayerSlotType.HUMAN)
	main_node.setup_screen.set_slot_name("blue", "Bruno")
	main_node.setup_screen.set_slot_type("green", WarTypes.PlayerSlotType.AI)
	main_node.setup_screen.set_slot_difficulty("green", WarTypes.AIDifficulty.HARD)
	var built_cfg: Dictionary = main_node.setup_screen.build_match_config()
	var built_players: Array = built_cfg["players"]
	if built_players.size() != 3 or str(built_players[0]["name"]) != "Ana" or bool(built_players[0]["is_bot"]) \
		or str(built_players[1]["name"]) != "Bruno" or bool(built_players[1]["is_bot"]) \
		or not bool(built_players[2]["is_bot"]) or int(built_players[2]["difficulty"]) != WarTypes.AIDifficulty.HARD:
		printerr("[FAIL] build_match_config() gerou configuração inesperada: %s" % str(built_players))
		get_tree().quit(1)
		return
	print("[OK]   SetupScreen.build_match_config() filtrou slots 'Não existe' e preservou nomes/dificuldades")

	main_node.setup_screen._ai_speed = WarTypes.AISpeed.TURBO
	main_node.setup_screen._on_start_pressed()
	await get_tree().process_frame

	if not main_node.engine.state.is_hotseat_mode() or main_node.engine.state.players.size() != 3:
		printerr("[FAIL] Partida Hotseat não iniciou com 3 jogadores (2 humanos + 1 IA)")
		get_tree().quit(1)
		return
	if not main_node.hud.is_handoff_open():
		printerr("[FAIL] Modal de passagem de turno deveria abrir no início do turno em Hotseat!")
		get_tree().quit(1)
		return
	if main_node.hud.is_objective_revealed():
		printerr("[FAIL] Objetivo secreto deveria iniciar oculto em Hotseat!")
		get_tree().quit(1)
		return

	# Confirma handoff de Ana, testa revelar objetivo e conclui turno de Ana
	main_node.hud.confirm_handoff()
	await get_tree().process_frame
	if main_node.hud.is_handoff_open():
		printerr("[FAIL] Modal de passagem de turno não fechou após confirmação!")
		get_tree().quit(1)
		return
	main_node.hud.toggle_objective_reveal()
	if not main_node.hud.is_objective_confirm_open() or main_node.hud.is_objective_revealed():
		printerr("[FAIL] Tentar revelar objetivo deveria abrir modal de confirmação de privacidade antes de exibir!")
		get_tree().quit(1)
		return
	main_node.hud.confirm_reveal_objective()
	if main_node.hud.is_objective_confirm_open() or not main_node.hud.is_objective_revealed():
		printerr("[FAIL] Confirmar privacidade não revelou o objetivo!")
		get_tree().quit(1)
		return

	_finish_human_turn_quick(main_node)
	await get_tree().process_frame

	# Agora deve ser turno de Bruno (id 1), novamente com handoff aberto e objetivo oculto!
	if main_node.engine.state.get_active_player_id() != 1:
		printerr("[FAIL] Esperado turno de Bruno (id 1), obtido %d" % main_node.engine.state.get_active_player_id())
		get_tree().quit(1)
		return
	if not main_node.hud.is_handoff_open() or main_node.hud.is_objective_revealed():
		printerr("[FAIL] Troca de turno em Hotseat não reabriu handoff ou não ocultou o objetivo!")
		get_tree().quit(1)
		return

	main_node.hud.confirm_handoff()
	await get_tree().process_frame
	_finish_human_turn_quick(main_node)

	# Aguarda o Bot Verde jogar em Turbo e devolver a vez para Ana no Turno 2
	frames = 0
	while frames < 400:
		await get_tree().process_frame
		frames += 1
		if main_node.engine.state.phase == WarTypes.Phase.GAME_OVER:
			break
		if main_node.engine.state.get_active_player_id() == 0 and main_node.engine.state.turn_number >= 2:
			break
	if main_node.engine.state.turn_number < 2 and main_node.engine.state.phase != WarTypes.Phase.GAME_OVER:
		printerr("[FAIL] Bot não devolveu turno 2 para Ana no cenário Hotseat!")
		get_tree().quit(1)
		return
	print("[OK]   Cenário Hotseat (2 Humanos + 1 IA) validou handoff, privacidade de objetivo e alternância com IA")

	# ========== CENÁRIO 3: MODO ESPECTADOR (0 HUMANOS + 3 IAS EM TURBO) ==========
	main_node._return_to_setup()
	await get_tree().process_frame

	for cid in WarTypes.COLOR_IDS:
		main_node.setup_screen.set_slot_type(cid, WarTypes.PlayerSlotType.NONE)
	main_node.setup_screen.set_slot_type("red", WarTypes.PlayerSlotType.AI)
	main_node.setup_screen.set_slot_type("blue", WarTypes.PlayerSlotType.AI)
	main_node.setup_screen.set_slot_type("yellow", WarTypes.PlayerSlotType.AI)
	main_node.setup_screen._ai_speed = WarTypes.AISpeed.TURBO
	main_node.setup_screen._on_start_pressed()
	await get_tree().process_frame

	if not main_node.engine.state.is_spectator_mode():
		printerr("[FAIL] Partida 100% IA deveria ativar is_spectator_mode()")
		get_tree().quit(1)
		return
	if main_node.hud._obj_panel.visible or main_node.hud._cards_btn.visible:
		printerr("[FAIL] Painel de objetivo e botão de cartas deveriam ficar ocultos no modo espectador!")
		get_tree().quit(1)
		return

	frames = 0
	while frames < 400:
		await get_tree().process_frame
		frames += 1
		if main_node.engine.state.phase == WarTypes.Phase.GAME_OVER or main_node.engine.state.turn_number >= 2:
			break
	if main_node.engine.state.turn_number < 2 and main_node.engine.state.phase != WarTypes.Phase.GAME_OVER:
		printerr("[FAIL] Modo espectador (0 humanos) não avançou turnos automaticamente!")
		get_tree().quit(1)
		return
	print("[OK]   Cenário Modo Espectador (0 Humanos + 3 IAs) avançou para o Turno %d automaticamente com UI limpa" % main_node.engine.state.turn_number)

	# Limpa save gerado pelo smoke test
	SaveManager.delete_save()
	print("=== SMOKE TEST CONCLUÍDO COM SUCESSO ===")
	get_tree().quit(0)

func _finish_human_turn_quick(main_node: Node) -> void:
	var pid: int = main_node.engine.state.get_active_player_id()
	var safety := 0
	while main_node.engine.state.get_total_reinforcements_left() > 0 and safety < 30:
		safety += 1
		for tid in main_node.engine.state.get_player_territories(pid):
			if main_node.engine.state.get_max_placeable_on(pid, tid) > 0:
				main_node._on_territory_clicked(tid)
				break
	if main_node.engine.state.phase == WarTypes.Phase.ATTACK:
		main_node._on_human_enter_fortify()
	if main_node.engine.state.phase == WarTypes.Phase.FORTIFY:
		main_node._on_human_end_turn()
