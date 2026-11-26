extends GutTest
# Cartas de Programación: efectos componibles y cadena de resolución (REGLAS_DE_NEGOCIO.md §2 y §5).

const AGUMON := "664e8b7ceb0218b7c40ce0a1"   # Rojo 5/3
const GREYMON := "664e8b7ceb0218b7c40ce0a2"  # Rojo 20/20
const ARMOR := "664e8b7ceb0218b7c40ce0e5"    # Equipment +10 HP a uno

func _ids(id: String, count: int) -> Array:
	var ids := []
	for i in range(count):
		ids.append(id)
	return ids

func _engine() -> BattlePhaseManager:
	var e := BattlePhaseManager.new(Deck.new("a", _ids(AGUMON, 40)), Deck.new("b", _ids(AGUMON, 40)), 0)
	e.state.starting_player = 0
	e._begin_turn_phase(BattlePhaseManager.Phase.LOAD)
	return e

func _give(e: BattlePhaseManager, player: int, id: String) -> Card:
	var card := DB.get_card_by_id(id).clone()
	e.state.players[player].hand.append(card)
	return card

func _place(e: BattlePhaseManager, player: int, id: String) -> FieldDigimon:
	var fd := FieldDigimon.new(DB.get_card_by_id(id).clone(), player)
	e.state.players[player].field.append(fd)
	return fd

# Juega la carta y deja que el rival pase para que se resuelva.
func _play_and_resolve(e: BattlePhaseManager, player: int, card: Card, choices := {}) -> void:
	assert_true(e.play_program(player, card, choices), "debería poder jugarse %s" % card.name)
	e.pass_turn(1 - player)

# --- Datos ---

func test_all_program_cards_have_valid_effects() -> void:
	var programs := DB.all_programs()
	assert_gt(programs.size(), 60, "las 60 originales + las existentes")
	for card in programs:
		assert_eq(EffectRegistry.validate_card(card), [], card.name)

func test_existing_energy_equipment_summon_are_programs() -> void:
	assert_true(DB.get_card_by_id(ARMOR) is CardProgramming)
	assert_true(DB.get_card_by_id("664e8b7ceb0218b7c40ce0ee") is CardProgramming)  # Red Energy +1
	assert_true(DB.get_card_by_id("664e8b7ceb0218b7c40ce0fa") is CardProgramming)  # Summon Gatomon x2

# --- Efectos ---

func test_energy_card_adds_energy() -> void:
	var e := _engine()
	_play_and_resolve(e, 0, _give(e, 0, "pg-15"))  # Green Force +2
	assert_eq(e.state.players[0].get_energy(DB.COLORS_CARD.GREEN), 2)
	assert_eq(e.state.players[0].trash.size(), 1, "la carta jugada va a la basura")
	assert_eq(e.awaiting_player(), 1, "después de resolverse, el turno pasa al rival")

func test_remove_energy_from_opponent() -> void:
	var e := _engine()
	e.state.players[1].add_energy(DB.COLORS_CARD.RED, 3)
	_play_and_resolve(e, 0, _give(e, 0, "pg-54"))  # Red Remove
	assert_eq(e.state.players[1].get_energy(DB.COLORS_CARD.RED), 1)

func test_equipment_gives_permanent_bonus_to_chosen_digimon() -> void:
	var e := _engine()
	var weak := _place(e, 0, AGUMON)
	_place(e, 0, GREYMON)
	var armor := _give(e, 0, ARMOR)
	assert_true(EffectRegistry.choice_specs(armor).has(0), "Armor pide elegir un Digimon")
	_play_and_resolve(e, 0, armor, {0: [weak]})
	assert_eq(weak.hp, 13)

func test_damage_sends_to_trash() -> void:
	var e := _engine()
	var target := _place(e, 1, GREYMON)
	_play_and_resolve(e, 0, _give(e, 0, "pg-22"), {0: [target]})  # Fire Cannon 30
	assert_eq(e.state.players[1].field.size(), 0)
	assert_true(target.card in e.state.players[1].trash)

func test_take_control() -> void:
	var e := _engine()
	var stolen := _place(e, 1, GREYMON)
	_play_and_resolve(e, 0, _give(e, 0, "pg-08"))  # Control Parts
	assert_true(stolen in e.state.players[0].field)
	assert_eq(stolen.controller, 0)
	assert_eq(stolen.owner, 1)

func test_card_with_multiple_effects_applies_them_in_order() -> void:
	var e := _engine()
	for i in range(3):
		_give(e, 0, AGUMON)
	_play_and_resolve(e, 0, _give(e, 0, "pg-34"))  # Desire Access: mano a la basura y roba 6
	assert_eq(e.state.players[0].hand.size(), 6)
	assert_eq(e.state.players[0].trash.size(), 4, "3 Agumon + la propia carta")

func test_summon_program_brings_digimon_without_energy() -> void:
	var e := _engine()
	_play_and_resolve(e, 0, _give(e, 0, "pg-02"))  # Summon Angemon x2
	assert_eq(e.state.players[0].field.size(), 2)
	assert_eq(e.state.players[0].field[0].card.name, "Angemon")

func test_filters_by_color() -> void:
	var e := _engine()
	_place(e, 0, AGUMON)                                  # rojo
	_place(e, 1, "664e8b7ceb0218b7c40ce0a5")              # Gabumon, azul
	_play_and_resolve(e, 0, _give(e, 0, "pg-07"))         # Tidal Wave: no azules a la basura
	assert_eq(e.state.players[0].field.size(), 0)
	assert_eq(e.state.players[1].field.size(), 1)

# --- Cadena (§5) ---

func test_cancel_card_only_playable_in_reaction_window() -> void:
	var e := _engine()
	var freeze := _give(e, 0, "pg-09")
	assert_false(e.can_play_program(0, freeze), "sin cadena no hay nada que cancelar")

func test_freeze_bug_cancels_before_resolution() -> void:
	var e := _engine()
	var fd := _place(e, 0, GREYMON)
	assert_true(e.play_program(0, _give(e, 0, "pg-03")))  # Gold Aura
	assert_eq(e.awaiting_player(), 1)
	assert_true(e.play_program(1, _give(e, 1, "pg-09")))  # Freeze Bug
	e.pass_turn(0)
	assert_eq(fd.ap, 20, "Gold Aura fue cancelada")
	assert_true(e.state.chain.is_empty())

func test_delete_matrix_chain_example_from_rules() -> void:
	# REGLAS §5: A juega Delete Matrix, B responde Freeze Bug, A responde Freeze Bug, B pasa.
	# Se resuelve en orden inverso: el Freeze Bug de A cancela al de B, y Delete Matrix se aplica.
	var e := _engine()
	_place(e, 0, GREYMON)
	_place(e, 1, GREYMON)
	assert_true(e.play_program(0, _give(e, 0, "pg-31")))
	assert_true(e.play_program(1, _give(e, 1, "pg-09")))
	assert_true(e.play_program(0, _give(e, 0, "pg-09")))
	assert_true(e.pass_turn(1))
	assert_eq(e.state.players[0].field.size(), 0)
	assert_eq(e.state.players[1].field.size(), 0)
	assert_eq(e.awaiting_player(), 1, "el turno pasa al rival de quien empezó la cadena")

func test_cancel_wheel_only_cancels_brown_cards() -> void:
	var e := _engine()
	e.play_program(0, _give(e, 0, "pg-15"))                 # Green Force (verde)
	assert_false(e.can_play_program(1, _give(e, 1, "pg-48")), "Cancel Wheel solo responde a cartas marrones")

func test_load_phase_restriction_is_data_driven() -> void:
	var e := _engine()
	var card := CardProgramming.new({"_id": "t-1", "name": "Solo Compile", "allowed_phases": ["COMPILE"],
		"effects": [{"op": "draw", "count": 1}]})
	e.state.players[0].hand.append(card)
	assert_false(e.can_play_program(0, card))

# --- Extensibilidad ---

class OpDoubleAp extends EffectOp:
	func apply(_state: MatchState, _player: int, _effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
		for fd in targets:
			fd.ap *= 2

func test_new_operations_can_be_registered() -> void:
	EffectRegistry.register("double_ap", OpDoubleAp)
	var e := _engine()
	var fd := _place(e, 0, GREYMON)
	var card := CardProgramming.new({"_id": "t-2", "name": "Doble", "effects": [
		{"op": "double_ap", "target": {"side": "own", "scope": "all"}},
		{"op": "modify_energy", "who": "self", "color": "RED", "amount": 1},
	]})
	e.state.players[0].hand.append(card)
	_play_and_resolve(e, 0, card)
	assert_eq(fd.ap, 40)
	assert_eq(e.state.players[0].get_energy(DB.COLORS_CARD.RED), 1)
