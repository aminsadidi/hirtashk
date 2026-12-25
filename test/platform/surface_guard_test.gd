extends GdUnitTestSuite
## نگهبان تصویر با اندروید ساختگی: کارهای postDelayed در صف می‌مانند تا تست جلو برود.


class FakeView:
	extends RefCounted
	var kids: Array[FakeView] = []
	var surface: bool = false
	var seen: Array[int] = []
	var queue: Array[Callable] = []

	func has_java_method(method: StringName) -> bool:
		return surface if method == &"queueEvent" else method == &"getChildAt" and not surface

	func getChildCount() -> int:
		return kids.size()

	func getChildAt(i: int) -> FakeView:
		return kids[i]

	func setVisibility(value: int) -> void:
		seen.append(value)

	func requestFocus() -> bool:
		return true

	func post(what: Callable) -> bool:
		what.call()
		return true

	func queueEvent(what: Callable) -> void:
		what.call()

	func postDelayed(what: Callable, _ms: int) -> bool:
		queue.append(what)
		return true


class FakeRuntime:
	extends RefCounted
	var content: FakeView = FakeView.new()

	func getActivity() -> FakeRuntime:
		return self

	func findViewById(_id: int) -> FakeView:
		return content

	func createRunnableFromGodotCallable(what: Callable) -> Callable:
		return what


var _drawn: int
var _android: FakeRuntime
var _view: FakeView
var _guard: SurfaceGuard


func before_test() -> void:
	_drawn = 10
	_android = FakeRuntime.new()
	_view = FakeView.new()
	_view.surface = true
	var frame: FakeView = FakeView.new()
	frame.kids = [_view]
	_android.content.kids = [FakeView.new(), frame]
	_guard = auto_free(SurfaceGuard.new())
	_guard.runtime = _android
	_guard.frames = func() -> int: return _drawn


func _next() -> void:
	(_view.queue.pop_front() as Callable).call()


func _run_out() -> void:
	for i: int in 100:
		if _view.queue.is_empty():
			return
		_next()


func test_healthy_return_touches_nothing_and_stops_looking() -> void:
	_guard.frames = func() -> int:
		_drawn += 1
		return _drawn
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_run_out()
	assert_array(_view.seen).is_empty()
	assert_array(_view.queue).is_empty()


func test_one_slow_frame_is_not_a_freeze() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_next()
	_drawn += 1
	_next()
	assert_array(_view.seen).is_empty()


func test_frozen_picture_gets_a_new_surface_once() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_next()
	_next()
	assert_array(_view.seen).contains_exactly([SurfaceGuard.VIEW_INVISIBLE])
	_guard.frames = func() -> int:
		_drawn += 1
		return _drawn
	_run_out()
	assert_array(_view.seen).contains_exactly([SurfaceGuard.VIEW_INVISIBLE, SurfaceGuard.VIEW_VISIBLE])


func test_gives_up_with_the_view_visible() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_run_out()
	assert_array(_view.queue).is_empty()
	assert_int(_view.seen.size()).is_equal(SurfaceGuard.RESCUES * 2)
	assert_int(_view.seen.back()).is_equal(SurfaceGuard.VIEW_VISIBLE)


func test_leaving_during_a_rescue_still_shows_the_view() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_next()
	_next()
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_run_out()
	assert_int(_view.seen.back()).is_equal(SurfaceGuard.VIEW_VISIBLE)


func test_leaving_again_or_a_newer_return_cancels_the_old_look() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_run_out()
	assert_array(_view.seen).is_empty()
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_next()
	_next()
	assert_array(_view.seen).is_empty()


func test_other_devices_do_nothing() -> void:
	_guard.runtime = null
	_guard.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_array(_view.queue).is_empty()
