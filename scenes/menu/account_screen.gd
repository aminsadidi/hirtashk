class_name AccountScreen
extends SubScreen
## «حساب من»: نام کاربری، کد بازیابی، ورود با کد (که همه‌ی پیشرفت را هم برمی‌گرداند) و ذخیره‌ی ابری. بدون اینترنت فقط پروفایل ذخیره‌شده را نشان می‌دهد و بازی آفلاین کار می‌کند.

const LEADERBOARD_SCENE: String = "res://scenes/menu/leaderboard_screen.tscn"
const CODE_LENGTH: int = 12
const AVATAR_SIDE: float = 128.0
const FACE_COLUMNS: int = 4
const FACE_SIDE: float = 128.0
const NAME_FONT: int = 32
const NAME_MAX: int = 16
const ERROR_KEYS: Dictionary = {
	"bad_code": "ACCOUNT_ERR_BAD_CODE", "rate_limited": "ACCOUNT_ERR_LIMIT", "too_large": "ACCOUNT_ERR_TOO_BIG",
	"bad_version": "ACCOUNT_ERR_VERSION", "too_many_connections": "ACCOUNT_ERR_LIMIT", "server_full": "ACCOUNT_ERR_FULL",
	"bad_login": "ACCOUNT_ERR_LOGIN", "login_wait": "ACCOUNT_ERR_LOGIN_WAIT", "has_password": "ACCOUNT_ERR_HAS_PASSWORD", "signed_out": "ACCOUNT_ERR_SIGNED_OUT",
	"bad_google_code": "ACCOUNT_ERR_GOOGLE_CODE", "google_off": "ACCOUNT_ERR_GOOGLE_OFF", "google_other": "ACCOUNT_ERR_GOOGLE_OTHER",
	"bad_name": "ACCOUNT_ERR_BAD_NAME", "name_taken": "ACCOUNT_ERR_NAME_TAKEN", "name_wait": "ACCOUNT_ERR_NAME_WAIT", "in_match": "ACCOUNT_ERR_IN_MATCH",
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
## پیشرفتِ حسابی که تازه با کد وارد شده، بی پرسش دوباره می‌نشیند.
var _restoring: bool = false
## پشتیبان خودکار پیام نمی‌دهد.
var _silent_backup: bool = false
var _name_button: Button
var _name_panel: PanelContainer
var _name_edit: LineEdit
var _name_enter: Button
var _mail_button: Button
## ساخت حساب و ورود با نام و رمز، یا عوض کردن رمز، همه در یک فرم کوچک.
enum Form { NONE, SIGNUP, LOGIN, CHANGE }
var _form: Form = Form.NONE
var _signup_button: Button
var _login_button: Button
var _key_button: Button
var _change_button: Button
var _more_button: Button
var _delete_button: Button
var _form_panel: PanelContainer
var _form_hint: Label
var _form_first: LineEdit
var _form_pass: LineEdit
var _form_enter: Button
var _form_forgot: Button
var _more: Array[Control] = []
var _key_card: KeyCard
## همین حالا با کد وارد شده؛ برای گذاشتن رمز تازه، رمز قبلی لازم نیست.
var _by_code: bool = false
var _google_button: Button
var _google_panel: PanelContainer
var _google_edit: LineEdit
var _google_enter: Button
var _avatar: CommanderMedallion
var _face_button: Button
var _face_panel: PanelContainer
## کدی که مرورگر آورده و بعد از وصل شدن به سرور فرستاده می‌شود.
var _google_code: String = ""
## تست‌ها به‌جای مرورگر نشانی را اینجا می‌گیرند.
var open_url: Callable = OS.shell_open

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


## کارت «رمزت را عوض کن» پیش از باز کردن صفحه این را روشن می‌کند؛ فرم تغییر رمز خودش باز می‌شود.
static var want_change: bool = false


func _ready() -> void:
	TapScroll.pass_through(get_node("Column/Scroll") as ScrollContainer)
	_add_avatar()
	_add_name_form()
	_add_face_picker()
	_add_mail_button()
	_add_google_form()
	_add_account_form()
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
	for button: Button in [_face_button, _recovery_button, _copy_button, _recover_button, _recover_enter, _backup_button, _restore_button, _leaderboard_button, _back_button, _confirm_yes, _confirm_no, _name_button, _name_enter, _mail_button, _google_button, _google_enter, _signup_button, _login_button, _key_button, _change_button, _more_button, _delete_button, _form_enter, _form_forgot]:
		UiMotion.add_press_bounce(button)
	if client == null:
		client = OnlineClient.new()
		add_child(client)
	client.load_account()
	client.welcomed.connect(_on_welcomed)
	client.profile_updated.connect(_show_profile)
	client.name_changed.connect(_on_name_changed)
	client.account_ready.connect(_show_key_card)
	client.google_url_received.connect(_on_google_url)
	client.google_changed.connect(_on_google_changed)
	client.google_account_found.connect(_on_google_account)
	client.recovery_received.connect(_on_recovery)
	client.recovered.connect(_on_recovered)
	client.backup_saved.connect(_on_backup_saved)
	client.restore_received.connect(_on_restore)
	client.account_deleted.connect(_on_deleted)
	client.error_received.connect(_on_error)
	client.connection_failed.connect(_go_offline)
	client.connection_lost.connect(_go_offline)
	_show_profile()
	_show_backup_time()
	if want_change and _change_button.visible:
		_open_form(Form.CHANGE)
	want_change = false
	if GoogleReturn.waiting(client.account):
		_google_code = GoogleReturn.take()
		_google_panel.show()
	if client.url.is_empty():
		_go_offline()
	else:
		_set_online(false)
		_status.text = tr("ACCOUNT_CONNECTING")
		client.connect_to_server()
	UiMotion.play_intro([%Title, _back_button])


## چهره‌ی بازیکن کنار نام و امتیاز؛ لمسِ خودش یا دکمه‌ی زیرش چهره‌ها را باز می‌کند.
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
	_avatar = avatar
	(avatar.material as ShaderMaterial).set_shader_parameter("ready", 0.0) # هاله‌ی «فرمان آماده» این‌جا معنا ندارد
	_name.add_theme_font_size_override("font_size", NAME_FONT)
	var side: VBoxContainer = VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(avatar)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	avatar.mouse_filter = Control.MOUSE_FILTER_PASS
	avatar.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
			_toggle_faces())
	_face_button = Button.new()
	_face_button.name = "FaceButton"
	_face_button.text = tr("ACCOUNT_FACE")
	_face_button.custom_minimum_size = Vector2(150.0, 56.0)
	_face_button.add_theme_font_size_override("font_size", 24)
	_face_button.pressed.connect(_toggle_faces)
	side.add_child(_face_button)
	row.add_child(side)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(box)


## چهره‌ها زیر کارت هویت؛ لمس یکی همان را برمی‌دارد و می‌بندد. چهره‌ی فعلی می‌درخشد.
func _add_face_picker() -> void:
	_face_panel = PanelContainer.new()
	_face_panel.name = "FacePanel"
	_face_panel.visible = false
	_face_panel.add_theme_stylebox_override("panel", _recover_panel.get_theme_stylebox("panel"))
	var grid: GridContainer = GridContainer.new()
	grid.name = "Faces"
	grid.columns = FACE_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_face_panel.add_child(grid)
	for id: String in Avatars.ids():
		var tile: Button = Button.new()
		tile.name = id
		tile.flat = true
		tile.focus_mode = Control.FOCUS_NONE
		tile.custom_minimum_size = Vector2(FACE_SIDE, FACE_SIDE)
		var medal: CommanderMedallion = CommanderMedallion.make(FACE_SIDE)
		medal.name = "Medal"
		tile.add_child(medal)
		tile.pressed.connect(_on_face_picked.bind(id))
		grid.add_child(tile)
		UiMotion.add_press_bounce(tile)
	var body: Control = _recovery_button.get_parent()
	body.add_child(_face_panel)
	body.move_child(_face_panel, _name_button.get_index())


func _toggle_faces() -> void:
	_face_panel.visible = not _face_panel.visible
	if not _face_panel.visible:
		return
	for tile: Node in _face_panel.get_node("Faces").get_children():
		var medal: CommanderMedallion = tile.get_node("Medal") as CommanderMedallion
		medal.set_portrait(Avatars.texture(tile.name)) # تصویرها فقط وقتی لازم شد بار می‌شوند
		medal.set_state(String(tile.name) == _face_id(), false)


func _face_id() -> String:
	return Avatars.DEFAULT if client.account.avatar.is_empty() else client.account.avatar


func _on_face_picked(id: String) -> void:
	client.choose_avatar(id)
	_face_panel.hide()
	_show_face()
	Sfx.play("select")


func _show_face() -> void:
	_avatar.set_portrait(Avatars.texture(_face_id()))


## نام کاربری: دکمه و فرم کوچکش زیر کارت هویت.
func _add_name_form() -> void:
	var body: Control = _recovery_button.get_parent()
	_name_button = Button.new()
	_name_button.name = "NameButton"
	_name_button.text = tr("ACCOUNT_NAME_PICK")
	_name_button.custom_minimum_size = _recovery_button.custom_minimum_size
	_name_button.theme_type_variation = _recovery_button.theme_type_variation
	_name_button.pressed.connect(_toggle_name)
	_name_panel = PanelContainer.new()
	_name_panel.name = "NamePanel"
	_name_panel.visible = false
	_name_panel.add_theme_stylebox_override("panel", _recover_panel.get_theme_stylebox("panel"))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_name_panel.add_child(box)
	var hint: Label = Label.new()
	hint.text = tr("ACCOUNT_NAME_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = NAME_MAX
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.custom_minimum_size = _recover_edit.custom_minimum_size
	_name_edit.text_submitted.connect(func(_t: String) -> void: _on_name_enter())
	box.add_child(_name_edit)
	_name_enter = Button.new()
	_name_enter.name = "NameEnterButton"
	_name_enter.text = tr("ACCOUNT_NAME_SAVE")
	_name_enter.custom_minimum_size = _recover_enter.custom_minimum_size
	_name_enter.pressed.connect(_on_name_enter)
	box.add_child(_name_enter)
	body.add_child(_name_button)
	body.add_child(_name_panel)
	var at: int = _status.get_index()
	body.move_child(_name_button, at)
	body.move_child(_name_panel, at + 1)


func _toggle_name() -> void:
	_name_panel.visible = not _name_panel.visible
	if _name_panel.visible:
		_name_edit.text = String(client.account.profile.get("name", "")) if client.account.profile.get("named", false) else ""
		_name_edit.grab_focus()


func _on_name_enter() -> void:
	var wanted: String = _name_edit.text.strip_edges()
	if wanted.length() < 3:
		_status.text = tr("ACCOUNT_ERR_BAD_NAME")
		return
	client.send({"t": "set_name", "name": wanted})


func _on_name_changed() -> void:
	_name_panel.hide()
	_show_profile()
	_status.text = tr("ACCOUNT_NAME_DONE" if client.account.auto_backup else "ACCOUNT_NAME_DONE_GET_CODE")


## کد را در برنامه‌ی ایمیلِ خود گوشی باز می‌کند تا بازیکن برای خودش بفرستد؛ ایمیلش به سرور بازی نمی‌رسد.
func _add_mail_button() -> void:
	_mail_button = Button.new()
	_mail_button.name = "MailButton"
	_mail_button.text = tr("ACCOUNT_MAIL")
	_mail_button.custom_minimum_size = _copy_button.custom_minimum_size
	_mail_button.theme_type_variation = _copy_button.theme_type_variation
	_mail_button.pressed.connect(func() -> void: OS.shell_open(mail_link(_code_edit.text)))
	_copy_button.add_sibling(_mail_button)


static func mail_link(code: String) -> String:
	return "mailto:?subject=%s&body=%s" % [TranslationServer.translate("ACCOUNT_MAIL_SUBJECT").uri_encode(), (TranslationServer.translate("ACCOUNT_MAIL_BODY_FMT") % code).uri_encode()]


func _set_online(value: bool) -> void:
	online = value
	for button: Button in [_recovery_button, _recover_button, _recover_enter, _backup_button, _restore_button, _leaderboard_button, _name_button, _name_enter, _google_button, _google_enter, _signup_button, _login_button, _key_button, _change_button, _delete_button, _form_enter]:
		button.disabled = not value


func _go_offline() -> void:
	_set_online(false)
	if _status.text not in [tr("ACCOUNT_DELETED"), tr("ACCOUNT_ERR_VERSION"), tr("ACCOUNT_ERR_FULL"), tr("ACCOUNT_ERR_SIGNED_OUT")]:
		_status.text = tr("ACCOUNT_OFFLINE")


func _on_welcomed() -> void:
	_set_online(true)
	_status.text = ""
	_show_profile()
	_google_button.visible = client.google_login
	if not _google_code.is_empty():
		_send_google_code(_google_code)
	if client.account.restore_pending:
		_bring_progress() # بار قبل وسط کار قطع شده بود
	else:
		_auto_backup()


## پروفایل ذخیره‌شده (آفلاین هم کار می‌کند).
func _show_profile() -> void:
	_show_face()
	var p: Dictionary = client.account.profile
	if p.is_empty():
		_name.text = tr("ACCOUNT_NO_PROFILE")
		_rating.text = ""
		_record.text = ""
	else:
		_name.text = tr("ACCOUNT_NAME_FMT") % p["name"]
		_rating.text = tr("ACCOUNT_RATING_FMT") % Fa.digits(p["rating"])
		_google_button.text = tr("ACCOUNT_GOOGLE_ON" if p.get("google", false) else "ACCOUNT_GOOGLE")
		_name_button.text = tr("ACCOUNT_NAME_CHANGE" if p.get("named", false) else "ACCOUNT_NAME_PICK")
		_record.text = tr("ACCOUNT_RECORD_FMT") % [Fa.digits(p["wins"]), Fa.digits(p["losses"]), Fa.digits(p["draws"])]
	var mine: bool = p.get("account", false)
	_signup_button.visible = not mine
	_login_button.visible = not mine
	_key_button.visible = mine
	_change_button.visible = mine
	_name_button.visible = mine
	_rating.visible = not p.is_empty()
	_record.visible = not p.is_empty()


func _show_backup_time() -> void:
	var at: int = client.account.backup_at
	_backup_label.text = tr("ACCOUNT_BACKUP_AT_FMT") % format_time(at) if at > 0 else tr("ACCOUNT_BACKUP_NONE")


## تاریخ شمسی و ساعت تهران با رقم فارسی: ۲۶ آذر ۱۴۰۵، ساعت ۱۴:۰۵.
static func format_time(unix: int) -> String:
	var day: Dictionary = Jalali.from_day(DayClock.day_of(unix))
	var clock: Dictionary = Time.get_datetime_dict_from_unix_time(unix + DayClock.TEHRAN_OFFSET)
	return TranslationServer.translate("DATE_TIME_FMT") % [Fa.digits(day["day"]), TranslationServer.translate("MONTH_%d" % day["month"]), Fa.digits(day["year"]), Fa.digits("%02d:%02d" % [clock["hour"], clock["minute"]])]


func _on_error(code: String, _text: String) -> void:
	_form_enter.disabled = not online
	if code == "bad_code":
		_by_code = false
	if _silent_backup and code in ["rate_limited", "too_large"]:
		_silent_backup = false
		return # کار پس‌زمینه بود؛ بار بعد دوباره
	_status.text = tr(ERROR_KEYS.get(code, "ACCOUNT_ERR_GENERIC"))
	if code == "signed_out" or code == "bad_version" or code == "server_full" or code == "too_many_connections":
		_set_online(false) # سرور اتصال را می‌بندد؛ پیام علت نباید با «آفلاین» جایگزین شود


# --- نام کاربری و رمز عبور ---

func _add_account_form() -> void:
	_signup_button = _row_button("SignupButton", "ACCOUNT_SIGNUP", _open_form.bind(Form.SIGNUP))
	_signup_button.theme_type_variation = &"PrimaryButton"
	_login_button = _row_button("LoginButton", "ACCOUNT_LOGIN", _open_form.bind(Form.LOGIN))
	_key_button = _row_button("KeyButton", "ACCOUNT_KEY_PICTURE", _on_recovery_pressed)
	_change_button = _row_button("ChangePassButton", "ACCOUNT_CHANGE_PASS", _open_form.bind(Form.CHANGE))
	_form_panel = PanelContainer.new()
	_form_panel.name = "AccountForm"
	_form_panel.visible = false
	_form_panel.add_theme_stylebox_override("panel", _recover_panel.get_theme_stylebox("panel"))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_form_panel.add_child(box)
	_form_hint = Label.new()
	_form_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_form_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_form_hint.add_theme_font_size_override("font_size", 26)
	box.add_child(_form_hint)
	_form_first = _form_edit("AccountFirstEdit", box)
	_form_pass = _form_edit("AccountPassEdit", box)
	_form_pass.text_submitted.connect(func(_t: String) -> void: _on_form_enter())
	var peek: Button = Button.new()
	peek.name = "PeekPass"
	peek.toggle_mode = true
	peek.theme_type_variation = &"SmallButton"
	peek.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	peek.custom_minimum_size = Vector2(280, 56)
	peek.add_theme_font_size_override("font_size", 26)
	peek.text = "ACCOUNT_PASS_PEEK"
	peek.toggled.connect(func(on: bool) -> void:
		peek.text = "ACCOUNT_PASS_HIDE" if on else "ACCOUNT_PASS_PEEK"
		_form_pass.secret = not on
		_form_first.secret = _form == Form.CHANGE and not on)
	box.add_child(peek)
	_form_enter = Button.new()
	_form_enter.name = "AccountFormEnter"
	_form_enter.theme_type_variation = &"PrimaryButton"
	_form_enter.custom_minimum_size = _recover_enter.custom_minimum_size
	_form_enter.pressed.connect(_on_form_enter)
	box.add_child(_form_enter)
	_form_forgot = Button.new()
	_form_forgot.name = "ForgotButton"
	_form_forgot.text = "ACCOUNT_FORGOT"
	_form_forgot.theme_type_variation = &"GhostButton"
	_form_forgot.pressed.connect(func() -> void:
		_open_form(Form.NONE)
		_recover_panel.show()
		_recover_edit.grab_focus())
	box.add_child(_form_forgot)
	_more_button = _row_button("MoreButton", "ACCOUNT_MORE", _toggle_more)
	_more_button.theme_type_variation = &"GhostButton"
	_delete_button = _row_button("DeleteButton", "ACCOUNT_DELETE", _on_delete_pressed)
	_delete_button.theme_type_variation = &"GhostButton"
	var body: Control = _recovery_button.get_parent()
	body.add_child(_form_panel)
	var at: int = _status.get_index() + 1
	for node: Control in [_signup_button, _login_button, _form_panel, _recover_panel, _google_button, _google_panel, _key_button, _change_button, _leaderboard_button, _more_button]:
		body.move_child(node, at if node.get_index() >= at else at - 1)
		at = node.get_index() + 1
	_more = [_recovery_button, _recover_button, _backup_button, _backup_label, _restore_button, _delete_button]
	for node: Control in _more:
		node.visible = false


func _row_button(node_name: String, key: String, action: Callable) -> Button:
	var b: Button = Button.new()
	b.name = node_name
	b.text = key
	b.custom_minimum_size = _recovery_button.custom_minimum_size
	b.add_theme_font_size_override("font_size", _recovery_button.get_theme_font_size("font_size"))
	b.pressed.connect(action)
	_recovery_button.get_parent().add_child(b)
	return b


func _form_edit(node_name: String, box: VBoxContainer) -> LineEdit:
	var e: LineEdit = LineEdit.new()
	e.name = node_name
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = _recover_edit.custom_minimum_size
	e.max_length = PassKey.MAX_LENGTH
	box.add_child(e)
	return e


func _toggle_more() -> void:
	var on: bool = not _more[0].visible
	for node: Control in _more:
		node.visible = on


## همان فرم دوباره = بسته شود.
func _open_form(which: Form) -> void:
	if which == _form:
		which = Form.NONE
	_form = which
	_form_panel.visible = which != Form.NONE
	_form_first.text = ""
	_form_pass.text = ""
	if which == Form.NONE:
		return
	_recover_panel.hide()
	var change: bool = which == Form.CHANGE
	(_form_panel.find_child("PeekPass", true, false) as Button).button_pressed = false
	_form_first.secret = change
	_form_first.max_length = PassKey.MAX_LENGTH if change else NAME_MAX
	_form_first.visible = not (change and _by_code)
	_form_pass.secret = true
	_form_first.placeholder_text = tr("ACCOUNT_OLD_PASS" if change else "ACCOUNT_USERNAME")
	_form_pass.placeholder_text = tr("ACCOUNT_NEW_PASS" if change else "ACCOUNT_PASSWORD")
	_form_hint.text = tr({Form.SIGNUP: "ACCOUNT_SIGNUP_HINT", Form.LOGIN: "ACCOUNT_LOGIN_HINT", Form.CHANGE: "ACCOUNT_CHANGE_HINT"}[which])
	_form_enter.text = tr({Form.SIGNUP: "ACCOUNT_SIGNUP", Form.LOGIN: "ACCOUNT_RECOVER_ENTER", Form.CHANGE: "ACCOUNT_CHANGE_PASS"}[which])
	_form_forgot.visible = which == Form.LOGIN
	if which == Form.SIGNUP and client.account.profile.get("named", false):
		_form_first.text = client.account.profile["name"]


func _on_form_enter() -> void:
	var first: String = _form_first.text.strip_edges()
	var password: String = _form_pass.text
	if _form != Form.CHANGE and first.length() < 3:
		_status.text = tr("ACCOUNT_ERR_BAD_NAME")
		return
	if _form == Form.LOGIN:
		if PassKey.clean(password).length() < PassKey.MIN_LENGTH:
			_status.text = tr("ACCOUNT_ERR_LOGIN")
			return
		_ask(tr("ACCOUNT_RECOVER_CONFIRM"), func() -> void: _send_key({"t": "login", "name": first}, password))
		return
	var weak: String = PassKey.weakness(password, first if _form == Form.SIGNUP else String(client.account.profile.get("name", "")))
	if not weak.is_empty():
		_status.text = tr(weak)
		return
	if _form == Form.SIGNUP:
		_send_key({"t": "signup", "name": first}, password)
	else:
		_send_key({"t": "set_password"}, password, first)


## ساختن کلید کمی طول می‌کشد؛ اول پیام دیده می‌شود.
func _send_key(msg: Dictionary, password: String, old: String = "") -> void:
	_status.text = tr("ACCOUNT_WORKING")
	_form_enter.disabled = true
	for i: int in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	msg["key"] = PassKey.make(password)
	if not old.is_empty():
		msg["old"] = PassKey.make(old)
	if not client.send(msg):
		_go_offline()


## حساب آماده است: عکس کلید برای نگه‌داشتن در گالری، و ذخیره‌ی فوری پیشرفت.
func _show_key_card(code: String) -> void:
	_by_code = false
	_form_enter.disabled = not online
	_open_form(Form.NONE)
	_show_profile()
	_status.text = tr("ACCOUNT_SAFE")
	_auto_backup()
	if is_instance_valid(_key_card):
		_key_card.queue_free()
	_key_card = KeyCard.make(String(client.account.profile.get("name", "")), code)
	add_child(_key_card)


# --- ورود با گوگل ---

## دکمه فقط وقتی دیده می‌شود که سرور این ورود را داشته باشد. فرمِ زیرش برای وقتی است که مرورگر نتواند بازی را خودش باز کند.
func _add_google_form() -> void:
	var body: Control = _recovery_button.get_parent()
	_google_button = Button.new()
	_google_button.name = "GoogleButton"
	_google_button.text = tr("ACCOUNT_GOOGLE")
	_google_button.visible = false
	_google_button.custom_minimum_size = _recovery_button.custom_minimum_size
	_google_button.add_theme_font_size_override("font_size", _recovery_button.get_theme_font_size("font_size"))
	_google_button.pressed.connect(_on_google_pressed)
	_google_panel = PanelContainer.new()
	_google_panel.name = "GooglePanel"
	_google_panel.visible = false
	_google_panel.add_theme_stylebox_override("panel", _recover_panel.get_theme_stylebox("panel"))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_google_panel.add_child(box)
	var hint: Label = Label.new()
	hint.text = tr("ACCOUNT_GOOGLE_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_google_edit = LineEdit.new()
	_google_edit.name = "GoogleEdit"
	_google_edit.max_length = GoogleReturn.CODE_LENGTH
	_google_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_google_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_google_edit.custom_minimum_size = _recover_edit.custom_minimum_size
	_google_edit.text_submitted.connect(func(_t: String) -> void: _on_google_enter())
	box.add_child(_google_edit)
	_google_enter = Button.new()
	_google_enter.name = "GoogleEnterButton"
	_google_enter.text = tr("ACCOUNT_RECOVER_ENTER")
	_google_enter.custom_minimum_size = _recover_enter.custom_minimum_size
	_google_enter.pressed.connect(_on_google_enter)
	box.add_child(_google_enter)
	body.add_child(_google_button)
	body.add_child(_google_panel)
	var at: int = _recovery_button.get_index()
	body.move_child(_google_button, at)
	body.move_child(_google_panel, at + 1)


func _on_google_pressed() -> void:
	if client.account.profile.get("google", false):
		_ask(tr("ACCOUNT_GOOGLE_OFF_CONFIRM"), func() -> void: client.send({"t": "google_unlink"}))
	else:
		client.send({"t": "google_start"})


func _on_google_url(url: String) -> void:
	if not url.begins_with("https://"):
		return
	client.account.google_started = int(Time.get_unix_time_from_system())
	client.account.save()
	_google_edit.text = ""
	_google_panel.show()
	_status.text = tr("ACCOUNT_GOOGLE_OPENED")
	open_url.call(url)


## برگشت از مرورگر. اتصالِ پیش از رفتن معمولاً مرده است، پس از نو وصل می‌شود و بعد کد را می‌فرستد.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or not is_node_ready() or not GoogleReturn.waiting(client.account):
		return
	var code: String = GoogleReturn.take()
	if code.is_empty() and online:
		return
	_google_code = code
	client.disconnect_from_server()
	_set_online(false)
	_status.text = tr("ACCOUNT_CONNECTING")
	client.connect_to_server()


func _on_google_enter() -> void:
	var code: String = GoogleReturn.digits(_google_edit.text)
	if code.is_empty():
		_status.text = tr("ACCOUNT_ERR_GOOGLE_CODE")
	else:
		_send_google_code(code)


func _send_google_code(code: String) -> void:
	_google_code = ""
	client.send({"t": "google_code", "code": code})


func _google_done() -> void:
	_google_panel.hide()
	client.account.google_started = 0
	client.account.save()


func _on_google_changed() -> void:
	_google_done()
	_show_profile()
	if not client.account.profile.get("google", false):
		_status.text = tr("ACCOUNT_GOOGLE_REMOVED")
		return
	_status.text = tr("ACCOUNT_GOOGLE_DONE")
	client.account.auto_backup = true # ورودی که پیشرفت را برنگرداند به درد نمی‌خورد
	client.account.save()
	_auto_backup()


func _on_google_account(player: String, rating: int) -> void:
	_google_done()
	_ask(tr("ACCOUNT_GOOGLE_SWITCH_FMT") % [player, Fa.digits(rating)], func() -> void: client.send({"t": "google_switch"}))


# --- کد بازیابی ---

func _on_recovery_pressed() -> void:
	client.send({"t": "get_recovery"})


func _on_recovery(code: String) -> void:
	if client.account.profile.get("account", false):
		_show_key_card(code)
		return
	_code_edit.text = code
	_recovery_panel.show()
	_status.text = tr("ACCOUNT_AUTO_ON")
	client.account.auto_backup = true # کدی که پیشرفت را برنگرداند به درد نمی‌خورد
	client.account.save()
	_auto_backup()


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
	_ask(tr("ACCOUNT_RECOVER_CONFIRM"), func() -> void:
		_by_code = true
		client.send({"t": "recover", "code": code}))


func _on_recovered() -> void:
	_recover_panel.hide()
	_open_form(Form.NONE)
	_recover_edit.text = ""
	_recovery_panel.hide()
	_code_edit.text = ""
	_show_backup_time()
	_bring_progress()


## حساب عوض شده؛ حالا کارت‌ها، صندوق‌ها و بقیه‌ی پیشرفتش هم می‌آید.
func _bring_progress() -> void:
	_status.text = tr("ACCOUNT_BRINGING")
	_restoring = client.send({"t": "restore"})


# --- پشتیبان ابری ---

## اگر پیشرفت عوض شده، بی‌صدا در ابر ذخیره می‌شود.
func _auto_backup() -> void:
	var blob: String = CloudSave.blob(save_path)
	if CloudSave.due(client.account, blob):
		_silent_backup = client.back_up(blob)


func _on_backup_pressed() -> void:
	var blob: String = CloudSave.blob(save_path)
	if client.account.backup_hash == blob.md5_text():
		_status.text = tr("ACCOUNT_BACKUP_DONE") # همین الان هم در ابر است
		return
	if blob.to_utf8_buffer().size() > CloudSave.MAX_BYTES:
		_status.text = tr("ACCOUNT_ERR_TOO_BIG")
		return
	_silent_backup = false
	client.back_up(blob)


func _on_backup_saved(_at: int) -> void:
	if not _silent_backup:
		_status.text = tr("ACCOUNT_BACKUP_DONE")
	_silent_backup = false
	_show_backup_time()


func _on_restore_pressed() -> void:
	client.send({"t": "restore"})


func _on_restore(blob: Variant, at: int) -> void:
	if _restoring:
		_restoring = false
		_on_progress(blob)
		return
	if not blob is String:
		_status.text = tr("ACCOUNT_NO_BACKUP")
		return
	_restore_blob = blob
	_ask(tr("ACCOUNT_RESTORE_CONFIRM_FMT") % format_time(at), _apply_restore)


## پیشرفتِ حسابِ بازیابی‌شده. اگر در ابر چیزی نباشد راستش را می‌گوییم و پیشرفت همین دستگاه از این پس مال این حساب است.
func _on_progress(blob: Variant) -> void:
	if not blob is String:
		client.account.restore_pending = false
		client.account.save()
		_status.text = tr("ACCOUNT_RECOVERED_EMPTY")
		_auto_backup()
		return
	_restore_blob = blob
	var data: SaveData = _write_restore() # پشتیبانِ ناخوانا (نسخه‌ی تازه‌تر بازی) در ابر دست‌نخورده می‌ماند
	if data == null:
		return
	var player: Profile = PlayerData.load(save_path).player
	var chests: int = player.chests.slots.filter(func(c: Variant) -> bool: return c != null).size()
	_status.text = tr("ACCOUNT_RECOVERED_FMT") % [Fa.digits(player.collection.cards.size()), Fa.digits(chests), Fa.digits(player.collection.coins)]
	if _by_code and client.account.profile.get("account", false):
		_open_form(Form.CHANGE)
		_form_hint.text = tr("ACCOUNT_NEW_PASS_HINT")


func _apply_restore() -> void:
	if _write_restore() == null:
		return
	_status.text = tr("ACCOUNT_RESTORE_DONE")
	if leave_after_restore:
		go_back()


## فقط پشتیبان معتبر نوشته می‌شود؛ SaveStore.save نسخه‌ی فعلی را به «.bak» می‌برد. null = نشد (پیامش روی صفحه است).
func _write_restore() -> SaveData:
	var data: SaveData = CloudSave.parse(_restore_blob)
	if data == null:
		_status.text = tr("ACCOUNT_ERR_RESTORE_BAD")
		return null
	if SaveStore.save(data, save_path) != OK:
		_status.text = tr("ACCOUNT_ERR_RESTORE_WRITE")
		return null
	LookArt.forget() # ظاهرهای حساب بازگشته از نو خوانده شوند
	SkyLook.set_current("")
	client.account.restore_pending = false
	client.account.backup_hash = CloudSave.blob(save_path).md5_text()
	client.account.save()
	return data


# --- حذف حساب ---

## دو بار پرسیده می‌شود؛ بعدش راه برگشتی نیست.
func _on_delete_pressed() -> void:
	_ask(tr("ACCOUNT_DELETE_CONFIRM"), func() -> void:
		_ask.call_deferred(tr("ACCOUNT_DELETE_CONFIRM_LAST"), func() -> void: client.send({"t": "delete_account"})))


func _on_deleted() -> void:
	_open_form(Form.NONE)
	_recover_panel.hide()
	_recovery_panel.hide()
	_code_edit.text = ""
	_show_backup_time()
	_set_online(false)
	_status.text = tr("ACCOUNT_DELETED")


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
	if is_instance_valid(_key_card) and not _key_card.is_queued_for_deletion():
		_key_card.close()
		return
	_leave()
	super.go_back()
