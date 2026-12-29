extends SceneTree
## godot --headless --path . -s res://tools/journey_sim.gd -- [proxy_level=5] [chapter=1] [runs=2] [seed=1] [max_battles=150]
## یک «بازیکن‌نما» (بات خبره‌ی سطح proxy_level) فصل را با همان قانون‌های واقعی هفت‌خان (جان، توشه، منزل، سختی تطبیقی) می‌رود
## و شمار نبردها، باخت‌ها و برگشت‌هایش چاپ می‌شود. فقط ابزار توسعه است و چیزی ذخیره نمی‌کند.

const DECKS: Array = [
	[],
	["alborz_archer", "ayyar", "chapar", "kaveh", "rakhsh", "takhti", "tangestani_rifleman", "amir_kabir", "simorgh", "sohrab", "shah_abbas", "fereydun"],
	["alborz_archer", "parsi_archer", "chapar", "kaveh", "takhti", "divband", "simorgh", "anushirvan", "sohrab", "shah_abbas", "fereydun", "rostam"],
]


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0]) if a.size() > 0 else 5
	var chapter: int = int(a[1]) if a.size() > 1 else 1
	var runs: int = int(a[2]) if a.size() > 2 else 2
	var first: int = int(a[3]) if a.size() > 3 else 1
	var cap: int = int(a[4]) if a.size() > 4 else 150
	var catalog: BotCatalog = BotCatalog.new()
	catalog.load_all(ContentDb.shared())
	for run: int in runs:
		var t0: int = Time.get_ticks_msec()
		var out: Dictionary = _walk(catalog, level, chapter - 1, first + run, cap)
		print("level=%d ch=%d seed=%d battles=%d wins=%d losses=%d falls=%d reached=%d boons=%d sec=%d per_khan=%s" % [level, chapter, first + run,
			out["battles"], out["wins"], out["battles"] - out["wins"], out["falls"], out["reached"], out["boons"], (Time.get_ticks_msec() - t0) / 1000.0, str(out["per_khan"])])
	quit()


func _walk(catalog: BotCatalog, level: int, chapter: int, seed_value: int, cap: int) -> Dictionary:
	var save: SaveData = SaveData.new()
	save.story_khan = chapter * StoryData.KHAN_COUNT
	save.story_skill = [0, 1180, 1250, 1300][mini(chapter, 3)]
	if chapter > 0:
		save.deck.assign(DECKS[mini(chapter, 2)])
	var story: StoryData = StoryData.load_index(chapter)
	var rng: Pcg32 = Pcg32.new(seed_value)
	var out: Dictionary = {"battles": 0, "wins": 0, "falls": 0, "reached": 0, "boons": 0, "per_khan": []}
	var tally: Array = []
	for i: int in StoryData.KHAN_COUNT:
		tally.append([0, 0])
	var goal: int = (chapter + 1) * StoryData.KHAN_COUNT
	while save.story_khan < goal and out["battles"] < cap:
		while not Journey.offer(save).is_empty():
			var three: Array = Journey.offer(save)
			Journey.take(save, str(three[rng.range_int(0, three.size() - 1)]))
		out["boons"] = Journey.boons(save).size()
		var khan: int = Journey.front(save)
		var local: int = StoryData.local_khan(khan)
		var stage: int = StoryRun.stage_of(save, khan, story.stages(local))
		var last: bool = stage == story.stages(local) - 1
		var foe: Dictionary = story.foe(local, stage)
		var lv: int = story.level_for(local, khan, save, last)
		var s: int = seed_value * 100003 + int(out["battles"]) * 7
		var won: int = _fight(save, story, foe, lv, story.edge_for(local, khan, save, last), local, khan, catalog.make_bot(level, "balanced", s + 1), s)
		out["battles"] += 1
		if won < 0:
			continue
		out["wins"] += 1 if won == 1 else 0
		tally[local - 1][0 if won == 1 else 1] += 1
		StoryRun.apply_result(save, khan, won == 1, lv, story.is_boss(local) and last, story.stages(local))
		out["falls"] += 1 if StoryRun.last_loss == "fall" else 0
	out["reached"] = save.story_khan - chapter * StoryData.KHAN_COUNT
	out["per_khan"] = tally
	return out


## ۱ برد بازیکن‌نما، ۰ باخت، ۱- مساوی.
func _fight(save: SaveData, story: StoryData, foe: Dictionary, lv: int, edge: int, local: int, khan: int, me: Bot, s: int) -> int:
	var deck: Array[String] = []
	deck.assign(foe["deck"])
	var pool: Array[String] = []
	pool.assign(foe["locations"])
	var m: MatchSession = MatchSession.start(s, save.deck, deck, [Unlocks.DEFAULT_COMMANDER, str(foe["commander"])], story.make_bot(local, s, lv), pool, [Unlocks.DEFAULT_LETTER, ""])
	m.foe_edge = edge
	m.join_journey(Journey.ops_for(save, khan))
	while m.state.phase != MatchState.PHASE_ENDED:
		var acts: Array[PlayAction] = me.choose(m.state, 0)
		m.pending = acts if RulesEngine.validate_actions(m.state, 0, acts).is_empty() else ([] as Array[PlayAction])
		m.end_turn()
	return -1 if m.state.winner == MatchState.DRAW else (1 if m.state.winner == 0 else 0)
