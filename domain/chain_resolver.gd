class_name ChainResolver extends RefCounted
# Resuelve la cadena de Programación en orden inverso al jugado (REGLAS_DE_NEGOCIO.md §5):
# la última carta jugada se resuelve primero. Una carta cancelada no aplica su efecto.
# Todas las cartas de la cadena terminan en la basura de quien las jugó.

static func resolve(state: MatchState) -> void:
	while not state.chain.is_empty():
		var entry: ChainEntry = state.chain.pop_back()
		if entry.cancelled:
			state.add_log("%s fue cancelada y no tiene efecto." % entry.card.name)
		else:
			state.add_log("Se resuelve %s." % entry.card.name)
			EffectRegistry.apply_entry(state, entry)
		state.players[entry.player].trash.append(entry.card)
