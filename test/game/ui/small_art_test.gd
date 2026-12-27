extends GdUnitTestSuite
## SmallArt: از فایل نهایی فقط اندازه‌ی نصف به پایین خوانده می‌شود و هر فایل ناجور به نقاشی کامل برمی‌گردد.

const FILE: String = "user://small_art_test.ctex"


func after() -> void:
	DirAccess.remove_absolute(FILE)


## همان شکلی که موتور برای تصویر فشرده با اندازه‌های کوچک‌تر می‌نویسد.
func _write(levels: int, kind: int = 2) -> void:
	var image: Image = Image.create(64, 96, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.6, 0.4, 0.5))
	var f: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	f.store_buffer("GST2".to_ascii_buffer())
	for v: int in [1, 64, 96, 0, 0, 0, 0, 0]:
		f.store_32(v)
	f.store_32(kind)
	f.store_16(64)
	f.store_16(96)
	f.store_32(levels)
	f.store_32(Image.FORMAT_RGBA8)
	for i: int in levels + 1:
		var part: Image = image.duplicate()
		part.resize(maxi(64 >> i, 1), maxi(96 >> i, 1))
		var bytes: PackedByteArray = part.save_webp_to_buffer(true, 0.9)
		f.store_32(bytes.size())
		f.store_buffer(bytes)


func test_the_half_size_and_smaller_are_read() -> void:
	_write(6)
	var small: Image = SmallArt.parse(FileAccess.open(FILE, FileAccess.READ))
	assert_object(small).is_not_null()
	assert_vector(Vector2(small.get_size())).is_equal(Vector2(32, 48))
	assert_bool(small.has_mipmaps()).is_true()
	assert_float(small.get_pixel(10, 10).g).is_equal_approx(0.6, 0.05)


func test_other_files_are_refused() -> void:
	_write(0) # بی‌اندازه‌ی کوچک
	assert_object(SmallArt.parse(FileAccess.open(FILE, FileAccess.READ))).is_null()
	_write(6, 1)
	assert_object(SmallArt.parse(FileAccess.open(FILE, FileAccess.READ))).is_null()
	_write(6)
	var whole: PackedByteArray = FileAccess.get_file_as_bytes(FILE)
	var cut: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	cut.store_buffer(whole.slice(0, whole.size() - 40)) # فایل نیمه‌کاره
	cut.close()
	assert_object(SmallArt.parse(FileAccess.open(FILE, FileAccess.READ))).is_null()
	assert_object(SmallArt.read("res://nothing.png")).is_null()


func test_a_card_always_gets_a_picture() -> void:
	var path: String = CardLook.tier_art_path("rostam", 1, "bg")
	assert_object(SmallArt.texture(path)).is_not_null()
	var cell: CardCell = auto_free(CardCell.new())
	add_child(cell)
	cell.setup(PlayerData.content().cards["rostam"], 1, ThemeDB.fallback_font)
	assert_bool(cell.face.is_processing()).is_false() # کارت ساکن در هر فریم کاری ندارد


func test_a_wide_screen_keeps_the_full_picture() -> void:
	var before: Callable = SmallArt.screen_width
	SmallArt.screen_width = func() -> int: return 1440
	assert_bool(SmallArt.wanted()).is_false()
	SmallArt.screen_width = func() -> int: return 1080
	assert_bool(SmallArt.wanted()).is_true()
	SmallArt.screen_width = before
