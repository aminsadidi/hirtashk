class_name SmallArt
extends RefCounted
## نقاشی کارت برای جاهایی که کارت کوچک است (شبکه‌ی کارت‌ها و دسته). فایل نهایی بازی هر نقاشی را با همه‌ی اندازه‌های کوچک‌ترش
## دارد؛ این‌جا فقط از نصف اندازه به پایین خوانده می‌شود: یک‌چهارم حافظه، همان تصویری که کارت گرافیک در آن اندازه می‌کشید.
## حافظه‌ی پر یعنی گوشی برنامه‌های دیگر را می‌بندد و کند حس می‌شود.
## اگر فایل به شکل دیگری بود (اجرا در ویرایشگر، بسته‌ی دانلودی) همان نقاشی کامل به کار می‌رود.

const MAGIC: String = "GST2"
const HEAD: int = 36 ## تا نوع داده
const WEBP: int = 2
## روی صفحه‌ی پهن‌تر از این، کارت از نقاشی نصف‌اندازه بزرگ‌تر دیده می‌شود و نقاشی کامل لازم است.
const MAX_SCREEN: int = 1200

static var _kept: Dictionary = {} ## مسیر ← WeakRef؛ تا وقتی کارتی نشانش می‌دهد زنده است
static var screen_width: Callable = func() -> int: return DisplayServer.window_get_size().x


static func wanted() -> bool:
	return int(screen_width.call()) <= MAX_SCREEN


static func texture(path: String) -> Texture2D:
	var small: Texture2D = cached(path)
	if small == null and wanted() and not ContentFiles.has_own(path):
		small = keep(path, read(path))
	return small if small != null else ContentFiles.texture(path)


static func cached(path: String) -> Texture2D:
	var ref: WeakRef = _kept.get(path) as WeakRef
	return ref.get_ref() as Texture2D if ref != null else null


static func keep(path: String, image: Image) -> Texture2D:
	if image == null:
		return null
	var art: ImageTexture = ImageTexture.create_from_image(image)
	_kept[path] = weakref(art)
	return art


## از رشته‌های دیگر هم صدا زده می‌شود. null یعنی این فایل اندازه‌ی کوچک آماده ندارد.
static func read(path: String) -> Image:
	var remap: ConfigFile = ConfigFile.new()
	if remap.load(path + ".import") != OK:
		return null
	var file: FileAccess = FileAccess.open(str(remap.get_value("remap", "path", "")), FileAccess.READ)
	return parse(file) if file != null else null


static func parse(file: FileAccess) -> Image:
	if file.get_length() < HEAD + 16 or file.get_buffer(4).get_string_from_ascii() != MAGIC:
		return null
	file.seek(HEAD)
	if file.get_32() != WEBP:
		return null
	var size: Vector2i = Vector2i(file.get_16(), file.get_16())
	var levels: int = file.get_32()
	file.get_32() # قالب رنگ؛ خود تصویرها هم می‌گویند
	if levels < 1:
		return null
	_skip(file)
	var data: PackedByteArray = []
	var format: Image.Format = Image.FORMAT_RGBA8
	for i: int in levels:
		var length: int = file.get_32()
		var level: Image = Image.new()
		if length <= 0 or length > file.get_length() - file.get_position() or level.load_webp_from_buffer(file.get_buffer(length)) != OK:
			return null
		if i == 0:
			format = level.get_format()
		elif level.get_format() != format:
			level.convert(format)
		data.append_array(level.get_data())
	return Image.create_from_data(maxi(size.x >> 1, 1), maxi(size.y >> 1, 1), true, format, data)


## اندازه‌ی کامل را نخوانده رد می‌کند.
static func _skip(file: FileAccess) -> void:
	var length: int = file.get_32()
	file.seek(file.get_position() + length)
