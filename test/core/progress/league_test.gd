extends GdUnitTestSuite
## لیگ: رده‌ها همان جدول سرورند، جایزه‌ی هر فصل یک بار پرداخت می‌شود و داده‌ی خراب بی‌اثر است.


func _p(season: String, league: String) -> Dictionary:
	return {"rating": 1000, "last_season": {"season": season, "league": league}}


func test_ranks_match_the_server_table() -> void:
	var got: Array = [0, 999, 1000, 1099, 1100, 1250, 1400, 1600, 3000].map(func(r: int) -> String: return League.RANKS[League.index_of(r)]["id"])
	assert_array(got).is_equal(["clay", "clay", "copper", "copper", "silver", "gold", "lapis", "simorgh", "simorgh"])


func test_each_season_is_paid_once_and_older_ones_never() -> void:
	var p: Profile = Profile.new_profile(1, null)
	var m: Dictionary = {}
	assert_str(League.pay(_p("1405-10", "gold"), m, p)["season"]).is_equal("1405-10")
	assert_int(p.gems).is_equal(4)
	assert_dict(League.pay(_p("1405-10", "gold"), m, p)).is_empty()
	assert_dict(League.pay(_p("1405-09", "simorgh"), m, p)).is_empty()
	assert_dict(League.pay(_p("1406-01", "clay"), m, p)).is_not_empty()
	assert_int(p.gems).is_equal(4)


func test_broken_profiles_pay_nothing() -> void:
	for bad: Dictionary in [{}, {"last_season": null}, {"last_season": {"season": 3}}, _p("1405-10", "wood")]:
		assert_dict(League.due(bad, {})).is_empty()
	assert_dict(League.due(_p("1405-10", "gold"), {"league_paid": 5})).is_not_empty()


func test_every_rank_has_a_medal_and_a_name() -> void:
	for rank: Dictionary in League.RANKS:
		assert_object(LeagueCard.medal_art(rank["id"])).is_not_null()
		assert_str(tr("LEAGUE_%s" % String(rank["id"]).to_upper())).starts_with("رده‌ی")


func test_account_keeps_league_fields_and_drops_garbage() -> void:
	var raw: Dictionary = {"name": "x", "rating": 1120.0, "peak": 1180.0, "season": "1405-10", "season_games": 6.0, "last_season": {"season": "1405-09", "league": "gold"}}
	var p: Dictionary = AccountStore.clean_profile(raw)
	assert_array([p["peak"], p["season_games"], p["last_season"]["league"]]).is_equal([1180, 6, "gold"])
	p = AccountStore.clean_profile({"name": "x", "rating": 1120, "peak": "a", "last_season": [1]})
	assert_int(p["peak"]).is_equal(1120)
	assert_bool(p.has("last_season")).is_false()
