class_name StoryDifficulty
extends RefCounted
## سختی تطبیقی داستان (نامرئی برای بازیکن): از «مهارت پنهان» (Elo) و رشته‌ی برد/باخت، سطح ExpertBot هر نبرد را می‌گزیند.
## نبرد عادی سریع تطبیق می‌شود و در بازه‌ی [پایه-۳، پایه+۳] می‌ماند؛ باس کند: فقط با باخت‌های پیاپیِ همان باس پایین می‌آید.
## همه‌ی اعداد در data/bots/story_difficulty.json است؛ کلاس خالص و قطعی است (بدون زمان و تصادف).

const CONFIG_PATH: String = "res://data/bots/story_difficulty.json"
const INT_KEYS: Array[String] = ["start_level", "skill_min", "skill_max", "k_normal", "k_boss", "streak_cap", "streak_step",
	"normal_band", "boss_losses_per_step", "boss_max_drop", "boss_max_raise", "boss_raise_margin"]

var start_level: int = 3
var skill_min: int = 1000
var skill_max: int = 1400
var k_normal: int = 48
var k_boss: int = 16
var streak_cap: int = 4
var streak_step: int = 14
var normal_band: int = 3
var boss_losses_per_step: int = 2
var boss_max_drop: int = 2
var boss_max_raise: int = 1
var boss_raise_margin: int = 40
## Elo هر سطح (اندیس ۰ = سطح ۱) از data/bots/levels.json.
var ladder: Array[int] = []


## از data/bots/story_difficulty.json و levels.json؛ null اگر نامعتبر باشند.
static func load_default() -> StoryDifficulty:
	var cfg: Variant = JSON.parse_string(ContentFiles.read(CONFIG_PATH))
	var lv: Variant = JSON.parse_string(ContentFiles.read(BotCatalog.LEVELS_PATH))
	if not cfg is Dictionary or not lv is Dictionary:
		return null
	var levels: Array[Dictionary] = []
	for e: Variant in (lv as Dictionary).get("levels", []):
		if e is Dictionary:
			levels.append(e)
	return from_dict(cfg, levels)


## از دیکشنری تنظیمات و فهرست سطح‌ها (هر کدام با level و elo)؛ null اگر نامعتبر.
static func from_dict(d: Dictionary, levels: Array[Dictionary]) -> StoryDifficulty:
	if not validate(d, levels).is_empty():
		return null
	var s: StoryDifficulty = StoryDifficulty.new()
	s.start_level = int(d["start_level"])
	s.skill_min = int(d["skill_min"])
	s.skill_max = int(d["skill_max"])
	s.k_normal = int(d["k_normal"])
	s.k_boss = int(d["k_boss"])
	s.streak_cap = int(d["streak_cap"])
	s.streak_step = int(d["streak_step"])
	s.normal_band = int(d["normal_band"])
	s.boss_losses_per_step = int(d["boss_losses_per_step"])
	s.boss_max_drop = int(d["boss_max_drop"])
	s.boss_max_raise = int(d["boss_max_raise"])
	s.boss_raise_margin = int(d["boss_raise_margin"])
	s.ladder.resize(BotProfile.MAX_LEVEL)
	for lv: Dictionary in levels:
		s.ladder[int(lv["level"]) - 1] = int(lv["elo"])
	return s


static func validate(d: Dictionary, levels: Array[Dictionary]) -> Array[String]:
	var errors: Array[String] = []
	for k: String in INT_KEYS:
		if not (d.get(k) is int or (d.get(k) is float and float(d[k]) == floorf(d[k]))) or int(d[k]) < 0:
			errors.append("%s باید عدد صحیح نامنفی باشد" % k)
	if not errors.is_empty():
		return errors
	if int(d["start_level"]) < 1 or int(d["start_level"]) > BotProfile.MAX_LEVEL:
		errors.append("start_level خارج از بازه")
	if int(d["skill_min"]) >= int(d["skill_max"]):
		errors.append("skill_min باید کمتر از skill_max باشد")
	if int(d["boss_losses_per_step"]) < 1:
		errors.append("boss_losses_per_step حداقل ۱")
	var seen: Dictionary = {}
	for lv: Dictionary in levels:
		seen[int(lv.get("level", 0))] = int(lv.get("elo", 0)) > 0
	for n: int in range(1, BotProfile.MAX_LEVEL + 1):
		if not seen.get(n, false):
			errors.append("elo سطح %d تعریف نشده" % n)
	return errors


## Elo سطح (۱ تا ۱۰).
func elo_of(level: int) -> int:
	return ladder[clampi(level, 1, BotProfile.MAX_LEVEL) - 1]


## مهارت مؤثر: ۰ در ذخیره یعنی هنوز تنظیم نشده → Elo سطح شروع.
func effective_skill(stored: int) -> int:
	return clampi(stored if stored > 0 else elo_of(start_level), skill_min, skill_max)


## سطح نبرد عادی: نزدیک‌ترین سطح به (مهارت + اثر رشته)، محدود به [پایه-band، پایه+band] و ۱ تا ۱۰.
func normal_level(base: int, skill: int, streak: int) -> int:
	var target: int = effective_skill(skill) + clampi(streak, -streak_cap, streak_cap) * streak_step
	var best: int = 1
	for lv: int in range(2, BotProfile.MAX_LEVEL + 1):
		if absi(elo_of(lv) - target) < absi(elo_of(best) - target):
			best = lv
	return clampi(best, maxi(1, base - normal_band), mini(BotProfile.MAX_LEVEL, base + normal_band))


## سطح باس: پایه؛ هر boss_losses_per_step باخت پیاپی ۱ پله پایین (حداکثر boss_max_drop)، مهارت بالا (و بدون باخت) حداکثر boss_max_raise بالا.
func boss_level(base: int, skill: int, boss_losses: int) -> int:
	@warning_ignore("integer_division")
	var delta: int = -mini(boss_max_drop, boss_losses / boss_losses_per_step)
	if boss_losses == 0 and effective_skill(skill) >= elo_of(base) + boss_raise_margin:
		delta = boss_max_raise
	return clampi(base + delta, 1, BotProfile.MAX_LEVEL)


func level_for(base: int, is_boss: bool, skill: int, streak: int, boss_losses: int) -> int:
	return boss_level(base, skill, boss_losses) if is_boss else normal_level(base, skill, streak)


## برتری فر حریف (چند نوبت آخر): هر باخت پیاپی یک نوبت از آن کم می‌کند تا کسی گیر نکند.
func edge_for(base: int, is_boss: bool, streak: int, boss_losses: int) -> int:
	return maxi(0, base - (boss_losses if is_boss else maxi(0, -streak)))


## مهارت تازه پس از نبرد با سطحی که واقعاً بازی شد (Elo با K بزرگ برای عادی، کوچک برای باس).
func updated_skill(skill: int, played_level: int, won: bool, is_boss: bool) -> int:
	var cur: int = effective_skill(skill)
	var expected: float = 1.0 / (1.0 + pow(10.0, float(elo_of(played_level) - cur) / 400.0))
	var k: int = k_boss if is_boss else k_normal
	var delta: int = roundi(float(k) * ((1.0 if won else 0.0) - expected))
	return clampi(cur + delta, skill_min, skill_max)


## رشته‌ی تازه: برد پشت برد مثبت، باخت پشت باخت منفی (با سقف).
func updated_streak(streak: int, won: bool) -> int:
	var s: int = (maxi(streak, 0) + 1) if won else (mini(streak, 0) - 1)
	return clampi(s, -streak_cap, streak_cap)
