class_name Launch
extends Node
## نخستین صحنه: پرده‌ی آغاز را می‌آورد، خانه و نقاشی‌های کارت را در پس‌زمینه می‌خواند و بعد خانه را زیر پرده باز می‌کند.
## خود پرده (LaunchScreen) روی ریشه می‌ماند تا خانه کامل ساخته شود.

const HOME: String = "res://scenes/menu/main_menu.tscn"
## کوتاه‌ترین زمان دیده شدن پرده؛ گوشی‌های تند هم تصویر را می‌بینند.
const MIN_SECONDS: float = 1.9
## خانه این سهم از نوار را دارد و باقی از آنِ نقاشی‌هاست.
const HOME_SHARE: float = 0.6

var save_path: String = StoryRun.save_path
var screen: LaunchScreen
var _warmup: ArtWarmup
var _pictures: int = 0
var _painted: int = 0
var _time: float = 0.0
var _left: bool = false


func _ready() -> void:
	screen = LaunchScreen.new()
	Sfx.join_later(get_tree(), screen)
	ResourceLoader.load_threaded_request(HOME)
	var player: Profile = SaveStore.load_from(save_path).player
	var paths: Array[String] = ArtWarmup.paths_for(player.collection) if player != null else ([] as Array[String]) # شروع اول هنوز کارتی ندارد
	_pictures = paths.size()
	_warmup = ArtWarmup.new()
	_warmup.loaded.connect(func(_path: String, _art: Texture2D) -> void: _painted += 1)
	screen.add_child(_warmup) # با پرده می‌ماند تا خانه نقاشی‌ها را از حافظه بردارد
	_warmup.start(paths, true)


func _process(delta: float) -> void:
	_time += delta
	var part: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(HOME, part)
	var home: float = 1.0 if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS else float(part[0])
	screen.goal = minf(share(home, _painted, _pictures), 0.15 + 0.85 * _time / MIN_SECONDS)
	if home >= 1.0 and _time >= MIN_SECONDS and not _left:
		_leave() # نقاشی‌های مانده پشت سر خوانده می‌شوند؛ بازیکن منتظرشان نمی‌ماند


static func share(home: float, painted: int, pictures: int) -> float:
	return home * HOME_SHARE + (1.0 - HOME_SHARE) * (float(painted) / pictures if pictures > 0 else 1.0)


func _leave() -> void:
	_left = true
	set_process(false)
	screen.goal = 1.0
	var home: PackedScene = ResourceLoader.load_threaded_get(HOME) as PackedScene
	screen.reveal()
	if home == null or get_tree().change_scene_to_packed(home) != OK:
		get_tree().change_scene_to_file(HOME)
