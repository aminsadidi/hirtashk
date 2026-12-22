extends GdUnitTestSuite
## دفتر یاد: سه برد همراه پهلوان، پاداش یک‌باره، رشته‌ی برد و ذخیره‌ی خراب.


func test_three_wins_bring_a_name_back_once() -> void:
	var p: Profile = Profile.new_profile(1, null)
	var s: Dictionary = HeroBook.state({})
	for i: int in HeroBook.NEED:
		assert_dict(HeroBook.claim(s, "arash", p)).is_empty()
		HeroBook.record(s, true, ["arash", "rostam"])
	HeroBook.record(s, false, ["kaveh"])
	assert_int(HeroBook.wins_of(s, "kaveh")).is_equal(0)
	assert_int(HeroBook.ready_count(s, ["arash", "rostam", "kaveh"] as Array[String])).is_equal(2)
	var coins: int = p.collection.coins
	assert_dict(HeroBook.claim(s, "arash", p)).is_equal({"coins": HeroBook.COINS, "gems": 0})
	assert_dict(HeroBook.claim(s, "arash", p)).is_empty()
	assert_int(p.collection.coins - coins).is_equal(HeroBook.COINS)


func test_streak_and_totals() -> void:
	var s: Dictionary = HeroBook.state({})
	for won: bool in [true, true, false, true]:
		HeroBook.record(s, won, [])
	assert_array([s["battles"], s["won"], s["streak"], s["best"]]).is_equal([4, 3, 1, 2])


func test_fifth_name_gives_gems() -> void:
	var p: Profile = Profile.new_profile(1, null)
	var s: Dictionary = HeroBook.state({})
	var ids: Array[String] = BookScreen.heroes().slice(0, 5)
	for i: int in HeroBook.NEED:
		HeroBook.record(s, true, ids)
	for id: String in ids:
		HeroBook.claim(s, id, p)
	assert_int(p.gems).is_equal(HeroBook.GEMS[5])


func test_state_survives_saving_and_garbage() -> void:
	var m: Dictionary = {}
	HeroBook.record(HeroBook.state(m), true, ["arash"])
	assert_dict(HeroBook.state(JSON.parse_string(JSON.stringify(m)))).is_equal(m["book"])
	var s: Dictionary = HeroBook.state({"book": {"wins": {"arash": "x", "rostam": 99}, "claimed": [3, "arash", "arash"], "best": -4}})
	assert_int(HeroBook.wins_of(s, "rostam")).is_equal(HeroBook.NEED)
	assert_array(s["claimed"]).is_equal(["arash"])
	assert_int(s["best"]).is_equal(0)


## هر پهلوان نقاشی دارد و هیچ سربازی در دفتر نیست.
func test_every_page_has_a_painting() -> void:
	assert_int(BookScreen.heroes().size()).is_equal(25)
	for id: String in BookScreen.heroes():
		assert_object(CardLook.tier_art(id, 1, "bg")).is_not_null()
		assert_object(CardLook.tier_art(id, 1, "fg")).is_not_null()
