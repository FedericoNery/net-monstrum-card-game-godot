class_name Deck extends Resource
# Mazo de un jugador (REGLAS_DE_NEGOCIO.md §3).
# - card_ids: definición del mazo (lo que se guarda con DeckRepository).
# - remaining_cards: pila de robo durante la partida (ids, mezclados).
# Se puede construir con ids directos (Deck.new(nombre, ids)) o desde carpetas (build_deck).

const REQUIRED_CARD_COUNT := 40
const MAX_COPIES_PER_CARD := 4

var deck_name: String = ""
var player_id: int = 0
var card_ids: Array[String] = []
var remaining_cards: Array[String] = []

func _init(p_name: String = "", p_card_ids: Array = []) -> void:
	deck_name = p_name
	set_card_ids(p_card_ids)

func set_card_ids(ids: Array) -> void:
	card_ids.clear()
	for id in ids:
		card_ids.append(String(id))
	reset()

func build_deck(selected_folders: Array[Folder]) -> void:
	var ids: Array = []
	for folder in selected_folders:
		for card in folder.cards:
			ids.append(card.id)
	set_card_ids(ids)

# Vuelve a armar la pila de robo con todas las cartas y la mezcla.
func reset() -> void:
	remaining_cards = card_ids.duplicate()
	remaining_cards.shuffle()

func size() -> int:
	return remaining_cards.size()

func is_empty() -> bool:
	return remaining_cards.is_empty()

# Roba una carta. Devuelve una COPIA de la carta de la DB, para que modificar
# su estado (HP, AP, etc.) no afecte al resto de las copias.
func draw_card() -> Card:
	if remaining_cards.is_empty():
		return null
	var card := DB.get_card_by_id(remaining_cards.pop_front())
	return card.duplicate() if card else null

# Pone una carta en el mazo (arriba o mezclada).
func add_card_id(card_id: String, shuffle_in := true) -> void:
	remaining_cards.push_front(card_id)
	if shuffle_in:
		remaining_cards.shuffle()

func count_copies(card_id: String) -> int:
	return card_ids.count(card_id)

func validate() -> Array[String]:
	var errors: Array[String] = []

	if card_ids.size() != REQUIRED_CARD_COUNT:
		errors.append("El mazo debe tener exactamente %d cartas (tiene %d)." % [REQUIRED_CARD_COUNT, card_ids.size()])

	var seen: Dictionary = {}
	for id in card_ids:
		if seen.has(id):
			continue
		seen[id] = true
		var copies := count_copies(id)
		if copies > MAX_COPIES_PER_CARD:
			errors.append("La carta '%s' tiene %d copias (máximo %d)." % [id, copies, MAX_COPIES_PER_CARD])
		if DB.get_card_by_id(id) == null:
			errors.append("La carta '%s' no existe en DB.CARDS_DATA." % id)

	return errors

func is_valid() -> bool:
	return validate().is_empty()

func resolve_cards() -> Array[Card]:
	var cards: Array[Card] = []
	for id in card_ids:
		var card := DB.get_card_by_id(id)
		if card != null:
			cards.append(card)
	return cards
