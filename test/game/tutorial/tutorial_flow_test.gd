extends GdUnitTestSuite
## ماشین گام‌های آموزش: کنش‌های واقعی جلو می‌برند، گام‌های توضیحی با «بعدی».


func _at_play() -> TutorialFlow:
	var f: TutorialFlow = TutorialFlow.new()
	f.next()
	f.next()
	f.observe(1, 0)
	return f


func test_goal_and_cost_are_explained_before_the_first_card() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	assert_int(f.step).is_equal(TutorialFlow.GOAL)
	assert_bool(f.is_action()).is_false()
	assert_bool(f.next()).is_true()
	assert_int(f.step).is_equal(TutorialFlow.COST)
	assert_bool(f.next()).is_true()
	assert_int(f.step).is_equal(TutorialFlow.PLAY)
	assert_bool(f.is_action()).is_true()


func test_idle_does_not_advance_and_next_ignored_on_actions() -> void:
	var f: TutorialFlow = _at_play()
	assert_bool(f.observe(1, 0)).is_false()
	assert_bool(f.next()).is_false()
	assert_int(f.step).is_equal(TutorialFlow.PLAY)


func test_two_turns_are_played_by_the_player() -> void:
	var f: TutorialFlow = _at_play()
	assert_bool(f.observe(1, 1)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.END_TURN)
	assert_bool(f.observe(1, 1)).is_false()
	assert_bool(f.observe(2, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.REVEAL)
	f.next()
	assert_int(f.step).is_equal(TutorialFlow.FARR)
	f.next()
	assert_bool(f.observe(2, 0)).is_false()
	assert_bool(f.observe(2, 1)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.END_AGAIN)
	assert_bool(f.observe(3, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.LOCATIONS)


func test_ending_turn_without_playing_skips_ahead() -> void:
	var f: TutorialFlow = _at_play()
	assert_bool(f.observe(2, 0)).is_true()
	assert_int(f.step).is_equal(TutorialFlow.REVEAL)


func test_a_turn_ended_during_an_explanation_does_not_skip_the_next_card() -> void:
	var f: TutorialFlow = _at_play()
	f.observe(1, 1)
	f.observe(2, 0)
	f.observe(3, 0) # در گام توضیحی خودش نوبت را تمام کرد
	f.next()
	f.next()
	assert_bool(f.observe(3, 0)).is_false()
	assert_int(f.step).is_equal(TutorialFlow.PLAY_AGAIN)


func test_info_steps_run_to_the_end() -> void:
	var f: TutorialFlow = TutorialFlow.new()
	f.step = TutorialFlow.LOCATIONS
	for expected: int in [TutorialFlow.FARMAN, TutorialFlow.RAJAZ]:
		assert_bool(f.next()).is_true()
		assert_int(f.step).is_equal(expected)
	assert_str(f.button_label()).is_equal("شروع بازی!")
	assert_bool(f.finished()).is_false()
	assert_bool(f.next()).is_true()
	assert_bool(f.finished()).is_true()
	assert_str(f.text()).is_equal(tr("TUTORIAL_FINISH"))
	assert_bool(f.next()).is_false()


func test_every_step_has_text() -> void:
	assert_int(TutorialFlow.TEXT_KEYS.size()).is_equal(TutorialFlow.DONE)
	for t: String in TutorialFlow.TEXT_KEYS:
		assert_str(tr(t)).is_not_empty()
		assert_str(tr(t)).is_not_equal(t)


func test_taking_the_card_back_returns_to_play_step() -> void:
	var f: TutorialFlow = _at_play()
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
