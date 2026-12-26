extends GdUnitTestSuite
## راه ارتقا: قدم‌ها از سطح کارت‌ها، جایزه‌ی هر منزل یک بار، کارت تازه تا وقتی کارتی کم است.


func _profile() -> Profile:
	return Profile.new_profile(7, PlayerData.content())


func test_new_player_starts_at_zero() -> void:
	var p: Profile = _profile()
	assert_int(UpgradeRoad.walked(p.collection)).is_equal(0)
	assert_dict(UpgradeRoad.next({}, p)).is_equal({"stop": 0, "done": 0, "need": 2, "ready": false, "kind": "card"})
	assert_dict(UpgradeRoad.claim({}, p)).is_empty()


func test_two_first_upgrades_bring_a_new_card_once() -> void:
	var p: Profile = _profile()
	var missions: Dictionary = {}
	p.collection.cards["kaveh"]["level"] = 2
	p.collection.cards["rostam"]["level"] = 2
	var before: int = p.collection.cards.size()
	var got: Dictionary = UpgradeRoad.claim(missions, p)
	assert_int((got["cards"] as Array).size()).is_equal(1)
	assert_bool(got["cards"][0]["new"]).is_true()
	assert_int(p.collection.cards.size()).is_equal(before + 1)
	assert_dict(UpgradeRoad.claim(missions, p)).is_empty()
	assert_int(UpgradeRoad.next(missions, p)["stop"]).is_equal(1)


func test_costlier_upgrades_walk_further() -> void:
	for lv: int in range(3, Collection.MAX_LEVEL + 1):
		assert_int(UpgradeRoad.STEPS[lv]).is_greater(UpgradeRoad.STEPS[lv - 1])
	assert_int(UpgradeRoad.STEPS.size()).is_equal(Collection.MAX_LEVEL + 1)
	var p: Profile = _profile()
	assert_int(UpgradeRoad.steps_of_next(p.collection, "kaveh")).is_equal(1)
	p.collection.cards["kaveh"]["level"] = Collection.MAX_LEVEL
	assert_int(UpgradeRoad.steps_of_next(p.collection, "kaveh")).is_equal(0)


func test_with_every_card_owned_the_card_prize_becomes_coins() -> void:
	var p: Profile = _profile()
	for id: String in p.db.cards:
		p.collection.add_card(id)
		p.collection.cards[id]["level"] = 2
	var coins: int = p.collection.coins
	var got: Dictionary = UpgradeRoad.claim({}, p)
	assert_array(got["cards"]).is_empty()
	assert_int(p.collection.coins).is_equal(coins + UpgradeRoad.COINS_BASE)


func test_common_cards_come_before_rarer_ones() -> void:
	var p: Profile = _profile()
	p.collection.cards["kaveh"]["level"] = 10
	var missions: Dictionary = {}
	var got: Dictionary = UpgradeRoad.claim(missions, p)
	assert_str(p.db.cards[got["cards"][0]["id"]].rarity).is_equal("common")


func test_broken_save_value_is_read_as_zero() -> void:
	assert_int(UpgradeRoad.claimed({"road": "x"})).is_equal(0)
	assert_int(UpgradeRoad.claimed({"road": -4})).is_equal(0)
	assert_int(UpgradeRoad.claimed({"road": 3.0})).is_equal(3)
