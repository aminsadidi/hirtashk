extends GdUnitTestSuite
## لحظه‌ی «پیروزی ماندگار»: میدان همیشه به جای خودش برمی‌گردد و بازیکن می‌تواند ردش کند.

const ENTRY: Dictionary = {"at": 1798482600, "why": "hair", "hero": "rostam", "power": 14, "foe": "دیو سپید", "score": [["damavand", 9, 8], ["bisotun", 6, 5], ["tabriz", 1, 5]]}


func _board() -> Control:
	var board: Control = auto_free(Control.new())
	add_child(board)
	board.size = Vector2(720, 1600)
	return board


func test_the_board_leans_in_and_comes_back() -> void:
	var board: Control = _board()
	var card: Control = Control.new()
	board.add_child(card)
	card.position = Vector2(100, 900)
	card.size = Vector2(90, 130)
	var m: LegendMoment = LegendMoment.play(board, card, ENTRY, 1)
	var ends: Array[int] = [0]
	m.finished.connect(func() -> void: ends[0] += 1)
	await await_millis(500)
	assert_float(board.scale.x).is_greater(1.0)
	m.close()
	m.close()
	assert_vector(board.scale).is_equal(Vector2.ONE)
	assert_float(board.rotation).is_equal(0.0)
	assert_int(ends[0]).is_equal(1)
	await await_millis(600)
	assert_bool(is_instance_valid(m)).is_false()


func test_without_a_card_the_painting_comes_at_once_with_its_words() -> void:
	var m: LegendMoment = LegendMoment.play(_board(), null, ENTRY, 1)
	assert_str((m.find_child("Why", true, false) as Label).text).is_equal(tr("LEGEND_WHY_HAIR"))
	m.close()


func test_after_a_legend_the_result_offers_its_poster() -> void:
	var screen: ResultScreen = auto_free(load("res://scenes/match/result_screen.tscn").instantiate()) as ResultScreen
	add_child(screen)
	screen.offer_poster(ENTRY, "پهلوان کوهستان", 1)
	(screen.find_child("PosterButton", true, false) as Button).pressed.emit()
	assert_int(screen.find_children("*", "LegendPoster", true, false).size()).is_equal(1)
	assert_bool(screen.close_card()).is_true()
