extends SceneTree
## godot --headless --path . -s res://tools/story_win_rates.gd -- [matches=40] [proxy=greedy|expert1|expert2] [chapter=1] [level_override=0] [max_khan=7]
## نرخ برد یک «بازیکن‌نمای» با دسته‌ی شروع (Profile.STARTER) در برابر هر خوان فصل، با سطحی که سختی تطبیقی برای بازیکن تازه می‌گذارد
## (یا level_override). فقط ابزار توسعه است؛ داده‌ی بازی را عوض نمی‌کند.


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = int(args[0]) if args.size() > 0 else 40
	var proxy: String = args[1] if args.size() > 1 else "greedy"
	var chapter: int = int(args[2]) if args.size() > 2 else 1
	var override_level: int = int(args[3]) if args.size() > 3 else 0
	var max_khan: int = int(args[4]) if args.size() > 4 else 7
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var catalog: BotCatalog = BotCatalog.new()
	catalog.load_all(db)
	var story: StoryData = StoryData.load_index(chapter - 1, db)
	var save: SaveData = SaveData.new() # بازیکن تازه: مهارت ۰ (= سطح شروع)، رشته‌ی ۰
	var deck: Array[String] = []
	deck.assign(Profile.STARTER)
	var line: String = "proxy=%s matches=%d" % [proxy, n]
	for k: int in mini(story.khans.size(), max_khan):
		var local: int = k + 1
		var level: int = override_level if override_level > 0 else story.level_for(local, (chapter - 1) * StoryData.KHAN_COUNT + local, save)
		var wins: int = 0
		var khan: Dictionary = story.khans[k]
		for i: int in n:
			var seed_value: int = 1000 + i * 7 + k * 100003
			var bot0: Bot = _proxy(proxy, catalog, seed_value)
			var bot1: Bot = story.make_bot(local, seed_value + 1, level)
			var s: MatchState = _play(db, bot0, bot1, seed_value, deck, khan)
			if s != null and s.winner == 0:
				wins += 1
		line += "\n  khan %d (%s, base %d, played level %d): win %.0f%%" % [local, str(khan["id"]), story.base_level(local), level, 100.0 * wins / n]
	print(line)
	quit()


func _proxy(kind: String, catalog: BotCatalog, seed_value: int) -> Bot:
	if kind.begins_with("expert"):
		return catalog.make_bot(int(kind.substr(6)), "balanced", seed_value)
	return GreedyBot.new()


func _play(db: ContentDb, bot0: Bot, bot1: Bot, seed_value: int, deck: Array[String], khan: Dictionary) -> MatchState:
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = db
	var enemy: Array[String] = []
	enemy.assign(khan["deck"])
	cfg.decks = [deck.duplicate(), enemy]
	var commanders: Array[String] = [Unlocks.DEFAULT_COMMANDER, str(khan["commander"])]
	cfg.commanders = commanders
	var pool: Array[String] = []
	pool.assign(khan["locations"])
	cfg.location_pool = pool
	var s: MatchState = RulesEngine.new_match(cfg, seed_value)
	if s == null:
		return null
	var bots: Array[Bot] = [bot0, bot1]
	while s.phase != MatchState.PHASE_ENDED:
		var b: TurnResult = RulesEngine.begin_turn(s)
		if not b.ok():
			return null
		s = b.state
		var acts: Array = []
		for p: int in 2:
			var a: Array[PlayAction] = bots[p].choose(s, p)
			if not RulesEngine.validate_actions(s, p, a).is_empty():
				a = []
			acts.append(a)
		var r: TurnResult = RulesEngine.resolve_turn(s, acts[0], acts[1])
		if not r.ok():
			return null
		s = r.state
	return s
