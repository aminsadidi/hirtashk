class_name BattleWarmup
extends ArtWarmup
## نقاشی کارت‌ها و سنگرها و صداهای نبرد پیش از لازم شدن در رشته‌های پس‌زمینه خوانده می‌شوند. خواندنشان درست هنگام رو شدن کارت
## هر بار یک فریم ۷۰ تا ۲۰۰ میلی‌ثانیه‌ای می‌ساخت: همان لگ ریز وسط نبرد.

## بیشترین معطلی پیش از نمایش رویدادها؛ دیرتر از این، نقاشی همان‌جا خوانده می‌شود.
const WAIT_MS: int = 700

static var _sounds: Array[String] = []

var _asked: Dictionary = {}


## هرچه از این نبرد می‌دانیم: اول روی زمین، بعد دست و دسته‌ی دو طرف و سنگرهای پنهان. آنلاین فقط آنچه سرور نشان داده است.
func want_match(state: MatchState, levels: Dictionary) -> void:
	var out: Array[String] = on_table(state, levels)
	for loc: LocationState in state.locations:
		out.append_array(_location(loc.def_id))
	for p: PlayerState in state.players:
		for ci: CardInstance in p.hand + p.deck:
			out.append_array(_card(ci, levels))
	want(out)


## نقاشی‌های کارت‌های روی زمین و سنگرهای رو‌شده.
static func on_table(state: MatchState, levels: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for loc: LocationState in state.locations:
		if loc.revealed:
			out.append_array(_location(loc.def_id))
		for side: Array in loc.cards:
			for ci: CardInstance in side:
				out.append_array(_card(ci, levels))
	return out


func want_sounds() -> void:
	if _sounds.is_empty():
		for f: String in ResourceLoader.list_directory(Sfx.DIR):
			if f.ends_with(".ogg"):
				_sounds.append(Sfx.DIR + f)
	want(_sounds)


## فقط تازه‌ها به صف می‌روند.
func want(paths: Array[String]) -> void:
	var fresh: Array[String] = []
	for path: String in paths:
		if not _asked.has(path):
			_asked[path] = true
			if ResourceLoader.exists(path): # نقاشیِ بسته‌ی دانلودی فایل بازی نیست و از پیش در حافظه است
				fresh.append(path)
	if not fresh.is_empty():
		start(fresh + _waiting) # تازه‌ها جلوتر از صداهای مانده


## تا رسیدن نقاشی‌هایی که همین حالا رو می‌شوند صبر می‌کند (بازی در این مدت روان است)؛ معمولاً از پیش آماده‌اند و همان لحظه برمی‌گردد.
func ready_for(state: MatchState, levels: Dictionary) -> void:
	want_match(state, levels)
	var now: Array[String] = on_table(state, levels)
	for i: int in range(now.size() - 1, -1, -1): # آنچه هنوز در صف است به سر صف
		if _waiting.has(now[i]):
			_waiting.erase(now[i])
			_waiting.push_front(now[i])
	var until: int = Time.get_ticks_msec() + WAIT_MS
	while _missing(now) and Time.get_ticks_msec() < until and is_inside_tree():
		await get_tree().process_frame


func _missing(paths: Array[String]) -> bool:
	return paths.any(func(path: String) -> bool: return _loading.has(path) or _waiting.has(path))


static func _location(id: String) -> Array[String]:
	var out: Array[String] = []
	if not id.is_empty():
		for layer: String in ["", "_near"]:
			for ext: String in CardLook.ART_EXTENSIONS:
				out.append(LocationLook.ART_DIR + id + layer + ext)
	return out


static func _card(ci: CardInstance, levels: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if ci.def_id.is_empty():
		return out
	var tier: int = CardLook.art_tier(int(levels.get(ci.def_id, 1)) if ci.owner == 0 else 1)
	for layer: String in ["bg", "fg"]:
		var path: String = CardLook.tier_art_path(ci.def_id, tier, layer)
		if path != "":
			out.append(path)
	return out
