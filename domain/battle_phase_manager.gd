class_name BattlePhaseManager extends RefCounted
# Motor de la partida (REGLAS_DE_NEGOCIO.md §4 y §5). No depende de la UI: la UI y la IA
# llaman a las acciones (pass_turn, toggle_summon, confirm_summon, play_program, next_round)
# y escuchan señales.
#
# Ronda: START -> DRAW -> LOAD -> SUMMON -> COMPILE -> BATTLE. Se gana con 2 de 3 rondas.
# - DRAW: cada jugador roba 6 (si no puede, pierde la partida); cada carta con color suma
#   1 de S-Energy de ese color. La mano tiene un máximo de 10 (lo que sobra va a la basura).
# - LOAD / COMPILE: turnos alternados, una carta por turno. La fase termina cuando ambos
#   pasan seguidos. Una carta de Programación abre una ventana de reacción: el rival puede
#   responder con una cancelación o pasar; al pasar, la cadena se resuelve (LIFO) y el turno
#   sigue para el rival de quien empezó la cadena.
# - SUMMON: en bloque y simultánea. Cada jugador elige en secreto todos los Digimon que va a
#   invocar y confirma; cuando confirman los dos, aparecen todos juntos en el campo.
# - BATTLE: se resuelve sola (BattleResolver) y queda esperando next_round().
# - Fin de ronda: los Digimon del campo y las cartas de la mano van a la basura.
#   La S-Energy se conserva.

enum Phase { START, DRAW, LOAD, SUMMON, COMPILE, BATTLE }

const CARDS_PER_DRAW := 6
const ROUNDS_TO_WIN := 2

signal changed
signal phase_changed(phase: Phase)
signal round_ended(winner: int)
signal match_ended(winner: int)
signal program_played(player: int, card: CardProgramming)
signal logged(text: String)

var state: MatchState

var current_phase: Phase:
	get: return state.phase as Phase
var is_game_over: bool:
	get: return state.winner != -1

func _init(deck0: Deck = null, deck1: Deck = null, challenger := 0) -> void:
	setup(deck0, deck1, challenger)

func setup(deck0: Deck, deck1: Deck, challenger := 0) -> void:
	state = MatchState.new(deck0, deck1)
	state.challenger = challenger
	state.logged.connect(func(text): logged.emit(text))

static func phase_name(phase: int) -> String:
	return Phase.keys()[phase]

# --- Flujo de la partida ---

func start_game() -> void:
	state.round_number = 0
	state.starting_player = randi() % 2
	_start_round()

func _start_round() -> void:
	state.round_number += 1
	if state.round_number > 1:
		state.starting_player = state.opponent_of(state.starting_player)
	state.chain.clear()
	state.add_log("— Ronda %d —" % state.round_number)

	_set_phase(Phase.START)
	state.add_log("Empieza %s." % state.players[state.starting_player].display_name)

	_set_phase(Phase.DRAW)
	var failed: Array[int] = []
	for p in state.players:
		var drawn := p.draw(CARDS_PER_DRAW, true)
		state.add_log("%s roba %d carta(s)." % [p.display_name, drawn.size()])
		if drawn.size() < CARDS_PER_DRAW:
			failed.append(p.index)
	if not failed.is_empty():
		# Si ninguno pudo robar, pierde el retador (mismo criterio que el empate).
		var loser: int = failed[0] if failed.size() == 1 else state.challenger
		state.add_log("%s no pudo robar %d cartas." % [state.players[loser].display_name, CARDS_PER_DRAW])
		_end_match(state.opponent_of(loser))
		return

	_begin_turn_phase(Phase.LOAD)

func _begin_turn_phase(phase: Phase) -> void:
	state.active_player = state.starting_player
	state.consecutive_passes = 0
	state.responder = -1
	state.summon_selection = [[], []]
	state.summon_confirmed = [false, false]
	_set_phase(phase)
	changed.emit()

func _set_phase(phase: Phase) -> void:
	state.phase = phase
	phase_changed.emit(phase)

func _advance_phase() -> void:
	match current_phase:
		Phase.LOAD:
			_begin_turn_phase(Phase.SUMMON)
		Phase.SUMMON:
			_begin_turn_phase(Phase.COMPILE)
		Phase.COMPILE:
			_do_battle()

func _do_battle() -> void:
	_set_phase(Phase.BATTLE)
	var round_winner := BattleResolver.resolve(state)
	state.last_round_winner = round_winner
	state.players[round_winner].rounds_won += 1
	state.add_log("%s gana la ronda %d (%d-%d)." % [
		state.players[round_winner].display_name, state.round_number,
		state.players[0].rounds_won, state.players[1].rounds_won])
	round_ended.emit(round_winner)
	if state.players[round_winner].rounds_won >= ROUNDS_TO_WIN:
		_end_match(round_winner)
	else:
		changed.emit()

func _end_match(match_winner: int) -> void:
	state.winner = match_winner
	state.add_log("%s gana la partida." % state.players[match_winner].display_name)
	match_ended.emit(match_winner)
	changed.emit()

# Pasa a la ronda siguiente (después de ver el resultado de la batalla).
func next_round() -> bool:
	if current_phase != Phase.BATTLE or is_game_over:
		return false
	state.clear_fields()
	state.discard_hands()
	_start_round()
	return true

# --- Turnos ---

# Jugador que tiene el turno en Load/Compile, o -1 si no hay turnos (Summon es simultánea,
# batalla o partida terminada). Para saber quién puede actuar en cualquier fase, usar
# players_to_act().
func awaiting_player() -> int:
	if is_game_over or not current_phase in [Phase.LOAD, Phase.COMPILE]:
		return -1
	if not state.chain.is_empty():
		return state.responder
	return state.active_player

# Jugadores que pueden actuar ahora.
func players_to_act() -> Array[int]:
	var result: Array[int] = []
	if is_game_over:
		return result
	if current_phase == Phase.SUMMON:
		for i in range(2):
			if not state.summon_confirmed[i]:
				result.append(i)
	elif awaiting_player() != -1:
		result.append(awaiting_player())
	return result

func is_reaction_window() -> bool:
	return not state.chain.is_empty()

func pass_turn(player: int) -> bool:
	if current_phase == Phase.SUMMON:
		# En Summon, "pasar" es confirmar lo elegido (o no invocar nada).
		return confirm_summon(player)
	if awaiting_player() != player:
		return false
	if is_reaction_window():
		# El rival no reacciona: se resuelve toda la cadena y el turno pasa al rival
		# de quien la empezó.
		var starter: int = state.chain[0].player
		state.add_log("%s pasa." % state.players[player].display_name)
		ChainResolver.resolve(state)
		state.responder = -1
		state.active_player = state.opponent_of(starter)
		state.consecutive_passes = 0
		changed.emit()
		return true

	state.consecutive_passes += 1
	state.add_log("%s pasa." % state.players[player].display_name)
	if state.consecutive_passes >= 2:
		_advance_phase()
	else:
		state.active_player = state.opponent_of(player)
		changed.emit()
	return true

# --- Invocación (Summon Phase, en bloque y simultánea) ---

func get_summon_selection(player: int) -> Array:
	return state.summon_selection[player]

func is_selected_for_summon(player: int, card: Card) -> bool:
	return card in state.summon_selection[player]

# Costo total por color de una lista de Digimon: { color: costo }.
static func summon_costs(cards: Array) -> Dictionary:
	var costs := {}
	for card in cards:
		var digimon := card as CardDigimon
		costs[digimon.color] = costs.get(digimon.color, 0) + digimon.summon_cost()
	return costs

func _can_pay_all(player: int, cards: Array) -> bool:
	var p := state.players[player]
	var costs := summon_costs(cards)
	for color in costs:
		if not p.can_pay(color, costs[color]):
			return false
	return true

# Energía que le quedaría al jugador si se invoca lo elegido: { color: cantidad }.
func energy_after_selection(player: int) -> Dictionary:
	var result: Dictionary = state.players[player].energy.duplicate()
	var costs := summon_costs(state.summon_selection[player])
	for color in costs:
		result[color] -= costs[color]
	return result

func can_select_summon(player: int, card: Card) -> bool:
	if current_phase != Phase.SUMMON or is_game_over or state.summon_confirmed[player]:
		return false
	var digimon := card as CardDigimon
	if digimon == null or not digimon in state.players[player].hand:
		return false
	var selection: Array = state.summon_selection[player]
	if digimon in selection:
		return false
	if state.players[player].field.size() + selection.size() >= PlayerState.FIELD_MAX:
		return false
	return _can_pay_all(player, selection + [digimon])

# Agrega o quita un Digimon de la selección. Devuelve true si cambió algo.
func toggle_summon(player: int, card: Card) -> bool:
	if current_phase != Phase.SUMMON or state.summon_confirmed[player]:
		return false
	var selection: Array = state.summon_selection[player]
	if card in selection:
		selection.erase(card)
	elif can_select_summon(player, card):
		selection.append(card)
	else:
		return false
	changed.emit()
	return true

# Confirma la selección. Cuando confirmaron los dos, se invoca todo junto.
func confirm_summon(player: int) -> bool:
	if current_phase != Phase.SUMMON or is_game_over or state.summon_confirmed[player]:
		return false
	state.summon_confirmed[player] = true
	if state.summon_confirmed.has(false):
		changed.emit()
		return true
	_reveal_summons()
	return true

func _reveal_summons() -> void:
	for p in state.players:
		var selection: Array = state.summon_selection[p.index]
		if selection.is_empty():
			state.add_log("%s no invoca." % p.display_name)
			continue
		var costs := summon_costs(selection)
		for color in costs:
			p.spend_energy(color, costs[color])
		var names: Array[String] = []
		for card in selection:
			p.hand.erase(card)
			p.field.append(FieldDigimon.new(card as CardDigimon, p.index))
			names.append(card.name)
		state.add_log("%s invoca a %s." % [p.display_name, ", ".join(names)])
	_advance_phase()

# --- Programación (Load / Compile Phase) ---

func can_play_program(player: int, card: Card) -> bool:
	if not current_phase in [Phase.LOAD, Phase.COMPILE] or awaiting_player() != player:
		return false
	var program := card as CardProgramming
	if program == null or not program in state.players[player].hand:
		return false
	if not program.can_play_in_phase(phase_name(current_phase)):
		return false
	if is_reaction_window():
		# En la ventana de reacción solo valen cancelaciones que apliquen a la carta de arriba.
		if not program.is_counter():
			return false
		var top: ChainEntry = state.chain.back()
		for effect in program.effects:
			if effect.get("op") == "cancel" and TargetSelector.matches(top.card, effect.get("filter", {})):
				return true
		return false
	# Fuera de la ventana de reacción, una cancelación no tiene a qué responder.
	return not program.is_counter()

# choices: índice de efecto -> Array de objetivos elegidos (ver EffectRegistry.choice_specs).
func play_program(player: int, card: Card, choices: Dictionary = {}) -> bool:
	if not can_play_program(player, card):
		return false
	state.players[player].hand.erase(card)
	var entry := ChainEntry.new(player, card as CardProgramming, choices)
	if not state.chain.is_empty():
		entry.target_entry = state.chain.back()
	state.chain.append(entry)
	state.responder = state.opponent_of(player)
	state.add_log("%s juega %s." % [state.players[player].display_name, card.name])
	program_played.emit(player, card)
	changed.emit()
	return true

# --- Compatibilidad con la API anterior ---

func next_phase() -> void:
	var acting := players_to_act()
	if not acting.is_empty():
		pass_turn(acting[0])
	elif current_phase == Phase.BATTLE:
		next_round()
