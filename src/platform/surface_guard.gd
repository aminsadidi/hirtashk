## نگهبان تصویر روی اندروید. اگر بازیکن در یک لحظه بیرون برود و برگردد، اندروید سطح نمایش را وسط کشیدن یک فریم عوض می‌کند؛
## موتور (GLSurfaceView، پرچم mSurfaceIsBad) سطح تازه را هم خراب می‌داند و تا رفت‌وبرگشت بعدی هیچ فریمی نمی‌کشد.
## چند ثانیه بعد از هر برگشت نگاه می‌کنیم؛ اگر نخ تصویر بیکار ولی بی‌فریم بود، نمای بازی یک لحظه پنهان و پیدا می‌شود تا سطح نو بیاید.
class_name SurfaceGuard
extends Node

const LOOK_MS: int = 700
const LOOKS: int = 15 ## روی گوشی کند یخ زدن تا چند ثانیه بعد از برگشت هم رخ می‌دهد
const HIDDEN_MS: int = 300
const SETTLE_MS: int = 3000 ## فرصت آمدن سطح نو
const RESCUES: int = 4
const CONTENT_ID: int = 16908290 ## android.R.id.content
const VIEW_VISIBLE: int = 0
const VIEW_INVISIBLE: int = 4

## پل جاوا؛ روی دستگاه‌های دیگر null است. تست‌ها ساختگی‌اش را می‌گذارند.
var runtime: Object = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
var frames: Callable = Engine.get_process_frames
var _seen_frame: int = -1
var _looks: int = 0
var _rescues: int = 0
var _away: bool = false
var _round: int = 0 ## برگشتن‌های پشت هم: فقط آخری ادامه می‌دهد
var _view: Object


func _notification(what: int) -> void:
	# RESUMED تا اولین فریم عقب می‌افتد، پس در حالت یخ‌زده هرگز نمی‌رسد؛ FOCUS_IN می‌رسد
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and runtime != null:
		_away = false
		_round += 1
		_looks = 0
		_rescues = 0
		_seen_frame = -1
		if _view == null:
			var activity: Object = runtime.call("getActivity")
			_view = _surface_view(activity.call("findViewById", CONTENT_ID)) if activity != null else null
		if _view != null:
			_look_after(LOOK_MS)


## نگاه همیشه روی نخ تصویر و بین دو فریم است: فریم کند میان دو نگاه شمرده می‌شود و با یخ زدن اشتباه نمی‌شود.
func _look_after(ms: int) -> void:
	var look: Variant = _runnable(_look.bind(_round))
	_view.call("postDelayed", _runnable(func() -> void: _view.call("queueEvent", look)), ms)


func _look(round_id: int) -> void:
	if _away or round_id != _round:
		return
	var now: int = frames.call()
	var frozen: bool = now == _seen_frame
	_seen_frame = now
	_looks += 1
	if frozen and _rescues < RESCUES:
		_rescues += 1
		_seen_frame = -1
		print("SurfaceGuard: the picture is frozen, asking for a new surface")
		_view.call("post", _runnable(func() -> void: _view.call("setVisibility", VIEW_INVISIBLE)))
		_view.call("postDelayed", _runnable(_show), HIDDEN_MS)
		_look_after(HIDDEN_MS + SETTLE_MS)
	elif _looks < LOOKS:
		_look_after(LOOK_MS)


## روی نخ صفحه‌ی اندروید
func _show() -> void:
	_view.call("setVisibility", VIEW_VISIBLE)
	_view.call("requestFocus")


func _runnable(what: Callable) -> Variant:
	return runtime.call("createRunnableFromGodotCallable", what)


func _surface_view(view: Object) -> Object:
	if view == null:
		return null
	if view.call("has_java_method", "queueEvent"):
		return view
	if view.call("has_java_method", "getChildAt"):
		for i: int in int(view.call("getChildCount")):
			var found: Object = _surface_view(view.call("getChildAt", i))
			if found != null:
				return found
	return null
