class_name CardProgramming extends Card
# Carta de Programación (REGLAS_DE_NEGOCIO.md §2 y §5).
#
# Una carta es una lista ORDENADA de efectos primitivos. Cada efecto es un diccionario
# con una clave "op" (ver domain/effects/effect_registry.gd) y sus parámetros, por ejemplo:
#   { "op": "modify_stats", "ap": 10, "hp": 10,
#     "target": { "zone": "field", "side": "own", "scope": "all", "filter": { "color": "RED" } } }
# Así se pueden crear cartas nuevas (o que combinen varios efectos) solo con datos.

const ALL_PHASES := ["LOAD", "COMPILE"]

var effects: Array = []
# Fases en las que se puede jugar (nombres de BattlePhaseManager.Phase).
var allowed_phases: Array = ALL_PHASES

func _init(card_data: Dictionary = {}) -> void:
	super._init(card_data)
	allowed_phases = card_data.get("allowed_phases", ALL_PHASES)
	effects = card_data.get("effects", [])
	if effects.is_empty():
		effects = _default_effects()
	if description.is_empty():
		description = _build_description()

# Las subclases (Energy, Equipment, SummonDigimon) generan sus efectos desde sus campos.
func _default_effects() -> Array:
	return []

func _build_description() -> String:
	return ""

# Una carta de cancelación se puede jugar en la ventana de reacción (§5).
func is_counter() -> bool:
	for effect in effects:
		if effect.get("op") == "cancel":
			return true
	return false

func can_play_in_phase(phase_name: String) -> bool:
	return phase_name in allowed_phases
