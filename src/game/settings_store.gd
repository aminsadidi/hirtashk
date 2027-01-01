class_name SettingsStore
extends RefCounted
## تنظیمات بازیکن (بلندی صدا، لرزش و جلوه‌های سبک) که در یک فایل ConfigFile روی گوشی ذخیره می‌شود.

const DEFAULT_PATH: String = "user://settings.cfg"
const MAX_VOLUME: int = 100
const MODES: Array[String] = ["story", "offline", "online"]
const _SECTION: String = "audio"
const _GAME: String = "game"
## ترتیب‌های مجاز فهرست «مجموعه»: <کلید>_<asc|desc>.
const COLLECTION_SORTS: Array[String] = ["level_desc", "level_asc", "cost_asc", "cost_desc"]

## بلندی موسیقی، ۰ تا ۱۰۰.
var music_volume: int = 80
## بلندی صداهای بازی، ۰ تا ۱۰۰.
var sfx_volume: int = 80
## لرزش گوشی (فقط اندروید) هنگام نابودی، رجز و پایان مسابقه.
var vibration: bool = true
## جلوه‌های سبک برای گوشی‌های ضعیف: بدون برق ورق طلا، هاله، اخگر و لرزش صفحه.
var light_effects: bool = false
## «جلوه‌های سبک» یک بار پیشنهاد شده است (LightOffer).
var light_offered: bool = false
## مناسبتی که پوسترش یک بار خودش باز شده است.
var occasion_seen: String = ""
## روزی (وقت تهران) که آخرین بار ساختن حساب پیشنهاد شد (AccountOffer)؛ ۱- = هنوز نه.
var account_asked_day: int = -1
## بازیکن دانلود بقیه‌ی نقاشی‌ها (ArtDownload) را خواسته است؛ و روزی که آخرین بار پرسیده شد.
var art_wanted: bool = false
var art_asked_day: int = -1
## رو شدن کارت‌ها در نبرد آفلاین با سرعت دو برابر.
var fast_battle: bool = false
## جمله‌های آماده‌ی حریف در نبرد آنلاین نشان داده شود.
var emotes: bool = true
## گزارش ناشناس خطا به سرور (متن خطا و نسخه‌ی بازی، بدون داده‌ی شخصی). پیش‌فرض خاموش: فقط با رضایت بازیکن.
var error_reports: bool = false
## شمارش‌های بی‌نام روزانه (DayStats) فرستاده شود. هیچ داده‌ی شخصی در آن نیست؛ کلیدش در تنظیمات است.
var share_counts: bool = true
## دعوت به نظر دادن در مایکت یک بار نشان داده شده است.
var rate_asked: bool = false
## ErrorOffer یک بار پرسیده است.
var error_asked: bool = false
## حالت بازی انتخاب‌شده در منوی اصلی: "story" | "offline" | "online".
var play_mode: String = "story"
## آموزش بار اول یک‌بار به بازیکن پیشنهاد شده است (دیگر خودکار باز نمی‌شود).
var tutorial_offered: bool = false

## ترتیب کارت‌های صفحه‌ی مجموعه (یکی از COLLECTION_SORTS).
var collection_sort: String = "level_desc"
## کارت‌هایی که بازیکن در صفحه‌ی کارت‌ها دیده است (برای نقطه‌ی قرمز «کارت جدید»)؛ cards_seen_init=false یعنی هنوز مبنا ثبت نشده.
var cards_seen: Array[String] = []
var cards_seen_init: bool = false

## «جلوه‌های سبک» در حافظه، تا کارت‌ها و جلوه‌ها هر بار فایل تنظیمات را نخوانند (۱- = هنوز خوانده نشده).
static var _light_cache: int = -1


## تنظیمات را از فایل می‌خواند؛ اگر فایل نبود یا خراب بود، مقدارهای پیش‌فرض برمی‌گردد.
static func load_from(path: String = DEFAULT_PATH) -> SettingsStore:
	var store: SettingsStore = SettingsStore.new()
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) == OK:
		store.music_volume = _read_volume(file, "music_volume", store.music_volume)
		store.sfx_volume = _read_volume(file, "sfx_volume", store.sfx_volume)
		var vib: Variant = file.get_value(_GAME, "vibration", true)
		store.vibration = vib if typeof(vib) == TYPE_BOOL else true
		var light: Variant = file.get_value(_GAME, "light_effects", false)
		store.light_effects = light if typeof(light) == TYPE_BOOL else false
		var hinted: Variant = file.get_value(_GAME, "light_offered", false)
		store.light_offered = hinted if typeof(hinted) == TYPE_BOOL else false
		var seen_day: Variant = file.get_value(_GAME, "occasion_seen", "")
		store.occasion_seen = seen_day if typeof(seen_day) == TYPE_STRING else ""
		store.account_asked_day = Lenient.int_or(file.get_value(_GAME, "account_asked_day", -1), -1)
		var pictures: Variant = file.get_value(_GAME, "art_wanted", false)
		store.art_wanted = pictures if typeof(pictures) == TYPE_BOOL else false
		store.art_asked_day = Lenient.int_or(file.get_value(_GAME, "art_asked_day", -1), -1)
		var quick: Variant = file.get_value(_GAME, "fast_battle", false)
		store.fast_battle = quick if typeof(quick) == TYPE_BOOL else false
		var talk: Variant = file.get_value(_GAME, "emotes", true)
		store.emotes = talk if typeof(talk) == TYPE_BOOL else true
		var rep: Variant = file.get_value(_GAME, "error_reports", false)
		store.error_reports = rep if typeof(rep) == TYPE_BOOL else false
		var counts: Variant = file.get_value(_GAME, "share_counts", true)
		store.share_counts = counts if typeof(counts) == TYPE_BOOL else true
		var rated: Variant = file.get_value(_GAME, "rate_asked", false)
		store.rate_asked = rated if typeof(rated) == TYPE_BOOL else false
		var asked: Variant = file.get_value(_GAME, "error_asked", false)
		store.error_asked = asked if typeof(asked) == TYPE_BOOL else false
		var mode: Variant = file.get_value(_GAME, "play_mode", "story")
		store.play_mode = mode if typeof(mode) == TYPE_STRING and mode in MODES else "story"
		var offered: Variant = file.get_value(_GAME, "tutorial_offered", false)
		store.tutorial_offered = offered if typeof(offered) == TYPE_BOOL else false
		var seen: Variant = file.get_value(_GAME, "cards_seen") if file.has_section_key(_GAME, "cards_seen") else null
		store.cards_seen_init = seen is Array
		if seen is Array:
			for id: Variant in seen:
				if id is String:
					store.cards_seen.append(id)
		var sort_key: Variant = file.get_value(_GAME, "collection_sort", "level_desc")
		store.collection_sort = sort_key if typeof(sort_key) == TYPE_STRING and COLLECTION_SORTS.has(sort_key) else "level_desc"
	return store


## جلوه‌های سبک روشن است؟ یک بار از فایل خوانده و تا ذخیره‌ی بعدی نگه داشته می‌شود.
static func light() -> bool:
	if _light_cache < 0:
		_light_cache = 1 if load_from().light_effects else 0
	return _light_cache == 1


func save_to(path: String = DEFAULT_PATH) -> Error:
	if path == DEFAULT_PATH:
		_light_cache = 1 if light_effects else 0
	var file: ConfigFile = ConfigFile.new()
	file.set_value(_SECTION, "music_volume", music_volume)
	file.set_value(_SECTION, "sfx_volume", sfx_volume)
	file.set_value(_GAME, "vibration", vibration)
	file.set_value(_GAME, "light_effects", light_effects)
	file.set_value(_GAME, "light_offered", light_offered)
	file.set_value(_GAME, "occasion_seen", occasion_seen)
	file.set_value(_GAME, "account_asked_day", account_asked_day)
	file.set_value(_GAME, "art_wanted", art_wanted)
	file.set_value(_GAME, "art_asked_day", art_asked_day)
	file.set_value(_GAME, "fast_battle", fast_battle)
	file.set_value(_GAME, "emotes", emotes)
	file.set_value(_GAME, "error_reports", error_reports)
	file.set_value(_GAME, "error_asked", error_asked)
	file.set_value(_GAME, "share_counts", share_counts)
	file.set_value(_GAME, "rate_asked", rate_asked)
	file.set_value(_GAME, "play_mode", play_mode)
	file.set_value(_GAME, "tutorial_offered", tutorial_offered)
	file.set_value(_GAME, "collection_sort", collection_sort)
	if cards_seen_init:
		file.set_value(_GAME, "cards_seen", cards_seen)
	return file.save(path)


## بلندی صدا را روی باس‌های Music و SFX اعمال می‌کند.
func apply() -> void:
	_apply_bus("Music", music_volume)
	_apply_bus("SFX", sfx_volume)


static func _read_volume(file: ConfigFile, key: String, fallback: int) -> int:
	var value: Variant = file.get_value(_SECTION, key, fallback)
	if typeof(value) != TYPE_INT:
		return fallback
	return clampi(value, 0, MAX_VOLUME)


static func _apply_bus(bus_name: String, volume: int) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume == 0)
	if volume > 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(float(volume) / MAX_VOLUME))
