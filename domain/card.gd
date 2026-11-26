extends Resource
class_name Card
# Base de toda carta. Las cartas se construyen desde un diccionario de datos
# (ver cards_database.gd y data/programs.json).

const NO_COLOR := -1  # sin color

var id: String
var price: int
var name: String
var type: int
var description: String
# Color de la carta (DB.COLORS_CARD) o NO_COLOR. Al robarla suma 1 de S-Energy de ese color.
var color: int = NO_COLOR

# Datos originales, para poder clonar la carta (cada copia en juego tiene su propio estado).
var _data: Dictionary = {}

func _init(card_data: Dictionary = {}) -> void:
	_data = card_data
	id = String(card_data.get("_id", ""))
	price = card_data.get("price", 0)
	name = card_data.get("name", "")
	type = card_data.get("type", DB.CARD_TYPE.PROGRAMMING)
	description = card_data.get("description", "")
	color = DB.parse_color(card_data.get("color", NO_COLOR))

func clone() -> Card:
	return get_script().new(_data)

func has_color() -> bool:
	return color != NO_COLOR

func is_digimon() -> bool:
	return false
