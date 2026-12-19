extends GdUnitTestSuite
## MissionEmblem: هر مأموریت روزانه نقش خودش را دارد و ناشناخته‌ها نقش کارت.


func test_every_mission_has_a_glyph() -> void:
	for def: Dictionary in Missions.POOL:
		assert_str(MissionEmblem.glyph_of(def["id"])).is_not_empty()
	assert_str(MissionEmblem.glyph_of("win2")).is_equal("swords")
	assert_str(MissionEmblem.glyph_of("rajaz_win")).is_equal("banner")
	assert_str(MissionEmblem.glyph_of("unknown")).is_equal("cards")
