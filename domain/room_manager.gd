extends Node

# RoomManager gestiona la creación y el estado de las salas de juego.
# Permite el soporte de salas identificadas por IDs y la lógica de transición a PC.

var _rooms: Dictionary = {} # { "room_id": { "players": [], "state": GameState, "is_pc_mode": bool } }

func create_room(room_id: String, is_pc_mode: bool = false) -> String:
	if _rooms.has(room_id):
		return room_id
	
	_rooms[room_id] = {
		"players": [],
		"state": MatchState.new(),
		"is_pc_mode": is_pc_mode
	}
	print("Sala creada: ", room_id)
	return room_id

func join_room(room_id: String, player_id: int) -> bool:
	if _rooms.has(room_id):
		_rooms[room_id]["players"].append(player_id)
		print("Jugador ", player_id, " entró a la sala ", room_id)
		return true
	return false

func get_room_state(room_id: String) -> Dictionary:
	return _rooms.get(room_id, {})

func is_pc_active(room_id: String) -> bool:
	return _rooms.get(room_id, {}).get("is_pc_mode", false)
