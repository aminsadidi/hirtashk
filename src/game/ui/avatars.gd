class_name Avatars
extends RefCounted
## چهره‌هایی که بازیکن برای خودش برمی‌دارد: چهار فرمانده و دوازده نقاشی assets/art/avatars/<id>.webp.
## شناسه‌ی خالی یا ناشناس (نسخه‌ی تازه‌تر بازیِ حریف) یعنی هنوز چهره‌ای ندارد.

const DIR: String = "res://assets/art/avatars/"
const DEFAULT: String = "hirtashk"
const COMMANDERS: Array[String] = ["hirtashk", "gordafarid", "zal", "artemisia"]
const FACES: Array[String] = ["bowyer", "wheat", "diver", "spinner", "piper", "tea", "dotar", "loom", "binder", "dyer", "shepherd", "felt"]


static func ids() -> Array[String]:
	return COMMANDERS + FACES


static func has(id: String) -> bool:
	return COMMANDERS.has(id) or FACES.has(id)


## تصویر چهره؛ خالی یا ناشناس = null.
static func texture(id: String) -> Texture2D:
	if not has(id):
		return null
	var dir: String = CommanderMedallion.PORTRAIT_DIR if COMMANDERS.has(id) else DIR
	return load(dir + id + ".webp") as Texture2D
