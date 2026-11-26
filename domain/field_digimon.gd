class_name FieldDigimon extends RefCounted
# Un Digimon en el campo. Lleva su propio AP/HP (base + modificadores de programación).
# owner: dueño de la carta (a su basura va al morir). controller: quién lo controla
# (puede cambiar con un efecto como Control Parts).

var card: CardDigimon
var owner: int
var controller: int
var ap: int
var hp: int

func _init(p_card: CardDigimon, p_owner: int) -> void:
	card = p_card
	owner = p_owner
	controller = p_owner
	ap = card.attackPoints
	hp = card.healthPoints

func is_alive() -> bool:
	return hp > 0

func _to_string() -> String:
	return "%s %d/%d" % [card.name, ap, hp]
