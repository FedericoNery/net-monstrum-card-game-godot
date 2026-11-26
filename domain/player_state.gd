class_name PlayerState extends RefCounted
# Estado de un jugador durante la partida: pila de robo, mano, campo, basura y S-Energy.

const HAND_MAX := 10
const FIELD_MAX := 5

var index: int
var display_name: String
var is_ai := false
var library: Array[Card] = []      # pila de robo (copias propias de cada carta)
var hand: Array[Card] = []
var field: Array[FieldDigimon] = []
var trash: Array[Card] = []
var energy: Dictionary = {}        # DB.COLORS_CARD -> int
var rounds_won := 0

func _init(p_index: int, deck: Deck = null, p_name: String = "") -> void:
	index = p_index
	display_name = p_name if not p_name.is_empty() else "Jugador %d" % (p_index + 1)
	for color in DB.COLORS_CARD.values():
		energy[color] = 0
	if deck:
		load_deck(deck)

func load_deck(deck: Deck) -> void:
	library.clear()
	for id in deck.card_ids:
		var card := DB.get_card_by_id(id)
		if card:
			library.append(card.clone())
	library.shuffle()

# --- S-Energy ---

func get_energy(color: int) -> int:
	return energy.get(color, 0)

func add_energy(color: int, amount: int) -> void:
	if not energy.has(color):
		return
	energy[color] = maxi(0, energy[color] + amount)

func set_energy(color: int, value: int) -> void:
	if energy.has(color):
		energy[color] = maxi(0, value)

func can_pay(color: int, amount: int) -> bool:
	return get_energy(color) >= amount

func spend_energy(color: int, amount: int) -> bool:
	if not can_pay(color, amount):
		return false
	energy[color] -= amount
	return true

# --- Mano y mazo ---

# Agrega a la mano respetando el máximo de 10; lo que sobra va a la basura.
func add_to_hand(card: Card) -> bool:
	if hand.size() >= HAND_MAX:
		trash.append(card)
		return false
	hand.append(card)
	return true

# Roba hasta `count` cartas. Si gives_energy, cada carta con color suma 1 de S-Energy
# de ese color (solo en la Draw Phase, REGLAS_DE_NEGOCIO.md §6). Devuelve lo robado.
func draw(count: int, gives_energy := false) -> Array[Card]:
	var drawn: Array[Card] = []
	for i in range(count):
		if library.is_empty():
			break
		var card: Card = library.pop_front()
		drawn.append(card)
		add_to_hand(card)
		if gives_energy and card.has_color():
			add_energy(card.color, 1)
	return drawn

func field_has_space() -> bool:
	return field.size() < FIELD_MAX

func total_field_hp() -> int:
	var total := 0
	for fd in field:
		total += maxi(0, fd.hp)
	return total
