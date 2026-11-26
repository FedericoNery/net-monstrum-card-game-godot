extends EffectOp
# { "op": "modify_stats", "target": {...}, "ap": int, "hp": int,
#   "set_ap": int (opcional), "set_hp": int (opcional) }
# El cambio dura mientras el Digimon siga en el campo (así funcionan Equipment y Auras).

func apply(state: MatchState, _player: int, effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
	for fd in targets:
		if not fd is FieldDigimon:
			continue
		if effect.has("set_ap"):
			fd.ap = int(effect.set_ap)
		if effect.has("set_hp"):
			fd.hp = int(effect.set_hp)
		fd.ap = maxi(0, fd.ap + int(effect.get("ap", 0)))
		fd.hp += int(effect.get("hp", 0))
		state.add_log("%s queda en %d/%d." % [fd.card.name, fd.ap, fd.hp])
	state.remove_dead()
