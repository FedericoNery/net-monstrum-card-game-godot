extends EffectOp
# { "op": "set_hand_size", "who": "self|opponent|both", "size": int }
# Si la mano tiene más cartas, descarta al azar; si tiene menos, roba hasta llegar.

func apply(state: MatchState, player: int, effect: Dictionary, _targets: Array, _entry: ChainEntry) -> void:
	var size := int(effect.get("size", 0))
	for p in players_for(state, player, effect.get("who", "both")):
		while p.hand.size() > size:
			var card: Card = p.hand.pick_random()
			p.hand.erase(card)
			p.trash.append(card)
		if p.hand.size() < size:
			p.draw(size - p.hand.size())
		state.add_log("%s queda con %d carta(s) en la mano." % [p.display_name, p.hand.size()])
