extends GdUnitTestSuite
## صفحه‌ی نتیجه: عنوان، دلیل، گرو، ردیف سنگرها و دکمه‌ها.

const SCREEN: String = "res://scenes/match/result_screen.tscn"


func _state(winner: int, reason: String) -> MatchState:
	var s: MatchState = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"]).state
	s.phase = MatchState.PHASE_ENDED
	s.winner = winner
	s.end_reason = reason
	s.stake = 4
	return s


func _show(winner: int, reason: String) -> ResultScreen:
	var screen: ResultScreen = auto_free(load(SCREEN).instantiate()) as ResultScreen
	add_child(screen)
	screen.show_result(_state(winner, reason))
	return screen


func test_win_by_locations() -> void:
	var screen: ResultScreen = _show(0, "locations")
	assert_str((screen.find_child("TitleLabel") as Label).text).is_equal("پیروزی!")
	assert_str((screen.find_child("ReasonLabel") as Label).text).is_equal("با سنگرهای بیشتر")


func test_loss_by_total() -> void:
	var screen: ResultScreen = _show(1, "total")
	assert_str((screen.find_child("TitleLabel") as Label).text).is_equal("شکست")
	assert_str((screen.find_child("ReasonLabel") as Label).text).is_equal("قدرت کل حریف بیشتر بود")


func test_loss_by_locations_credits_the_opponent() -> void:
	var screen: ResultScreen = _show(1, "locations")
	assert_str((screen.find_child("ReasonLabel") as Label).text).is_equal("حریف سنگرهای بیشتری گرفت")


func test_draw() -> void:
	var screen: ResultScreen = _show(MatchState.DRAW, "draw")
	assert_str((screen.find_child("TitleLabel") as Label).text).is_equal("مساوی")


func test_retreat_texts() -> void:
	var lost: ResultScreen = _show(1, "retreat")
	assert_str((lost.find_child("ReasonLabel") as Label).text).contains("عقب‌نشینی")
	var won: ResultScreen = _show(0, "retreat")
	assert_str((won.find_child("TitleLabel") as Label).text).is_equal("پیروزی!")


func test_stake_rows_and_buttons() -> void:
	var screen: ResultScreen = _show(0, "locations")
	assert_str((screen.find_child("StakeLabel") as Label).text).is_equal("گرو: ×۴")
	assert_int((screen.find_child("Rows") as VBoxContainer).get_child_count()).is_equal(3)
	assert_object(screen.find_child("AgainButton")).is_not_null()
	assert_object(screen.find_child("MenuButton")).is_not_null()


func test_buttons_emit_signals() -> void:
	var screen: ResultScreen = _show(0, "locations")
	var counts: Array[int] = [0, 0]
	screen.again_pressed.connect(func() -> void: counts[0] += 1)
	screen.menu_pressed.connect(func() -> void: counts[1] += 1)
	(screen.find_child("AgainButton") as Button).pressed.emit()
	(screen.find_child("MenuButton") as Button).pressed.emit()
	assert_array(counts).is_equal([1, 1])


func test_chest_notice() -> void:
	var screen: ResultScreen = _show(0, "locations")
	var label: Label = screen.find_child("ChestLabel")
	assert_bool(label.visible).is_false()
	screen.show_chest("pack_s")
	assert_bool(label.visible).is_true()
	assert_str(label.text).is_equal("بسته‌ی فیروزه گرفتی!\nبرای دیدنش بزن")
	screen.show_chest("")
	assert_bool(label.visible).is_false()


func test_full_slots_notice_explains_and_leads_to_the_chests() -> void:
	var screen: ResultScreen = _show(0, "locations")
	screen.show_chest("")
	screen.show_full_slots(10)
	var label: Label = screen.find_child("ChestLabel")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("۱۰ سکه")
	assert_int(label.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


func test_rows_stamp_in_and_settle() -> void:
	var screen: ResultScreen = _show(0, "locations")
	var rows: Array[Node] = (screen.find_child("Rows") as VBoxContainer).get_children()
	for row: Node in rows:
		assert_bool(row.has_meta("won")).is_true()
	await await_millis(int((ResultScreen.ROW_STAMP_DELAY + ResultScreen.ROW_STAMP_STEP * 5.0) * 1000.0))
	for row: Node in rows:
		assert_vector((row as Control).scale).is_equal(Vector2.ONE)


func test_win_with_chest_fits_the_portrait_screen() -> void:
	var screen: ResultScreen = _show(0, "locations")
	screen.size = Vector2(720, 1280)
	screen.show_chest("pack_l")
	await await_idle_frame()
	await await_idle_frame()
	var menu: Control = screen.find_child("MenuButton")
	assert_float(menu.get_global_rect().end.y).is_less_equal(screen.size.y)


func test_loss_shows_a_tip_and_a_chest_replaces_it() -> void:
	var screen: ResultScreen = _show(1, "locations")
	var tip: Control = screen.find_child("TipPanel", true, false)
	assert_bool(tip.visible).is_true()
	assert_bool(ResultScreen.TIP_KEYS.has(_tip_key(screen))).is_true()
	screen.show_chest("pack_s")
	assert_bool(tip.visible).is_false()


func test_win_shows_no_tip() -> void:
	var screen: ResultScreen = _show(0, "locations")
	assert_bool((screen.find_child("TipPanel", true, false) as Control).visible).is_false()


func _tip_key(screen: ResultScreen) -> String:
	var text: String = (screen.find_child("TipText", true, false) as Label).text
	for key: String in ResultScreen.TIP_KEYS:
		if tr(key) == text:
			return key
	return ""


func test_tall_screen_opens_space_above_the_title_and_moves_the_burst() -> void:
	var screen: ResultScreen = _show(0, "locations")
	var burst: Control = screen.find_child("Burst")
	var burst_top: float = burst.position.y
	screen.size = Vector2(720, 1600)
	await await_idle_frame()
	await await_idle_frame()
	var spacer: Control = screen.find_child("TallSpacer", true, false)
	assert_bool(spacer.visible).is_true()
	assert_float(burst.position.y - burst_top).is_equal_approx((screen.find_child("TitleLabel") as Control).position.y, 1.0)
	screen.size = Vector2(720, 1280)
	await await_idle_frame()
	assert_bool(spacer.visible).is_false()


func test_tapping_the_won_chest_asks_for_the_chests_screen() -> void:
	var screen: ResultScreen = _show(0, "locations")
	screen.show_chest("pack_l")
	var hits: Array[int] = [0]
	screen.chest_pressed.connect(func() -> void: hits[0] += 1)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = false
	(screen.find_child("ChestLabel") as Label).gui_input.emit(tap)
	assert_int(hits[0]).is_equal(1)


func test_battle_hero_is_my_strongest_visible_card() -> void:
	var s: MatchState = _state(0, "locations")
	assert_object(ResultScreen.battle_hero(s)).is_null()
	for i: int in 3:
		var c: CardInstance = CardInstance.new()
		c.def_id = ["kaveh", "rostam", "sohrab"][i]
		c.power_base = [2, 9, 12][i]
		c.hidden_until = [0, 0, 99][i]
		s.locations[i].cards[0].append(c)
	assert_str(ResultScreen.battle_hero(s).def_id).is_equal("rostam")


func test_story_win_puts_the_story_on_the_big_button() -> void:
	var screen: ResultScreen = _show(0, "locations")
	screen.offer_story_next()
	var counts: Array[int] = [0, 0]
	screen.again_pressed.connect(func() -> void: counts[0] += 1)
	screen.menu_pressed.connect(func() -> void: counts[1] += 1)
	var big: Button = screen.find_child("AgainButton") as Button
	assert_str(big.text).is_equal("ادامه‌ی داستان")
	big.pressed.emit()
	assert_array(counts).is_equal([0, 1])
	(screen.find_child("MenuButton") as Button).pressed.emit()
	assert_array(counts).is_equal([1, 1])


func test_deck_offer_replaces_the_tip_and_answers_once() -> void:
	var screen: ResultScreen = _show(1, "locations")
	var taken: Array[int] = [0]
	screen.offer_deck(func() -> void: taken[0] += 1)
	var b: Button = screen.find_child("DeckButton", true, false)
	assert_bool(b.is_visible_in_tree()).is_true()
	b.pressed.emit()
	assert_int(taken[0]).is_equal(1)
	assert_bool(b.disabled).is_true()


func test_deck_offer_fits_the_shortest_screen() -> void:
	var screen: ResultScreen = _show(1, "locations")
	screen.size = Vector2(720, 1280)
	screen.offer_deck(func() -> void: pass)
	await await_idle_frame()
	await await_idle_frame()
	assert_float((screen.find_child("MenuButton") as Control).get_global_rect().end.y).is_less_equal(1280.0)


func _won_with(card_id: String) -> MatchState:
	var s: MatchState = _state(0, "locations")
	var hero: CardInstance = CardInstance.new()
	hero.def_id = card_id
	hero.power_base = 9
	s.locations[0].cards[0].append(hero)
	return s


func test_victory_card_only_for_a_win_with_a_painted_hero() -> void:
	assert_bool(VictoryCard.possible(_won_with("kaveh"))).is_true()
	assert_bool(VictoryCard.possible(_state(0, "retreat"))).is_false()
	var lost: MatchState = _won_with("kaveh")
	lost.winner = 1
	assert_bool(VictoryCard.possible(lost)).is_false()
	var screen: ResultScreen = _show(1, "total")
	screen.offer_card(lost, "کاوه")
	assert_object(screen.find_child("CardButton", true, false)).is_null()


func test_victory_card_opens_once_shows_the_name_and_back_closes_it() -> void:
	var state: MatchState = _won_with("kaveh")
	var screen: ResultScreen = auto_free(load(SCREEN).instantiate()) as ResultScreen
	add_child(screen)
	screen.show_result(state)
	screen.offer_card(state, "پهلوان کوهستان")
	var menu: Array[int] = [0]
	screen.menu_pressed.connect(func() -> void: menu[0] += 1)
	(screen.find_child("MenuButton", true, false) as Button).pressed.emit()
	assert_int(menu[0]).is_equal(1)
	assert_bool(screen.close_card()).is_false()
	var b: Button = screen.find_child("CardButton", true, false)
	b.pressed.emit()
	b.pressed.emit()
	var cards: Array[Node] = screen.find_children("*", "VictoryCard", true, false)
	assert_int(cards.size()).is_equal(1)
	var texts: Array = cards[0].find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_array(texts).contains(["پهلوان کوهستان"])
	assert_bool(screen.close_card()).is_true()
	assert_bool(cards[0].is_queued_for_deletion()).is_true()
