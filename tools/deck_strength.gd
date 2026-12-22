extends SceneTree
## data/deck_strength.json را از رکوردهای balance_sim می‌سازد، یا دسته‌ی پیشنهادی را با دسته‌ی شروع می‌سنجد:
## godot --headless --path . -s res://tools/deck_strength.gd -- build a.json b.json ...
## godot --headless --path . -s res://tools/deck_strength.gd -- check FIRST_SEED MATCHES [EXTRA_CARDS=10]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args[0] == "build":
		_build(args.slice(1))
	else:
		_check(int(args[1]), int(args[2]), int(args[3]) if args.size() > 3 else 10)
	quit()


func _build(paths: PackedStringArray) -> void:
	var records: Array[Dictionary] = []
	for path: String in paths:
		records.append_array(ContentDb.normalize(JSON.parse_string(FileAccess.get_file_as_string(path))))
	var cards: Dictionary = BalanceStats.aggregate(records)["cards"]
	var out: Dictionary = {}
	for id: String in cards:
		out[id] = snappedf(cards[id]["wr_deck"], 0.001)
	var f: FileAccess = FileAccess.open(DeckBuilder.STRENGTH_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", true) + "\n")
	print("records ", records.size(), " cards ", out.size())


## هر مسابقه: کلکسیون تصادفی (۱۲ کارت شروع + extra کارت دیگر)؛ پیشنهادی در برابر دسته‌ی شروع و در برابر ۱۲ کارت تصادفی همان کلکسیون.
func _check(first: int, count: int, extra: int) -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var strength: Dictionary = DeckBuilder.load_strength()
	var score: Array[float] = [0.0, 0.0]
	for i: int in count:
		var rng: Pcg32 = Pcg32.new(first + i)
		var rest: Array = db.cards.keys().filter(func(id: String) -> bool: return not Profile.STARTER.has(id))
		rest.sort()
		rng.shuffle(rest)
		var owned: Array = Profile.STARTER + rest.slice(0, extra)
		var mine: Array[String] = DeckBuilder.build(owned, db.cards, strength)
		rng.shuffle(owned)
		for k: int in 2:
			var other: Array = Profile.STARTER.duplicate() if k == 0 else owned.slice(0, 12)
			var seat: int = i % 2
			var decks: Array = [mine, other] if seat == 0 else [other, mine]
			var s: MatchState = BotSim.play(HardBot.new(first + i), HardBot.new(first + i + 1), first + i, decks)
			score[k] += 0.5 if s.winner == MatchState.DRAW else (1.0 if s.winner == seat else 0.0)
	print("CHECK vs starter %.3f  vs random %.3f  n %d" % [score[0] / count, score[1] / count, count])
