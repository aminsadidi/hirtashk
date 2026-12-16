class_name TestFixture
extends RefCounted
## ساخت وضعیت‌های کوچک دستی برای تست‌های موتور.

const STARTER: Array[String] = ["kaveh", "rakhsh", "esfandiyar", "rostam", "parsi_archer", "javidan",
	"shah_abbas", "dariush", "chapar", "sattar_khan", "amir_kabir", "topchi"]

static var _db: ContentDb


const PLAIN: Array[String] = ["plain_a", "plain_b", "plain_c"]


## محتوای واقعی + سه سنگر آزمایشی بی‌قانون (plain_*) برای تست‌هایی که نباید قانون سنگر در آن‌ها اثر کند.
static func db() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		_db.load_all()
		for id: String in PLAIN:
			_db.locations[id] = LocationDef.from_dict(
				{"id": id, "name_fa": id, "slots": 4, "tags": [], "rule": {"effect": "none"}})
	return _db


static func config(locations: Array[String] = ["damavand", "arg_bam", "bisotun"]) -> MatchConfig:
	var c: MatchConfig = MatchConfig.new()
	c.db = db()
	c.decks = [STARTER.duplicate(), STARTER.duplicate()]
	c.location_pool = locations
	return c


## مسابقه با seed داده‌شده و سنگرها به همین ترتیب (بدون shuffle آن‌ها مهم نیست؛ ترتیب را ثابت می‌کنیم).
static func match_state(seed_value: int = 1, locations: Array[String] = ["damavand", "arg_bam", "bisotun"]) -> MatchState:
	var s: MatchState = RulesEngine.new_match(config(locations), seed_value)
	for i: int in locations.size():
		s.locations[i].def_id = locations[i]
	return s


## وضعیت در فاز action نوبت turn، با دست و زمین خالی و farr = turn.
static func empty_board(turn: int, locations: Array[String] = ["damavand", "arg_bam", "bisotun"]) -> MatchState:
	var s: MatchState = match_state(1, locations)
	for p: PlayerState in s.players:
		p.deck.append_array(p.hand)
		p.hand.clear()
		p.farr = turn
	s.turn = turn
	s.phase = MatchState.PHASE_ACTION
	for i: int in s.locations.size():
		s.locations[i].revealed = i < turn
	return s


## مثل empty_board ولی روی سه سنگر بی‌قانون.
static func plain_board(turn: int) -> MatchState:
	return empty_board(turn, PLAIN)


## کارت def_id را از deck بازیکن p برمی‌دارد و به دستش می‌دهد (uid ثابت می‌ماند).
static func to_hand(s: MatchState, p: int, def_id: String) -> CardInstance:
	var c: CardInstance = _take(s.players[p].deck, def_id)
	s.players[p].hand.append(c)
	return c


## کارت def_id را از deck بازیکن p مستقیم در سنگر loc می‌گذارد (کارت قبلاً رو شده).
static func to_board(s: MatchState, p: int, def_id: String, loc: int) -> CardInstance:
	var c: CardInstance = _take(s.players[p].deck, def_id)
	s.locations[loc].cards[p].append(c)
	return c


static func _take(cards: Array[CardInstance], def_id: String) -> CardInstance:
	for i: int in cards.size():
		if cards[i].def_id == def_id:
			return cards.pop_at(i)
	assert(false, "card not found: " + def_id)
	return null
