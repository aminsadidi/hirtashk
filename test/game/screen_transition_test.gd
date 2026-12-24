extends GdUnitTestSuite
## ScreenTransition: درخواست دوم در میانه‌ی گذار گذار تازه نمی‌سازد و همان را به مقصد تازه می‌برد.


func after_test() -> void:
	if is_instance_valid(ScreenTransition._live):
		ScreenTransition._live._finish()
		await get_tree().process_frame


func _transitions() -> Array[Node]:
	return get_tree().root.get_children().filter(func(c: Node) -> bool: return c is ScreenTransition and not c.is_queued_for_deletion())


func test_second_request_only_retargets() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	ScreenTransition.go(get_tree(), "res://b.tscn") # هنوز به درخت هم نرسیده
	await get_tree().process_frame
	assert_int(_transitions().size()).is_equal(1)
	assert_str(ScreenTransition._live.target).is_equal("res://b.tscn")


## لمس «انصراف» درست بعد از باز شدن صفحه: صحنه عوض شده ولی صفحه‌ی تازه هنوز کامل نیامده.
func test_request_while_revealing_starts_over_for_the_new_target() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	await get_tree().process_frame
	var running: ScreenTransition = ScreenTransition._live
	running.swapped = true
	ScreenTransition.go(get_tree(), "res://b.tscn")
	assert_int(_transitions().size()).is_equal(1)
	assert_str(running.target).is_equal("res://b.tscn")
	assert_bool(running.swapped).is_false()
	assert_bool(running._tween.is_valid()).is_true()


func test_style_follows_the_direction_of_travel() -> void:
	var menu: String = ScreenTransition.MENU
	var trail: Array[String] = []
	var contact: String = "res://scenes/menu/contact.tscn"
	var about: String = "res://scenes/menu/about_screen.tscn"
	assert_int(ScreenTransition.style_for(menu, contact, trail)).is_equal(ScreenTransition.Style.PUSH)
	assert_int(ScreenTransition.style_for(contact, about, trail)).is_equal(ScreenTransition.Style.PUSH)
	assert_int(ScreenTransition.style_for(about, contact, trail)).is_equal(ScreenTransition.Style.POP)
	assert_int(ScreenTransition.style_for(contact, menu, trail)).is_equal(ScreenTransition.Style.POP)
	assert_array(trail).is_empty()
	assert_int(ScreenTransition.style_for(menu, "res://scenes/board/board.tscn", trail)).is_equal(ScreenTransition.Style.CLASH)
	assert_int(ScreenTransition.style_for("res://scenes/board/board.tscn", menu, trail)).is_equal(ScreenTransition.Style.CLASH)
	assert_int(ScreenTransition.style_for(menu, Prologue.STORY_SCENE, trail)).is_equal(ScreenTransition.Style.PUSH)
	assert_int(ScreenTransition.style_for(Prologue.STORY_SCENE, "res://scenes/prologue/prologue.tscn", trail)).is_equal(ScreenTransition.Style.FADE)


func test_screen_is_left_untouched_after_every_style() -> void:
	for style: int in ScreenTransition.Style.values():
		var t: ScreenTransition = ScreenTransition.new()
		add_child(t)
		get_tree().root.canvas_transform = Transform2D(0.0, Vector2(50, 0))
		t.style = style as ScreenTransition.Style
		t._finish()
		assert_bool(get_tree().root.canvas_transform.is_equal_approx(Transform2D.IDENTITY)).is_true()
	await get_tree().process_frame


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


## لغزیدن، بعد تغییر مقصد به نبرد (بی‌لایه‌ی زیرین)، بعد پایان: هیچ اشاره‌ای به لایه‌ی آزادشده نمی‌ماند.
func test_layers_of_an_interrupted_slide_are_forgotten() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	await get_tree().process_frame
	var running: ScreenTransition = ScreenTransition._live
	running.swapped = true
	ScreenTransition.go(get_tree(), "res://scenes/board/board.tscn")
	assert_object(running._under).is_null()
	assert_object(running._over).is_not_null()
	running._clear()
	assert_object(running._over).is_null()


## «جلوه‌های سبک»: بازگشت گوشی بی‌گذار هم صحنه را عوض می‌کند و صفحه‌ی قبل آزاد می‌شود.
func test_phone_back_button_works_with_light_effects() -> void:
	var before: int = SettingsStore._light_cache
	SettingsStore._light_cache = 1
	var old: Node = get_tree().current_scene
	var page: Node = Node.new()
	get_tree().root.add_child(page)
	get_tree().current_scene = page
	var listener: LightBackListener = LightBackListener.new()
	page.add_child(listener)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	await get_tree().process_frame
	SettingsStore._light_cache = before
	var now: Node = get_tree().current_scene
	assert_str(now.scene_file_path if now != null else "").is_equal(LightBackListener.TARGET)
	assert_bool(is_instance_valid(page)).is_false()
	if now != null and now != old:
		now.free()
	get_tree().current_scene = old


class LightBackListener extends Node:
	const TARGET: String = "res://scenes/menu/about_screen.tscn"
	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			ScreenTransition.go(get_tree(), TARGET)


## گذار گیرکرده درخواست‌های بعدی را نمی‌بلعد.
func test_a_stuck_transition_is_thrown_away() -> void:
	ScreenTransition.go(get_tree(), "res://a.tscn")
	var stuck: ScreenTransition = ScreenTransition._live
	stuck._born -= ScreenTransition.STUCK_MSEC + 1
	ScreenTransition.go(get_tree(), "res://no_such_scene.tscn")
	assert_object(ScreenTransition._live).is_null()
	assert_bool(stuck.is_queued_for_deletion()).is_true()
	await get_tree().process_frame
