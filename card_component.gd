extends Node2D

# Visual de una carta (cualquier tipo: Digimon o Programación).
# Los datos vienen de DB (cards_database.gd) vía set_card_data().

signal card_selected(card_data: Card, is_selected: bool)
signal card_hovered(card_data: Card)
signal card_unhovered()
signal flip_animation_finished

const PROGRAM_CARD_IMAGE := "res://card_back4.webp"
const PROGRAM_BORDER_COLOR := Color(0.55, 0.35, 0.8)

const COLOR_BY_CARD_COLOR := {
	DB.COLORS_CARD.WHITE: Color.WHITE,
	DB.COLORS_CARD.BLUE: Color(0.2, 0.4, 1),
	DB.COLORS_CARD.GREEN: Color(0.2, 0.8, 0.2),
	DB.COLORS_CARD.RED: Color.RED,
	DB.COLORS_CARD.BLACK: Color(0.15, 0.15, 0.15),
	DB.COLORS_CARD.BROWN: Color(0.55, 0.27, 0.07),
}

const SUMMON_MARK_COLOR := Color(0.2, 0.9, 0.4)

var card_information: Card = null
var is_selected := false
# Elegida para invocar en la Summon Phase (borde verde, queda levantada en la mano).
var marked_for_summon := false
var interactive := true
var current_color := Color.WHITE
var base_border_color := Color.WHITE
var style_box: StyleBoxFlat
var _image_target_size := Vector2.ZERO
var base_scale := Vector2.ONE

@onready var panel = $Panel
@onready var card_image = $Panel/CardImage
@onready var name_label = $Panel/Name
@onready var atk_label = $Panel/Atk

func _ready() -> void:
	# El borde vive en el StyleBoxFlat del Panel, no en el Panel.
	# Se duplica para que cada carta tenga su propio StyleBox (el de la escena es compartido).
	style_box = panel.get_theme_stylebox("panel").duplicate()
	panel.add_theme_stylebox_override("panel", style_box)

	# Tamaño de referencia de la imagen, para escalar cualquier textura al mismo tamaño
	if card_image.texture:
		_image_target_size = card_image.texture.get_size() * card_image.scale

	# mouse_entered ya está conectado desde card.tscn; input_event y mouse_exited no
	$Area2D.input_event.connect(_on_area_2d_input_event)
	$Area2D.mouse_exited.connect(_on_area_2d_mouse_exited)
	$AnimationPlayer.animation_finished.connect(_on_animation_finished)

	if card_information:
		_setup_card_visuals()
		$AnimationPlayer.play("card_flip")

func set_card_data(card_data: Card) -> void:
	card_information = card_data
	# Si todavía no está en el árbol, _ready() se encarga de configurar los visuales
	if is_node_ready():
		_setup_card_visuals()
		$AnimationPlayer.play("card_flip")

func set_interactive(value: bool) -> void:
	interactive = value

func update_stats_display(new_ap: int, new_hp: int) -> void:
	atk_label.text = "%d/%d" % [new_ap, new_hp]
	atk_label.visible = true

func _set_border_color(c: Color) -> void:
	current_color = c
	if style_box:
		style_box.border_color = c

func _setup_card_visuals() -> void:
	if not card_information:
		return

	name_label.text = card_information.name

	var digimon := card_information as CardDigimon
	if digimon:
		_set_image("res://digimon-images/" + digimon.name + ".jpg")
		update_stats_display(digimon.attackPoints, digimon.healthPoints)
		base_border_color = COLOR_BY_CARD_COLOR.get(digimon.color, Color.WHITE)
	else:
		# Las cartas de programación no tienen arte propio todavía
		_set_image(PROGRAM_CARD_IMAGE)
		atk_label.text = ""
		atk_label.visible = false
		base_border_color = PROGRAM_BORDER_COLOR

	_refresh_border()

# Borde según el estado: seleccionada (dorado) > elegida para invocar (verde) > color de la carta.
func _refresh_border() -> void:
	if is_selected:
		_set_border_color(Color.GOLD)
	elif marked_for_summon:
		_set_border_color(SUMMON_MARK_COLOR)
	else:
		_set_border_color(base_border_color)

func set_marked_for_summon(value: bool) -> void:
	marked_for_summon = value
	_refresh_border()

func _set_image(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	card_image.texture = load(path)
	if _image_target_size != Vector2.ZERO:
		card_image.scale = _image_target_size / card_image.texture.get_size()

func moveUp() -> void:
	position.y -= 50

func moveDown() -> void:
	position.y += 50

func highlight_card(enabled: bool) -> void:
	var target_scale: Vector2 = base_scale * (1.05 if enabled else 1.0)
	var tween = create_tween()
	tween.tween_property(self, "scale", target_scale, 0.2)

# Escala "normal" de la carta (la mano y los popups pueden mostrarla más chica).
func set_base_scale(value: Vector2) -> void:
	base_scale = value
	scale = value

func set_selected(value: bool) -> void:
	if value == is_selected:
		return
	is_selected = value
	_refresh_border()
	if is_selected:
		moveUp()
	else:
		moveDown()

func alternateColorWhenClick() -> void:
	set_selected(not is_selected)
	card_selected.emit(card_information, is_selected)

func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == "card_flip":
		flip_animation_finished.emit()

func _on_area_2d_input_event(_viewport, event, _shape_idx):
	if not interactive:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		alternateColorWhenClick()

func _on_area_2d_mouse_entered() -> void:
	if not interactive:
		return
	highlight_card(true)
	card_hovered.emit(card_information)

func _on_area_2d_mouse_exited() -> void:
	if not interactive:
		return
	highlight_card(false)
	card_unhovered.emit()
