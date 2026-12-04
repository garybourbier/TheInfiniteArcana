extends SceneTree

const Runner = preload("res://scripts/core/benchmark_runner.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := 100
	var seed_start := 20261202
	var mode := ""
	var diff1 := "hard"
	var diff2 := "normal"
	if args.size() > 0 and args[0].is_valid_int():
		count = int(args[0])
	if args.size() > 1 and args[1].is_valid_int():
		seed_start = int(args[1])
	if args.size() > 2:
		mode = args[2].strip_edges().to_upper()
	if args.size() > 3:
		diff1 = args[3]
	if args.size() > 4:
		diff2 = args[4]

	var label := mode if not mode.is_empty() else "A1/A2/B"
	print("Benchmark: %d donnes | Mode %s | Seed %d | %s vs %s" % [count, label, seed_start, diff1, diff2])

	var csv := Runner.generate_csv(count, seed_start, mode, diff1, diff2)
	if csv.begins_with("ERROR"):
		printerr(csv)
		quit(1)
		return

	var file_name := "benchmark_%s_%d_%d.csv" % [mode if not mode.is_empty() else "all", seed_start, count]
	var path := ProjectSettings.globalize_path("res://" + file_name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Impossible d'écrire %s" % path)
		quit(1)
		return
	file.store_string(csv + "\n")
	file.close()

	print(csv)
	print("PASS — benchmark CSV reproductible : %s" % path)
	quit(0)
