class_name SaveData
extends RefCounted
## Local player progress. Serialized by SaveStore as versioned JSON.

const VERSION: int = 3
const DECK_SIZE: int = 12
const DECK_SLOTS: int = 3
## کل خوان‌های همه‌ی فصل‌ها (سه فصل × ۷)؛ با افزودن فصل باید بالا برود (تست با chapters.json هماهنگ نگه می‌دارد).
const MAX_KHAN: int = 28
const MAX_GRANTED_TOKENS: int = 32
## سقف‌های پاک‌سازی مقادیر ذخیره‌شده‌ی سختی تطبیقی.
const MAX_STREAK: int = 100
const MAX_BOSS_LOSSES: int = 1000

## Total khans cleared across all story chapters (0..21; chapter 2 = 8..14, chapter 3 = 15..21).
var story_khan: int = 0
## میدان‌های برده‌شده‌ی خوانِ بعدی (هر خوان چند میدان دارد) و خوان‌های برده‌شده‌ی «دورِ زرین» پس از پایان داستان.
var story_stage: int = 0
var story_gold: int = 0
## سفرِ فصل جاری (Journey): جان، توشه، عقب‌نشینی به منزل‌گاه؛ {} = هنوز شروع نشده.
var journey: Dictionary = {}
var wins: int = 0
var losses: int = 0
## Profile.to_dict() (کلکسیون، صندوق‌ها، ...)؛ خالی یعنی هنوز ساخته نشده.
var profile: Dictionary = {}
## دسته‌ی ذخیره‌شده‌ی بازیکن (۱۲ شناسه).
var deck: Array[String] = Profile.STARTER.duplicate()
## سه جای دسته؛ [] = هنوز ساخته نشده. جای فعال همیشه همان deck است و موقع نوشتن یکی می‌شود.
var deck_slots: Array = [[], [], []]
var deck_slot: int = 0
## آموزش (خوان ۰) دیده یا رد شده است.
var tutorial_done: bool = false
## مأموریت‌های روزانه (Missions)؛ خالی = هنوز ساخته نشده.
var missions: Dictionary = {}
## فرمانده‌ی انتخاب‌شده و نامه‌ی هیرتاشک (باز بودنشان را Unlocks از story_khan می‌سنجد).
var commander: String = Unlocks.DEFAULT_COMMANDER
var letter: String = Unlocks.DEFAULT_LETTER
## توکن‌های خریدی که جایزه‌شان در همین ذخیره اعمال شده (آخرین چند تا)؛ دفتر خرید را از دوباره‌دادن در امان نگه می‌دارد.
var granted_tokens: Array[String] = []
## جایزه‌ی ورود روزانه: روز (وقت تهران) آخرین دریافت (-۱ = هیچ‌وقت) و شماره‌ی روز چرخه‌ی ۷ روزه (۰ تا ۷).
var login_day: int = -1
var login_streak: int = 0
## معمای روز: روز آخرین حل (-۱ = هیچ‌وقت) و شمار کل حل‌ها.
var puzzle_day: int = -1
var puzzles_solved: int = 0
## مهارت پنهان داستان (Elo؛ ۰ = هنوز تنظیم نشده)، رشته‌ی برد(+)/باخت(−) پیاپی و باخت‌های پیاپی هر باس (کلید = شماره‌ی خوان کل). به بازیکن نشان داده نمی‌شود.
var story_skill: int = 0
var story_streak: int = 0
var boss_losses: Dictionary = {}
## نسخه‌ی زنده‌ی پروفایل؛ ذخیره نمی‌شود و PlayerData آن را می‌سازد و پیش از نوشتن به profile برمی‌گرداند.
var player: Profile


## جای دیگری را فعال می‌کند؛ جای خالی با رونوشت دسته‌ی فعلی شروع می‌شود.
func select_deck(slot: int) -> void:
	if slot < 0 or slot >= DECK_SLOTS or slot == deck_slot:
		return
	deck_slots[deck_slot] = deck.duplicate()
	deck_slot = slot
	if not (deck_slots[slot] as Array).is_empty():
		deck.assign(deck_slots[slot])
	deck_slots[slot] = deck.duplicate()


## اولین جای خالی دسته؛ -1 اگر هر سه پر باشند.
func empty_slot() -> int:
	for i: int in DECK_SLOTS:
		if i != deck_slot and (deck_slots[i] as Array).is_empty():
			return i
	return -1


func _slots_dict() -> Array:
	var out: Array = deck_slots.duplicate(true)
	out[deck_slot] = deck.duplicate()
	return out


func to_dict() -> Dictionary:
	return {"version": VERSION, "story_khan": story_khan, "story_stage": story_stage, "story_gold": story_gold, "journey": journey.duplicate(true), "wins": wins, "losses": losses,
		"profile": profile.duplicate(true), "deck": deck.duplicate(),
		"deck_slots": _slots_dict(), "deck_slot": deck_slot,
		"tutorial_done": tutorial_done, "missions": missions.duplicate(true),
		"commander": commander, "letter": letter, "granted_tokens": granted_tokens.duplicate(),
		"login_day": login_day, "login_streak": login_streak,
		"puzzle_day": puzzle_day, "puzzles_solved": puzzles_solved,
		"story_skill": story_skill, "story_streak": story_streak, "boss_losses": boss_losses.duplicate()}


## Reads a dictionary leniently: wrong types fall back to defaults, values are clamped.
static func from_dict(d: Dictionary) -> SaveData:
	var s: SaveData = SaveData.new()
	s.story_khan = clampi(_int_or(d.get("story_khan"), 0), 0, MAX_KHAN)
	s.story_stage = clampi(_int_or(d.get("story_stage"), 0), 0, StoryData.MAX_STAGES - 1)
	s.story_gold = clampi(_int_or(d.get("story_gold"), 0), 0, MAX_KHAN)
	if d.get("journey") is Dictionary:
		s.journey = (d["journey"] as Dictionary).duplicate(true)
	s.wins = maxi(_int_or(d.get("wins"), 0), 0)
	s.losses = maxi(_int_or(d.get("losses"), 0), 0)
	if d.get("profile") is Dictionary:
		s.profile = (d["profile"] as Dictionary).duplicate(true)
	s.deck = _deck_or_default(d.get("deck"))
	s.deck_slot = clampi(_int_or(d.get("deck_slot"), 0), 0, DECK_SLOTS - 1)
	if d.get("deck_slots") is Array:
		for i: int in mini((d["deck_slots"] as Array).size(), DECK_SLOTS):
			s.deck_slots[i] = _deck_or_empty(d["deck_slots"][i])
	s.deck_slots[s.deck_slot] = s.deck.duplicate()
	s.tutorial_done = d.get("tutorial_done") is bool and d["tutorial_done"]
	if d.get("missions") is Dictionary:
		s.missions = (d["missions"] as Dictionary).duplicate(true)
	s.tutorial_done = s.tutorial_done or _has_played(s)
	if d.get("commander") is String and d["commander"] != "":
		s.commander = d["commander"]
	if d.get("letter") is String and d["letter"] != "":
		s.letter = d["letter"]
	if d.get("granted_tokens") is Array:
		for token: Variant in d["granted_tokens"]:
			if token is String:
				s.granted_tokens.append(token)
	s.login_day = maxi(_int_or(d.get("login_day"), -1), -1)
	s.login_streak = clampi(_int_or(d.get("login_streak"), 0), 0, DailyLogin.CYCLE)
	s.puzzle_day = maxi(_int_or(d.get("puzzle_day"), -1), -1)
	s.puzzles_solved = maxi(_int_or(d.get("puzzles_solved"), 0), 0)
	s.story_skill = maxi(_int_or(d.get("story_skill"), 0), 0)
	s.story_streak = clampi(_int_or(d.get("story_streak"), 0), -MAX_STREAK, MAX_STREAK)
	if d.get("boss_losses") is Dictionary:
		for key: Variant in (d["boss_losses"] as Dictionary):
			var n: int = _int_or((d["boss_losses"] as Dictionary)[key], 0)
			if n > 0 and str(key).is_valid_int():
				s.boss_losses[str(key)] = mini(n, MAX_BOSS_LOSSES)
	return s


func add_granted(token: String) -> void:
	granted_tokens.append(token)
	if granted_tokens.size() > MAX_GRANTED_TOKENS:
		granted_tokens = granted_tokens.slice(granted_tokens.size() - MAX_GRANTED_TOKENS)


## نسخه‌های ۰.۱.۴ و پیش از آن روی گوشی گاهی پایان آموزش را ذخیره نمی‌کردند؛ کسی که نبرد کرده آموزش را پشت سر گذاشته،
## وگرنه جایزه‌ی روزانه و معما برایش پنهان می‌ماند.
static func _has_played(s: SaveData) -> bool:
	var book: Variant = s.missions.get("book")
	return s.story_khan > 0 or s.wins + s.losses > 0 or (book is Dictionary and _int_or((book as Dictionary).get("battles"), 0) > 0)


## دسته‌ی نامعتبر (نه آرایه‌ی ۱۲ رشته‌ای) به دسته‌ی شروع برمی‌گردد.
static func _deck_or_default(value: Variant) -> Array[String]:
	var out: Array[String] = _deck_or_empty(value)
	return out if not out.is_empty() else Profile.STARTER.duplicate()


static func _deck_or_empty(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array and (value as Array).size() == DECK_SIZE:
		for id: Variant in value:
			if not id is String:
				return []
			out.append(id)
	return out


## JSON numbers parse as float, so accept an int or a whole-number float.
static func _int_or(value: Variant, fallback: int) -> int:
	return Lenient.int_or(value, fallback)
