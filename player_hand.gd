extends Node2D
# Mano del jugador: muestra un nodo de carta por cada Card de la mano.
# GameBoard llama a sync_cards() con la mano del estado de la partida.

signal card_node_added(card_node: Node)

const CARD_SCENE := preload("res://scenes/card.tscn")
const CARD_SCALE := Vector2(0.6, 0.6)
const CARD_SPACING := 165
const HAND_Y_POSITION := 690

## Solo para escenas de prueba: si es > 0, muestra esa cantidad de cartas al azar.
@export var demo_cards := 0

var center_screen_x: float
var player_hand: Array = []   # nodos de carta, en el orden de la mano

func _ready() -> void:
	center_screen_x = get_viewport_rect().size.x / 2
	if demo_cards > 0:
		var cards: Array = []
		for i in range(demo_cards):
			cards.append(DB.all_cards().pick_random().clone())
		sync_cards(cards)

# Deja en pantalla exactamente las cartas de `cards` (reutiliza los nodos existentes).
func sync_cards(cards: Array) -> void:
	for node in player_hand.duplicate():
		if not node.card_information in cards:
			player_hand.erase(node)
			node.queue_free()
	for card in cards:
		if _node_for(card) == null:
			var node = CARD_SCENE.instantiate()
			add_child(node)
			node.set_base_scale(CARD_SCALE)
			node.position = Vector2(center_screen_x, HAND_Y_POSITION + 200)
			node.set_card_data(card)
			player_hand.append(node)
			card_node_added.emit(node)
	player_hand.sort_custom(func(a, b): return cards.find(a.card_information) < cards.find(b.card_information))
	clear_selection()

func clear_selection(except: Node = null) -> void:
	for node in player_hand:
		if node != except and node.is_selected:
			node.is_selected = false
			node._refresh_border()
	update_hand_positions()

# Marca (borde verde y levantadas) las cartas elegidas para invocar.
func set_summon_marks(marked_cards: Array) -> void:
	for node in player_hand:
		node.set_marked_for_summon(node.card_information in marked_cards)
	update_hand_positions()

func get_selected_card() -> Card:
	for node in player_hand:
		if node.is_selected:
			return node.card_information
	return null

func _node_for(card: Card) -> Node:
	for node in player_hand:
		if node.card_information == card:
			return node
	return null

# Compatibilidad: carga cartas robando de un mazo (sin descartar las que no son Digimon).
func load_from_deck(deck: Deck, count: int = 6) -> void:
	var cards: Array = []
	for i in range(count):
		var card := deck.draw_card()
		if card == null:
			break
		cards.append(card)
	sync_cards(cards)

func update_hand_positions() -> void:
	for i in range(player_hand.size()):
		var node = player_hand[i]
		var raised: bool = node.is_selected or node.marked_for_summon
		var y := HAND_Y_POSITION - (50 if raised else 0)
		animate_card_position(node, Vector2(calculate_card_position(i), y))

func calculate_card_position(index: int) -> float:
	var card_width := 250 * CARD_SCALE.x
	var total_width := (player_hand.size() - 1) * CARD_SPACING + card_width
	return center_screen_x - total_width / 2 + index * CARD_SPACING

func animate_card_position(card, new_position: Vector2) -> void:
	var tween = create_tween()
	tween.tween_property(card, "position", new_position, 0.25)
