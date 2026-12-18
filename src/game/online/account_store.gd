class_name AccountStore
extends RefCounted
## حساب مهمان سرور روی دستگاه (user://account.json): pid و secret برای hello، آخرین پروفایل برای نمایش آفلاین و زمان آخرین پشتیبان ابری.
## هیچ داده‌ی شخصی ندارد؛ نام را سرور می‌سازد.

const DEFAULT_PATH: String = "user://account.json"
const PROFILE_KEYS: Array[String] = ["name", "rating", "wins", "losses", "draws"]

var path: String = DEFAULT_PATH
var pid: String = ""
var secret: String = ""
## {name, rating, wins, losses, draws}؛ خالی = هنوز پروفایلی دریافت نشده.
var profile: Dictionary = {}
## زمان (ثانیه‌ی یونیکس) آخرین پشتیبان ابری موفق؛ ۰ = هیچ‌وقت.
var backup_at: int = 0


## فایل را می‌خواند؛ ناموجود یا خراب = حساب خالی (هیچ‌وقت خطا نمی‌دهد).
static func load_from(file_path: String = DEFAULT_PATH) -> AccountStore:
	var account: AccountStore = AccountStore.new()
	account.path = file_path
	if not FileAccess.file_exists(file_path):
		return account
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not d is Dictionary:
		return account
	var data: Dictionary = d
	if data.get("pid") is String and data.get("secret") is String:
		account.pid = data["pid"]
		account.secret = data["secret"]
	account.profile = clean_profile(data.get("profile"))
	var at: Variant = data.get("backup_at")
	account.backup_at = int(at) if at is float or at is int else 0
	return account


## فقط کلیدهای شناخته‌شده با نوع درست (نام رشته، بقیه عدد صحیح)؛ ورودی خراب = {}.
static func clean_profile(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var src: Dictionary = raw
	var out: Dictionary = {}
	for key: String in PROFILE_KEYS:
		var value: Variant = src.get(key)
		if key == "name":
			if not value is String:
				return {}
			out[key] = String(value).substr(0, 40)
		else:
			out[key] = int(value) if value is float or value is int else 0
	return out


func has_credentials() -> bool:
	return not pid.is_empty() and not secret.is_empty()


## حساب دیگر = پشتیبان و پروفایل قبلی دیگر مال این حساب نیست.
func set_credentials(new_pid: String, new_secret: String) -> void:
	if new_pid != pid:
		backup_at = 0
		profile = {}
	pid = new_pid
	secret = new_secret


func save() -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"pid": pid, "secret": secret, "profile": profile, "backup_at": backup_at}))
	return OK
