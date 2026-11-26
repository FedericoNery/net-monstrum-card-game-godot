class_name TargetSelector extends RefCounted
# Resuelve la parte "target" de un efecto:
#   {
#     "zone":   "field" | "hand" | "deck" | "trash"     (default "field")
#     "side":   "own" | "opponent" | "both"              (relativo a quien juega la carta)
#     "scope":  "one" | "n" | "all"                       (default "one")
#     "count":  int                                       (para "n")
#     "pick":   "choose" | "random" | "top"               (cómo se eligen si no hay elección)
#     "filter": { "color": "RED", "not_color": "BLACK", "type": "DIGIMON" | "PROGRAMMING",
#                 "name": "Agumon", "min_level": 2, "max_level": 3 }
#   }
# Los objetivos del campo son FieldDigimon; los de otras zonas son Card.

static func candidates(state: MatchState, player: int, spec: Dictionary) -> Array:
	var result: Array = []
	for p in _sides(state, player, spec.get("side", "own")):
		match spec.get("zone", "field"):
			"field":
				result.append_array(p.field)
			"hand":
				result.append_array(p.hand)
			"deck":
				result.append_array(p.library)
			"trash":
				result.append_array(p.trash)
	var filter: Dictionary = spec.get("filter", {})
	return result.filter(func(t): return matches(t, filter))

static func _sides(state: MatchState, player: int, side: String) -> Array:
	match side:
		"opponent":
			return [state.players[state.opponent_of(player)]]
		"both":
			return state.players
		_:
			return [state.players[player]]

static func target_count(spec: Dictionary) -> int:
	match spec.get("scope", "one"):
		"all":
			return -1
		"n":
			return int(spec.get("count", 1))
		_:
			return 1

# El jugador elige objetivos si puede verlos: campo y basura siempre; mano y mazo solo los propios.
static func needs_choice(spec: Dictionary) -> bool:
	if target_count(spec) == -1:
		return false
	if spec.get("pick", "choose") != "choose":
		return false
	var zone: String = spec.get("zone", "field")
	return zone in ["field", "trash"] or spec.get("side", "own") == "own"

# Devuelve los objetivos finales. `chosen` son los elegidos al jugar la carta (pueden
# haber dejado de ser válidos); si no hay elección, se eligen automáticamente.
static func resolve(state: MatchState, player: int, spec: Dictionary, chosen: Array = []) -> Array:
	var cands := candidates(state, player, spec)
	var count := target_count(spec)
	if count == -1:
		return cands
	var picked: Array = chosen.filter(func(t): return t in cands)
	if picked.is_empty():
		picked = auto_pick(cands, spec, count)
	return picked.slice(0, count)

static func auto_pick(cands: Array, spec: Dictionary, count: int) -> Array:
	var sorted := cands.duplicate()
	match spec.get("pick", "choose"):
		"random":
			sorted.shuffle()
		"top":
			pass
		_:
			sorted.sort_custom(func(a, b): return _score(a) > _score(b))
	return sorted.slice(0, count)

# Heurística: el Digimon más fuerte primero (el más amenazante o el que más aprovecha un buff).
static func _score(target) -> int:
	if target is FieldDigimon:
		return target.ap * 2 + target.hp
	if target is CardDigimon:
		return target.level * 100 + target.attackPoints
	return 0

static func card_of(target) -> Card:
	return target.card if target is FieldDigimon else target

static func matches(target, filter: Dictionary) -> bool:
	if filter.is_empty():
		return true
	var card := card_of(target)
	if filter.has("color") and card.color != DB.parse_color(filter.color):
		return false
	if filter.has("not_color") and card.color == DB.parse_color(filter.not_color):
		return false
	if filter.has("name") and card.name != filter.name:
		return false
	if filter.has("type"):
		var is_digimon := card is CardDigimon
		if (filter.type == "DIGIMON") != is_digimon:
			return false
	if filter.has("min_level") or filter.has("max_level"):
		var digimon := card as CardDigimon
		if digimon == null:
			return false
		if digimon.level < int(filter.get("min_level", 0)) or digimon.level > int(filter.get("max_level", 99)):
			return false
	return true
