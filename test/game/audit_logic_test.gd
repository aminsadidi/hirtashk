extends GdUnitTestSuite
## رگرسیون باگ‌های ممیزی منطق: ساعت دستگاه، دابل‌کلیک پایان نوبت، نتیجه‌ی بدون برنده، دسته‌ی کهنه.

const PATH: String = "user://audit_logic_test.json"


func after_test() -> void:
	StoryRun.current_khan = -1
	StoryRun.save_path = SaveStore.DEFAULT_PATH
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_chest_not_locked_for_years_after_clock_jumped_forward_then_back() -> void:
	var s: ChestSlots = ChestSlots.new()
	s.add("pack_s")
	var future: int = 2000000000
	assert_str(s.start_unlock(0, future)).is_equal("")
	var now: int = 1700000000 # ساعت درست شد
	assert_int(s.seconds_left(0, now)).is_equal(ChestSlots.UNLOCK_SECONDS["pack_s"])
	assert_str(s.status(0, now)).is_equal("unlocking")
	assert_str(s.status(0, now + ChestSlots.UNLOCK_SECONDS["pack_s"])).is_equal("ready")


func test_chest_busy_check_uses_clamped_time() -> void:
	var s: ChestSlots = ChestSlots.new()
	s.add("pack_s")
	s.add("pack_s")
	s.start_unlock(0, 2000000000)
	var now: int = 1700000000
	s.status(0, now) # رندر صفحه
	assert_str(s.start_unlock(1, now + ChestSlots.UNLOCK_SECONDS["pack_s"])).is_equal("")


func test_missions_survive_clock_moving_back() -> void:
	var d: Dictionary = {}
	var day2: int = 1700000000 + 86400 * 3
	Missions.ensure(d, day2, 5)
	d["list"][0]["progress"] = 99
	d["list"][0]["claimed"] = true
	var ids: Array = (d["list"] as Array).map(func(m: Dictionary) -> String: return m["id"])
	Missions.ensure(d, day2 - 86400 * 2, 5) # ساعت دو روز عقب رفت
	assert_array((d["list"] as Array).map(func(m: Dictionary) -> String: return m["id"])).is_equal(ids)
	assert_bool(d["list"][0]["claimed"]).is_true()
	Missions.ensure(d, day2 + 86400, 5) # روز بعد واقعی: مأموریت تازه
	assert_bool(d["list"][0]["claimed"]).is_false()


func test_story_record_ignores_match_without_result() -> void:
	StoryRun.save_path = PATH
	StoryRun.current_khan = 1
	StoryRun.record(-1)
	var save: SaveData = SaveStore.load_from(PATH)
	assert_int(save.losses).is_equal(0)
	assert_int(save.wins).is_equal(0)


func test_double_end_turn_async_does_not_skip_a_turn() -> void:
	var catalog: BotCatalog = BotCatalog.new()
	catalog.load_all(TestFixture.db())
	var s: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"], catalog.make_bot(2, "balanced", 3))
	s.end_turn_async.call_deferred() # دکمه‌ی اول
	await get_tree().process_frame
	var second: Array[GameEvent] = await s.end_turn_async() # دکمه‌ی دوم
	assert_array(second).is_empty()
	var c: CardInstance = s.state.players[0].hand[0]
	assert_bool(s.play(c.uid, 0)).is_false() # بات در حال فکر است
	var guard: int = 0
	while s.state.turn < 2 and guard < 600:
		guard += 1
		await get_tree().process_frame
	assert_int(s.state.turn).is_equal(2)
	assert_str(s.state.phase).is_equal(MatchState.PHASE_ACTION)
