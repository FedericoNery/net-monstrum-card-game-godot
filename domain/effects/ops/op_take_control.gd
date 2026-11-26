extends EffectOp
# { "op": "take_control", "target": {"side": "opponent", ...} }
# Quien juega la carta pasa a controlar el Digimon (sigue siendo del dueño original:
# si muere, va a la basura del dueño).

func apply(state: MatchState, player: int, _effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
	var p := state.players[player]
	for fd in targets:
		if not fd is FieldDigimon or fd.controller == player:
			continue
		if not p.field_has_space():
			state.add_log("No hay lugar en el campo de %s." % p.display_name)
			return
		state.players[fd.controller].field.erase(fd)
		fd.controller = player
		p.field.append(fd)
		state.add_log("%s toma el control de %s." % [p.display_name, fd.card.name])
