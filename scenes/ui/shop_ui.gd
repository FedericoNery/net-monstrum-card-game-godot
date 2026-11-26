extends Control

# UI de la Tienda integrada con la EconomyManager y ResourceCounter.
signal shop_closed

@onready var resource_label = $"../ResourceCounter/Label" # Ajustar ruta según jerarquía real

func _ready():
	print("Tienda lista.")
	update_ui()

func update_ui():
	# Obtener el balance actual desde la EconomyManager para el jugador 0
	var current_balance = EconomyManager.get_currency(0)
	if resource_label:
		resource_label.text = "Monedas: " + str(current_balance)
	else:
		print("Advertencia: ResourceCounter/Label no encontrado.")

func _on_buy_pack_pressed():
	var success = BoosterPack.buy_pack(0)
	if success:
		print("¡Compra exitosa!")
		update_ui()
	else:
		print("Fondos insuficientes.")
		update_ui()

func _on_close_shop_pressed():
	shop_closed.emit()
	hide()
