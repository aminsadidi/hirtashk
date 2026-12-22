extends GdUnitTestSuite
## خواندن نقاشی‌ها در پس‌زمینه: همه می‌رسند، فایل نبوده گیر نمی‌اندازد، و پایان یک بار خبر داده می‌شود.


func test_all_card_art_is_ready_after_finished() -> void:
	var paths: Array[String] = ArtWarmup.paths_for(Collection.new())
	assert_int(paths.size()).is_equal(PlayerData.content().cards.size() * 2)
	var warmup: ArtWarmup = auto_free(ArtWarmup.new())
	add_child(warmup)
	var times: Array[int] = [0]
	warmup.finished.connect(func() -> void: times[0] += 1)
	warmup.start(paths.slice(0, 7))
	for i: int in 600:
		if times[0] > 0:
			break
		await get_tree().process_frame
	await get_tree().process_frame
	assert_int(times[0]).is_equal(1)
	for path: String in paths.slice(0, 7):
		assert_bool(ResourceLoader.has_cached(path)).is_true()


func test_nothing_to_load_finishes_at_once() -> void:
	var warmup: ArtWarmup = auto_free(ArtWarmup.new())
	add_child(warmup)
	var times: Array[int] = [0]
	warmup.finished.connect(func() -> void: times[0] += 1)
	warmup.start([] as Array[String])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(times[0]).is_equal(1)
