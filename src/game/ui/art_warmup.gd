class_name ArtWarmup
extends Node
## نقاشی کارت‌ها را در رشته‌های پس‌زمینه می‌خواند تا صفحه‌ی کارت‌ها و دفتر یاد بی‌مکث باز شوند.
## تا وقتی این گره زنده است نقاشی‌ها در حافظه می‌مانند.

## چند نقاشی هم‌زمان؛ کم، تا انیمیشن منو و صدا نلرزد.
const AT_ONCE: int = 3

signal loaded(path: String, art: Texture2D)
signal finished

var _waiting: Array[String] = []
var _loading: Array[String] = []
var _kept: Array[Resource] = []
## نقاشی کوچک (SmallArt): مسیر ← [شماره‌ی کار، تصویر]
var _small: bool = false
var _reading: Dictionary = {}


static func _collect_later(tree: SceneTree, paths: Array[String]) -> void:
	for path: String in paths:
		await tree.process_frame
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		ResourceLoader.load_threaded_get(path)


## مسیر نقاشی‌هایی که صفحه‌ی کارت‌ها با این سطح‌ها نشان می‌دهد.
static func paths_for(col: Collection) -> Array[String]:
	var out: Array[String] = []
	for id: String in PlayerData.content().cards:
		var tier: int = CardLook.art_tier(maxi(col.level_of(id), 1))
		for layer: String in ["bg", "fg"]:
			var path: String = CardLook.tier_art_path(id, tier, layer)
			if path != "":
				out.append(path)
	return out


## small: اندازه‌ی کوچک برای شبکه‌ی کارت‌ها؛ فایلی که اندازه‌ی کوچک ندارد کامل خوانده می‌شود.
func start(paths: Array[String], small: bool = false) -> void:
	_waiting = paths.duplicate()
	_small = small and SmallArt.wanted()
	set_process(true)


func _process(_delta: float) -> void:
	for i: int in range(_loading.size() - 1, -1, -1):
		var path: String = _loading[i]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var art: Resource = ResourceLoader.load_threaded_get(path)
		if art != null:
			_kept.append(art)
			loaded.emit(path, art as Texture2D)
		_loading.remove_at(i)
	_take_small()
	while _loading.size() + _reading.size() < AT_ONCE and not _waiting.is_empty():
		var next: String = _waiting.pop_front()
		if _small and not ContentFiles.has_own(next):
			_read_small(next)
			continue
		if ResourceLoader.load_threaded_request(next) == OK:
			_loading.append(next)
	if _loading.is_empty() and _waiting.is_empty() and _reading.is_empty():
		set_process(false)
		finished.emit()


func _read_small(path: String) -> void:
	var box: Array = [-1, null]
	box[0] = WorkerThreadPool.add_task(func() -> void: box[1] = SmallArt.read(path))
	_reading[path] = box


func _take_small() -> void:
	for path: String in _reading.keys():
		var box: Array = _reading[path]
		if not WorkerThreadPool.is_task_completed(box[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(box[0])
		_reading.erase(path)
		var art: Texture2D = SmallArt.keep(path, box[1] as Image)
		if art != null:
			_kept.append(art)
			loaded.emit(path, art)
		elif ResourceLoader.load_threaded_request(path) == OK:
			_loading.append(path)


## صفحه وسط خواندن بسته شد: خواندن‌های نیمه‌کاره (حداکثر AT_ONCE) بعداً تحویل گرفته می‌شوند تا در موتور نمانند.
## همین‌جا نه: load_threaded_get صبر می‌کند و صف پیام موتور را وسط عوض شدن صحنه خالی می‌کند.
func _exit_tree() -> void:
	if not _loading.is_empty():
		_collect_later(get_tree(), _loading.duplicate())
	for box: Array in _reading.values(): # حداکثر AT_ONCE تصویر کوچک؛ چند میلی‌ثانیه
		WorkerThreadPool.wait_for_task_completion(box[0])
	_reading.clear()
	_loading.clear()
	_waiting.clear()
	set_process(false)
