extends GdUnitTestSuite
## assets/i18n/strings.csv: بارگذاری، کامل بودن کلیدها و پر بودن مقدارها.

const CSV_PATH: String = "res://assets/i18n/strings.csv"
const ROOTS: Array[String] = ["res://src/game", "res://scenes"]
const KEY_RE: String = "^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$"


func _load_csv() -> Dictionary:
	var out: Dictionary = {}
	var f: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_object(f).is_not_null()
	var header: PackedStringArray = f.get_csv_line()
	assert_array(Array(header)).is_equal(["keys", "fa"])
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < 2:
			continue
		assert_bool(out.has(row[0])).is_false()
		out[row[0]] = row[1]
	return out


func _files(dir_path: String, ext: String) -> Array[String]:
	var found: Array[String] = []
	for fname: String in DirAccess.get_files_at(dir_path):
		if fname.get_extension() == ext:
			found.append(dir_path.path_join(fname))
	for sub: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_files(dir_path.path_join(sub), ext))
	return found


func test_csv_has_no_empty_values() -> void:
	var csv: Dictionary = _load_csv()
	assert_int(csv.size()).is_greater(0)
	for key: String in csv:
		assert_str(key).is_not_empty()
		assert_str(csv[key]).is_not_empty()


func test_translation_is_active() -> void:
	var csv: Dictionary = _load_csv()
	for key: String in csv:
		assert_str(tr(key)).is_equal(csv[key])


func test_all_used_keys_exist() -> void:
	var csv: Dictionary = _load_csv()
	var key_re: RegEx = RegEx.create_from_string(KEY_RE)
	var tr_re: RegEx = RegEx.create_from_string("\\btr\\(\"([A-Z0-9_]+)\"\\)")
	var const_re: RegEx = RegEx.create_from_string("\"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)\"")
	var tscn_re: RegEx = RegEx.create_from_string("(?m)^(?:text|title|dialog_text|tooltip_text|placeholder_text) = \"([^\"]*)\"")
	var used: Dictionary = {}
	for root: String in ROOTS:
		for path: String in _files(root, "gd"):
			var src: String = FileAccess.get_file_as_string(path)
			for m: RegExMatch in tr_re.search_all(src):
				used[m.get_string(1)] = path
			for m: RegExMatch in const_re.search_all(src):
				used[m.get_string(1)] = path
		for path: String in _files(root, "tscn"):
			for m: RegExMatch in tscn_re.search_all(FileAccess.get_file_as_string(path)):
				if key_re.search(m.get_string(1)) != null:
					used[m.get_string(1)] = path
	assert_int(used.size()).is_greater(0)
	for key: String in used:
		assert_bool(csv.has(key)).override_failure_message("missing key %s (used in %s)" % [key, used[key]]).is_true()


## بازی بازیکن را «تو» خطاب می‌کند؛ فقط متن رسمی حریم خصوصی در «درباره» با «شما» است.
func test_player_is_addressed_informally() -> void:
	var csv: Dictionary = _load_csv()
	# مرز کلمه، تا «شماره» یا «بکنیدش» اشتباه گرفته نشود.
	var formal: RegEx = RegEx.create_from_string("(^|[\\s،])(شما|کرده‌اید|بگیرید|کنید)($|[\\s،.؛؟])")
	for key: String in csv:
		if key.begins_with("ABOUT_"):
			continue
		assert_object(formal.search(String(csv[key]))).override_failure_message(key).is_null()
