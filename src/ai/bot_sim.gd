class_name BotSim
extends RefCounted
## اجرای یک مسابقه‌ی کامل بین دو بات (بدون UI).

const DECK: Array[String] = ["kaveh", "rakhsh", "esfandiyar", "rostam", "parsi_archer", "javidan",
	"shah_abbas", "dariush", "chapar", "sattar_khan", "amir_kabir", "topchi"]

static var _db: ContentDb


## decks: اختیاری، دسته‌ی هر دو بازیکن (خالی = DECK برای هر دو).
static func play(bot0: Bot, bot1: Bot, seed_value: int, decks: Array = []) -> MatchState:
	if _db == null:
		_db = ContentDb.new()
		_db.load_all()
	var cfg: MatchConfig = MatchConfig.new()
	cfg.db = _db
	cfg.decks = decks.duplicate(true) if not decks.is_empty() else [DECK.duplicate(), DECK.duplicate()]
	var s: MatchState = RulesEngine.new_match(cfg, seed_value)
	if s == null:
		push_error("BotSim: config نامعتبر")
		return null
	var bots: Array[Bot] = [bot0, bot1]
	while s.phase != MatchState.PHASE_ENDED:
		var b: TurnResult = RulesEngine.begin_turn(s)
		if not b.error.is_empty():
			push_error("BotSim: begin_turn " + b.error)
			return s
		s = b.state
		var acts: Array = []
		for p: int in 2:
			var a: Array[PlayAction] = bots[p].choose(s, p)
			if not RulesEngine.validate_actions(s, p, a).is_empty():
				push_warning("BotSim: حرکت نامعتبر بات %d" % p)
				a = []
			acts.append(a)
		var r: TurnResult = RulesEngine.resolve_turn(s, acts[0], acts[1])
		if not r.error.is_empty():
			push_error("BotSim: resolve_turn " + r.error)
			return s
		s = r.state
	return s
