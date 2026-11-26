extends EffectOp
# { "op": "modify_energy", "who": "self|opponent|both", "color": "RED" | "ALL",
#   "amount": int  (suma o resta)   o   "set": int  (fija el valor, ej. Anti-power) }

func apply(state: MatchState, player: int, effect: Dictionary, _targets: Array, _entry: ChainEntry) -> void:
	for p in players_for(state, player, effect.get("who", "self")):
		for color in colors_for(effect.get("color", "ALL")):
			if effect.has("set"):
				p.set_energy(color, int(effect.set))
			else:
				p.add_energy(color, int(effect.get("amount", 0)))
		state.add_log("S-Energy de %s: %s" % [p.display_name, _energy_text(p)])

func _energy_text(p: PlayerState) -> String:
	var parts: Array[String] = []
	for color in p.energy:
		parts.append("%s %d" % [DB.COLORS_CARD.keys()[color].substr(0, 1), p.energy[color]])
	return ", ".join(parts)
