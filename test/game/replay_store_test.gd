extends GdUnitTestSuite
## فایل بازپخش آسیب‌دیده بازی را نمی‌خواباند و نوشتن ناتمام نبردهای قبلی را پاک نمی‌کند.

const PATH: String = "user://replay_store_test.dat"


func before_test() -> void:
	ReplayStore.path = PATH
	DirAccess.remove_absolute(PATH)


func after_test() -> void:
	DirAccess.remove_absolute(PATH)
	ReplayStore.path = "user://replays.dat"


func _entry(margin: Variant) -> Dictionary:
	return {"winner": 0, "margin": margin, "at": 5, "final": {}, "frames": [{"state": {}, "moves": [], "events": []}]}


func test_an_entry_with_a_broken_number_is_skipped() -> void:
	ReplayStore.add(_entry(3))
	ReplayStore.add(_entry("3"))
	ReplayStore.add(_entry(null))
	assert_int(ReplayStore.all().size()).is_equal(1)


func test_a_file_cut_in_the_middle_reads_as_empty() -> void:
	ReplayStore.add(_entry(3))
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("GCPF")
	f.close()
	assert_array(ReplayStore.all()).is_empty()
	ReplayStore.add(_entry(4))
	assert_int(ReplayStore.all().size()).is_equal(1)


func test_nothing_temporary_is_left_behind() -> void:
	ReplayStore.add(_entry(3))
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()
