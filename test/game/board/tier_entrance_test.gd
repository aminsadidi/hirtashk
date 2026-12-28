extends GdUnitTestSuite
## ورود کارت به‌اندازه‌ی رده: رده‌ی بالاتر چرخ بیشتر، و فقط رده‌ی آخر پرش پهلوان دارد.


func _card(host: Control, id: String, level: int) -> BoardCard:
	var card: BoardCard = CardCell.make_face(host, 1.0)
	card.card_info = BoardCard.face_of(PlayerData.content().cards[id], level)
	card.show_info()
	return card


func _host() -> Control:
	var host: Control = auto_free(Control.new()) as Control
	host.size = Vector2(720, 1280)
	add_child(host)
	return host


func test_higher_tiers_spin_more() -> void:
	assert_int(TierEntrance.turns(1)).is_equal(0)
	assert_int(TierEntrance.turns(2)).is_equal(1)
	assert_int(TierEntrance.turns(4)).is_equal(2)


func test_only_the_last_tier_leaps_out() -> void:
	var host: Control = _host()
	assert_object(TierEntrance.leap(host, _card(host, "rostam", 7), 3)).is_null()
	assert_object(TierEntrance.leap(host, _card(host, "rostam", 10), 4)).is_not_null()


func test_a_spin_ends_on_the_front_at_its_own_size() -> void:
	var card: BoardCard = _card(_host(), "kaveh", 7)
	TierEntrance._turn(0.5, card, 1.4)
	assert_bool(card.show_front).is_false()
	TierEntrance._turn(2.0, card, 1.4)
	assert_bool(card.show_front).is_true()
	assert_float(card.scale.x).is_equal_approx(1.4, 0.01)


func test_show_off_returns_to_rest() -> void:
	var host: Control = _host()
	var card: BoardCard = _card(host, "rostam", 10)
	var home: Vector2 = card.scale
	var t: Tween = TierEntrance.show_off(host, card, 4)
	t.custom_step(10.0)
	assert_vector(card.scale).is_equal_approx(home, Vector2(0.01, 0.01))
	assert_bool(card.show_front).is_true()
