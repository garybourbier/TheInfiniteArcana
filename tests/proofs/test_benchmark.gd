extends SceneTree

const Runner = preload("res://scripts/core/benchmark_runner.gd")

func _initialize() -> void:
	var runner_script: GDScript = load("res://scripts/core/benchmark_runner.gd")
	if runner_script == null or not runner_script.can_instantiate():
		fail("Le moteur de simulation ne compile pas.")
		return
	var first := Runner.generate_csv(3, 20261202)
	var second := Runner.generate_csv(3, 20261202)
	var first_rows := first.split("\n")
	var second_rows := second.split("\n")
	if first_rows.size() != 4 or second_rows.size() != 4:
		fail("Le rapport doit contenir l'en-tête et une ligne par mode.")
		return
	if first_rows[0] != second_rows[0]:
		fail("L'en-tête CSV doit rester stable.")
		return
	for i in range(1, first_rows.size()):
		var first_fields := first_rows[i].split(",")
		var second_fields := second_rows[i].split(",")
		if first_fields.size() != 10 or second_fields.size() != 10:
			fail("Chaque ligne CSV doit présenter dix mesures.")
			return
		first_fields.remove_at(first_fields.size() - 1) # Le temps mesuré varie par exécution.
		second_fields.remove_at(second_fields.size() - 1)
		if first_fields != second_fields:
			fail("Les statistiques d'une même graine doivent être reproductibles.")
			return
		if not ["A1", "A2", "B"].has(first_rows[i].split(",")[0]):
			fail("Le rapport doit contenir A1, A2 et B.")
			return
	print("PASS — simulateur CSV seedé pour A1/A2/B")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
