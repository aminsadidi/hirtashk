## نگهبان تصویر روی اندروید. اگر بازیکن در یک لحظه بیرون برود و برگردد، اندروید گاهی سطح نمایش را می‌گیرد و پس نمی‌دهد؛
## موتور تا آمدن سطح تازه هیچ فریمی نمی‌کشد و بازی یخ‌زده می‌ماند. کمی بعد از هر برگشت، اگر بازی حتی یک قدم جلو نرفته بود،
## نمای بازی یک لحظه پنهان و دوباره پیدا می‌شود تا اندروید سطح تازه بسازد. وقتی همه چیز سالم است کاری نمی‌کند.
class_name SurfaceGuard
extends Node

const WAIT_MS: int = 1500 ## فرصت برگشتن معمولی، روی گوشی کند هم
const HIDDEN_MS: int = 120
const TRIES: int = 3
const CONTENT_ID: int = 16908290 ## android.R.id.content
const VIEW_VISIBLE: int = 0
const VIEW_INVISIBLE: int = 4

## پل جاوا؛ روی دستگاه‌های دیگر null است. تست‌ها ساختگی‌اش را می‌گذارند.
var runtime: Object = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
var frames: Callable = Engine.get_process_frames
var _drawn: int = 0
var _tries: int = 0
var _away: bool = false
var _round: int = 0 ## برگشتن‌های پشت هم: فقط آخری ادامه می‌دهد
var _root: Object
var _view: Object


func _notification(what: int) -> void:
	# موتور یخ‌زده هم این پیام را می‌رساند، ولی _process و تایمرهایش نه؛ پس انتظار را ساعت خود اندروید می‌کشد
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = true
	elif what == NOTIFICATION_APPLICATION_RESUMED and runtime != null:
		_away = false
		_round += 1
		var activity: Object = runtime.call("getActivity")
		_root = activity.call("findViewById", CONTENT_ID) if activity != null else null
		_tries = 0
		if _root != null:
			_look_later()


func _look_later() -> void:
	_drawn = frames.call()
	_post(_check.bind(_round), WAIT_MS)


## از اینجا به بعد روی نخ صفحه‌ی اندروید است: فقط جاوا و عددهای خود این شیء، نه درخت صحنه.
func _check(round_id: int) -> void:
	if _away or round_id != _round or frames.call() > _drawn or _tries >= TRIES:
		return
	_tries += 1
	_view = _surface_view(_root)
	if _view == null:
		return
	print("SurfaceGuard: no frame after coming back, asking for a new surface")
	_view.call("setVisibility", VIEW_INVISIBLE)
	_post(_show, HIDDEN_MS)


func _show() -> void:
	_view.call("setVisibility", VIEW_VISIBLE)
	_view.call("requestFocus")
	_look_later()


func _post(what: Callable, after_ms: int) -> void:
	_root.call("postDelayed", runtime.call("createRunnableFromGodotCallable", what), after_ms)


func _surface_view(view: Object) -> Object:
	if view == null:
		return null
	if view.call("has_java_method", "getHolder"):
		return view
	if view.call("has_java_method", "getChildAt"):
		for i: int in int(view.call("getChildCount")):
			var found: Object = _surface_view(view.call("getChildAt", i))
			if found != null:
				return found
	return null
