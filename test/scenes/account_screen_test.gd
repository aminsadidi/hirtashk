extends GdUnitTestSuite
## «حساب من»: کد بازیابی، ورود با کد، پشتیبان ابری و بازیابی آن، و نمایش آفلاین، با انتقال جعلی.

const SCREEN: String = "res://scenes/menu/account_screen.tscn"
const SAVE: String = "user://account_screen_test_save.json"
const WELCOME: String = '{"t":"welcome","v":1,"profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1040,"wins":3,"losses":2,"draws":1}}'

var _fake: FakeTransport
var _client: OnlineClient
var _screen: AccountScreen


func before_test() -> void:
	_cleanup()
	_fake = FakeTransport.new()


func after_test() -> void:
	_cleanup()


func _cleanup() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "")
	OnlineHelper.set_account({})
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", SAVE + ".corrupt"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _open(welcome: String = WELCOME) -> void:
	PlayerData.save(PlayerData.load(SAVE), SAVE)
	_client = auto_free(OnlineClient.new())
	_client.transport = _fake
	_client.url = "ws://test"
	_client.device_path = "user://online_test_device"
	_client.account_path = OnlineHelper.ACCOUNT_PATH
	_screen = auto_free(load(SCREEN).instantiate())
	_screen.client = _client
	_screen.save_path = SAVE
	_screen.leave_after_restore = false
	scene_runner(_screen)
	if not welcome.is_empty():
		_client._process(0.1)
		_fake.inbox.append(welcome)
		_client._process(0.1)


func _recv(text: String) -> void:
	_fake.inbox.append(text)
	_client._process(0.1)


func _label(n: String) -> Label:
	return _screen.find_child(n, true, false) as Label


func _button(n: String) -> Button:
	return _screen.find_child(n, true, false) as Button


func _status() -> String:
	return _label("StatusLabel").text


func _confirm_yes() -> void:
	assert_bool((_screen.find_child("ConfirmOverlay", true, false) as Control).visible).is_true()
	_button("ConfirmYes").pressed.emit()


func _save_dict(khan: int) -> Dictionary:
	var data: SaveData = PlayerData.load(SAVE)
	data.story_khan = khan
	data.profile = data.player.to_dict()
	return data.to_dict()


func test_shows_profile_after_welcome() -> void:
	_open()
	assert_str(_label("NameLabel").text).contains("پهلوان ۱۲۳۴")
	assert_str(_label("RatingLabel").text).contains("۱۰۴۰")
	assert_str(_label("RecordLabel").text).is_equal("برد ۳، باخت ۲، مساوی ۱")
	assert_bool(_button("BackupButton").disabled).is_false()
	var avatar: CommanderMedallion = _label("NameLabel").get_parent().get_parent().find_child("Avatar", true, false)
	assert_float((avatar.material as ShaderMaterial).get_shader_parameter("ready")).is_equal(0.0)


func test_recovery_code_is_shown_with_warning() -> void:
	_open()
	_button("RecoveryButton").pressed.emit()
	assert_str(_fake.last("get_recovery")["t"]).is_equal("get_recovery")
	_recv('{"t":"recovery","code":"ABCD-EFGH-JKMN"}')
	var edit: LineEdit = _screen.find_child("CodeEdit", true, false)
	assert_str(edit.text).is_equal("ABCD-EFGH-JKMN")
	assert_bool(edit.editable).is_false()
	assert_bool((_screen.find_child("RecoveryPanel", true, false) as Control).visible).is_true()
	assert_str(_label("WarningLabel").text).is_equal("ACCOUNT_RECOVERY_WARNING") # برچسب کلید را نگه می‌دارد و Godot هنگام نمایش ترجمه می‌کند


func test_recover_confirms_then_replaces_account() -> void:
	_open()
	(_screen.find_child("RecoverEdit", true, false) as LineEdit).text = "abcd efgh-jkmn"
	_button("RecoverEnterButton").pressed.emit()
	assert_dict(_fake.last("recover")).is_empty()
	_confirm_yes()
	assert_str(_fake.last("recover")["code"]).is_equal("ABCDEFGHJKMN")
	_recv('{"t":"recovered","pid":"zzz999yyy888","secret":"11112222111122221111222211112222","profile":{"name":"پهلوان ۹۹۹۹","rating":1234,"wins":5,"losses":2,"draws":1}}')
	assert_str(_label("NameLabel").text).contains("پهلوان ۹۹۹۹")
	assert_str(_label("RatingLabel").text).contains("۱۲۳۴")
	assert_str(_status()).is_equal(tr("ACCOUNT_BRINGING"))
	assert_str(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).pid).is_equal("zzz999yyy888")


func test_recover_declined_sends_nothing() -> void:
	_open()
	(_screen.find_child("RecoverEdit", true, false) as LineEdit).text = "ABCD-EFGH-JKMN"
	_button("RecoverEnterButton").pressed.emit()
	_button("ConfirmNo").pressed.emit()
	assert_dict(_fake.last("recover")).is_empty()


func test_recover_errors_are_persian() -> void:
	_open()
	(_screen.find_child("RecoverEdit", true, false) as LineEdit).text = "ABCD"
	_button("RecoverEnterButton").pressed.emit()
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_BAD_CODE"))
	assert_dict(_fake.last("recover")).is_empty()
	_recv('{"t":"error","code":"bad_code","msg":"x"}')
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_BAD_CODE"))
	_recv('{"t":"error","code":"rate_limited","msg":"x"}')
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_LIMIT"))
	assert_str(_label("NameLabel").text).contains("پهلوان ۱۲۳۴")


func test_backup_sends_full_save_and_shows_time() -> void:
	_open()
	_button("BackupButton").pressed.emit()
	var msg: Dictionary = _fake.last("backup")
	var parsed: Variant = JSON.parse_string(msg["blob"])
	assert_bool(parsed is Dictionary).is_true()
	assert_int(int(parsed["version"])).is_equal(SaveData.VERSION)
	assert_bool(CloudSave.parse(msg["blob"]) != null).is_true()
	_recv('{"t":"backup_ok","at":1700000000}')
	assert_str(_status()).is_equal(tr("ACCOUNT_BACKUP_DONE"))
	assert_str(_label("BackupLabel").text).contains("۲۴ آبان ۱۴۰۲، ساعت ۰۱:۴۳")


func test_backup_too_large_is_refused_locally() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	data.missions = {"junk": "a".repeat(70000)}
	PlayerData.save(data, SAVE)
	_open()
	_button("BackupButton").pressed.emit()
	assert_dict(_fake.last("backup")).is_empty()
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_TOO_BIG"))


func test_restore_without_backup_says_not_found() -> void:
	_open()
	_button("RestoreButton").pressed.emit()
	assert_str(_fake.last("restore")["t"]).is_equal("restore")
	_recv('{"t":"restore_data","blob":null}')
	assert_str(_status()).is_equal("پشتیبانی پیدا نشد")
	assert_bool((_screen.find_child("ConfirmOverlay", true, false) as Control).visible).is_false()


func test_restore_valid_writes_save_and_keeps_bak() -> void:
	_open()
	var was: int = SaveStore.load_from(SAVE).story_khan
	var blob: String = JSON.stringify(_save_dict(was + 4))
	_button("RestoreButton").pressed.emit()
	_recv(JSON.stringify({"t": "restore_data", "blob": blob, "at": 1700000000}))
	assert_int(SaveStore.load_from(SAVE).story_khan).is_equal(was)
	_confirm_yes()
	assert_int(SaveStore.load_file(SAVE).story_khan).is_equal(was + 4)
	assert_int(SaveStore.load_file(SAVE + ".bak").story_khan).is_equal(was)
	assert_str(_status()).is_equal(tr("ACCOUNT_RESTORE_DONE"))


func test_restore_invalid_is_refused_and_save_untouched() -> void:
	_open()
	var original: String = FileAccess.get_file_as_string(SAVE)
	for bad: String in ["not json", "[1,2]", '{"version":3,"profile":{}}', '{"version":99,"profile":{}}']:
		_button("RestoreButton").pressed.emit()
		_recv(JSON.stringify({"t": "restore_data", "blob": bad, "at": 5}))
		_confirm_yes()
		assert_str(_status()).is_equal(tr("ACCOUNT_ERR_RESTORE_BAD"))
		assert_str(FileAccess.get_file_as_string(SAVE)).is_equal(original)
	assert_bool(FileAccess.file_exists(SAVE + ".bak")).is_false()


func test_offline_shows_cached_profile_and_message() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa", "profile": {"name": "پهلوان ۴۲۴۲", "rating": 1100, "wins": 7, "losses": 1, "draws": 0}})
	_fake.open_result = ERR_CANT_CONNECT
	_open("")
	assert_str(_status()).is_equal(tr("ACCOUNT_OFFLINE"))
	assert_str(_label("NameLabel").text).contains("پهلوان ۴۲۴۲")
	assert_str(_label("RatingLabel").text).contains("۱۱۰۰")
	assert_bool(_button("BackupButton").disabled).is_true()
	assert_bool(_button("BackButton").disabled).is_false()


func test_no_server_url_is_offline_without_connecting() -> void:
	_open("")
	_screen.client.url = ""
	_screen._go_offline()
	assert_str(_status()).is_equal(tr("ACCOUNT_OFFLINE"))
	assert_str(_label("NameLabel").text).is_equal(tr("ACCOUNT_NO_PROFILE"))


func test_normalize_code() -> void:
	assert_str(AccountScreen.normalize_code(" abcd-efgh jkmn ")).is_equal("ABCDEFGHJKMN")


func test_old_version_message_is_not_replaced_by_offline() -> void:
	_open("")
	_client._process(0.1)
	_recv('{"t":"error","code":"bad_version","msg":"server speaks v2"}')
	_client._process(1.0)
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_VERSION"))
	assert_bool(_screen.online).is_false()


const RECOVERED: String = '{"t":"recovered","pid":"zzz999yyy888","secret":"11112222111122221111222211112222","profile":{"name":"کاوه","named":true,"rating":1234,"wins":5,"losses":2,"draws":1}}'


func _recover() -> void:
	(_screen.find_child("RecoverEdit", true, false) as LineEdit).text = "ABCD-EFGH-JKMN"
	_button("RecoverEnterButton").pressed.emit()
	_confirm_yes()
	_recv(RECOVERED)


func test_recovering_brings_chests_and_cards_back_without_another_question() -> void:
	_open()
	var old: SaveData = PlayerData.load(SAVE)
	old.player.collection.coins = 4321
	old.player.chests.slots[1] = {"type": "pack_s", "state": "locked", "ready_at": 0}
	old.player.chests.slots[2] = {"type": "pack_s", "state": "locked", "ready_at": 0}
	old.story_khan = 9
	old.profile = old.player.to_dict()
	_recover()
	assert_str(_fake.last("restore")["t"]).is_equal("restore")
	assert_dict(_fake.last("backup")).is_empty() # تا پیشرفت نیامده چیزی روی پشتیبان نوشته نمی‌شود
	_recv(JSON.stringify({"t": "restore_data", "blob": JSON.stringify(old.to_dict()), "at": 1700000000}))
	assert_bool((_screen.find_child("ConfirmOverlay", true, false) as Control).visible).is_false()
	var now: SaveData = PlayerData.load(SAVE)
	assert_int(now.player.collection.coins).is_equal(4321)
	assert_str(now.player.chests.slots[2]["type"]).is_equal("pack_s")
	assert_int(now.story_khan).is_equal(9)
	assert_str(_status()).contains("۴۳۲۱")
	assert_bool(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).restore_pending).is_false()


func test_recovering_an_account_without_cloud_save_says_so_and_starts_saving() -> void:
	_open()
	_recover()
	_recv('{"t":"restore_data","blob":null}')
	assert_str(_status()).is_equal(tr("ACCOUNT_RECOVERED_EMPTY"))
	assert_dict(_fake.last("backup")).is_not_empty()


func test_interrupted_recovery_continues_next_time_and_never_overwrites_the_cloud() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa", "auto_backup": true, "restore_pending": true})
	_open()
	assert_dict(_fake.last("backup")).is_empty()
	assert_str(_fake.last("restore")["t"]).is_equal("restore")
	_recv(JSON.stringify({"t": "restore_data", "blob": '{"version":99,"profile":{}}', "at": 5})) # از نسخه‌ی تازه‌تر بازی
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_RESTORE_BAD"))
	assert_dict(_fake.last("backup")).is_empty()
	assert_bool(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).restore_pending).is_true()


func test_getting_the_code_saves_progress_at_once() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	_open()
	assert_dict(_fake.last("backup")).is_empty()
	_button("RecoveryButton").pressed.emit()
	_recv('{"t":"recovery","code":"ABCD-EFGH-JKMN"}')
	assert_object(CloudSave.parse(_fake.last("backup")["blob"])).is_not_null()
	_recv('{"t":"backup_ok","at":1700000000}')
	assert_str(_status()).is_equal(tr("ACCOUNT_AUTO_ON"))
	var stored: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_bool(CloudSave.due(stored, CloudSave.blob(SAVE))).is_false() # همان پیشرفت دوباره فرستاده نمی‌شود
	var data: SaveData = PlayerData.load(SAVE)
	data.player.collection.coins += 1
	PlayerData.save(data, SAVE)
	assert_bool(CloudSave.due(stored, CloudSave.blob(SAVE))).is_true()


func test_choosing_a_face_stays_on_the_phone_and_goes_to_the_server() -> void:
	_open()
	_button("FaceButton").pressed.emit()
	assert_bool((_screen.find_child("FacePanel", true, false) as Control).visible).is_true()
	_button("spinner").pressed.emit()
	assert_bool((_screen.find_child("FacePanel", true, false) as Control).visible).is_false()
	assert_dict(_fake.last("set_avatar")).is_empty() # این سرور قدیمی است و چهره را نمی‌شناسد
	var stored: AccountStore = AccountStore.load_from(_screen.client.account.path)
	assert_str(stored.avatar).is_equal("spinner")
	assert_bool(stored.avatar_pending).is_true()
	_recv('{"t":"welcome","v":1,"avatars":true,"profile":{"pid":"abc123def456","name":"کاوه","avatar":"tea","rating":1040,"wins":3,"losses":2,"draws":1}}')
	assert_str(_fake.last("set_avatar")["avatar"]).is_equal("spinner")
	_recv('{"t":"avatar_ok","avatar":"spinner"}')
	assert_bool(_screen.client.account.avatar_pending).is_false()
	_recv('{"t":"profile","profile":{"pid":"abc123def456","name":"کاوه","avatar":"tea","rating":1040,"wins":3,"losses":2,"draws":1}}')
	assert_str(_screen.client.account.avatar).is_equal("tea")
	_recv('{"t":"profile","profile":{"pid":"abc123def456","name":"کاوه","avatar":"unknown_face","rating":1040,"wins":3,"losses":2,"draws":1}}')
	assert_str(_screen.client.account.avatar).is_equal("tea")


func test_every_face_has_a_picture() -> void:
	for id: String in Avatars.ids():
		assert_object(Avatars.texture(id)).override_failure_message(id).is_not_null()
	assert_object(Avatars.texture("")).is_null()


func test_choosing_a_name() -> void:
	_open()
	assert_str(_button("NameButton").text).is_equal(tr("ACCOUNT_NAME_PICK"))
	_button("NameButton").pressed.emit()
	var edit: LineEdit = _screen.find_child("NameEdit", true, false)
	edit.text = " آ "
	_button("NameEnterButton").pressed.emit()
	assert_dict(_fake.last("set_name")).is_empty()
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_BAD_NAME"))
	edit.text = "کاوه"
	_button("NameEnterButton").pressed.emit()
	assert_str(_fake.last("set_name")["name"]).is_equal("کاوه")
	_recv('{"t":"error","code":"name_taken","msg":"x"}')
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_NAME_TAKEN"))
	_recv('{"t":"name_ok","profile":{"pid":"abc123def456","name":"کاوه","named":true,"rating":1040,"wins":3,"losses":2,"draws":1}}')
	assert_str(_label("NameLabel").text).contains("کاوه")
	assert_str(_button("NameButton").text).is_equal(tr("ACCOUNT_NAME_CHANGE"))
	assert_str(_status()).is_equal(tr("ACCOUNT_NAME_DONE_GET_CODE"))


func test_mail_link_carries_the_code_and_no_address() -> void:
	var link: String = AccountScreen.mail_link("ABCD-EFGH-JKMN")
	assert_str(link).starts_with("mailto:?subject=").contains("ABCD-EFGH-JKMN")


func test_quiet_cloud_save_sends_once_and_goes_away() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa", "auto_backup": true})
	PlayerData.save(PlayerData.load(SAVE), SAVE)
	_client = OnlineClient.new()
	_client.transport = _fake
	_client.url = "ws://test"
	_client.device_path = "user://online_test_device"
	_client.account_path = OnlineHelper.ACCOUNT_PATH
	var sync: CloudSave = CloudSave.new()
	sync.client = _client
	sync.save_path = SAVE
	add_child(sync)
	_client._process(0.1)
	_recv(WELCOME)
	assert_object(CloudSave.parse(_fake.last("backup")["blob"])).is_not_null()
	_recv('{"t":"backup_ok","at":1700000000}')
	assert_bool(sync.is_queued_for_deletion()).is_true()
	assert_bool(CloudSave.due(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH), CloudSave.blob(SAVE))).is_false()


const WELCOME_GOOGLE: String = '{"t":"welcome","v":1,"google_login":true,"profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","rating":1040,"wins":3,"losses":2,"draws":1}}'


func _start_google() -> Array[String]:
	var opened: Array[String] = []
	_screen.open_url = func(url: String) -> void: opened.append(url)
	_button("GoogleButton").pressed.emit()
	assert_str(_fake.last("google_start")["t"]).is_equal("google_start")
	_recv('{"t":"google_url","url":"https://accounts.google.com/x"}')
	return opened


func test_google_button_is_only_there_when_the_server_has_it() -> void:
	_open()
	assert_bool(_button("GoogleButton").visible).is_false()


func test_google_link_comes_back_by_itself_and_starts_cloud_save() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	var link: Array[String] = [""]
	GoogleReturn.source = func() -> String: return link[0]
	_open(WELCOME_GOOGLE)
	assert_bool(_button("GoogleButton").visible).is_true()
	assert_array(_start_google()).is_equal(["https://accounts.google.com/x"])
	link[0] = "hirtashk://google/048213"
	assert_bool(GoogleReturn.reopened(OnlineHelper.ACCOUNT_PATH)).is_true() # اگر اندروید بازی را بسته بود، خانه به این صفحه می‌آید
	_screen.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_bool(_screen.online).is_false() # از نو وصل می‌شود
	_client._process(0.1)
	_recv(WELCOME_GOOGLE)
	assert_str(_fake.last("google_code")["code"]).is_equal("048213")
	_recv('{"t":"google_ok","profile":{"pid":"abc123def456","name":"پهلوان ۱۲۳۴","google":true,"rating":1040,"wins":3,"losses":2,"draws":1}}')
	assert_str(_status()).is_equal(tr("ACCOUNT_GOOGLE_DONE"))
	assert_str(_button("GoogleButton").text).is_equal(tr("ACCOUNT_GOOGLE_ON"))
	assert_object(CloudSave.parse(_fake.last("backup")["blob"])).is_not_null()
	assert_bool(GoogleReturn.reopened(OnlineHelper.ACCOUNT_PATH)).is_false()
	GoogleReturn.source = Callable()


func test_google_account_with_a_profile_asks_before_switching() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	_open(WELCOME_GOOGLE)
	_start_google()
	(_screen.find_child("GoogleEdit", true, false) as LineEdit).text = "۱۲۳"
	_button("GoogleEnterButton").pressed.emit()
	assert_dict(_fake.last("google_code")).is_empty()
	(_screen.find_child("GoogleEdit", true, false) as LineEdit).text = "۱۲۳۴۵۶"
	_button("GoogleEnterButton").pressed.emit()
	assert_str(_fake.last("google_code")["code"]).is_equal("123456")
	_recv('{"t":"google_account","name":"کاوه","rating":1234}')
	assert_dict(_fake.last("google_switch")).is_empty()
	_confirm_yes()
	assert_str(_fake.last("google_switch")["t"]).is_equal("google_switch")
	_recv(RECOVERED)
	assert_str(_fake.last("restore")["t"]).is_equal("restore")


func test_google_can_be_detached() -> void:
	_open(WELCOME_GOOGLE.replace('"rating"', '"google":true,"rating"'))
	_button("GoogleButton").pressed.emit()
	assert_dict(_fake.last("google_unlink")).is_empty()
	_confirm_yes()
	assert_str(_fake.last("google_unlink")["t"]).is_equal("google_unlink")
	_recv(WELCOME_GOOGLE.replace("welcome", "google_ok"))
	assert_str(_status()).is_equal(tr("ACCOUNT_GOOGLE_REMOVED"))
	assert_str(_button("GoogleButton").text).is_equal(tr("ACCOUNT_GOOGLE"))


func test_google_return_reads_only_our_link() -> void:
	assert_str(GoogleReturn.digits("12a4567")).is_equal("124567")
	assert_str(GoogleReturn.digits("12345")).is_empty()
	GoogleReturn.source = func() -> String: return "https://evil/123456"
	assert_str(GoogleReturn.take()).is_empty()
	GoogleReturn.source = func() -> String: return "hirtashk://google/123456"
	assert_str(GoogleReturn.take()).is_equal("123456")
	assert_str(GoogleReturn.take()).is_empty() # هر نشانی یک بار
	GoogleReturn.source = Callable()


func test_android_manifest_has_the_way_back() -> void:
	assert_str(AndroidReturnExport.ALIAS).contains('android:scheme="hirtashk"').contains("com.godot.game.GodotApp")


const ACCOUNT_OK: String = '{"t":"account_ok","code":"ABCD-EFGH-JKMN","profile":{"pid":"abc123def456","name":"کاوه","named":true,"account":true,"rating":1040,"wins":3,"losses":2,"draws":1}}'


func _edit(n: String) -> LineEdit:
	return _screen.find_child(n, true, false) as LineEdit


func _fill(first: String, password: String) -> void:
	_edit("AccountFirstEdit").text = first
	_edit("AccountPassEdit").text = password
	_button("AccountFormEnter").pressed.emit()


func test_signup_sends_a_key_never_the_password_and_gives_the_picture() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	_open()
	_button("SignupButton").pressed.emit()
	assert_bool(_edit("AccountPassEdit").secret).is_true()
	_fill("کاوه", "12345678")
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_PASS_MIX"))
	assert_dict(_fake.last("signup")).is_empty()
	_fill("کاوه", "blue-horse-7")
	await await_millis(1500)
	assert_str(_fake.last("signup")["key"]).is_equal(PassKey.make("blue-horse-7"))
	assert_str(JSON.stringify(_fake.last("signup"))).not_contains("blue-horse-7")
	_recv(ACCOUNT_OK)
	var card: KeyCard = _screen.find_child("KeyCard", true, false)
	assert_object(card).is_not_null()
	assert_object(CloudSave.parse(_fake.last("backup")["blob"])).is_not_null()
	assert_str(_edit("AccountPassEdit").text).is_empty()
	assert_bool(_button("SignupButton").visible).is_false()
	assert_bool(_button("KeyButton").visible).is_true()
	_screen.go_back() # برگشت اندروید اول عکس را می‌بندد
	assert_bool(card.is_queued_for_deletion()).is_true()
	assert_bool(FileAccess.get_file_as_string(OnlineHelper.ACCOUNT_PATH).contains("blue-horse-7")).is_false()


func test_login_asks_then_brings_progress() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	_open()
	_button("LoginButton").pressed.emit()
	_fill("کاوه", "blue-horse-7")
	assert_dict(_fake.last("login")).is_empty()
	_confirm_yes()
	await await_millis(1500)
	assert_str(_fake.last("login")["name"]).is_equal("کاوه")
	_recv('{"t":"error","code":"bad_login","msg":"x"}')
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_LOGIN"))
	assert_bool(_button("AccountFormEnter").disabled).is_false()
	_recv(RECOVERED)
	assert_str(_fake.last("restore")["t"]).is_equal("restore")


func test_forgotten_password_code_then_new_password_without_the_old_one() -> void:
	_open()
	_button("LoginButton").pressed.emit()
	_button("ForgotButton").pressed.emit()
	assert_bool((_screen.find_child("RecoverPanel", true, false) as Control).visible).is_true()
	_edit("RecoverEdit").text = "ABCD-EFGH-JKMN"
	_button("RecoverEnterButton").pressed.emit()
	_confirm_yes()
	_recv(RECOVERED.replace('"named":true', '"named":true,"account":true'))
	_recv(JSON.stringify({"t": "restore_data", "blob": CloudSave.blob(SAVE), "at": 5}))
	assert_bool(_edit("AccountPassEdit").is_visible_in_tree()).is_true()
	assert_bool(_edit("AccountFirstEdit").visible).is_false()
	_fill("", "green-river-8")
	await await_millis(1500)
	assert_bool(_fake.last("set_password").has("old")).is_false()
	assert_str(_fake.last("set_password")["key"]).has_length(64)


func test_opened_elsewhere_is_said_plainly() -> void:
	_open()
	_recv('{"t":"error","code":"signed_out","msg":"x"}')
	_screen._go_offline()
	assert_str(_status()).is_equal(tr("ACCOUNT_ERR_SIGNED_OUT"))


func test_account_offer_comes_after_wins_and_not_every_day() -> void:
	ProjectSettings.set_setting("hirtashk/server_url", "ws://test") # در سورس خالی است و هنگام ساخت فایل نصبی پر می‌شود
	var settings: SettingsStore = SettingsStore.new()
	var account: AccountStore = AccountStore.new()
	var data: SaveData = SaveData.new()
	assert_bool(AccountOffer.due(settings, account, data, 100)).is_false()
	data.wins = AccountOffer.WINS
	assert_bool(AccountOffer.due(settings, account, data, 100)).is_true()
	settings.account_asked_day = 100
	assert_bool(AccountOffer.due(settings, account, data, 101)).is_false()
	assert_bool(AccountOffer.due(settings, account, data, 103)).is_true()
	account.profile = {"account": true}
	assert_bool(AccountOffer.due(settings, account, data, 103)).is_false()


func test_delete_account_asks_twice_and_keeps_the_progress_of_this_phone() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "s", "prev_pid": "old", "prev_secret": "older", "auto_backup": true, "backup_at": 5})
	_open()
	var before: String = CloudSave.blob(SAVE)
	assert_bool(_button("DeleteButton").visible).is_false()
	_button("MoreButton").pressed.emit()
	assert_bool(_button("DeleteButton").visible).is_true()
	_button("DeleteButton").pressed.emit()
	_confirm_yes()
	await await_idle_frame()
	assert_dict(_fake.last("delete_account")).is_empty()
	_confirm_yes()
	assert_str(_fake.last("delete_account")["t"]).is_equal("delete_account")
	_recv('{"t":"account_deleted"}')
	assert_str(_status()).is_equal(tr("ACCOUNT_DELETED"))
	assert_bool(_button("SignupButton").disabled).is_true()
	assert_str(_label("NameLabel").text).is_equal(tr("ACCOUNT_NO_PROFILE"))
	var left: AccountStore = AccountStore.load_from(OnlineHelper.ACCOUNT_PATH)
	assert_bool(left.has_credentials() or left.auto_backup or left.backup_at > 0).is_false()
	assert_str(left.prev_pid + left.prev_secret).is_empty()
	assert_str(CloudSave.blob(SAVE)).is_equal(before)


func test_the_guess_card_opens_the_change_password_form_only_for_an_account() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa", "profile": {"pid": "abc123def456", "name": "کاوه", "rating": 1000, "wins": 0, "losses": 0, "draws": 0, "account": true}})
	AccountScreen.want_change = true
	_open("")
	assert_int(_screen._form).is_equal(AccountScreen.Form.CHANGE)
	assert_bool(AccountScreen.want_change).is_false()
