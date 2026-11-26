class_name CardDigimon extends Card
# Carta de Digimon (REGLAS_DE_NEGOCIO.md §2). Nivel: 0 Baby, 1 Rookie, 2 Champion, 3 Ultimate, 4 Mega.

enum Level { BABY, ROOKIE, CHAMPION, ULTIMATE, MEGA }

var attackPoints: int
var healthPoints: int
var energyCount: int
var evolution: Variant
var level: int

func _init(card_data: Dictionary = {}) -> void:
	super._init(card_data)
	type = DB.CARD_TYPE.DIGIMON
	attackPoints = card_data.get("attackPoints", card_data.get("attack", 0))
	healthPoints = card_data.get("healthPoints", card_data.get("defense", 0))
	energyCount = card_data.get("energyCount", 0)
	evolution = card_data.get("evolution", null)
	level = card_data.get("level", Level.ROOKIE)
	if description.is_empty():
		description = "%s %d/%d. Nivel %s, cuesta %d de S-Energy." % [
			DB.color_name(color), attackPoints, healthPoints, Level.keys()[clampi(level, 0, 4)].capitalize(), summon_cost()]

func is_digimon() -> bool:
	return true

# Costo de S-Energy para invocar (REGLAS_DE_NEGOCIO.md §6):
# Baby y Rookie son gratis; desde Champion cuesta nivel - 1.
static func cost_for_level(p_level: int) -> int:
	return maxi(0, p_level - 1)

func summon_cost() -> int:
	return cost_for_level(level)
