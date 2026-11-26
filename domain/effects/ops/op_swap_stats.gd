extends EffectOp
# { "op": "swap_stats", "target": {...} }  Intercambia AP y HP de cada objetivo.

func apply(state: MatchState, _player: int, _effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
	for fd in targets:
		if fd is FieldDigimon:
			var ap: int = fd.ap
			fd.ap = maxi(0, fd.hp)
			fd.hp = ap
			state.add_log("%s intercambia AP y HP: %d/%d." % [fd.card.name, fd.ap, fd.hp])
	state.remove_dead()
