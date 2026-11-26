class_name CardEquipment extends CardProgramming
# Equipment: programación que da un bonus permanente de AP/HP a uno, varios o todos
# tus Digimon. El bonus dura mientras el Digimon siga en el campo.

var attackPoints: int
var healthPoints: int
var targetScope: String
var quantityOfTargets: Variant

func _init(card_data: Dictionary = {}) -> void:
	attackPoints = card_data.get("attackPoints", 0)
	healthPoints = card_data.get("healthPoints", 0)
	targetScope = card_data.get("targetScope", "UNIQUE")
	quantityOfTargets = card_data.get("quantityOfTargets", 1)
	super._init(card_data)
	type = DB.CARD_TYPE.EQUIPMENT

func _default_effects() -> Array:
	var scope := "one"
	var count := 1
	match targetScope:
		"PARTIAL":
			scope = "n"
			count = int(quantityOfTargets)
		"ALL":
			scope = "all"
	return [{
		"op": "modify_stats",
		"ap": attackPoints,
		"hp": healthPoints,
		"target": {"zone": "field", "side": "own", "scope": scope, "count": count},
	}]

func _build_description() -> String:
	var parts: Array[String] = []
	if attackPoints > 0:
		parts.append("+%d AP" % attackPoints)
	if healthPoints > 0:
		parts.append("+%d HP" % healthPoints)
	var bonus_text := " y ".join(parts) if not parts.is_empty() else "un bono"

	var target_text := ""
	match targetScope:
		"UNIQUE":
			target_text = "a un Digimon"
		"PARTIAL":
			target_text = "a %d Digimon" % quantityOfTargets
		"ALL":
			target_text = "a todos tus Digimon"

	return "Otorga %s %s." % [bonus_text, target_text]
