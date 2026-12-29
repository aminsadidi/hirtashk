class_name LookArt
extends RefCounted
## نقش پشت کارت و فرش میدان (assets/art/looks) و آنچه بازیکن همین حالا گذاشته است.

const DIR: String = "res://assets/art/looks/"

## "?" = هنوز از ذخیره خوانده نشده.
static var _worn: Dictionary[String, String] = {"back": "?", "board": "?"}


static func worn(kind: String) -> String:
	if _worn[kind] == "?":
		var player: Profile = PlayerData.load().player
		for k: String in Looks.KINDS:
			_worn[k] = Looks.worn(player, k)
	return _worn[kind]


static func set_worn(kind: String, id: String) -> void:
	_worn[kind] = id


static func forget() -> void:
	for k: String in Looks.KINDS:
		_worn[k] = "?"


static func texture(id: String) -> Texture2D:
	return load(DIR + id + ".webp") as Texture2D if id != "" and ResourceLoader.exists(DIR + id + ".webp") else null


## نقش روی پشت همین کارت؛ ماده‌ی ساده دست نمی‌خورد اگر بازیکن چیزی نگذاشته باشد.
static func dress(material: ShaderMaterial, id: String) -> void:
	var art: Texture2D = texture(id)
	material.set_shader_parameter("has_art", art != null)
	if art != null:
		material.set_shader_parameter("art_texture", art)


static func title(id: String) -> String:
	return TranslationServer.translate("LOOK_" + id.to_upper()) if id != "" else String(TranslationServer.translate("LOOK_PLAIN"))


## تصویر کوچک برای کاشی جایزه و فروشگاه. فرش میدان تکرار می‌شود تا مثل خود میدان دیده شود.
static func picture(id: String, size: Vector2) -> Control:
	if id == "back":
		var plain: ColorRect = ColorRect.new()
		plain.material = CardLook.face_material("epic", "", "", true, true)
		plain.custom_minimum_size = size
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return plain
	if id == "board":
		var bare: ColorRect = ColorRect.new()
		bare.color = Color(0.13, 0.14, 0.42)
		bare.custom_minimum_size = size
		bare.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return bare
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture(id)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if Looks.kind_of(id) == "back" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.clip_contents = true
	rect.custom_minimum_size = size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
