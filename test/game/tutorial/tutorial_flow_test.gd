extends GdUnitTestSuite
## ماشین گام‌های آموزش: کنش‌های واقعی جلو می‌برند، گام‌های توضیحی با «بعدی».


func test_starts_on_play_step() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	assert_int(f.step).is_equal(TutorialFlow.PLAY)
	assert_bool(f.is_action()).is_true()
	assert_str(f.text()).is_equal("پهلوانی را به یاد بیاور: کارت را روی سنگر بکش")


func test_idle_does_not_advance_and_next_ignored_on_actions() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	assert_bool(f.observe(1, 0)).is_false()
	assert_bool(f.next()).is_false()
	assert_int(f.step).is_equal(TutorialFlow.PLAY)


func test_playing_a_card_then_ending_turn() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	assert_bool(f.observe(1, 1)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.END_TURN)
	assert_bool(f.observe(1, 1)).is_false()
	assert_bool(f.observe(2, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.REVEAL)
	assert_bool(f.is_action()).is_false()


func test_ending_turn_without_playing_skips_ahead() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	assert_bool(f.observe(2, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.REVEAL)


func test_info_steps_run_to_the_end() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	f.observe(1, 1)
	f.observe(2, 0)
	for expected: int in [TutorialFlow.LOCATIONS, TutorialFlow.WIN, TutorialFlow.RAJAZ]:
		assert_bool(f.next()).is_true()
		assert_int(f.step).is_equal(expected)
	assert_str(f.button_label()).is_equal("شروع بازی!")
	assert_bool(f.finished()).is_false()
	assert_bool(f.next()).is_true()
	assert_bool(f.finished()).is_true()
	assert_str(f.text()).is_equal("پهلوانان بیدار شدند. حالا خودت ادامه بده!")
	assert_bool(f.next()).is_false()


func test_every_step_has_text() -> void:
	assert_int(TutorialFlow.TEXT_KEYS.size()).is_equal(TutorialFlow.DONE)
	for t: String in TutorialFlow.TEXT_KEYS:
		assert_str(tr(t)).is_not_empty()
		assert_str(tr(t)).is_not_equal(t)


func test_taking_the_card_back_returns_to_play_step() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	f.observe(1, 1)
	assert_int(f.step).is_equal(TutorialFlow.END_TURN)
	assert_bool(f.observe(1, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.PLAY)
	assert_bool(f.observe(1, 1)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.END_TURN)


func test_every_hint_is_at_most_ten_words() -> void:
	# docs/ui-guidelines.md: آموزش نشان می‌دهد نه توضیح؛ هر راهنما حداکثر ده کلمه
	for key: String in TutorialFlow.TEXT_KEYS + ["TUTORIAL_FINISH"]:
		var words: PackedStringArray = String(TranslationServer.translate(key)).split(" ", false)
		assert_int(words.size()).override_failure_message(key).is_less_equal(10)
