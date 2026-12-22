class_name Sfx
extends RefCounted
## پخش افکت‌های کوتاه؛ شناسه‌ها و رویداد هرکدام در assets/audio/sfx/README.md آمده است.
## فایل res://assets/audio/sfx/<id>.ogg اگر نباشد، بی‌صدا و بدون خطا رد می‌شود. <id>_2.ogg و <id>_3.ogg حالت‌های دیگر همان صدا هستند.

const DIR: String = "res://assets/audio/sfx/"
const BUS: StringName = &"SFX"

## کمترین فاصله‌ی دوبار پخش یک شناسه (میلی‌ثانیه)، تا رگبار رویدادها (مثلاً چند کارت با هم) به غرش تبدیل نشود.
const MIN_GAP_MS: int = 40
const GAP_OVERRIDE_MS: Dictionary = {"power_up": 140, "power_down": 140, "timer_tick": 300, "button": 60, "card_slam": 90}
## این صداها هر بار کمی زیر و بم متفاوت می‌شوند تا تکراری نشوند (صداهای نت‌دار نه، چون فالش می‌شوند).
const VARIED: Array[String] = ["card_place", "card_move", "card_return", "card_hide", "card_slam", "destroy", "button", "tab", "coins", "timer_tick"]
const PITCH_SPREAD: float = 0.05
## صداهای بزرگی که موسیقی زیرشان آرام می‌شود -> چند ثانیه. ورود افسانه‌ای‌ها (hero_*) هم همین‌طور است.
const DUCKING: Dictionary = {"rajaz": 1.4, "farman": 1.3, "match_found": 1.4, "chest_open": 1.0, "tier_up": 1.6, "climax": 1.2}
const HERO_DUCK: float = 1.5
const HERO_PREFIX: String = "hero_"
## آهنگ‌های پایان مسابقه که با عوض شدن صحنه محو می‌شوند.
const STINGS: Array[String] = ["win", "lose"]
const STING_FADE: float = 0.8
const MAX_VARIANTS: int = 3
const SILENT_DB: float = -60.0
## صدای عمومی فشردن دکمه؛ اگر همان دکمه صدای خودش را داشته باشد این یکی قطع می‌شود تا دو صدا روی هم نیفتد.
const TAP_ID: String = "button"
const TAP_CUT_MS: int = 350

static var _volume_applied: bool = false
static var _last_ms: Dictionary = {}
static var _last_variant: Dictionary = {}
static var _tap: WeakRef = null
static var _stings: Array[WeakRef] = []


## مسیر فایل افکت id یا "" اگر وجود ندارد.
static func path_for(id: String) -> String:
	var path: String = DIR + id + ".ogg"
	return path if ResourceLoader.exists(path) else ""


## شمار حالت‌های یک صدا (۰ = فایلی نیست).
static func variants(id: String) -> int:
	var count: int = 1 if path_for(id) != "" else 0
	while count > 0 and count < MAX_VARIANTS and path_for("%s_%d" % [id, count + 1]) != "":
		count += 1
	return count


## صدای ورود مخصوص کارت افسانه‌ای یا "" اگر ندارد.
static func hero_id(card_id: String) -> String:
	return HERO_PREFIX + card_id if path_for(HERO_PREFIX + card_id) != "" else ""


## step: پله‌ی صداهای زنجیره‌ای (۰، ۱، ۲ و بیشتر همان آخری)، تا پشت سر هم زیرتر شوند؛ -۱ = حالت تصادفیِ غیرتکراری.
static func play(id: String, step: int = -1) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var count: int = variants(id)
	if count == 0 or tree == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -100000)) < int(GAP_OVERRIDE_MS.get(id, MIN_GAP_MS)):
		return
	var variant: int = _pick_variant(id, count, step)
	var stream: AudioStream = load(path_for(id if variant == 0 else "%s_%d" % [id, variant + 1])) as AudioStream
	if stream == null:
		return
	if id != TAP_ID and now - int(_last_ms.get(TAP_ID, -100000)) < TAP_CUT_MS:
		_cut_tap()
	_last_ms[id] = now
	if not _volume_applied: # بلندی ذخیره‌شده، اگر منوی اصلی هنوز اعمالش نکرده
		SettingsStore.load_from().apply()
		_volume_applied = true
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
	if id in VARIED:
		player.pitch_scale = 1.0 + randf_range(-PITCH_SPREAD, PITCH_SPREAD)
	player.finished.connect(player.queue_free)
	# به آخر فریم: دکمه‌ی بازگشت گوشی وقتی می‌رسد که ریشه فرزند تازه نمی‌پذیرد و صدا گم می‌شد
	player.autoplay = true
	join_later(tree, player)
	if id == TAP_ID:
		_tap = weakref(player)
	if id in STINGS:
		_stings.append(weakref(player))
	var duck: float = HERO_DUCK if id.begins_with(HERO_PREFIX) else float(DUCKING.get(id, 0.0))
	var music: Music = Music.instance()
	if duck > 0.0 and music != null:
		music.duck(duck)


## گره را آخر فریم به ریشه اضافه می‌کند، فقط اگر تا آن لحظه پاک نشده باشد.
## add_child.call_deferred(node) خودش این را نمی‌سنجد: گره‌ی پاک‌شده را به درخت می‌چسباند، حافظه خراب می‌شود و بازی می‌افتد.
static func join_later(tree: SceneTree, node: Node) -> void:
	_join.call_deferred(tree, weakref(node))


static func _join(tree: SceneTree, ref: WeakRef) -> void:
	var node: Node = ref.get_ref() as Node
	if node != null and not node.is_queued_for_deletion():
		tree.root.add_child(node)


## آهنگ برد یا باخت اگر هنوز می‌زند آرام محو می‌شود (بازیکن صفحه را عوض کرد).
static func fade_stings() -> void:
	for ref: WeakRef in _stings:
		var player: AudioStreamPlayer = ref.get_ref() as AudioStreamPlayer
		if player != null and player.is_inside_tree():
			var tween: Tween = player.create_tween()
			tween.tween_property(player, "volume_db", SILENT_DB, STING_FADE).set_ease(Tween.EASE_IN)
			tween.tween_callback(player.queue_free)
	_stings.clear()


static func _pick_variant(id: String, count: int, step: int) -> int:
	if step >= 0:
		return mini(step, count - 1)
	var pick: int = randi() % count
	if count > 1 and pick == int(_last_variant.get(id, -1)):
		pick = (pick + 1) % count
	_last_variant[id] = pick
	return pick


static func _cut_tap() -> void:
	var player: AudioStreamPlayer = _tap.get_ref() as AudioStreamPlayer if _tap != null else null
	if player != null:
		player.queue_free()
	_tap = null
