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


func start(paths: Array[String]) -> void:
	_waiting = paths.duplicate()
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
	while _loading.size() < AT_ONCE and not _waiting.is_empty():
		var next: String = _waiting.pop_front()
		if ResourceLoader.load_threaded_request(next) == OK:
			_loading.append(next)
	if _loading.is_empty() and _waiting.is_empty():
		set_process(false)
		finished.emit()


## صفحه وسط خواندن بسته شد: خواندن‌های نیمه‌کاره (حداکثر AT_ONCE) بعداً تحویل گرفته می‌شوند تا در موتور نمانند.
## همین‌جا نه: load_threaded_get صبر می‌کند و صف پیام موتور را وسط عوض شدن صحنه خالی می‌کند.
func _exit_tree() -> void:
	if not _loading.is_empty():
		_collect_later(get_tree(), _loading.duplicate())
	_loading.clear()
	_waiting.clear()
	set_process(false)
