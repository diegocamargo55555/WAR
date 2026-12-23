class_name AIController
extends Node

signal ai_action_highlight(from_id: String, to_id: String, action_type: String)
signal ai_battle_started(battle_info: Dictionary)

var engine: RulesEngine
var ai_speed: int = WarTypes.AISpeed.NORMAL
var paused: bool = false

var _running_turn: bool = false
var _fortify_steps_this_turn: int = 0
var _attack_steps_this_turn: int = 0
const MAX_ATTACKS_PER_TURN: int = 60
const MAX_FORTIFIES_PER_TURN: int = 16

func setup(p_engine: RulesEngine) -> void:
	engine = p_engine

func set_speed(new_speed: int) -> void:
	ai_speed = clampi(new_speed, WarTypes.AISpeed.NORMAL, WarTypes.AISpeed.TURBO)

func set_paused(p: bool) -> void:
	paused = p

func start_bot_turn_if_needed() -> void:
	if engine == null or _running_turn:
		return
	if engine.state.phase == WarTypes.Phase.GAME_OVER:
		return
	var active := engine.state.get_active_player()
	if active.is_empty() or not bool(active["is_bot"]):
		return
	_run_bot_turn_async(int(active["id"]))

func stop() -> void:
	_running_turn = false

func _run_bot_turn_async(bot_id: int) -> void:
	_running_turn = true
	_fortify_steps_this_turn = 0
	_attack_steps_this_turn = 0

	await _wait_step(0.6)

	while _running_turn and is_inside_tree():
		if engine == null or engine.state.phase == WarTypes.Phase.GAME_OVER:
			break
		if engine.state.get_active_player_id() != bot_id:
			break

		while paused and _running_turn and is_inside_tree():
			await get_tree().create_timer(0.1).timeout
		if not _running_turn or not is_inside_tree():
			break

		var state := engine.state

		# 1. Troca de cartas (se obrigatória ou recomendada)
		if engine.can_trade_cards(bot_id):
			var trade := AIStrategy.choose_card_trade(engine, bot_id)
			if not trade.is_empty():
				engine.trade_cards(bot_id, trade)
				await _wait_step(0.9)
				continue

		# 2. Alocação de reforços (na fase REINFORCE ou após troca forçada durante ATTACK)
		if state.get_total_reinforcements_left() > 0:
			var reinf := AIStrategy.choose_reinforcement(engine, bot_id)
			if reinf.is_empty():
				break
			var tid := str(reinf["territory_id"])
			ai_action_highlight.emit(tid, "", "reinforce")
			engine.place_reinforcement(bot_id, tid, int(reinf["amount"]))
			await _wait_step(0.75)
			continue

		# 3. Ocupação pós-conquista pendente
		if state.has_pending_occupation():
			var amt := AIStrategy.choose_occupation(engine, bot_id)
			engine.occupy_territory(bot_id, amt)
			await _wait_step(0.6)
			continue

		# 4. Fase de Ataque
		if state.phase == WarTypes.Phase.ATTACK:
			if _attack_steps_this_turn >= MAX_ATTACKS_PER_TURN:
				engine.enter_fortify_phase(bot_id)
				await _wait_step(0.4)
				continue

			var atk := AIStrategy.choose_attack(engine, bot_id)
			if atk.is_empty():
				engine.enter_fortify_phase(bot_id)
				await _wait_step(0.4)
				continue

			_attack_steps_this_turn += 1
			var from_id := str(atk["from"])
			var to_id := str(atk["to"])
			ai_action_highlight.emit(from_id, to_id, "attack")
			var res := engine.attack(bot_id, from_id, to_id, int(atk["dice"]))
			if bool(res.get("ok", false)):
				ai_battle_started.emit(res["battle"])
				var dice_wait := WarTypes.speed_dice_duration(ai_speed)
				if dice_wait > 0.0:
					await get_tree().create_timer(dice_wait).timeout
				else:
					await _wait_step(0.25)
			else:
				engine.enter_fortify_phase(bot_id)
			continue

		# 5. Fase de Remanejamento
		if state.phase == WarTypes.Phase.FORTIFY:
			if _fortify_steps_this_turn < MAX_FORTIFIES_PER_TURN:
				var fort := AIStrategy.choose_fortify(engine, bot_id)
				if not fort.is_empty():
					_fortify_steps_this_turn += 1
					ai_action_highlight.emit(str(fort["from"]), str(fort["to"]), "fortify")
					engine.fortify(bot_id, str(fort["from"]), str(fort["to"]), int(fort["amount"]))
					await _wait_step(0.65)
					continue

			engine.end_turn(bot_id)
			break

	_running_turn = false
	# Se o próximo jogador também for bot, encadeia o próximo turno
	if is_inside_tree() and engine != null and engine.state.phase != WarTypes.Phase.GAME_OVER:
		var next_p := engine.state.get_active_player()
		if not next_p.is_empty() and bool(next_p["is_bot"]):
			call_deferred("start_bot_turn_if_needed")

func _wait_step(factor: float = 1.0) -> void:
	if not is_inside_tree():
		return
	var delay := WarTypes.speed_step_delay(ai_speed) * factor
	if delay <= 0.008:
		await get_tree().process_frame
	else:
		await get_tree().create_timer(delay).timeout
