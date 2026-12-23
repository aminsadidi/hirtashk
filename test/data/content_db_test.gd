extends GdUnitTestSuite

const TMP: String = "user://content_test"


func before_test() -> void:
	for sub: String in ["cards", "locations", "commanders", "letters"]:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [TMP, sub])
		for f: String in DirAccess.get_files_at("%s/%s" % [TMP, sub]):
			DirAccess.remove_absolute("%s/%s/%s" % [TMP, sub, f])


func _write(sub: String, file: String, d: Dictionary) -> void:
	var f: FileAccess = FileAccess.open("%s/%s/%s" % [TMP, sub, file], FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


func _good_card(id: String) -> Dictionary:
	return {"id": id, "name_fa": "تست", "kind": "soldier", "rarity": "common", "era": "myth",
		"cost": 1, "power": 1, "abilities": []}


func _load_tmp() -> ContentDb:
	var db: ContentDb = ContentDb.new()
	db.load_all(TMP + "/cards", TMP + "/locations", TMP + "/commanders")
	return db


func _has_error(db: ContentDb, needle: String) -> bool:
	for e: String in db.errors:
		if needle in e:
			return true
	return false


func test_shipped_data_loads_without_errors() -> void:
	var db: ContentDb = ContentDb.new()
	var errs: Array[String] = db.load_all()
	assert_array(errs).is_empty()
	assert_int(db.cards.size()).is_equal(39)
	assert_int(db.locations.size()).is_equal(12)
	assert_int(db.commanders.size()).is_equal(5)


func test_shipped_letters_load() -> void:
	var db: ContentDb = ContentDb.new()
	assert_array(db.load_all()).is_empty()
	assert_array(db.letters.keys()).contains_exactly_in_any_order(["simorgh_letter", "kaveh_letter", "rostam_letter"])
	assert_str((db.letters["kaveh_letter"] as LetterDef).name_fa).is_equal("نامه‌ی کاوه")
	var simorgh: Dictionary = (db.letters["simorgh_letter"] as LetterDef).farman
	assert_str(simorgh["effect"]).is_equal("add_power")
	assert_int(simorgh["amount"]).is_equal(2)
	for l: LetterDef in db.letters.values():
		assert_dict(LetterDef.from_dict(ContentDb.normalize(JSON.parse_string(JSON.stringify(l.to_dict())))).to_dict()).is_equal(l.to_dict())


func test_bad_and_duplicate_letters_are_reported() -> void:
	_write("letters", "a.json", {"id": "Bad Id", "name_fa": "ن", "farman": {"effect": "x"}})
	_write("letters", "b.json", {"id": "ok_letter", "name_fa": "", "farman": {"effect": "x"}})
	_write("letters", "c.json", {"id": "dup_letter", "name_fa": "ن", "farman": {"effect": "x"}})
	_write("letters", "d.json", {"id": "dup_letter", "name_fa": "ن", "farman": {"effect": "x"}})
	_write("letters", "e.json", {"id": "no_farman", "name_fa": "ن"})
	var db: ContentDb = ContentDb.new()
	db.load_all(ContentDb.CARDS_DIR, ContentDb.LOCATIONS_DIR, ContentDb.COMMANDERS_DIR, TMP + "/letters")
	assert_bool(_has_error(db, "snake_case")).is_true()
	assert_bool(_has_error(db, "name_fa")).is_true()
	assert_bool(_has_error(db, "id تکراری")).is_true()
	assert_bool(_has_error(db, "farman")).is_true()
	assert_array(db.letters.keys()).contains_exactly(["dup_letter"])


func test_shipped_values_match_content_md() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var rostam: CardDef = db.cards["rostam"]
	assert_int(rostam.cost).is_equal(6)
	assert_int(rostam.power).is_equal(10)
	assert_str(rostam.rarity).is_equal("legendary")
	assert_int((db.locations["tange_pars"] as LocationDef).slots).is_equal(3)
	assert_int((db.locations["damavand"] as LocationDef).slots).is_equal(4)


func test_card_dict_roundtrip() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	for c: CardDef in db.cards.values():
		var again: CardDef = CardDef.from_dict(ContentDb.normalize(JSON.parse_string(JSON.stringify(c.to_dict()))))
		assert_dict(again.to_dict()).is_equal(c.to_dict())


func test_location_and_commander_roundtrip() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	for l: LocationDef in db.locations.values():
		assert_dict(LocationDef.from_dict(ContentDb.normalize(JSON.parse_string(JSON.stringify(l.to_dict())))).to_dict()).is_equal(l.to_dict())
	for c: CommanderDef in db.commanders.values():
		assert_dict(CommanderDef.from_dict(ContentDb.normalize(JSON.parse_string(JSON.stringify(c.to_dict())))).to_dict()).is_equal(c.to_dict())


func test_valid_temp_card_loads() -> void:
	_write("cards", "a.json", _good_card("a"))
	_write("locations", "l.json", {"id": "l", "name_fa": "ل", "slots": 4, "rule": {"effect": "x"}})
	_write("commanders", "c.json", {"id": "c", "name_fa": "ف", "farman": {"effect": "x"}})
	var db: ContentDb = _load_tmp()
	assert_array(db.errors).is_empty()
	assert_int(db.cards.size()).is_equal(1)


func test_missing_field() -> void:
	var c: Dictionary = _good_card("a")
	c.erase("power")
	_write("cards", "a.json", c)
	assert_bool(_has_error(_load_tmp(), "power")).is_true()


func test_duplicate_id() -> void:
	_write("cards", "a.json", _good_card("same"))
	_write("cards", "b.json", _good_card("same"))
	var db: ContentDb = _load_tmp()
	assert_bool(_has_error(db, "تکراری")).is_true()
	assert_int(db.cards.size()).is_equal(1)


func test_bad_era_and_cost_and_float() -> void:
	var c: Dictionary = _good_card("a")
	c["era"] = "future"
	c["cost"] = 9
	c["power"] = 1.5
	_write("cards", "a.json", c)
	var db: ContentDb = _load_tmp()
	assert_bool(_has_error(db, "era")).is_true()
	assert_bool(_has_error(db, "cost")).is_true()
	assert_bool(_has_error(db, "power")).is_true()
	assert_int(db.cards.size()).is_equal(0)


func test_bad_trigger_and_kind_rarity_mismatch() -> void:
	var c: Dictionary = _good_card("a")
	c["abilities"] = [{"trigger": "whenever", "effect": "add_power"}]
	c["kind"] = "hero"
	_write("cards", "a.json", c)
	var db: ContentDb = _load_tmp()
	assert_bool(_has_error(db, "trigger")).is_true()
	assert_bool(_has_error(db, "قهرمان")).is_true()


func test_bad_id_and_invalid_json_file() -> void:
	_write("cards", "a.json", _good_card("Bad-Id"))
	var f: FileAccess = FileAccess.open(TMP + "/cards/broken.json", FileAccess.WRITE)
	f.store_string("{not json")
	f = null
	var db: ContentDb = _load_tmp()
	assert_bool(_has_error(db, "snake_case")).is_true()
	assert_bool(_has_error(db, "broken.json")).is_true()


func test_missing_directory_reports_error() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all("res://nope", "res://nope", "res://nope")
	assert_int(db.errors.size()).is_equal(3)


func test_ability_numbers_are_ints_and_serialize_without_decimals() -> void:
	var db: ContentDb = ContentDb.new()
	db.load_all()
	var kaveh: CardDef = db.cards["kaveh"]
	assert_bool(kaveh.abilities[0]["amount"] is int).is_true()
	assert_bool("2.0" in JSON.stringify(kaveh.to_dict())).is_false()


func test_bad_ability_amount_and_target() -> void:
	var c: Dictionary = _good_card("a")
	c["abilities"] = [{"trigger": "on_reveal", "effect": "add_power", "target": 5, "amount": 1.5}]
	_write("cards", "a.json", c)
	var db: ContentDb = _load_tmp()
	assert_bool(_has_error(db, "amount")).is_true()
	assert_bool(_has_error(db, "target")).is_true()


func test_bad_location_trigger() -> void:
	_write("locations", "l.json", {"id": "l", "name_fa": "ل", "slots": 4, "rule": {"trigger": "bond", "effect": "x"}})
	assert_bool(_has_error(_load_tmp(), "trigger")).is_true()


func test_broken_card_gives_exactly_expected_errors() -> void:
	var c: Dictionary = _good_card("a")
	c["era"] = "future"
	_write("cards", "a.json", c)
	var db: ContentDb = _load_tmp()
	var card_errors: int = 0
	for e: String in db.errors:
		if "a.json" in e:
			card_errors += 1
	assert_int(card_errors).is_equal(1)


func test_story_only_must_be_bool() -> void:
	var ok: Dictionary = {"id": "l", "name_fa": "ل", "slots": 4, "story_only": true, "rule": {"effect": "x"}}
	assert_array(ContentDb.validate_location(ok)).is_empty()
	ok["story_only"] = "yes"
	assert_array(ContentDb.validate_location(ok)).is_not_empty()
