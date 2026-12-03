extends SceneTree

const Runner = preload("res://scripts/core/benchmark_runner.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := 100
	var seed_start := 20261202
	if args.size() > 0 and args[0].is_valid_int():
		count = int(args[0])
	if args.size() > 1 and args[1].is_valid_int():
		seed_start = int(args[1])
	print(Runner.generate_csv(count, seed_start))
	quit(0)
