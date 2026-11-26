class_name BattleResolver extends RefCounted
# Battle Phase (REGLAS_DE_NEGOCIO.md §4 y §7).
#
# Interpretación adoptada (la regla original solo dice "AP contra HP"):
# - Cada lado se agrupa en unidades: 3+ copias de la misma carta forman un combo que
#   pelea como una sola unidad con el AP y HP sumados (+ bonus con 4+ copias).
# - La unidad i de un lado ataca a la unidad i del rival; si el rival tiene menos
#   unidades, ataca a su primera unidad. El daño es simultáneo.
# - Las unidades con HP <= 0 van a la basura (todas las copias del combo).
# - Gana la ronda quien deja al rival sin Digimon. Si ambos tienen, gana el de más HP
#   total en el campo. Si empatan (incluso ambos en 0), pierde el retador.
# Esta es la única función a cambiar si se define otra regla de combate.

const COMBO_MIN_COPIES := 3
const COMBO_BONUS_4PLUS_AP := 0   # REGLAS §7: el valor del bonus de 4+ no está definido
const COMBO_BONUS_4PLUS_HP := 0

# Agrupa el campo en unidades: { "members": Array[FieldDigimon], "ap": int, "hp": int }
static func units_for(field: Array) -> Array:
	var groups := {}
	var order: Array = []
	for fd in field:
		var key: String = fd.card.id
		if not groups.has(key):
			groups[key] = []
			order.append(key)
		groups[key].append(fd)
	var units: Array = []
	for key in order:
		var group: Array = groups[key]
		if group.size() >= COMBO_MIN_COPIES:
			units.append(_unit(group))
		else:
			for fd in group:
				units.append(_unit([fd]))
	return units

static func _unit(members: Array) -> Dictionary:
	var ap := 0
	var hp := 0
	for fd in members:
		ap += fd.ap
		hp += fd.hp
	if members.size() >= 4:
		ap += COMBO_BONUS_4PLUS_AP
		hp += COMBO_BONUS_4PLUS_HP
	return {"members": members, "ap": ap, "hp": hp, "is_combo": members.size() >= COMBO_MIN_COPIES}

# Resuelve el combate. Devuelve el índice del ganador de la ronda.
static func resolve(state: MatchState) -> int:
	var units := [units_for(state.players[0].field), units_for(state.players[1].field)]
	var damage := [[], []]
	for side in range(2):
		damage[side].resize(units[side].size())
		damage[side].fill(0)

	for side in range(2):
		var enemy := 1 - side
		if units[enemy].is_empty():
			continue
		for i in range(units[side].size()):
			var target_index: int = i if i < units[enemy].size() else 0
			damage[enemy][target_index] += units[side][i].ap
			state.add_log("%s ataca a %s (%d de daño)." % [
				_unit_name(units[side][i]), _unit_name(units[enemy][target_index]), units[side][i].ap])

	var remaining_hp := [0, 0]
	for side in range(2):
		for i in range(units[side].size()):
			var unit: Dictionary = units[side][i]
			var hp_left: int = unit.hp - damage[side][i]
			if hp_left <= 0:
				for fd in unit.members:
					fd.hp = 0
			else:
				remaining_hp[side] += hp_left
				_spread_damage(unit.members, damage[side][i])
	state.remove_dead()

	return decide_winner(remaining_hp[0], remaining_hp[1], state.challenger)

# Reparte el daño entre los miembros de una unidad que sobrevivió (para mostrar HP).
static func _spread_damage(members: Array, amount: int) -> void:
	for fd in members:
		var taken := mini(amount, fd.hp - 1)
		fd.hp -= taken
		amount -= taken
		if amount <= 0:
			return

static func decide_winner(hp0: int, hp1: int, challenger: int) -> int:
	if hp0 == hp1:
		return 1 - challenger
	return 0 if hp0 > hp1 else 1

static func _unit_name(unit: Dictionary) -> String:
	var first: FieldDigimon = unit.members[0]
	if unit.is_combo:
		return "Combo x%d %s" % [unit.members.size(), first.card.name]
	return first.card.name
