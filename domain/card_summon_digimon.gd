class_name CardSummonDigimon extends CardProgramming
# Programación de invocación directa: trae Digimon al campo sin pasar por la Summon Phase
# y sin gastar S-Energy.

var digimonsCards: Array
var digimon_name: String

func _init(card_data: Dictionary = {}) -> void:
	digimonsCards = card_data.get("digimonsCards", [])
	digimon_name = digimonsCards[0].name if not digimonsCards.is_empty() else "Digimon"
	super._init(card_data)
	type = DB.CARD_TYPE.SUMMON_DIGIMON

func _default_effects() -> Array:
	var result: Array = []
	for digimon in digimonsCards:
		result.append({"op": "summon", "digimon": digimon})
	return result

func _build_description() -> String:
	return "Invoca %d %s al campo sin gastar energía." % [digimonsCards.size(), digimon_name]
