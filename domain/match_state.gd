class_name MatchState extends RefCounted
# Estado completo de una partida (sin nodos ni UI). Lo modifica BattlePhaseManager
# y los efectos de programación. Incluye las operaciones para mover cartas entre zonas.

signal logged(text: String)

var players: Array[PlayerState] = []
var phase: int = 0                  # BattlePhaseManager.Phase
var round_number := 0
var starting_player := 0
var active_player := 0
var responder := -1                 # quién puede reaccionar a la cadena abierta
var consecutive_passes := 0
var chain: Array[ChainEntry] = []
var challenger := 0                 # pierde los empates (REGLAS_DE_NEGOCIO.md §4)
var winner := -1                    # ganador de la partida, -1 si sigue
var last_round_winner := -1
var log_lines: Array[String] = []
# Summon Phase en bloque: lo que eligió cada jugador (oculto hasta que confirman los dos).
var summon_selection: Array = [[], []]
var summon_confirmed: Array[bool] = [false, false]

func _init(deck0: Deck = null, deck1: Deck = null) -> void:
	players = [PlayerState.new(0, deck0), PlayerState.new(1, deck1)]

func opponent_of(player: int) -> int:
	return 1 - player

func add_log(text: String) -> void:
	log_lines.append(text)
	logged.emit(text)

# --- Movimiento entre zonas ---

# Saca un Digimon del campo y manda su carta a la basura de su dueño.
func kill(fd: FieldDigimon) -> void:
	players[fd.controller].field.erase(fd)
	players[fd.owner].trash.append(fd.card)
	add_log("%s va a la basura." % fd.card.name)

func remove_dead() -> void:
	for p in players:
		for fd in p.field.duplicate():
			if not fd.is_alive():
				kill(fd)

# Quita una carta de mano/mazo/basura de quien la tenga. Devuelve el índice del dueño o -1.
func take_card(card: Card) -> int:
	for p in players:
		for zone in [p.hand, p.library, p.trash]:
			var i: int = zone.find(card)
			if i != -1:
				zone.remove_at(i)
				return p.index
	return -1

# Mueve un objetivo (FieldDigimon o Card) a una zona de su dueño:
# "trash", "hand", "deck" o "field".
func move_to(target, to_zone: String) -> void:
	var card: Card
	var owner: int
	if target is FieldDigimon:
		players[target.controller].field.erase(target)
		card = target.card
		owner = target.owner
	else:
		card = target
		owner = take_card(card)
		if owner == -1:
			return
	var p := players[owner]
	match to_zone:
		"trash":
			p.trash.append(card)
		"hand":
			p.add_to_hand(card)
		"deck":
			p.library.append(card)
			p.library.shuffle()
		"field":
			if card is CardDigimon and p.field_has_space():
				p.field.append(FieldDigimon.new(card as CardDigimon, owner))
			else:
				p.add_to_hand(card)
	add_log("%s → %s de %s." % [card.name, _zone_label(to_zone), p.display_name])

func _zone_label(zone: String) -> String:
	return {"trash": "basura", "hand": "mano", "deck": "mazo", "field": "campo"}.get(zone, zone)

# Al terminar la ronda, los Digimon del campo van a la basura de su dueño.
func clear_fields() -> void:
	for p in players:
		for fd in p.field.duplicate():
			p.field.erase(fd)
			players[fd.owner].trash.append(fd.card)

# Al terminar la ronda, las cartas que quedaron en la mano van a la basura.
func discard_hands() -> void:
	for p in players:
		p.trash.append_array(p.hand)
		p.hand.clear()
