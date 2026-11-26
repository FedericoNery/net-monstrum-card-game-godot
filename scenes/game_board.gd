extends Node2D
class_name GameBoard
# Tablero de juego: muestra el estado de la partida (BattlePhaseManager / MatchState) y
# traduce las acciones del jugador humano. El rival es la IA (SimpleAI).
#
# Flujo de UI:
# - Clic en una carta de la mano: tooltip + menú con lo que se puede hacer según la fase.
# - Jugar una Programación que pide objetivos abre una grilla para elegirlos.
# - Si la IA juega una Programación y tenés una cancelación, se ofrece responder.
# - El botón del panel derecho pasa el turno / sigue a la próxima ronda / revancha.

const HUMAN := 0
const AI := 1
const AI_DELAY := 0.6

const COLOR_ORDER := [
	DB.COLORS_CARD.WHITE, DB.COLORS_CARD.BLUE, DB.COLORS_CARD.GREEN,
	DB.COLORS_CARD.RED, DB.COLORS_CARD.BLACK, DB.COLORS_CARD.BROWN,
]

const CARD_BACK_SCENE := preload("res://scenes/card_back.tscn")

## Si es false, el tablero no arranca una partida sola (lo usa la escena de prueba).
@export var auto_start := true

@onready var player1_field := $Player1Field
@onready var player2_field := $Player2Field
@onready var player1_hand := $Player1Hand
@onready var player2_hand_row := $Player2HandRow
@onready var phase_banner := $UILayer/PhaseBanner
@onready var action_menu := $UILayer/ActionMenu
@onready var card_tooltip := $UILayer/CardTooltip
@onready var card_grid_popup := $UILayer/CardGridPopup

var engine: BattlePhaseManager
# Alias por compatibilidad con código anterior.
var phase_manager: BattlePhaseManager:
	get: return engine

var _ai_timer: Timer
var _status_label: Label
var _main_button: Button
var _log_label: RichTextLabel

# Elección de objetivos en curso
var _pending_card: CardProgramming = null
var _pending_specs: Array = []      # [[effect_index, spec], ...]
var _pending_choices: Dictionary = {}
var _pending_candidates: Array = []
var _pending_needed := 0

func _ready() -> void:
	for field in [player1_field, player2_field]:
		field.combo_activated.connect(_on_combo_activated)
		field.combo_deactivated.connect(_on_combo_deactivated)
	action_menu.option_selected.connect(_on_action_selected)
	card_grid_popup.card_selected.connect(_on_grid_card_selected)
	card_grid_popup.closed.connect(_on_grid_closed)
	player1_hand.card_node_added.connect(_connect_hand_card)

	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.timeout.connect(_on_ai_timer)
	add_child(_ai_timer)
	_build_side_panel()

	if auto_start:
		new_match()
	else:
		set_opponent_hand_count(6)

# --- Partida ---

func new_match() -> void:
	engine = BattlePhaseManager.new(build_demo_deck(), build_demo_deck(), HUMAN)
	engine.state.players[HUMAN].display_name = "Vos"
	engine.state.players[AI].display_name = "Rival"
	engine.state.players[AI].is_ai = true
	engine.changed.connect(_refresh)
	engine.phase_changed.connect(func(phase): show_phase(BattlePhaseManager.phase_name(phase).to_lower()))
	engine.logged.connect(_append_log)
	engine.round_ended.connect(_on_round_ended)
	engine.match_ended.connect(_on_match_ended)
	_log_label.clear()
	engine.start_game()
	_refresh()

# Mazo de demo válido (40 cartas, máx. 4 copias): Digimon de dos colores + Programación.
static func build_demo_deck() -> Deck:
	var colors: Array = DB.COLORS_CARD.values()
	colors.shuffle()
	var deck_colors := colors.slice(0, 2)
	var digimon := DB.all_digimon().filter(func(c): return c.color in deck_colors and c.level <= 3)
	digimon.shuffle()
	var programs := DB.all_programs()
	programs.shuffle()
	var ids: Array = []
	for card in digimon.slice(0, 7) + programs.slice(0, 3):
		for i in range(Deck.MAX_COPIES_PER_CARD):
			ids.append(card.id)
	while ids.size() < Deck.REQUIRED_CARD_COUNT:
		ids.append(DB.all_digimon().pick_random().id)
	return Deck.new("demo", ids.slice(0, Deck.REQUIRED_CARD_COUNT))

func _refresh() -> void:
	if engine == null:
		return
	var s := engine.state
	var human := s.players[HUMAN]
	var ai := s.players[AI]

	player1_hand.sync_cards(human.hand)
	player1_hand.set_summon_marks(engine.get_summon_selection(HUMAN) if engine.current_phase == BattlePhaseManager.Phase.SUMMON else [])
	player1_field.sync_field(human.field)
	player2_field.sync_field(ai.field)
	set_opponent_hand_count(ai.hand.size())
	for p in [human, ai]:
		var bar_player := 1 if p.index == HUMAN else 2
		for color in COLOR_ORDER:
			set_energy(bar_player, color, p.get_energy(color))
		set_hand_count(bar_player, p.hand.size())
		set_deck_count(bar_player, p.library.size())
		set_trash_count(bar_player, p.trash.size())

	_update_status()

	if AI in engine.players_to_act():
		if _ai_timer.is_stopped():
			_ai_timer.start(AI_DELAY)
	if engine.awaiting_player() == HUMAN and engine.is_reaction_window():
		_offer_reaction()

func _update_status() -> void:
	var s := engine.state
	var lines: Array[String] = []
	lines.append("Ronda %d  ·  %s" % [s.round_number, BattlePhaseManager.phase_name(s.phase)])
	lines.append("Rondas: Vos %d - %d Rival" % [s.players[HUMAN].rounds_won, s.players[AI].rounds_won])
	var waiting := engine.awaiting_player()
	if engine.is_game_over:
		lines.append("¡%s!" % ("Ganaste la partida" if s.winner == HUMAN else "Perdiste la partida"))
		_main_button.text = "Nueva partida"
		_main_button.disabled = false
	elif engine.current_phase == BattlePhaseManager.Phase.SUMMON:
		var selection := engine.get_summon_selection(HUMAN)
		var confirmed: bool = s.summon_confirmed[HUMAN]
		lines.append("Elegí los Digimon a invocar y confirmá.")
		lines.append("Elegidos: %s" % (", ".join(selection.map(func(c): return c.name)) if not selection.is_empty() else "ninguno"))
		lines.append("Energía que te queda: " + _energy_text(engine.energy_after_selection(HUMAN)))
		lines.append("Rival: %s" % ("listo" if s.summon_confirmed[AI] else "eligiendo…"))
		_main_button.text = "Esperando al rival…" if confirmed else "Confirmar invocación (%d)" % selection.size()
		_main_button.disabled = confirmed
	elif waiting == -1:
		lines.append("Ronda para %s." % s.players[s.last_round_winner].display_name)
		_main_button.text = "Siguiente ronda"
		_main_button.disabled = false
	else:
		if engine.is_reaction_window():
			lines.append("Cadena: " + ", ".join(s.chain.map(func(e): return e.card.name)))
		lines.append("Turno de: %s" % s.players[waiting].display_name)
		_main_button.text = "No responder" if engine.is_reaction_window() else "Pasar"
		_main_button.disabled = waiting != HUMAN
	_status_label.text = "\n".join(lines)

func _energy_text(energy: Dictionary) -> String:
	var parts: Array[String] = []
	for color in COLOR_ORDER:
		if energy.get(color, 0) > 0:
			parts.append("%d %s" % [energy[color], DB.color_name(color)])
	return ", ".join(parts) if not parts.is_empty() else "nada"

func _append_log(text: String) -> void:
	if _log_label:
		_log_label.append_text(text + "\n")

func _on_ai_timer() -> void:
	if engine and AI in engine.players_to_act():
		SimpleAI.act(engine, AI)

func _on_main_button_pressed() -> void:
	action_menu.hide_menu()
	card_tooltip.hide_tooltip()
	if engine == null or engine.is_game_over:
		new_match()
	elif engine.current_phase == BattlePhaseManager.Phase.SUMMON:
		engine.confirm_summon(HUMAN)
	elif engine.current_phase == BattlePhaseManager.Phase.BATTLE:
		engine.next_round()
	elif engine.awaiting_player() == HUMAN:
		engine.pass_turn(HUMAN)

func _on_round_ended(_winner: int) -> void:
	_refresh()

func _on_match_ended(_winner: int) -> void:
	_refresh()

# --- Acciones sobre cartas de la mano ---

func _connect_hand_card(card_node: Node) -> void:
	card_node.card_selected.connect(_on_hand_card_selected.bind(card_node))
	card_node.card_hovered.connect(_on_player1_card_hovered)
	card_node.card_unhovered.connect(_on_player1_card_unhovered)

func _on_hand_card_selected(card_data: Card, is_selected: bool, card_node: Node = null) -> void:
	if not is_selected:
		card_tooltip.hide_tooltip()
		action_menu.hide_menu()
		return
	player1_hand.clear_selection(card_node)
	card_tooltip.show_for(card_data, Vector2(40, 330))
	if engine == null:
		return
	var options: Array = []
	if engine.is_selected_for_summon(HUMAN, card_data):
		options.append({"id": "unsummon", "label": "Quitar de la invocación"})
	elif engine.can_select_summon(HUMAN, card_data):
		options.append({"id": "summon", "label": "Elegir para invocar (cuesta %d)" % (card_data as CardDigimon).summon_cost()})
	if engine.can_play_program(HUMAN, card_data):
		options.append({"id": "play", "label": "Jugar"})
	if options.is_empty():
		show_action_menu(_why_not_playable(card_data), [{"id": "cancel", "label": "Cerrar"}])
	else:
		options.append({"id": "cancel", "label": "Cancelar"})
		show_action_menu(card_data.name, options)

func _why_not_playable(card: Card) -> String:
	var phase := engine.current_phase
	if phase == BattlePhaseManager.Phase.SUMMON:
		if not card is CardDigimon:
			return "En la Summon Phase solo se eligen Digimon."
		if engine.state.summon_confirmed[HUMAN]:
			return "Ya confirmaste la invocación."
		var used := engine.state.players[HUMAN].field.size() + engine.get_summon_selection(HUMAN).size()
		if used >= PlayerState.FIELD_MAX:
			return "No hay más lugar en el campo (máximo %d)." % PlayerState.FIELD_MAX
		return "No te alcanza la S-Energy %s (cuesta %d, te quedan %d)." % [
			DB.color_name(card.color), (card as CardDigimon).summon_cost(),
			engine.energy_after_selection(HUMAN).get(card.color, 0)]
	if engine.awaiting_player() != HUMAN:
		return "No es tu turno."
	if card is CardDigimon:
		return "Los Digimon se invocan en la Summon Phase."
	if phase not in [BattlePhaseManager.Phase.LOAD, BattlePhaseManager.Phase.COMPILE]:
		return "La Programación se juega en Load o Compile Phase."
	if (card as CardProgramming).is_counter():
		return "Es una cancelación: se juega como respuesta a una carta del rival."
	return "Esta carta no se puede jugar en esta fase."

func _on_action_selected(option_id: String) -> void:
	action_menu.hide_menu()
	card_tooltip.hide_tooltip()
	var card: Card = player1_hand.get_selected_card()
	match option_id:
		"summon", "unsummon":
			if card:
				engine.toggle_summon(HUMAN, card)
		"play":
			if card:
				_start_program(card as CardProgramming)
		"pass":
			engine.pass_turn(HUMAN)
		"cancel":
			player1_hand.clear_selection()
			card_tooltip.hide_tooltip()
		_:
			if option_id.begins_with("respond:"):
				var index := int(option_id.get_slice(":", 1))
				var hand := engine.state.players[HUMAN].hand
				if index < hand.size():
					engine.play_program(HUMAN, hand[index])

# Reúne los objetivos a elegir y después juega la carta.
func _start_program(card: CardProgramming) -> void:
	_pending_card = card
	_pending_choices = {}
	_pending_specs = []
	var specs := EffectRegistry.choice_specs(card)
	for index in specs:
		_pending_specs.append([index, specs[index]])
	_next_choice()

func _next_choice() -> void:
	while not _pending_specs.is_empty():
		var index: int = _pending_specs[0][0]
		var spec: Dictionary = _pending_specs[0][1]
		var chosen: Array = _pending_choices.get(index, [])
		_pending_candidates = TargetSelector.candidates(engine.state, HUMAN, spec).filter(func(t): return not t in chosen)
		_pending_needed = TargetSelector.target_count(spec) - chosen.size()
		if _pending_candidates.is_empty() or _pending_needed <= 0:
			_pending_specs.pop_front()
			continue
		var cards := _pending_candidates.map(func(t): return TargetSelector.card_of(t))
		card_grid_popup.open("%s: elegí un objetivo" % _pending_card.name, cards, {"selectable": true, "face_up": true})
		return
	var card := _pending_card
	_pending_card = null
	engine.play_program(HUMAN, card, _pending_choices)

func _on_grid_card_selected(card_data: Card) -> void:
	if _pending_card == null:
		return
	for target in _pending_candidates:
		if TargetSelector.card_of(target) == card_data:
			var index: int = _pending_specs[0][0]
			if not _pending_choices.has(index):
				_pending_choices[index] = []
			_pending_choices[index].append(target)
			break
	# La grilla se cierra sola al elegir; el cierre continúa con la próxima elección.

func _on_grid_closed() -> void:
	if _pending_card == null:
		return
	var index: int = _pending_specs[0][0] if not _pending_specs.is_empty() else -1
	if index == -1 or not _pending_choices.has(index):
		# Se cerró sin elegir: se cancela la jugada.
		_pending_card = null
		return
	call_deferred("_next_choice")

# La IA jugó una Programación y podés responder con una cancelación.
func _offer_reaction() -> void:
	var s := engine.state
	var top: ChainEntry = s.chain.back()
	var options: Array = []
	for i in range(s.players[HUMAN].hand.size()):
		var card: Card = s.players[HUMAN].hand[i]
		if engine.can_play_program(HUMAN, card):
			options.append({"id": "respond:%d" % i, "label": "Responder con %s" % card.name})
	if options.is_empty():
		# Sin cancelaciones posibles: no hay nada que decidir.
		engine.pass_turn.call_deferred(HUMAN)
		return
	options.append({"id": "pass", "label": "No responder"})
	show_action_menu("El rival jugó %s: %s" % [top.card.name, top.card.description], options)

# --- Panel lateral (estado, botón principal y registro) ---

func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(1480, 170)
	panel.custom_minimum_size = Vector2(420, 460)
	panel.size = Vector2(420, 460)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status_label)
	_main_button = Button.new()
	_main_button.text = "Pasar"
	_main_button.pressed.connect(_on_main_button_pressed)
	box.add_child(_main_button)
	_log_label = RichTextLabel.new()
	_log_label.scroll_following = true
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.custom_minimum_size = Vector2(0, 320)
	box.add_child(_log_label)
	$UILayer.add_child(panel)
	$UILayer.move_child(panel, 0)
	# En la escena de prueba (sin partida) el panel taparía sus botones de depuración.
	panel.visible = auto_start

# --- Métodos de presentación (también usados por la escena de prueba) ---

func set_energy(player: int, color: DB.COLORS_CARD, value: int) -> void:
	var bar_name := "TopBar" if player == 2 else "BottomBar"
	var counter_name := "Energy%d" % COLOR_ORDER.find(color)
	$UILayer.get_node(bar_name + "/" + counter_name).set_count(value)

func set_hand_count(player: int, value: int) -> void:
	var bar_name := "TopBar" if player == 2 else "BottomBar"
	$UILayer.get_node(bar_name + "/Hand").set_count(value)
	if player == 2 and engine == null:
		set_opponent_hand_count(value)

func set_trash_count(player: int, value: int) -> void:
	var counter_name := "TrashP2" if player == 2 else "TrashP1"
	$UILayer.get_node(counter_name).set_count(value)

func set_deck_count(player: int, value: int) -> void:
	var bar_name := "TopBar" if player == 2 else "BottomBar"
	$UILayer.get_node(bar_name + "/Deck").set_count(value)

func set_opponent_hand_count(value: int) -> void:
	if player2_hand_row.get_child_count() == value:
		return
	for child in player2_hand_row.get_children():
		player2_hand_row.remove_child(child)
		child.queue_free()
	for i in range(value):
		var back = CARD_BACK_SCENE.instantiate()
		back.position = Vector2(i * 130, 0)
		player2_hand_row.add_child(back)

func show_phase(phase_key: String) -> void:
	phase_banner.show_phase(phase_key)

func show_action_menu(prompt: String, options: Array) -> void:
	action_menu.set_prompt(prompt)
	action_menu.set_options(options)
	action_menu.show_menu()

func open_hand_viewer() -> void:
	var cards = player1_hand.player_hand.map(func(c): return c.card_information)
	card_grid_popup.open("Tu Mano", cards, {"selectable": false, "face_up": true})

func open_deck_search(mock_deck_cards: Array) -> void:
	card_grid_popup.open("Elegí una carta del Mazo", mock_deck_cards, {"selectable": true, "face_up": true})

func _on_player1_card_hovered(card_data: Card) -> void:
	var digimon := card_data as CardDigimon
	if digimon:
		$UILayer/BottomStatsPreview/AP.set_count(digimon.attackPoints)
		$UILayer/BottomStatsPreview/HP.set_count(digimon.healthPoints)

func _on_player1_card_unhovered() -> void:
	$UILayer/BottomStatsPreview/AP.set_count(0)
	$UILayer/BottomStatsPreview/HP.set_count(0)

func _on_combo_activated(_card_id, _count, _ap, _hp, _evolved_source) -> void:
	pass

func _on_combo_deactivated(_card_id) -> void:
	pass
