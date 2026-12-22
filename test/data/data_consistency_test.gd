extends GdUnitTestSuite
## سازگاری داده‌ها با کد: شناسه‌های ارجاع‌شده وجود دارند و کلیدهای متن پویا تعریف شده‌اند.

var _db: ContentDb = TestFixture.db()


func test_dynamic_text_keys_exist_for_all_commanders_and_letters() -> void:
	for id: String in _db.commanders:
		assert_str(tr("COMMANDER_DESC_" + id.to_upper())).is_not_equal("COMMANDER_DESC_" + id.to_upper())
	for id: String in _db.letters:
		assert_str(tr("LETTER_DESC_" + id.to_upper())).is_not_equal("LETTER_DESC_" + id.to_upper())
	for type: String in ChestSlots.UNLOCK_SECONDS: # هر جایزه نام، تصویر و محتوا دارد
		assert_str(RewardArt.title(type)).is_not_equal("REWARD_" + type.to_upper())
		assert_bool(ResourceLoader.exists(RewardArt.DIR + type + ".webp")).override_failure_message(type).is_true()
		assert_bool(ChestRoll.PACKS.has(type) != ChestRoll.POUCHES.has(type)).override_failure_message(type).is_true()


func test_unlock_tables_reference_existing_content() -> void:
	for row: Array in Unlocks.COMMANDERS:
		assert_bool(_db.commanders.has(row[0])).override_failure_message("commander " + row[0]).is_true()
	for row: Array in Unlocks.LETTERS:
		assert_bool(_db.letters.has(row[0])).override_failure_message("letter " + row[0]).is_true()
	assert_bool(_db.commanders.has(Unlocks.DEFAULT_COMMANDER)).is_true()
	assert_bool(_db.letters.has(Unlocks.DEFAULT_LETTER)).is_true()


func test_starter_and_default_decks_are_valid() -> void:
	assert_int(Profile.STARTER.size()).is_equal(MatchConfig.DECK_SIZE)
	for id: String in Profile.STARTER:
		assert_bool(_db.cards.has(id)).is_true()
	assert_array(Profile.STARTER).is_equal(BotSim.DECK)


func test_every_rarity_in_chest_odds_has_cards() -> void:
	for o: Array in ChestRoll.ODDS:
		assert_array(ChestRoll._ids_of(_db, o[0])).is_not_empty()


func test_weekly_event_locations_exist() -> void:
	for id: String in WeeklyEvent.candidates(_db):
		assert_bool(_db.locations.has(id)).is_true()
	assert_int(WeeklyEvent.candidates(_db).size()).is_greater_equal(MatchConfig.LOCATION_COUNT)
