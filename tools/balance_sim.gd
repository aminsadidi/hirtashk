extends SceneTree
## godot --headless --path . -s res://tools/balance_sim.gd -- <matches> <seed> [hard|greedy] [records_out.json]
## godot --headless --path . -s res://tools/balance_sim.gd -- merge a.json b.json ...  (جمع‌بندی رکوردهای چند اجرای موازی)


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var t0: int = Time.get_ticks_msec()
	var records: Array[Dictionary] = []
	var bot: String = "merged"
	if args.size() > 0 and args[0] == "merge":
		for path: String in args.slice(1):
			var data: Variant = ContentDb.normalize(JSON.parse_string(FileAccess.get_file_as_string(path)))
			records.append_array(data)
	else:
		var n: int = int(args[0]) if args.size() > 0 else 200
		var seed_value: int = int(args[1]) if args.size() > 1 else 1
		bot = args[2] if args.size() > 2 else "hard"
		records = BalanceStats.new().run(n, seed_value, bot != "greedy")
		if args.size() > 3:
			var f: FileAccess = FileAccess.open(args[3], FileAccess.WRITE)
			f.store_string(JSON.stringify(records))
	print(BalanceStats.format(BalanceStats.aggregate(records)))
	print("\nbot=%s runtime_ms=%d" % [bot, Time.get_ticks_msec() - t0])
	quit()
