class_name CardEnergy extends CardProgramming
# Programación de energía: suma S-Energy al jugador o se la resta al rival.

var energyCount: int

func _init(card_data: Dictionary = {}) -> void:
	energyCount = card_data.get("energyCount", 0)
	super._init(card_data)
	type = DB.CARD_TYPE.ENERGY

func _default_effects() -> Array:
	return [{
		"op": "modify_energy",
		"who": "self" if energyCount >= 0 else "opponent",
		"color": DB.COLORS_CARD.keys()[color] if has_color() else "ALL",
		"amount": energyCount,
	}]

func _build_description() -> String:
	if energyCount >= 0:
		return "Otorga %d punto(s) de S-Energy %s." % [energyCount, DB.color_name(color)]
	return "Resta %d punto(s) de S-Energy %s al rival." % [abs(energyCount), DB.color_name(color)]
