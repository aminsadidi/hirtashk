extends GdUnitTestSuite
## کد دسته: رفت و برگشت، متن دور کد، و کد خراب.


func test_every_card_has_a_fixed_place() -> void:
	var ids: Array = PlayerData.content().cards.keys()
	assert_array(DeckCode.ORDER).contains_exactly_in_any_order(ids)
	# جاهای قدیمی نباید جابه‌جا شوند؛ کارت تازه آخر می‌آید
	assert_str(DeckCode.encode(Profile.STARTER)).is_equal("HT-2R43-2V02-T")


func test_round_trip_for_random_decks() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 300:
		var pool: Array[String] = DeckCode.ORDER.duplicate()
		var deck: Array[String] = []
		while deck.size() < 12:
			deck.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		assert_array(DeckCode.decode(DeckCode.encode(deck))).contains_exactly_in_any_order(deck)


func test_code_is_found_inside_a_message_and_in_small_letters() -> void:
	var code: String = DeckCode.encode(Profile.STARTER)
	assert_array(DeckCode.decode("سلام! دسته‌ی من: %s ببین خوبه؟" % code)).has_size(12)
	assert_array(DeckCode.decode(code.to_lower())).has_size(12)


func test_one_wrong_letter_is_never_accepted() -> void:
	var code: String = DeckCode.encode(Profile.STARTER)
	for i: int in range(3, code.length()):
		if code[i] == "-":
			continue
		for c: String in DeckCode.ALPHABET:
			if c != code[i]:
				assert_array(DeckCode.decode(code.substr(0, i) + c + code.substr(i + 1))).is_empty()


func test_junk_is_refused() -> void:
	for text: String in ["", "HT", "HT-", "HT-0", "سلام", "HT-0000-0000-0", "HT-" + "Z".repeat(500), DeckCode.encode(["arash"])]:
		assert_array(DeckCode.decode(text)).is_empty()
	assert_str(DeckCode.encode(["no_such_card"])).is_empty()
