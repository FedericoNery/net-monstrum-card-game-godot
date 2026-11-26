extends Node

# EnergyTracker maneja el conteo de S-Energy por jugador y por color.
# Los colores están definidos en DB.COLORS_CARD.
# El estado se guarda en un diccionario: { player_id: { color_enum: amount } }

# Ejemplo de estructura:
# {
#   0: { DB.COLORS_CARD.RED: 2, DB.COLORS_CARD.BLUE: 1, ... },
#   1: { DB.COLORS_CARD.RED: 0, DB.COLORS_CARD.BLUE: 0, ... }
# }

var _energy_data = {}

func _init() -> void:
	# Inicializar datos para 2 jugadores (ID 0 y 1)
	for i in range(2):
		_energy_data[i] = {}
		for color in DB.COLORS_CARD.values():
			_energy_data[i][color] = 0

# Añade energía de un color específico para un jugador
func add_energy(player_id: int, color: int, amount: int) -> void:
	if _energy_data.has(player_id):
		_energy_data[player_id][color] += amount
		print("Player ", player_id, " added ", amount, " energy of color ", color, ". Total: ", _energy_data[player_id][color])
	else:
		print("Error: Player ID ", player_id, " does not exist in EnergyTracker.")

# Resta energía de un color específico para un jugador
func spend_energy(player_id: int, color: int, amount: int) -> bool:
	if _energy_data.has(player_id) and _energy_data[player_id].has(color):
		if _energy_data[player_id][color] >= amount:
			_energy_data[player_id][color] -= amount
			print("Player ", player_id, " spent ", amount, " energy of color ", color, ". Remaining: ", _energy_data[player_id][color])
			return true
		else:
			print("Error: Player ", player_id, " has insufficient energy of color ", color, ". Need: ", amount, " Have: ", _energy_data[player_id][color])
			return false
	return false

# Obtiene la cantidad total de energía de un color para un jugador
func get_energy_amount(player_id: int, color: int) -> int:
	if _energy_data.has(player_id) and _energy_data[player_id].has(color):
		return _energy_data[player_id][color]
	return 0

# Obtiene el estado completo de energía para un jugador
func get_player_energy(player_id: int) -> Dictionary:
	if _energy_data.has(player_id):
		return _energy_data[player_id]
	return {}
