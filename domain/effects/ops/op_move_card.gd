extends EffectOp
# { "op": "move_card", "target": {...}, "to": "trash" | "hand" | "deck" | "field" }
# Mueve cada objetivo a esa zona de su DUEÑO. Cubre destrucción (campo -> basura),
# devolver a la mano, reciclar la basura, descartar del mazo/mano rival, etc.

func apply(state: MatchState, _player: int, effect: Dictionary, targets: Array, _entry: ChainEntry) -> void:
	var to_zone: String = effect.get("to", "trash")
	for target in targets:
		state.move_to(target, to_zone)
