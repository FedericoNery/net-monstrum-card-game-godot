extends EffectOp
# { "op": "damage", "target": {...}, "amount": int }  Resta HP; con 0 HP va a la basura.

func apply(state: MatchState, _player: int, effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
	var amount := int(effect.get("amount", 0))
	for fd in targets:
		if fd is FieldDigimon:
			fd.hp -= amount
			state.add_log("%s recibe %d de daño (%d HP)." % [fd.card.name, amount, fd.hp])
	state.remove_dead()
