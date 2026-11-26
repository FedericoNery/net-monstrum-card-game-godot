class_name EffectRegistry extends RefCounted
# Catálogo de operaciones de efecto ("op" -> script). Aplica los efectos de una carta
# de Programación en orden, resolviendo los objetivos de cada uno.

const OPS := {
	"modify_energy": preload("res://domain/effects/ops/op_modify_energy.gd"),
	"modify_stats": preload("res://domain/effects/ops/op_modify_stats.gd"),
	"swap_stats": preload("res://domain/effects/ops/op_swap_stats.gd"),
	"damage": preload("res://domain/effects/ops/op_damage.gd"),
	"summon": preload("res://domain/effects/ops/op_summon.gd"),
	"move_card": preload("res://domain/effects/ops/op_move_card.gd"),
	"draw": preload("res://domain/effects/ops/op_draw.gd"),
	"set_hand_size": preload("res://domain/effects/ops/op_set_hand_size.gd"),
	"take_control": preload("res://domain/effects/ops/op_take_control.gd"),
	"cancel": preload("res://domain/effects/ops/op_cancel.gd"),
}

# Operaciones agregadas en tiempo de ejecución (mods, tests, etc.).
static var _extra_ops: Dictionary = {}
static var _instances: Dictionary = {}

static func register(op_name: String, op_script: Script) -> void:
	_extra_ops[op_name] = op_script
	_instances.erase(op_name)

static func has_op(op_name: String) -> bool:
	return OPS.has(op_name) or _extra_ops.has(op_name)

static func get_op(op_name: String) -> EffectOp:
	if not _instances.has(op_name):
		var script: Script = _extra_ops.get(op_name, OPS.get(op_name))
		if script == null:
			return null
		_instances[op_name] = script.new()
	return _instances[op_name]

# Aplica todos los efectos de la entrada de la cadena.
static func apply_entry(state: MatchState, entry: ChainEntry) -> void:
	var effects: Array = entry.card.effects
	for i in range(effects.size()):
		var effect: Dictionary = effects[i]
		var op := get_op(effect.get("op", ""))
		if op == null:
			push_warning("EffectRegistry: operación desconocida '%s' en %s" % [effect.get("op"), entry.card.name])
			continue
		var targets: Array = []
		if effect.has("target"):
			targets = TargetSelector.resolve(state, entry.player, effect.target, entry.choices.get(i, []))
		op.apply(state, entry.player, effect, targets, entry)

# Efectos de la carta que necesitan que el jugador elija objetivos: índice -> spec.
static func choice_specs(card: CardProgramming) -> Dictionary:
	var result := {}
	for i in range(card.effects.size()):
		var effect: Dictionary = card.effects[i]
		if effect.has("target") and TargetSelector.needs_choice(effect.target):
			result[i] = effect.target
	return result

# Valida que todas las operaciones de la carta existan (útil para datos nuevos).
static func validate_card(card: CardProgramming) -> Array[String]:
	var errors: Array[String] = []
	if card.effects.is_empty():
		errors.append("%s no tiene efectos." % card.name)
	for effect in card.effects:
		if not has_op(effect.get("op", "")):
			errors.append("%s: operación desconocida '%s'." % [card.name, effect.get("op")])
	return errors
