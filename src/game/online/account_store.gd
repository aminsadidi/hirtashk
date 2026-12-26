class_name AccountStore
extends RefCounted
## حساب مهمان سرور روی دستگاه (user://account.json): pid و secret برای hello، آخرین پروفایل برای نمایش آفلاین و زمان آخرین پشتیبان ابری.
## نام را سرور می‌سازد، مگر اینکه بازیکن خودش نامی انتخاب کند.

const DEFAULT_PATH: String = "user://account.json"
const PROFILE_KEYS: Array[String] = ["name", "rating", "wins", "losses", "draws"]

var path: String = DEFAULT_PATH
var pid: String = ""
var secret: String = ""
## {name, rating, wins, losses, draws}؛ خالی = هنوز پروفایلی دریافت نشده.
var profile: Dictionary = {}
## زمان (ثانیه‌ی یونیکس) آخرین پشتیبان ابری موفق؛ ۰ = هیچ‌وقت.
var backup_at: int = 0
## پیشرفت از این پس خودش در ابر ذخیره شود (بازیکن کد بازیابی گرفته یا با کد وارد شده).
var auto_backup: bool = false
## md5 آخرین پشتیبانی که سرور تأییدش کرد.
var backup_hash: String = ""
## با کد وارد شده ولی پیشرفتش هنوز روی این دستگاه ننشسته (مثلاً اینترنت وسط کار قطع شد).
var restore_pending: bool = false
## زمان شروع «ورود با گوگل» (ثانیه‌ی یونیکس) تا وقتی تمام شود؛ ۰ = در جریان نیست.
var google_started: int = 0
## اعتبارنامه‌ی پروفایلی که سرور دیگر نشناخت و با پروفایل تازه عوض شد؛ برای دیدن/بازگرداندن دستی، نه ورود خودکار.
var prev_pid: String = ""
var prev_secret: String = ""
## دست‌کم یک دوست دارد؛ خانه بیشتر سر می‌زند تا دعوت به نبرد را ببیند.
var has_friends: bool = false
## چهره‌ی بازیکن (Avatars)؛ خالی = هنوز انتخاب نکرده.
var avatar: String = ""
## چهره روی گوشی عوض شده و سرور هنوز نمی‌داند.
var avatar_pending: bool = false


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
	if data.get("prev_pid") is String and data.get("prev_secret") is String:
		account.prev_pid = data["prev_pid"]
		account.prev_secret = data["prev_secret"]
	account.profile = clean_profile(data.get("profile"))
	var at: Variant = data.get("backup_at")
	account.backup_at = int(at) if at is float or at is int else 0
	account.has_friends = data.get("has_friends") is bool and data["has_friends"]
	account.avatar = data["avatar"] if data.get("avatar") is String and Avatars.has(data["avatar"]) else ""
	account.avatar_pending = data.get("avatar_pending") is bool and data["avatar_pending"]
	account.google_started = Lenient.int_or(data.get("google_started"), 0)
	account.auto_backup = data.get("auto_backup") is bool and data["auto_backup"]
	account.restore_pending = data.get("restore_pending") is bool and data["restore_pending"]
	account.backup_hash = data["backup_hash"] if data.get("backup_hash") is String else ""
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
	out["account"] = src.get("account") is bool and src["account"]
	out["google"] = src.get("google") is bool and src["google"]
	out["named"] = src.get("named") is bool and src["named"]
	# لیگ فصلی (سرور قدیمی نمی‌فرستد)
	out["season_games"] = Lenient.int_or(src.get("season_games"), 0)
	out["peak"] = Lenient.int_or(src.get("peak"), out["rating"])
	if src.get("season") is String:
		out["season"] = String(src["season"]).substr(0, 10)
	var last: Variant = src.get("last_season")
	if last is Dictionary and (last as Dictionary).get("season") is String and (last as Dictionary).get("league") is String:
		out["last_season"] = {"season": String(last["season"]).substr(0, 10), "league": String(last["league"]).substr(0, 20)}
	return out


## چهره‌ای که سرور برای این حساب دارد (مثلاً بعد از ورود روی گوشی تازه)؛ انتخابِ نفرستاده‌ی همین گوشی مقدم است.
func adopt_avatar(raw: Variant) -> void:
	if avatar_pending or not raw is Dictionary:
		return
	var id: Variant = (raw as Dictionary).get("avatar")
	if id is String and Avatars.has(id):
		avatar = id


func has_credentials() -> bool:
	return not pid.is_empty() and not secret.is_empty()


## حساب دیگر = پشتیبان و پروفایل قبلی دیگر مال این حساب نیست.
func set_credentials(new_pid: String, new_secret: String) -> void:
	if new_pid != pid:
		if has_credentials():
			prev_pid = pid
			prev_secret = secret
		backup_at = 0
		auto_backup = false
		backup_hash = ""
		restore_pending = false
		profile = {}
		has_friends = false
		avatar_pending = false
	pid = new_pid
	secret = new_secret


## حساب از سرور پاک شد: هیچ نشانی از آن روی گوشی هم نمی‌ماند. پیشرفت بازی فایل دیگری است و دست نمی‌خورد.
func clear() -> void:
	set_credentials("", "")
	prev_pid = ""
	prev_secret = ""
	google_started = 0
	avatar = ""
	save()


## اول در فایل موقت می‌نویسد و بعد جایگزین می‌کند؛ قطع برق/بستن اپ وسط نوشتن secret را از بین نمی‌برد.
func save() -> Error:
	var text: String = JSON.stringify({"pid": pid, "secret": secret, "profile": profile, "backup_at": backup_at, "auto_backup": auto_backup, "backup_hash": backup_hash, "restore_pending": restore_pending, "google_started": google_started, "has_friends": has_friends, "avatar": avatar, "avatar_pending": avatar_pending, "prev_pid": prev_pid, "prev_secret": prev_secret})
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	f.close()
	if DirAccess.rename_absolute(tmp, path) == OK:
		return OK
	DirAccess.remove_absolute(tmp)
	var direct: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if direct == null:
		return FileAccess.get_open_error()
	direct.store_string(text)
	return OK
