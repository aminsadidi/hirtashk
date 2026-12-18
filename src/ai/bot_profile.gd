class_name BotProfile
extends RefCounted
## پارامترهای صحیح یک بات خبره: سطح (۱ تا ۱۰) + شخصیت. همه‌چیز عدد صحیح است (permille به‌جای اعشار)
## تا پورت TypeScript بیت‌به‌بیت همان انتخاب را بکند. داده در data/bots/*.json است.

const MAX_LEVEL: int = 10
const MIN_BUDGET: int = 300
const LEVEL_INT_KEYS: Array[String] = ["samples", "beam", "sim_budget", "temperature_permille", "blunder_permille", "blunder_gap",
	"deck_tier", "rajaz_confidence_permille", "bluff_permille"]
const PERSONALITY_INT_KEYS: Array[String] = ["w_lead", "w_margin", "w_total", "w_hold", "w_concentrate", "w_spread",
	"w_unknown", "bluff_mult_permille"]

var level: int = 1
## تعداد دنیاهای فرضی (دست حریف).
var samples: int = 1
## پهنای beam در ساخت لیست حرکت.
var beam: int = 1
## سقف سخت فراخوانی resolve_turn در هر تصمیم (شامل پاسخ حریصانه‌ی حریف در دنیاها).
var sim_budget: int = MIN_BUDGET
## «دما»: هر temperature_permille/4 فاصله‌ی امتیاز، وزن گزینه نصف می‌شود؛ ۰ = همیشه بهترین.
var temperature_permille: int = 0
## احتمال (از ۱۰۰۰) انتخاب یک گزینه‌ی نزدیک‌به‌بهترین (اشتباه انسانی).
var blunder_permille: int = 0
## بیشترین فاصله‌ی ارزیابی (۱۰۰۰ = یک امتیاز قدرت) بین بهترین و گزینه‌ای که اشتباه انسانی می‌تواند برگزیند.
var blunder_gap: int = 2500
var deck_tier: int = 1
var rajaz_confidence_permille: int = 900
## احتمال (از ۱۰۰۰) رجز بلوف وقتی کمی عقب است؛ بعد از ضرب در bluff_mult شخصیت.
var bluff_permille: int = 0
var elo: int = 0
var personality: String = "balanced"
## وزن‌های شخصیت روی جمله‌های ارزیابی (واحد: ۱۰۰۰ = یک امتیاز قدرت).
var w_lead: int = 4000
var w_margin: int = 800
var w_total: int = 250
var w_hold: int = 200
var w_concentrate: int = 0
var w_spread: int = 0
var w_unknown: int = 850


## خطاهای اعتبارسنجی یک ورودی سطح؛ خالی = سالم.
static func validate_level(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not _is_int(d.get("level")) or int(d["level"]) < 1 or int(d["level"]) > MAX_LEVEL:
		errors.append("level باید ۱ تا %d باشد" % MAX_LEVEL)
	for k: String in LEVEL_INT_KEYS:
		if not _is_int(d.get(k)):
			errors.append("%s باید عدد صحیح باشد" % k)
	if not errors.is_empty():
		return errors
	if int(d["samples"]) < 1 or int(d["beam"]) < 1:
		errors.append("samples و beam حداقل ۱")
	if int(d["sim_budget"]) < MIN_BUDGET:
		errors.append("sim_budget حداقل %d" % MIN_BUDGET)
	for k: String in ["temperature_permille", "blunder_permille", "blunder_gap", "rajaz_confidence_permille", "bluff_permille"]:
		if int(d[k]) < 0 or (k != "temperature_permille" and k != "blunder_gap" and int(d[k]) > 1000):
			errors.append("%s خارج از بازه" % k)
	if int(d["deck_tier"]) < 1 or int(d["deck_tier"]) > 5:
		errors.append("deck_tier باید ۱ تا ۵ باشد")
	return errors


static func validate_personality(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not d.get("id") is String or String(d["id"]).is_empty():
		errors.append("id شخصیت لازم است")
	for k: String in PERSONALITY_INT_KEYS:
		if not _is_int(d.get(k)) or int(d[k]) < 0:
			errors.append("%s باید عدد صحیح نامنفی باشد" % k)
	return errors


## ساخت پروفایل از ورودی سطح و ورودی شخصیت؛ null اگر نامعتبر باشند.
static func from_dict(level_d: Dictionary, personality_d: Dictionary) -> BotProfile:
	if not validate_level(level_d).is_empty() or not validate_personality(personality_d).is_empty():
		return null
	var p: BotProfile = BotProfile.new()
	p.level = int(level_d["level"])
	p.samples = int(level_d["samples"])
	p.beam = int(level_d["beam"])
	p.sim_budget = int(level_d["sim_budget"])
	p.temperature_permille = int(level_d["temperature_permille"])
	p.blunder_permille = int(level_d["blunder_permille"])
	p.blunder_gap = int(level_d["blunder_gap"])
	p.deck_tier = int(level_d["deck_tier"])
	p.rajaz_confidence_permille = int(level_d["rajaz_confidence_permille"])
	p.elo = int(level_d.get("elo", 0))
	p.personality = String(personality_d["id"])
	@warning_ignore("integer_division")
	p.bluff_permille = mini(1000, int(level_d["bluff_permille"]) * int(personality_d["bluff_mult_permille"]) / 1000)
	p.w_lead = int(personality_d["w_lead"])
	p.w_margin = int(personality_d["w_margin"])
	p.w_total = int(personality_d["w_total"])
	p.w_hold = int(personality_d["w_hold"])
	p.w_concentrate = int(personality_d["w_concentrate"])
	p.w_spread = int(personality_d["w_spread"])
	p.w_unknown = int(personality_d["w_unknown"])
	return p


static func _is_int(v: Variant) -> bool:
	return (v is int) or (v is float and v == floorf(v))
