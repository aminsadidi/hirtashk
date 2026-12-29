extends GdUnitTestSuite
## سفره‌ی نوروز: با هر برد یک چیز روشن می‌شود و فقط چیزهای روشن حرف می‌زنند.


func _table(wins: int) -> NowruzTable:
	var t: NowruzTable = auto_free(NowruzTable.make(wins, false))
	add_child(t)
	t.size = NowruzTable.PAINTING
	return t


func test_things_light_up_in_order_and_the_mirror_wakes_the_table() -> void:
	for wins: int in [0, 1, 6, 7, 40]:
		var t: NowruzTable = _table(wins)
		var lit: PackedFloat32Array = t.material.get_shader_parameter("lit")
		var on: int = 0
		for v: float in lit:
			on += int(v)
		assert_int(on).is_equal(mini(wins, 7))
		assert_float(t.material.get_shader_parameter("awake")).is_equal(1.0 if wins >= 7 else 0.0)


func test_only_lit_things_answer_a_touch() -> void:
	var t: NowruzTable = _table(2)
	assert_int(t.thing_at(Vector2(321, 397))).is_equal(0)
	assert_int(t.thing_at(Vector2(535, 408))).is_equal(1)
	assert_int(t.thing_at(Vector2(607, 275))).is_equal(-1)


func test_every_thing_has_its_words_and_the_card_shows_the_last_one() -> void:
	for i: int in NowruzTable.THINGS.size():
		assert_str(NowruzTable.word(i)).not_contains("NOWRUZ_")
	var card: FestivalCard = auto_free(FestivalCard.open({"id": "nowruz", "key": "nowruz-1406", "left": 9}, 3, func(_yes: bool) -> void: pass))
	add_child(card)
	assert_str((card.find_child("NowruzWord", true, false) as Label).text).is_equal(NowruzTable.word(2))
	(card.find_child("NowruzTable", true, false) as NowruzTable).spoke.emit(0)
	assert_str((card.find_child("NowruzWord", true, false) as Label).text).is_equal(NowruzTable.word(0))
	assert_object(LookArt.texture("back_nowruz")).is_not_null()
