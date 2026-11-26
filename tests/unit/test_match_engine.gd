extends GutTest
# Reglas de partida (REGLAS_DE_NEGOCIO.md §3, §4, §6, §7).

const AGUMON := "664e8b7ceb0218b7c40ce0a1"   # Rojo, nivel 1 (Rookie), 5/3
const GREYMON := "664e8b7ceb0218b7c40ce0a2"  # Rojo, nivel 2 (Champion), 20/20
const GABUMON := "664e8b7ceb0218b7c40ce0a5"  # Azul, nivel 1

func _ids(id: String, count: int) -> Array:
	var ids := []
	for i in range(count):
		ids.append(id)
	return ids

func _engine(deck_size := 40) -> BattlePhaseManager:
	return BattlePhaseManager.new(Deck.new("a", _ids(AGUMON, deck_size)), Deck.new("b", _ids(GABUMON, 40)), 0)

func _in_phase(e: BattlePhaseManager, phase: int, active := 0) -> void:
	e.state.starting_player = active
	e._begin_turn_phase(phase)

func _give(e: BattlePhaseManager, player: int, id: String) -> Card:
	var card := DB.get_card_by_id(id).clone()
	e.state.players[player].hand.append(card)
	return card

func _place(e: BattlePhaseManager, player: int, id: String) -> FieldDigimon:
	var fd := FieldDigimon.new(DB.get_card_by_id(id).clone(), player)
	e.state.players[player].field.append(fd)
	return fd

# --- S-Energy ---

func test_summon_cost_by_level() -> void:
	assert_eq(CardDigimon.cost_for_level(CardDigimon.Level.BABY), 0)
	assert_eq(CardDigimon.cost_for_level(CardDigimon.Level.ROOKIE), 0)
	assert_eq(CardDigimon.cost_for_level(CardDigimon.Level.CHAMPION), 1)
	assert_eq(CardDigimon.cost_for_level(CardDigimon.Level.ULTIMATE), 2)
	assert_eq(CardDigimon.cost_for_level(CardDigimon.Level.MEGA), 3)

func test_energy_tracker_uses_color_enum_keys() -> void:
	var tracker = load("res://domain/energy_tracker.gd").new()
	tracker.add_energy(0, DB.COLORS_CARD.RED, 2)
	assert_eq(tracker.get_energy_amount(0, DB.COLORS_CARD.RED), 2)
	assert_true(tracker.spend_energy(0, DB.COLORS_CARD.RED, 2))
	tracker.free()

# --- Draw Phase ---

func test_draw_phase_draws_six_and_gives_energy() -> void:
	var e := _engine()
	e.start_game()
	assert_eq(e.current_phase, BattlePhaseManager.Phase.LOAD)
	assert_eq(e.state.players[0].hand.size(), 6)
	assert_eq(e.state.players[0].get_energy(DB.COLORS_CARD.RED), 6, "cada Agumon robado suma 1 roja")
	assert_eq(e.state.players[1].get_energy(DB.COLORS_CARD.BLUE), 6)

func test_player_who_cannot_draw_six_loses() -> void:
	var e := _engine(3)
	e.start_game()
	assert_true(e.is_game_over)
	assert_eq(e.state.winner, 1)

func test_hand_max_is_ten() -> void:
	var p := PlayerState.new(0)
	for i in range(11):
		p.add_to_hand(DB.get_card_by_id(AGUMON).clone())
	assert_eq(p.hand.size(), PlayerState.HAND_MAX)
	assert_eq(p.trash.size(), 1)

func test_deck_draw_returns_independent_copies() -> void:
	var deck := Deck.new("x", _ids(AGUMON, 2))
	var a := deck.draw_card() as CardDigimon
	var b := deck.draw_card() as CardDigimon
	a.healthPoints = 999
	assert_ne(b.healthPoints, 999)
	assert_ne(DB.get_card_by_id(AGUMON).healthPoints, 999)

# --- Turnos ---

func test_phase_ends_after_two_consecutive_passes() -> void:
	var e := _engine()
	_in_phase(e, BattlePhaseManager.Phase.LOAD, 0)
	assert_eq(e.awaiting_player(), 0)
	assert_false(e.pass_turn(1), "no es el turno del jugador 2")
	assert_true(e.pass_turn(0))
	assert_eq(e.current_phase, BattlePhaseManager.Phase.LOAD)
	assert_eq(e.awaiting_player(), 1)
	e.pass_turn(1)
	assert_eq(e.current_phase, BattlePhaseManager.Phase.SUMMON)

# --- Summon Phase (en bloque y simultánea) ---

func test_summon_is_simultaneous_and_revealed_when_both_confirm() -> void:
	var e := _engine()
	_in_phase(e, BattlePhaseManager.Phase.SUMMON, 0)
	assert_eq(e.players_to_act(), [0, 1], "los dos eligen a la vez")
	e.state.players[0].add_energy(DB.COLORS_CARD.RED, 1)
	var greymon := _give(e, 0, GREYMON)
	var agumon := _give(e, 0, AGUMON)
	var gabumon := _give(e, 1, GABUMON)
	assert_true(e.toggle_summon(0, greymon))
	assert_true(e.toggle_summon(0, agumon))
	assert_true(e.toggle_summon(1, gabumon))
	assert_true(e.confirm_summon(0))
	assert_eq(e.state.players[0].field.size(), 0, "nada aparece hasta que confirmen los dos")
	assert_eq(e.players_to_act(), [1])
	assert_true(e.confirm_summon(1))
	assert_eq(e.state.players[0].field.size(), 2, "aparecen todos juntos")
	assert_eq(e.state.players[1].field.size(), 1)
	assert_eq(e.state.players[0].get_energy(DB.COLORS_CARD.RED), 0, "Greymon (Champion) cuesta 1, Agumon (Rookie) 0")
	assert_false(greymon in e.state.players[0].hand)
	assert_eq(e.current_phase, BattlePhaseManager.Phase.COMPILE)

func test_summon_checks_total_cost_per_color() -> void:
	var e := _engine()
	_in_phase(e, BattlePhaseManager.Phase.SUMMON, 0)
	e.state.players[0].add_energy(DB.COLORS_CARD.RED, 1)
	var first := _give(e, 0, GREYMON)
	var second := _give(e, 0, GREYMON)
	assert_true(e.toggle_summon(0, first))
	assert_false(e.can_select_summon(0, second), "la energía ya está comprometida por el primero")
	assert_true(e.toggle_summon(0, first), "quitarlo de la selección")
	assert_true(e.can_select_summon(0, second), "quitar libera el costo")

func test_summon_selection_respects_field_max() -> void:
	var e := _engine()
	for i in range(PlayerState.FIELD_MAX - 1):
		_place(e, 0, AGUMON)
	_in_phase(e, BattlePhaseManager.Phase.SUMMON, 0)
	assert_true(e.toggle_summon(0, _give(e, 0, AGUMON)))
	assert_false(e.can_select_summon(0, _give(e, 0, AGUMON)), "campo + elegidos no puede pasar de 5")

func test_cannot_change_selection_after_confirming() -> void:
	var e := _engine()
	_in_phase(e, BattlePhaseManager.Phase.SUMMON, 0)
	var agumon := _give(e, 0, AGUMON)
	e.confirm_summon(0)
	assert_false(e.toggle_summon(0, agumon))

func test_passing_in_summon_confirms_without_summoning() -> void:
	var e := _engine()
	_in_phase(e, BattlePhaseManager.Phase.SUMMON, 0)
	_give(e, 0, AGUMON)
	e.pass_turn(0)
	e.pass_turn(1)
	assert_eq(e.current_phase, BattlePhaseManager.Phase.COMPILE)
	assert_eq(e.state.players[0].field.size(), 0)

# --- Fin de ronda ---

func test_round_end_sends_field_and_hand_to_trash_and_keeps_energy() -> void:
	var e := _engine()
	e.start_game()
	var old_hand := e.state.players[0].hand.duplicate()
	var fd := _place(e, 0, GREYMON)
	e.state.starting_player = 0
	e._begin_turn_phase(BattlePhaseManager.Phase.COMPILE)
	e.pass_turn(0)
	e.pass_turn(1)
	var energy_before := e.state.players[0].get_energy(DB.COLORS_CARD.RED)
	assert_true(e.next_round())
	var p := e.state.players[0]
	for card in old_hand:
		assert_true(card in p.trash, "%s de la mano anterior va a la basura" % card.name)
	assert_true(fd.card in p.trash, "el Digimon del campo va a la basura")
	assert_eq(p.hand.size(), 6, "la nueva ronda empieza con 6 cartas nuevas")
	assert_eq(p.get_energy(DB.COLORS_CARD.RED), energy_before + 6, "la energía se conserva y suma la del robo")

# --- Battle Phase ---

func test_battle_kills_and_decides_winner() -> void:
	var e := _engine()
	_place(e, 0, GREYMON)   # 20/20
	_place(e, 1, AGUMON)    # 5/3
	var winner := BattleResolver.resolve(e.state)
	assert_eq(winner, 0)
	assert_eq(e.state.players[1].field.size(), 0)
	assert_eq(e.state.players[1].trash.size(), 1)
	assert_eq(e.state.players[0].field[0].hp, 15)

func test_tie_makes_challenger_lose() -> void:
	var e := _engine()
	e.state.challenger = 0
	assert_eq(BattleResolver.resolve(e.state), 1, "ambos en 0: pierde el retador")
	e.state.challenger = 1
	assert_eq(BattleResolver.resolve(e.state), 0)

func test_combo_sums_three_copies() -> void:
	var e := _engine()
	for i in range(3):
		_place(e, 0, AGUMON)
	_place(e, 0, GREYMON)
	var units := BattleResolver.units_for(e.state.players[0].field)
	assert_eq(units.size(), 2)
	assert_eq(units[0].ap, 15)
	assert_eq(units[0].hp, 9)
	assert_true(units[0].is_combo)

func test_match_is_best_of_three() -> void:
	var e := _engine()
	e.start_game()
	for round_index in range(2):
		e.state.clear_fields()
		_place(e, 0, GREYMON)
		e.state.starting_player = 0
		e._begin_turn_phase(BattlePhaseManager.Phase.COMPILE)
		e.pass_turn(0)
		e.pass_turn(1)
		assert_eq(e.current_phase, BattlePhaseManager.Phase.BATTLE)
		if round_index == 0:
			assert_false(e.is_game_over)
			assert_true(e.next_round())
	assert_true(e.is_game_over)
	assert_eq(e.state.winner, 0)
	assert_eq(e.state.players[0].rounds_won, 2)

# --- IA ---

func test_ai_plays_a_full_match_without_getting_stuck() -> void:
	var e := BattlePhaseManager.new(Deck.new("a", _ids(AGUMON, 40)), Deck.new("b", _ids(GREYMON, 40)), 0)
	e.start_game()
	var steps := 0
	while not e.is_game_over and steps < 2000:
		var acting := e.players_to_act()
		if acting.is_empty():
			e.next_round()
		else:
			SimpleAI.act(e, acting[0])
		steps += 1
	assert_true(e.is_game_over, "la partida debería terminar")
