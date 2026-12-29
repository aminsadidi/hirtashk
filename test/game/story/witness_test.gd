extends GdUnitTestSuite
## رمز شاهد: پذیرفتن یک‌باره، صبر پس از حدس‌های پشت سر هم، پشت کارت پایان کار و پاک بودن داده از خود رمزها.
## خود رمزها هیچ‌جای پروژه نیستند؛ آزمون با کتاب آزمایشی خودش کار می‌کند.


func before_test() -> void:
	Witness.forget()


func after_test() -> void:
	Witness.forget()


func _data() -> SaveData:
	var d: SaveData = SaveData.new()
	d.player = Profile.new_profile(1, PlayerData.content())
	return d


func _fake_book() -> void:
	Witness._book = {"salt": "s", "look": "back_witness", "witnesses": []}
	for i: int in 2:
		var code: Array[int] = [i, 1, 2, 3]
		(Witness._book["witnesses"] as Array).append({"id": "w%d" % i, "title": "t", "art": "", "pages": [], "hash": Witness.digest(code)})


func test_the_real_book_is_complete_and_holds_no_plain_code() -> void:
	assert_int(Witness.all().size()).is_equal(9)
	var hashes: Array = []
	for w: Dictionary in Witness.all():
		assert_array(w.keys()).contains_exactly_in_any_order(["id", "title", "art", "hash", "pages"])
		assert_int(String(w["hash"]).length()).is_equal(64)
		assert_bool(hashes.has(w["hash"])).is_false()
		hashes.append(w["hash"])
		assert_object(ContentFiles.texture(TaleReader.ART_DIR + String(w["art"]))).is_not_null()
		for page: Dictionary in w["pages"]:
			assert_int(String(page["text"]).length()).is_less_equal(141)
			assert_bool(ContentFiles.has_art(TaleReader.ART_DIR + String(page["back"]))).override_failure_message(page["back"]).is_true()
	assert_object(LookArt.texture(String(Witness.book()["look"]))).is_not_null()
	for k: int in Witness.MARKS:
		assert_object(WitnessScreen.mark_art(k)).is_not_null()


func test_a_code_opens_its_witness_once_and_all_give_the_look() -> void:
	_fake_book()
	var d: SaveData = _data()
	var coins: int = d.player.collection.coins
	assert_dict(Witness.try_code(d, [0, 1, 2, 3], 0)).is_equal({"id": "w0"})
	assert_dict(Witness.try_code(d, [0, 1, 2, 3], 0)).is_equal({"id": "w0", "again": true})
	assert_array(d.player.looks).is_empty()
	assert_dict(Witness.try_code(d, [1, 1, 2, 3], 0)).is_equal({"id": "w1"})
	assert_array(d.player.looks).is_equal(["back_witness"])
	assert_int(d.player.collection.coins).is_equal(coins)
	assert_array(Witness.found(JSON.parse_string(JSON.stringify(d.missions)))).is_equal(["w0", "w1"])


func test_order_matters_and_repeated_guesses_wait() -> void:
	_fake_book()
	var d: SaveData = _data()
	for i: int in Witness.FREE_TRIES:
		assert_int(Witness.wait_left(1000)).is_equal(0)
		assert_dict(Witness.try_code(d, [3, 2, 1, 0], 1000)).is_empty()
	assert_int(Witness.wait_left(1000)).is_equal(Witness.WAIT_MSEC)
	assert_dict(Witness.try_code(d, [0, 1, 2, 3], 2000)).is_empty()
	assert_dict(Witness.try_code(d, [0, 1, 2, 3], 1000 + Witness.WAIT_MSEC)).is_equal({"id": "w0"})
	assert_int(Witness.wait_left(1000 + Witness.WAIT_MSEC)).is_equal(0)


func test_a_broken_save_is_read_gently() -> void:
	for bad: Variant in [null, 3, {"found": "x"}, {"found": [1, "nobody"]}]:
		assert_array(Witness.found({"witness": bad})).is_empty()
