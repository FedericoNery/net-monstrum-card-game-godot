extends Node

# Gestiona la apertura de sobres de cartas.
# Cada sobre contiene un número aleatorio de cartas de la base de datos.

var _card_count_per_pack := 5

func open_pack() -> Array:
	var cards: Array = []
	var cards_data = DB.all_cards()
	
	for i in range(_card_count_per_pack):
		var random_card = cards_data.pick_random()
		cards.append(random_card)
	
	print("Sobre abierto con ", cards.size(), " cartas.")
	return cards

func buy_pack(player_id: int) -> bool:
	var cost := 100
	if EconomyManager.spend_currency(player_id, cost):
		var cards = open_pack()
		# Aquí se añadirían las cartas al inventario del jugador
		print("Compra exitosa. Cartas recibidas: ", cards.size())
		return true
	return false
