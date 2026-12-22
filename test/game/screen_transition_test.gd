extends GdUnitTestSuite
## ScreenTransition: درخواست دوم در میانه‌ی گذار گذار تازه نمی‌سازد و همان را به مقصد تازه می‌برد.


func after_test() -> void:
	if is_instance_valid(ScreenTransition._live):
		ScreenTransition._live.free()


func _transitions() -> Array[Node]:
	return get_tree().root.get_children().filter(func(c: Node) -> bool: return c is ScreenTransition and not c.is_queued_for_deletion())


func test_second_request_only_retargets() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	ScreenTransition.go(get_tree(), "res://b.tscn") # هنوز به درخت هم نرسیده
	await get_tree().process_frame
	assert_int(_transitions().size()).is_equal(1)
	assert_str(ScreenTransition._live.target).is_equal("res://b.tscn")


## لمس «انصراف» درست بعد از باز شدن صفحه: صحنه عوض شده ولی کاشی‌ها هنوز کنار نرفته‌اند.
func test_request_while_revealing_covers_again() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	await get_tree().process_frame
	var running: ScreenTransition = ScreenTransition._live
	running.swapped = true
	ScreenTransition.go(get_tree(), "res://b.tscn")
	assert_str(running.target).is_equal("res://b.tscn")
	assert_bool(running.swapped).is_false() # دوباره می‌پوشاند و بعد صحنه را عوض می‌کند


class BackListener extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			ScreenTransition.go(get_tree(), "res://a.tscn")


## دکمه‌ی بازگشت گوشی از خود ریشه پخش می‌شود و ریشه در آن لحظه فرزند تازه نمی‌پذیرد.
func test_phone_back_button_starts_a_transition() -> void:
	var listener: BackListener = BackListener.new()
	add_child(auto_free(listener))
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	assert_int(_transitions().size()).is_equal(1)
	assert_object(ScreenTransition._live._tween).is_not_null()
