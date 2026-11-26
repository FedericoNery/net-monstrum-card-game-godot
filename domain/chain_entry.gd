class_name ChainEntry extends RefCounted
# Una carta de Programación jugada que espera resolverse en la cadena (REGLAS_DE_NEGOCIO.md §5).

var player: int
var card: CardProgramming
# Objetivos elegidos al jugarla: índice de efecto -> Array de objetivos.
var choices: Dictionary = {}
# Entrada a la que responde (para cartas de cancelación).
var target_entry: ChainEntry = null
var cancelled := false

func _init(p_player: int, p_card: CardProgramming, p_choices: Dictionary = {}) -> void:
	player = p_player
	card = p_card
	choices = p_choices
