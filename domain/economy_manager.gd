extends Node

# EconomyManager gestiona la moneda y el progreso económico de los jugadores.
# Se asume que la moneda es un recurso global (ej. "Gemas" o "Monedas").

# Estructura: { player_id: { "currency": int } }
var _player_economies = {}

func _init() -> void:
	# Inicializar para 2 jugadores con 1000 monedas iniciales
	for i in range(2):
		_player_economies[i] = {
			"currency": 1000
		}

func get_currency(player_id: int) -> int:
	if _player_economies.has(player_id):
		return _player_economies[player_id]["currency"]
	return 0

func add_currency(player_id: int, amount: int) -> void:
	if _player_economies.has(player_id):
		_player_economies[player_id]["currency"] += amount
		print("Player ", player_id, " added ", amount, ". New balance: ", _player_economies[player_id]["currency"])
	else:
		_player_economies[player_id] = {"currency": amount}

func spend_currency(player_id: int, amount: int) -> bool:
	if _player_economies.has(player_id) and _player_economies[player_id]["currency"] >= amount:
		_player_economies[player_id]["currency"] -= amount
		print("Player ", player_id, " spent ", amount, ". Remaining balance: ", _player_economies[player_id]["currency"])
		return true
	
	print("Player ", player_id, " has insufficient funds. Need: ", amount, " Have: ", _player_economies[player_id]["currency"])
	return false
