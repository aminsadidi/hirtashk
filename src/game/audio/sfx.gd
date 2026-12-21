class_name Sfx
extends RefCounted
## پخش افکت‌های کوتاه؛ شناسه‌ها و رویداد هرکدام در assets/audio/sfx/README.md آمده است.
## فایل res://assets/audio/sfx/<id>.ogg اگر نباشد، بی‌صدا و بدون خطا رد می‌شود.

const DIR: String = "res://assets/audio/sfx/"
const BUS: StringName = &"SFX"

## کمترین فاصله‌ی دوبار پخش یک شناسه (میلی‌ثانیه)، تا رگبار رویدادها (مثلاً چند کارت با هم) به غرش تبدیل نشود.
const MIN_GAP_MS: int = 40
const GAP_OVERRIDE_MS: Dictionary = {"power_up": 140, "power_down": 140, "timer_tick": 300, "button": 60}
## این صداها هر بار کمی زیر و بم متفاوت می‌شوند تا تکراری نشوند.
const VARIED: Array[String] = ["card_place", "card_move", "card_return", "card_hide", "button", "tab", "coins", "timer_tick"]
const PITCH_SPREAD: float = 0.05

static var _volume_applied: bool = false
static var _last_ms: Dictionary = {}


## مسیر فایل افکت id یا "" اگر وجود ندارد.
static func path_for(id: String) -> String:
	var path: String = DIR + id + ".ogg"
	return path if ResourceLoader.exists(path) else ""


static func play(id: String) -> void:
	var path: String = path_for(id)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if path == "" or tree == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -100000)) < int(GAP_OVERRIDE_MS.get(id, MIN_GAP_MS)):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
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
	tree.root.add_child(player)
	player.play()
