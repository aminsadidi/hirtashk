extends GdUnitTestSuite
## کار ۱۰: همه‌ی مسابقه‌های ضبط‌شده دقیقاً همان وضعیت نهایی و برنده را می‌دهند (قرارداد سرور آینده).

const DIR: String = "res://test/golden/matches"


func test_all_golden_matches_replay_exactly() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(DIR)
	var count: int = 0
	for name: String in files:
		if not name.ends_with(".json"):
			continue
		count += 1
		var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + name))
		var out: Array = GoldenMatch.replay(rec)
		assert_str(out[1]).override_failure_message(name + ": " + str(out[1])).is_empty()
		var s: MatchState = out[0]
		assert_int(s.winner).override_failure_message(name + ": winner").is_equal(int(rec["winner"]))
		assert_str(GoldenMatch.canonical(s.to_dict())).override_failure_message(name + ": final state differs").is_equal(GoldenMatch.canonical(rec["final"]))
	assert_int(count).is_greater_equal(5)
