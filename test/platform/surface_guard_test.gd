extends GdUnitTestSuite
## نگهبان تصویر با اندروید ساختگی: کارهای postDelayed در صف می‌مانند تا تست جلو برود.


class FakeView:
	extends RefCounted
	var kids: Array[FakeView] = []
	var surface: bool = false
	var seen: Array[int] = []
	var queue: Array[Callable] = []

	func has_java_method(method: StringName) -> bool:
		return surface if method == &"getHolder" else method == &"getChildAt" and not surface

	func getChildCount() -> int:
		return kids.size()

	func getChildAt(i: int) -> FakeView:
		return kids[i]

	func setVisibility(value: int) -> void:
		seen.append(value)

	func requestFocus() -> bool:
		return true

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
	(_android.content.queue.pop_front() as Callable).call()


func test_healthy_return_touches_nothing() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	_drawn += 1
	_next()
	assert_array(_view.seen).is_empty()
	assert_array(_android.content.queue).is_empty()


func test_frozen_picture_gets_a_new_surface_once() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	_next()
	assert_array(_view.seen).contains_exactly([SurfaceGuard.VIEW_INVISIBLE])
	_next()
	assert_array(_view.seen).contains_exactly([SurfaceGuard.VIEW_INVISIBLE, SurfaceGuard.VIEW_VISIBLE])
	_drawn += 5
	_next()
	assert_array(_android.content.queue).is_empty()


func test_gives_up_with_the_view_visible() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	for i: int in 50:
		if _android.content.queue.is_empty():
			break
		_next()
	assert_int(_view.seen.size()).is_equal(SurfaceGuard.TRIES * 2)
	assert_int(_view.seen.back()).is_equal(SurfaceGuard.VIEW_VISIBLE)


func test_other_devices_do_nothing() -> void:
	_guard.runtime = null
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_array(_android.content.queue).is_empty()


func test_leaving_again_or_a_newer_return_cancels_the_old_look() -> void:
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	_guard.notification(NOTIFICATION_APPLICATION_PAUSED)
	_next()
	assert_array(_view.seen).is_empty()
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	_guard.notification(NOTIFICATION_APPLICATION_RESUMED)
	_next()
	assert_array(_view.seen).is_empty()
	_next()
	assert_array(_view.seen).contains_exactly([SurfaceGuard.VIEW_INVISIBLE])
