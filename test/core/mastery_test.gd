extends GdUnitTestSuite
## مهر کارت: فقط با برد جلو می‌رود، هر مهر یک بار خبر می‌دهد و ذخیره‌ی خراب را تاب می‌آورد.


func test_seals_come_at_their_wins_and_once() -> void:
	var m: Dictionary = {}
	var got: Array = []
	for i: int in 80:
		for f: Dictionary in Mastery.record(m, true, ["rostam"]):
			got.append([i + 1, f["rank"]])
	assert_array(got).is_equal([[10, 1], [30, 2], [75, 3]])
	assert_int(Mastery.wins(m, "rostam")).is_equal(80)
	assert_int(Mastery.next_need(80)).is_equal(0)
	assert_int(Mastery.next_need(12)).is_equal(30)


func test_a_loss_changes_nothing_and_old_book_wins_count() -> void:
	var m: Dictionary = {"book": {"wins": {"arash": 3}}}
	assert_array(Mastery.record(m, false, ["arash"])).is_empty()
	assert_int(Mastery.wins(m, "arash")).is_equal(3)
	Mastery.record(m, true, ["arash", 7])
	assert_int(Mastery.wins(m, "arash")).is_equal(4)


func test_the_highest_new_seal_is_told_first() -> void:
	var m: Dictionary = {"mastery": {"kaveh": 9, "rostam": 74.0, "arash": "x"}}
	assert_array(Mastery.record(m, true, ["kaveh", "rostam", "arash"])).is_equal([{"id": "rostam", "rank": 3}, {"id": "kaveh", "rank": 1}])


func test_every_seal_has_words() -> void:
	for r: int in Mastery.NEEDS.size() + 1:
		assert_str(tr("MASTERY_%d" % r)).not_contains("MASTERY")
	var seal: MasterySeal = auto_free(MasterySeal.new())
	for won: int in [0, 10, 30, 75]:
		seal.show_wins(won)
