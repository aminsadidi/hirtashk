extends GdUnitTestSuite
## دسته‌ی پیشنهادی و جاهای دسته در ذخیره.


func test_deck_has_twelve_owned_cards_and_a_spread_curve() -> void:
	var db: ContentDb = PlayerData.content()
	var strength: Dictionary = DeckBuilder.load_strength()
	for id: String in db.cards:
		assert_bool(strength.has(id)).override_failure_message("no strength for " + id).is_true()
	var deck: Array[String] = DeckBuilder.build(db.cards.keys(), db.cards, strength)
	assert_array(deck).has_size(12)
	var cheap: int = 0
	var costly: int = 0
	for id: String in deck:
		assert_int(deck.count(id)).is_equal(1)
		var cost: int = (db.cards[id] as CardDef).cost
		cheap += 1 if cost <= 2 else 0
		costly += 1 if cost >= 5 else 0
	assert_int(cheap).is_between(4, 6)
	assert_int(costly).is_between(2, 3)
	var backwards: Array = db.cards.keys()
	backwards.reverse()
	assert_array(DeckBuilder.build(backwards, db.cards, strength)).is_equal(deck)


func test_exactly_twelve_cards_come_back_whole() -> void:
	var db: ContentDb = PlayerData.content()
	assert_array(DeckBuilder.build(Profile.STARTER + ["nobody"], db.cards, {})).contains_exactly_in_any_order(Profile.STARTER)


func test_slots_survive_old_and_broken_saves() -> void:
	assert_array(SaveData.from_dict({}).deck).is_equal(Profile.STARTER) # ذخیره‌ی قدیمی
	var bad: SaveData = SaveData.from_dict({"deck_slot": 99, "deck_slots": [3, ["a"], null, [], []]})
	assert_int(bad.deck_slot).is_equal(2)
	bad.select_deck(0)
	assert_array(bad.deck).has_size(12)
	assert_int(SaveData.from_dict(bad.to_dict()).deck_slot).is_equal(0)
