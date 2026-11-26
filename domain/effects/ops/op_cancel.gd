extends EffectOp
# { "op": "cancel", "filter": { "color": "BROWN" } (opcional) }
# Manda a la basura la carta de Programación a la que responde, antes de que se resuelva
# (REGLAS_DE_NEGOCIO.md §5). Solo se puede jugar en la ventana de reacción.

func apply(state: MatchState, _player: int, effect: Dictionary, _targets: Array, entry: ChainEntry) -> void:
	if entry == null or entry.target_entry == null:
		return
	if not TargetSelector.matches(entry.target_entry.card, effect.get("filter", {})):
		return
	entry.target_entry.cancelled = true
	state.add_log("%s cancela %s." % [entry.card.name, entry.target_entry.card.name])
