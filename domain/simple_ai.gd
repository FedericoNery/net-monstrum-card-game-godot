class_name SimpleAI extends RefCounted
# IA simple para el modo "Contra PC". Hace UNA acción por llamada a act():
# - Ventana de reacción: responde con una cancelación si tiene una que aplique.
# - Load / Compile: juega una carta de Programación útil (que tenga objetivos válidos).
# - Summon: elige de a uno el Digimon de mayor nivel que pueda pagar y, cuando no puede
#   elegir más, confirma la invocación.
# - Si no puede o no le conviene hacer nada, pasa.

static func act(engine: BattlePhaseManager, player: int) -> void:
	if not player in engine.players_to_act():
		return
	var p: PlayerState = engine.state.players[player]

	if engine.current_phase == BattlePhaseManager.Phase.SUMMON:
		var best: CardDigimon = null
		for card in p.hand:
			var digimon := card as CardDigimon
			if digimon and engine.can_select_summon(player, digimon) and (best == null or digimon.level > best.level):
				best = digimon
		if best:
			engine.toggle_summon(player, best)
		else:
			engine.confirm_summon(player)
		return

	if engine.is_reaction_window():
		for card in p.hand:
			if engine.can_play_program(player, card):
				engine.play_program(player, card)
				return
		engine.pass_turn(player)
		return

	match engine.current_phase:
		BattlePhaseManager.Phase.LOAD, BattlePhaseManager.Phase.COMPILE:
			for card in p.hand:
				if engine.can_play_program(player, card) and is_useful(engine.state, player, card as CardProgramming):
					engine.play_program(player, card)
					return
	engine.pass_turn(player)

# Una carta es útil si cada efecto con objetivo tiene al menos un objetivo, y no daña
# más al propio campo que al del rival.
static func is_useful(state: MatchState, player: int, card: CardProgramming) -> bool:
	for effect in card.effects:
		if not effect.has("target"):
			continue
		var spec: Dictionary = effect.target
		if TargetSelector.candidates(state, player, spec).is_empty():
			return false
		var harmful: bool = effect.get("op") == "damage" \
			or (effect.get("op") == "move_card" and spec.get("zone", "field") == "field")
		if harmful and spec.get("side", "own") == "both":
			var own := TargetSelector.candidates(state, player, spec.merged({"side": "own"}, true)).size()
			var enemy := TargetSelector.candidates(state, player, spec.merged({"side": "opponent"}, true)).size()
			if own >= enemy:
				return false
		if harmful and spec.get("side", "own") == "own":
			return false
	return true
