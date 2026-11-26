extends EffectOp
# { "op": "draw", "who": "self|opponent|both", "count": int }
# Robar por efecto no da S-Energy (solo la Draw Phase lo hace).

func apply(state: MatchState, player: int, effect: Dictionary, _targets: Array, _entry: ChainEntry) -> void:
	for p in players_for(state, player, effect.get("who", "self")):
		var drawn := p.draw(int(effect.get("count", 1)))
		state.add_log("%s roba %d carta(s)." % [p.display_name, drawn.size()])
