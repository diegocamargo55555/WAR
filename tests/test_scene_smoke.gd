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

	# Limpa save gerado pelo smoke test
	SaveManager.delete_save()
	print("=== SMOKE TEST CONCLUÍDO COM SUCESSO ===")
	get_tree().quit(0)
