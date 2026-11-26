class_name EffectOp extends RefCounted
# Base de una operación de efecto. Cada "op" de una carta de Programación
# tiene una subclase en domain/effects/ops/ registrada en EffectRegistry.
#
# Para agregar una operación nueva:
#   1. Crear domain/effects/ops/op_<nombre>.gd que extienda EffectOp.
#   2. Implementar apply() (y describe() si se quiere texto automático).
#   3. Registrarla en EffectRegistry.OPS.

# state: la partida. player: quien jugó la carta. effect: el diccionario del efecto.
# targets: objetivos ya resueltos por TargetSelector (vacío si el efecto no tiene "target").
# entry: la entrada de la cadena (para cancelaciones).
func apply(_state: MatchState, _player: int, _effect: Dictionary, _targets: Array, _entry: ChainEntry) -> void:
	pass

# Lista de jugadores según "who": "self" | "opponent" | "both".
static func players_for(state: MatchState, player: int, who: String) -> Array[PlayerState]:
	match who:
		"opponent":
			return [state.players[state.opponent_of(player)]]
		"both":
			return state.players
		_:
			return [state.players[player]]

# Colores según "color": nombre de un color o "ALL".
static func colors_for(color_spec) -> Array:
	if color_spec is String and color_spec.to_upper() == "ALL":
		return DB.COLORS_CARD.values()
	var c := DB.parse_color(color_spec)
	return [] if c == Card.NO_COLOR else [c]
