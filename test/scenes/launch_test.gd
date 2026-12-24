extends GdUnitTestSuite
## صفحه‌ی آغاز: چیدمانش روی تصویر آغاز موتور می‌نشیند، نوارش عقب نمی‌رود و پس از باز شدن خودش را جمع می‌کند.


func test_logo_sits_where_the_boot_picture_has_it() -> void:
	var art: Vector2 = LaunchScreen.PICTURE.get_size()
	assert_vector(art).is_equal(Vector2(1080, 2400))
	for s: Vector2 in [Vector2(720, 1600), Vector2(720, 1280), Vector2(720, 1680)]:
		var r: Rect2 = LaunchScreen.logo_rect(s)
		assert_float(r.get_center().x).is_equal_approx(s.x * 0.5, 1.0)
		assert_bool(Rect2(Vector2.ZERO, s).encloses(r)).is_true()


func test_progress_share() -> void:
	assert_float(Launch.share(0.0, 0, 10)).is_equal(0.0)
	assert_float(Launch.share(1.0, 10, 10)).is_equal_approx(1.0, 0.001)
	assert_float(Launch.share(1.0, 0, 0)).is_equal_approx(1.0, 0.001) # بازیکن تازه هنوز نقاشی ندارد
	assert_float(Launch.share(0.5, 5, 10)).is_equal_approx(0.5, 0.001)


func test_screen_fills_and_leaves() -> void:
	var screen: LaunchScreen = LaunchScreen.new()
	get_tree().root.add_child(screen)
	screen.goal = 0.5
	for i: int in 20:
		var before: float = screen.shown
		await get_tree().process_frame
		assert_float(screen.shown).is_greater_equal(before)
	Engine.time_scale = 8.0
	screen.reveal()
	screen.reveal() # بار دوم بی‌اثر است
	for i: int in 900:
		if not is_instance_valid(screen):
			break
		await get_tree().process_frame
	Engine.time_scale = 1.0
	assert_bool(is_instance_valid(screen)).is_false()


func test_deck_button_only_after_a_new_card() -> void:
	assert_bool(RewardPopup.brought_new_card({"coins": 40, "cards": []})).is_false()
	assert_bool(RewardPopup.brought_new_card({"cards": [{"id": "arash", "copies": 1, "new": false}]})).is_false()
	assert_bool(RewardPopup.brought_new_card({"cards": [{"id": "arash", "copies": 1, "new": true}]})).is_true()
