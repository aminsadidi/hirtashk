class_name PuzzleRun
extends RefCounted
## معمای روز: هر روز (وقت تهران) یک معما برای همه؛ تلاش بی‌حد، جایزه یک بار در روز و هر هفتمین حل یک بسته.
## معماها را tools/puzzle/make_puzzles.gd می‌سازد و راه‌حل هرکدام در تست با موتور دوباره امتحان می‌شود.

const DATA_PATH: String = "res://data/puzzles.json"
const COINS: int = 20
const CYCLE: int = 7
const PACK: String = "pack_s"
const FULL_SLOTS_COINS: int = 40
## پس از این تعداد شکست، قدم اول راه‌حل نشان داده می‌شود.
const HINT_AFTER: int = 2

## تخته‌ی بعدی معماست؛ بیرون رفتن از تخته خاموشش می‌کند.
static var active: bool = false
static var save_path: String = ""
static var _fails: int = 0
static var _day: int = 0
static var _puzzles: Array = []


static func forget() -> void:
	_puzzles = []


static func puzzles() -> Array:
	if _puzzles.is_empty():
		var raw: Variant = JSON.parse_string(ContentFiles.read(DATA_PATH))
		_puzzles = raw if raw is Array else []
	return _puzzles


static func begin(now: int) -> void:
	StoryRun.reset()
	active = true
	_day = DayClock.day_of(now)
	_fails = 0


static func leave() -> void:
	active = false


static func today() -> Dictionary:
	return puzzles()[posmod(_day, puzzles().size())]


static func make_session() -> MatchSession:
	return session_of(today()) if active and not puzzles().is_empty() else null


static func session_of(puzzle: Dictionary) -> PuzzleSession:
	var session: PuzzleSession = PuzzleSession.new()
	session.state = MatchState.from_dict(puzzle["state"])
	session.state.db = PlayerData.content()
	session.bot = PassiveBot.new()
	return session


static func solution_of(puzzle: Dictionary) -> Array[PlayAction]:
	var plan: Array[PlayAction] = []
	for a: Dictionary in puzzle["solution"]:
		plan.append(PlayAction.from_dict(a))
	return plan


static func solved_today(save: SaveData, now: int) -> bool:
	return save.puzzle_day >= DayClock.day_of(now)


## نتیجه‌ی یک تلاش: {"won", "coins", "chest"}؛ جایزه فقط برای اولین حلِ همان روز.
static func record(winner: int) -> Dictionary:
	var out: Dictionary = {"won": winner == 0, "coins": 0, "chest": ""}
	if winner != 0:
		_fails += 1
		return out
	_fails = 0
	var save: SaveData = PlayerData.load(save_path)
	if save.puzzle_day >= _day:
		return out
	save.puzzle_day = _day
	save.puzzles_solved += 1
	out["coins"] = COINS
	if save.puzzles_solved % CYCLE == 0:
		if save.player.chests.add(PACK):
			out["chest"] = PACK
		else:
			out["coins"] += FULL_SLOTS_COINS
	save.player.collection.coins += int(out["coins"])
	PlayerData.save(save, save_path)
	return out


## قدم اول راه‌حل پس از چند شکست؛ وگرنه "".
static func hint() -> String:
	if _fails < HINT_AFTER:
		return ""
	var state: MatchState = session_of(today()).state
	var first: PlayAction = solution_of(today())[0]
	var card: CardInstance = RulesEngine.find_in(state.players[0].hand, first.card_uid)
	return TranslationServer.translate("PUZZLE_HINT_FMT") % [
		(state.db.cards[card.def_id] as CardDef).name_fa,
		(state.db.locations[state.locations[first.location].def_id] as LocationDef).name_fa]
