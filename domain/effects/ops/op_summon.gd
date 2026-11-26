extends EffectOp
# Trae Digimon al campo de quien juega la carta, sin gastar S-Energy.
# { "op": "summon", "card_name": "Angemon", "count": 2 }      (busca la carta en DB)
# { "op": "summon", "digimon": { "name": ..., "color": ..., "attackPoints": ..., "healthPoints": ..., "level": ... } }
# Para traer un Digimon desde la mano usar move_card con "to": "field".

func apply(state: MatchState, player: int, effect: Dictionary, _targets: Array, _entry: ChainEntry) -> void:
	var p := state.players[player]
	for i in range(int(effect.get("count", 1))):
		if not p.field_has_space():
			state.add_log("No hay lugar en el campo de %s." % p.display_name)
			return
		var card := _make_card(effect)
		if card == null:
			push_warning("op summon: no se pudo crear el Digimon de %s" % effect)
			return
		p.field.append(FieldDigimon.new(card, player))
		state.add_log("%s invoca a %s." % [p.display_name, card.name])

func _make_card(effect: Dictionary) -> CardDigimon:
	if effect.has("card_name"):
		var found := DB.find_card_by_name(effect.card_name)
		if found is CardDigimon:
			return found.clone()
	if effect.has("digimon"):
		var data: Dictionary = effect.digimon.duplicate()
		if not data.has("_id"):
			data["_id"] = data.get("cardDigimonId", "summon-" + String(data.get("name", "digimon")))
		return CardDigimon.new(data)
	return null
