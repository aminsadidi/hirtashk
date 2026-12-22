extends SceneTree
## روانی و حافظه: زمان باز شدن هر صفحه، سپس همان چرخه‌ی صفحه‌ها چند بار تا رشد حافظه و گره‌ها معلوم شود.
## godot --headless --path . -s res://tools/soak.gd -- ROUNDS   (زمان‌ها فقط سهم پردازنده است، نه کارت گرافیک)

const SCREENS: Array[String] = ["menu/main_menu", "board/board", "shop/shop_screen", "chests/chests_screen", "story/story_map", "story/tales_screen",
	"path/path_screen", "book/book_screen", "missions/missions_screen", "collection/collection_screen", "menu/leaderboard_screen", "online/matchmaking"]
const SLOW_MS: int = 250


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.size = Vector2i(720, 1600)
	var data: SaveData = PlayerData.load()
	data.tutorial_done = true
	PlayerData.save(data)
	var rounds: int = int(OS.get_cmdline_user_args()[0])
	var base: Array[int] = []
	for r: int in rounds:
		for s: String in SCREENS:
			var t0: int = Time.get_ticks_usec()
			change_scene_to_file("res://scenes/%s.tscn" % s)
			await process_frame
			await process_frame
			var ms: int = (Time.get_ticks_usec() - t0) / 1000
			if r < 2 or ms > SLOW_MS:
				print("OPEN round %d %s %d ms" % [r, s, ms])
			var worst: int = 0
			for i: int in 30:
				var f0: int = Time.get_ticks_usec()
				await process_frame
				worst = maxi(worst, (Time.get_ticks_usec() - f0) / 1000)
			if r == 1:
				print("FRAME %s worst %d ms" % [s, worst])
		var now: Array[int] = [int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), OS.get_static_memory_usage() / 1024]
		if r == 1:
			base = now
		if r == rounds - 1:
			print("SOAK round 2 objects/resources/nodes/orphans/KB %s, round %d %s" % [base, rounds, now])
	quit()
