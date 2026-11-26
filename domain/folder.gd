extends Resource
class_name Folder
# Representa una carpeta de cartas en el juego.
# Una carpeta puede contener hasta 40 cartas en total.
# Máximo 4 copias de la misma carta por carpeta.

@export var folder_name: String = ""
@export var cards: Array[Card] = []

func _init():
	pass
	
func add_card(card: Card) -> bool:
	if cards.size() >= 40:
		print("Error: Folder is full (max 40 cards).")
		return false
	
	# Check for duplicates (max 4)
	var count = 0
	for c in cards:
		if c.id == card.id:
			count += 1
	
	if count >= 4:
		print("Error: Max 4 copies of card ", card.name, " in this folder.")
		return false
		
	cards.append(card)
	return true
