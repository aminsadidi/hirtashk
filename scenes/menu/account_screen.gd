class_name AccountScreen
extends SubScreen
## «حساب من»: پروفایل مهمان سرور، کد بازیابی، ورود با کد، پشتیبان ابری و بازیابی آن. بدون اینترنت فقط پروفایل ذخیره‌شده را نشان می‌دهد و بازی آفلاین کار می‌کند.

const LEADERBOARD_SCENE: String = "res://scenes/menu/leaderboard_screen.tscn"
const CODE_LENGTH: int = 12
const AVATAR_SIDE: float = 104.0
const AVATAR_COMMANDER: String = "hirtashk"
const NAME_FONT: int = 32
## سقف پشتیبان (بایت UTF-8) طبق docs/online-protocol.md.
const MAX_BLOB_BYTES: int = 65536
const ERROR_KEYS: Dictionary = {
	"bad_code": "ACCOUNT_ERR_BAD_CODE", "rate_limited": "ACCOUNT_ERR_LIMIT", "too_large": "ACCOUNT_ERR_TOO_BIG",
	"bad_version": "ACCOUNT_ERR_VERSION", "too_many_connections": "ACCOUNT_ERR_LIMIT", "server_full": "ACCOUNT_ERR_FULL",
}

## تست‌ها قبل از add_child یک کلاینت با انتقال جعلی می‌دهند.
var client: OnlineClient
var save_path: String = StoryRun.save_path
## بعد از بازیابی موفق پشتیبان به منو برمی‌گردد تا از ذخیره‌ی تازه بار شود (تست خاموشش می‌کند).
var leave_after_restore: bool = true
## پس از welcome true؛ با قطع اتصال false.
var online: bool = false

var _confirm_action: Callable
var _restore_blob: String = ""

@onready var _name: Label = %NameLabel
@onready var _rating: Label = %RatingLabel
@onready var _record: Label = %RecordLabel
@onready var _status: Label = %StatusLabel
@onready var _recovery_button: Button = %RecoveryButton
@onready var _recovery_panel: PanelContainer = %RecoveryPanel
@onready var _code_edit: LineEdit = %CodeEdit
@onready var _copy_button: Button = %CopyButton
@onready var _recover_button: Button = %RecoverButton
@onready var _recover_panel: PanelContainer = %RecoverPanel
@onready var _recover_edit: LineEdit = %RecoverEdit
@onready var _recover_enter: Button = %RecoverEnterButton
@onready var _backup_button: Button = %BackupButton
@onready var _backup_label: Label = %BackupLabel
@onready var _restore_button: Button = %RestoreButton
@onready var _leaderboard_button: Button = %LeaderboardButton
@onready var _back_button: Button = %BackButton
@onready var _overlay: Control = %ConfirmOverlay
@onready var _confirm_label: Label = %ConfirmLabel
@onready var _confirm_yes: Button = %ConfirmYes
@onready var _confirm_no: Button = %ConfirmNo


func _ready() -> void:
	TapScroll.pass_through(get_node("Column/Scroll") as ScrollContainer)
	_add_avatar()
	_recovery_button.pressed.connect(_on_recovery_pressed)
	_copy_button.pressed.connect(_copy_code)
	_recover_button.pressed.connect(_toggle_recover)
	_recover_enter.pressed.connect(_on_recover_enter)
	_backup_button.pressed.connect(_on_backup_pressed)
	_restore_button.pressed.connect(_on_restore_pressed)
	_leaderboard_button.pressed.connect(_open_leaderboard)
	_back_button.pressed.connect(go_back)
	_confirm_yes.pressed.connect(_on_confirm_yes)
	_confirm_no.pressed.connect(_overlay.hide)
	for button: Button in [_recovery_button, _copy_button, _recover_button, _recover_enter, _backup_button, _restore_button, _leaderboard_button, _back_button, _confirm_yes, _confirm_no]:
		UiMotion.add_press_bounce(button)
	if client == null:
		client = OnlineClient.new()
		add_child(client)
	client.load_account()
	client.welcomed.connect(_on_welcomed)
	client.profile_updated.connect(_show_profile)
	client.recovery_received.connect(_on_recovery)
	client.recovered.connect(_on_recovered)
	client.backup_saved.connect(_on_backup_saved)
	client.restore_received.connect(_on_restore)
	client.error_received.connect(_on_error)
	client.connection_failed.connect(_go_offline)
	client.connection_lost.connect(_go_offline)
	_show_profile()
	_show_backup_time()
	if client.url.is_empty():
		_go_offline()
	else:
		_set_online(false)
		_status.text = tr("ACCOUNT_CONNECTING")
		client.connect_to_server()
	UiMotion.play_intro([%Title, _back_button])


## مدال هیرتاشک کنار نام و امتیاز، تا کارت هویت بازیکن چهره داشته باشد.
func _add_avatar() -> void:
	var box: Control = _name.get_parent()
	var panel: Node = box.get_parent()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.remove_child(box)
	panel.add_child(row)
	var avatar: CommanderMedallion = CommanderMedallion.make(AVATAR_SIDE)
	avatar.name = "Avatar"
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.set_commander(AVATAR_COMMANDER)
	(avatar.material as ShaderMaterial).set_shader_parameter("ready", 0.0) # هاله‌ی «فرمان آماده» این‌جا معنا ندارد
	_name.add_theme_font_size_override("font_size", NAME_FONT)
	row.add_child(avatar)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(box)


func _set_online(value: bool) -> void:
	online = value
	for button: Button in [_recovery_button, _recover_button, _recover_enter, _backup_button, _restore_button, _leaderboard_button]:
		button.disabled = not value


func _go_offline() -> void:
	_set_online(false)
	if _status.text not in [tr("ACCOUNT_ERR_VERSION"), tr("ACCOUNT_ERR_FULL")]:
		_status.text = tr("ACCOUNT_OFFLINE")


func _on_welcomed() -> void:
	_set_online(true)
	_status.text = ""
	_show_profile()


## پروفایل ذخیره‌شده (آفلاین هم کار می‌کند).
func _show_profile() -> void:
	var p: Dictionary = client.account.profile
	if p.is_empty():
		_name.text = tr("ACCOUNT_NO_PROFILE")
		_rating.text = ""
		_record.text = ""
	else:
		_name.text = tr("ACCOUNT_NAME_FMT") % p["name"]
		_rating.text = tr("ACCOUNT_RATING_FMT") % Fa.digits(p["rating"])
		_record.text = tr("ACCOUNT_RECORD_FMT") % [Fa.digits(p["wins"]), Fa.digits(p["losses"]), Fa.digits(p["draws"])]
	_rating.visible = not p.is_empty()
	_record.visible = not p.is_empty()


func _show_backup_time() -> void:
	var at: int = client.account.backup_at
	_backup_label.text = tr("ACCOUNT_BACKUP_AT_FMT") % format_time(at) if at > 0 else tr("ACCOUNT_BACKUP_NONE")


## تاریخ میلادی و ساعت تهران با رقم فارسی: ۲۰۲۶-۱۲-۱۷ ۱۴:۰۵.
static func format_time(unix: int) -> String:
	var t: Dictionary = Time.get_datetime_dict_from_unix_time(unix + DayClock.TEHRAN_OFFSET)
	return Fa.digits("%04d-%02d-%02d %02d:%02d" % [t["year"], t["month"], t["day"], t["hour"], t["minute"]])


func _on_error(code: String, _text: String) -> void:
	_status.text = tr(ERROR_KEYS.get(code, "ACCOUNT_ERR_GENERIC"))
	if code == "bad_version" or code == "server_full" or code == "too_many_connections":
		_set_online(false) # سرور اتصال را می‌بندد؛ پیام علت نباید با «آفلاین» جایگزین شود


# --- کد بازیابی ---

func _on_recovery_pressed() -> void:
	client.send({"t": "get_recovery"})


func _on_recovery(code: String) -> void:
	_code_edit.text = code
	_recovery_panel.show()
	_status.text = ""


func _copy_code() -> void:
	DisplayServer.clipboard_set(_code_edit.text)
	_status.text = tr("ACCOUNT_COPIED")


# --- ورود با کد ---

func _toggle_recover() -> void:
	_recover_panel.visible = not _recover_panel.visible
	if _recover_panel.visible:
		_recover_edit.grab_focus()


## حروف و رقم‌ها به‌صورت بزرگ؛ خط تیره و فاصله حذف می‌شود.
static func normalize_code(text: String) -> String:
	var out: String = ""
	for ch: String in text.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


func _on_recover_enter() -> void:
	var code: String = normalize_code(_recover_edit.text)
	if code.length() != CODE_LENGTH:
		_status.text = tr("ACCOUNT_ERR_BAD_CODE")
		return
	_ask(tr("ACCOUNT_RECOVER_CONFIRM"), func() -> void: client.send({"t": "recover", "code": code}))


func _on_recovered() -> void:
	_recover_panel.hide()
	_recover_edit.text = ""
	_recovery_panel.hide()
	_code_edit.text = ""
	_status.text = tr("ACCOUNT_RECOVERED")
	_show_backup_time()


# --- پشتیبان ابری ---

## متن کامل فایل ذخیره‌ی فعلی (همان چیزی که SaveStore می‌نویسد).
func current_blob() -> String:
	var data: SaveData = PlayerData.load(save_path)
	data.profile = data.player.to_dict()
	return JSON.stringify(data.to_dict())


func _on_backup_pressed() -> void:
	var blob: String = current_blob()
	if blob.to_utf8_buffer().size() > MAX_BLOB_BYTES:
		_status.text = tr("ACCOUNT_ERR_TOO_BIG")
		return
	client.send({"t": "backup", "blob": blob})


func _on_backup_saved(_at: int) -> void:
	_status.text = tr("ACCOUNT_BACKUP_DONE")
	_show_backup_time()


func _on_restore_pressed() -> void:
	client.send({"t": "restore"})


func _on_restore(blob: Variant, at: int) -> void:
	if not blob is String:
		_status.text = tr("ACCOUNT_NO_BACKUP")
		return
	_restore_blob = blob
	_ask(tr("ACCOUNT_RESTORE_CONFIRM_FMT") % format_time(at), _apply_restore)


## متن پشتیبان را با همان مهاجرت و اعتبارسنجی SaveStore/PlayerData می‌خواند؛ null اگر معتبر نباشد.
static func parse_backup(blob: String) -> SaveData:
	var d: Variant = JSON.parse_string(blob)
	if not d is Dictionary:
		return null
	var migrated: Dictionary = SaveStore.migrate(d)
	if migrated.is_empty():
		return null
	var data: SaveData = SaveData.from_dict(migrated)
	return data if PlayerData.profile_ok(data.profile) else null


## فقط پشتیبان معتبر نوشته می‌شود؛ SaveStore.save نسخه‌ی فعلی را به «.bak» می‌برد.
func _apply_restore() -> void:
	var data: SaveData = parse_backup(_restore_blob)
	if data == null:
		_status.text = tr("ACCOUNT_ERR_RESTORE_BAD")
		return
	if SaveStore.save(data, save_path) != OK:
		_status.text = tr("ACCOUNT_ERR_RESTORE_WRITE")
		return
	_status.text = tr("ACCOUNT_RESTORE_DONE")
	if leave_after_restore:
		go_back()


# --- تأیید ---

func _ask(text: String, action: Callable) -> void:
	_confirm_label.text = text
	_confirm_action = action
	_overlay.show()


func _on_confirm_yes() -> void:
	_overlay.hide()
	if _confirm_action.is_valid():
		_confirm_action.call()
	_confirm_action = Callable()


func _open_leaderboard() -> void:
	_leave()
	LeaderboardScreen.back_scene = "res://scenes/menu/account_screen.tscn"
	ScreenTransition.go(get_tree(), LEADERBOARD_SCENE)


func _leave() -> void:
	if is_instance_valid(client):
		client.disconnect_from_server()


func go_back() -> void:
	_leave()
	super.go_back()
