extends GdUnitTestSuite
## متن فرمان فرمانده‌ها و نامه‌ها باید با داده‌ی واقعی موتور (data/commanders، data/letters) بخواند.

var _db: ContentDb


func before_test() -> void:
	_db = PlayerData.content()


## همه‌ی عددهای مهم فرمان (مقدار، سقف هزینه، شمار نوبت) باید در متن باشند.
func _assert_text_matches(text: String, ab: Dictionary) -> void:
	assert_str(text).is_not_empty()
	if ab["effect"] == "add_power":
		assert_str(text).contains(Fa.digits(ab["amount"]))
		assert_str(text).contains("دائمی")
		var cond: Dictionary = ab.get("condition", {})
		if cond.has("cost_max"):
			assert_str(text).contains("هزینه‌ی " + Fa.digits(cond["cost_max"]))
		if cond.get("era", "") == "myth":
			assert_str(text).contains("اسطوره‌ای")
		if cond.get("kind", "") == "hero":
			assert_str(text).contains("قهرمان")
		if ab["target"] == "chosen_card_mine":
			assert_str(text).contains("انتخاب")
		else:
			assert_str(text).contains("همه‌ی")
	if ab["effect"] == "hide_card":
		assert_str(text).contains("حریف").contains("دو نوبت بعد") # همین نوبت + دو نوبت (hidden_until = turn + 2)
	if ab["effect"] == "move":
		assert_str(text).contains("سنگر دیگری")


func test_every_commander_text_matches_its_farman() -> void:
	for id: String in _db.commanders:
		var def: CommanderDef = _db.commanders[id]
		if id == "hirtashk":
			continue # فرمانش را نامه می‌دهد
		_assert_text_matches(tr("COMMANDER_DESC_" + id.to_upper()), def.farman)
		_assert_text_matches(tr("FARMAN_DESC_" + id.to_upper()), def.farman)


func test_every_letter_text_matches_its_farman() -> void:
	for id: String in _db.letters:
		_assert_text_matches(tr("LETTER_DESC_" + id.to_upper()), (_db.letters[id] as LetterDef).farman)


func test_hirtashk_default_farman_text_matches() -> void:
	_assert_text_matches(tr("FARMAN_DESC_HIRTASHK"), _db.commanders["hirtashk"].farman)


func test_hirtashk_row_explains_the_equipped_letter() -> void:
	var data: SaveData = SaveData.new()
	data.story_khan = 7
	data.letter = "kaveh_letter"
	var text: String = CommanderText.describe("hirtashk", data)
	assert_str(text).contains(tr("LETTER_DESC_KAVEH_LETTER"))
	data.letter = "rostam_letter"
	assert_str(CommanderText.describe("hirtashk", data)).contains(tr("LETTER_DESC_ROSTAM_LETTER"))


func test_battle_description_follows_the_letter_used_in_the_match() -> void:
	var session: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"], null, [], ["kaveh_letter", ""])
	assert_str(FarmanBar.description(session)).contains(tr("LETTER_DESC_KAVEH_LETTER"))
	var plain: MatchSession = MatchSession.start(7, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"])
	assert_str(FarmanBar.description(plain)).contains(tr("FARMAN_DESC_HIRTASHK"))


func test_when_text_exists_for_players() -> void:
	assert_str(tr("FARMAN_WHEN")).contains("یک بار")
