extends Node
# Corre los tests GUT de res://tests/unit dentro del juego (útil cuando el editor tiene
# scripts en caché). Abrir y ejecutar tests/run_tests.tscn.
# El resultado queda en res://tests/results.xml (formato JUnit) y en el Output.

const RESULTS_PATH := "res://tests/results.xml"

func _ready() -> void:
	var gut = load("res://addons/gut/gut.gd").new()
	add_child(gut)
	gut.log_level = 0
	gut.add_directory("res://tests/unit", "test_", ".gd")
	gut.end_run.connect(func():
		load("res://addons/gut/junit_xml_export.gd").new().write_file(gut, ProjectSettings.globalize_path(RESULTS_PATH))
		print("GUT_RESULT tests=%d passing=%d failing=%d" % [
			gut.get_test_count(), gut.get_pass_count(), gut.get_fail_count()]))
	gut.test_scripts()
