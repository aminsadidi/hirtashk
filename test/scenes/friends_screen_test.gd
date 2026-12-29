extends GdUnitTestSuite
## «دوستان»: افزودن، پذیرفتن، دعوت، پیوستن، حذف و حالت‌های بی‌نام و بی‌اینترنت.

var _fake: FakeTransport
var _client: OnlineClient
var _screen: FriendsScreen
var _went: Array[String] = []


func before_test() -> void:
	OnlineHelper.set_account({})
	_fake = FakeTransport.new()
	_went.clear()


func after_test() -> void:
	OnlineHelper.set_account({})
	Matchmaking.call_friend = {}
	Matchmaking.answer_code = ""


func _make_client() -> OnlineClient:
	var c: OnlineClient = auto_free(OnlineClient.new())
	c.transport = _fake
	c.url = "ws://test"
	c.device_path = "user://online_test_device"
	c.account_path = OnlineHelper.ACCOUNT_PATH
	return c


func _open(named: bool = true) -> void:
	_client = _make_client()
	_screen = auto_free(load(FriendsScreen.PATH).instantiate())
	_screen.client = _client
	_screen.on_open = func(path: String) -> void: _went.append(path)
	add_child(_screen)
	_client._process(0.1)
	_recv('{"t":"welcome","v":1,"profile":{"pid":"abc123def456","name":"کاوه","named":%s,"rating":1000},"secret":"aa"}' % named)


func _recv(text: String) -> void:
	_fake.inbox.append(text)
	_client._process(0.1)


func _press(id: String, index: int = 0) -> void:
	(_screen.find_children(id + "*", "Button", true, false)[index] as Button).pressed.emit()


func _all_text() -> String:
	return " | ".join(_screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


const LIST: String = '{"t":"friends","asks":[{"id":"q1","name":"سهراب"}],"list":[{"id":"f1","name":"آرش","rating":1100,"state":"offline"},{"id":"f2","name":"گردآفرید","rating":1200,"state":"online"},{"id":"f3","name":"بیژن","rating":900,"state":"online","code":"ABC234"},{"broken":1},7]}'


func test_named_player_adds_a_friend_by_name() -> void:
	_open()
	assert_dict(_fake.last("friends")).is_not_empty()
	_recv('{"t":"friends","asks":[],"list":[]}')
	assert_str(_all_text()).contains(tr("FRIENDS_EMPTY"))
	_screen.name_edit.text = " گردآفرید "
	_screen.add_button.pressed.emit()
	assert_str(_fake.last("friend_add")["name"]).is_equal("گردآفرید")
	_recv('{"t":"friend_added","result":"sent","name":"گردآفرید"}')
	_recv('{"t":"friends","asks":[],"list":[]}')
	assert_str(_all_text()).contains(tr("FRIENDS_SENT_FMT") % "گردآفرید") # فهرست تازه پیام را پاک نمی‌کند
	_recv('{"t":"error","code":"no_player","msg":"x"}')
	assert_str(_all_text()).contains(tr("FRIENDS_ERR_NONE"))


func test_requests_first_then_the_caller_then_who_is_online() -> void:
	_open()
	_recv(LIST)
	var text: String = _all_text()
	var last: int = -1
	for who: String in ["سهراب", "بیژن", "گردآفرید", "آرش"]:
		assert_int(text.find(who)).is_greater(last)
		last = text.find(who)
	_press("AskYes")
	assert_dict(_fake.last("friend_answer")).contains_key_value("yes", true)
	assert_str(_fake.last("friend_answer")["id"]).is_equal("q1")
	assert_bool(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).has_friends).is_true()


func test_answer_a_call_or_invite() -> void:
	_open()
	_recv(LIST)
	_press("FriendFight", 0)
	assert_str(Matchmaking.answer_code).is_equal("ABC234")
	assert_array(_went).is_equal([FriendsScreen.MATCHMAKING_SCENE])
	_press("FriendFight", 1)
	assert_dict(Matchmaking.call_friend).is_equal({"id": "f2", "name": "گردآفرید"})


func test_remove_asks_first_and_back_closes_the_question() -> void:
	_open()
	_recv(LIST)
	_press("FriendRemove", 1)
	_screen.go_back()
	assert_dict(_fake.last("friend_remove")).is_empty()
	await await_idle_frame()
	_press("FriendRemove", 1)
	(_screen.find_child("AskCard", true, false) as AskCard).yes.pressed.emit()
	assert_str(_fake.last("friend_remove")["id"]).is_equal("f2")


func test_without_a_name_it_leads_to_the_account_page() -> void:
	_open(false)
	assert_dict(_fake.last("friends")).is_empty()
	assert_bool(_screen.add_button.is_visible_in_tree()).is_false()
	_screen.name_button.pressed.emit()
	assert_array(_went).is_equal([FriendsScreen.ACCOUNT_SCENE])


func test_offline_offers_another_try() -> void:
	_fake.open_result = ERR_CANT_CONNECT
	_client = _make_client()
	_screen = auto_free(load(FriendsScreen.PATH).instantiate())
	_screen.client = _client
	add_child(_screen)
	assert_bool(_screen.retry_button.visible).is_true()
	assert_str(_all_text()).contains(tr("FRIENDS_NO_NET"))


func _matchmaking() -> Matchmaking:
	_client = _make_client()
	var mm: Matchmaking = auto_free(load("res://scenes/online/matchmaking.tscn").instantiate())
	mm.client = _client
	add_child(mm)
	_client._process(0.1)
	_recv('{"t":"welcome","v":1}')
	return mm


func test_matchmaking_opens_a_room_and_calls_the_friend() -> void:
	Matchmaking.call_friend = {"id": "f2", "name": "گردآفرید"}
	var mm: Matchmaking = _matchmaking()
	assert_dict(_fake.last("queue")).is_empty()
	assert_dict(_fake.last("create_room")).is_not_empty()
	_recv('{"t":"room_created","code":"XYZ789"}')
	assert_str(_fake.last("friend_invite")["id"]).is_equal("f2")
	_recv('{"t":"friend_invite_ok","online":false}')
	assert_str((mm.find_child("HintLabel", true, false) as Label).text).is_equal(tr("FRIENDS_CALLED_OFFLINE"))
	assert_dict(Matchmaking.call_friend).is_empty() # بار بعد جست‌وجوی معمولی است


func test_matchmaking_joins_the_calling_friend() -> void:
	Matchmaking.answer_code = "ABC234"
	_matchmaking()
	assert_str(_fake.last("join_room")["code"]).is_equal("ABC234")
	assert_dict(_fake.last("queue")).is_empty()


func test_home_asks_the_server_less_often_while_nothing_is_new() -> void:
	var quiet: Dictionary = {"list": [{"id": "a", "name": "ب"}], "asks": []}
	FriendWatch._gap = FriendWatch.EVERY_MSEC
	FriendWatch.learn(quiet)
	assert_int(FriendWatch._gap).is_equal(FriendWatch.EVERY_MSEC * 2)
	for i: int in 5:
		FriendWatch.learn(quiet)
	assert_int(FriendWatch._gap).is_equal(FriendWatch.QUIET_MSEC)
	FriendWatch.learn({"list": [{"id": "a", "name": "ب", "code": "ABC234"}], "asks": []})
	assert_int(FriendWatch._gap).is_equal(FriendWatch.EVERY_MSEC)


func test_home_looks_often_only_for_players_with_friends() -> void:
	FriendWatch._gap = FriendWatch.EVERY_MSEC
	var a: AccountStore = AccountStore.new()
	var late: int = FriendWatch._last_try + FriendWatch.EVERY_MSEC
	a.profile = {"named": true}
	assert_bool(FriendWatch.due(a, late)).is_false()
	a.set_credentials("p", "s")
	a.profile = {"named": true}
	assert_bool(FriendWatch.due(a, late)).is_false()
	a.has_friends = true
	assert_bool(FriendWatch.due(a, late)).is_true()
	a.profile = {"named": false}
	assert_bool(FriendWatch.due(a, late + FriendWatch.RARELY_MSEC)).is_false()


func _status_label() -> Label:
	return _screen.find_child("StatusLabel", true, false) as Label


func test_the_empty_note_follows_the_list() -> void:
	_open()
	_recv(LIST)
	assert_bool(_status_label().visible).is_false()
	_recv('{"t":"friends","asks":[],"list":[]}') # آخرین دوست حذف شد
	assert_bool(_status_label().visible).is_true()
	assert_str(_status_label().text).is_equal(tr("FRIENDS_EMPTY"))
	_recv(LIST) # درخواست تازه رسید
	assert_bool(_status_label().visible).is_false()


func test_an_old_game_is_told_to_update() -> void:
	_open()
	_recv('{"t":"error","code":"bad_version","msg":""}')
	assert_str(_status_label().text).is_equal(tr("MM_ERR_VERSION"))


func test_calling_a_friend_never_turns_into_a_bot_battle() -> void:
	Matchmaking.call_friend = {"id": "f2", "name": "گردآفرید"}
	_client = _make_client()
	_fake.state = WebSocketPeer.STATE_CONNECTING
	var mm: Matchmaking = auto_free(load("res://scenes/online/matchmaking.tscn").instantiate())
	mm.client = _client
	add_child(mm)
	mm._process(Matchmaking.SEARCH_SECONDS + 0.1)
	assert_int(mm.state).is_equal(Matchmaking.State.ERROR)


func test_joining_again_after_a_drop_uses_the_same_code() -> void:
	Matchmaking.answer_code = "ABC234"
	var mm: Matchmaking = _matchmaking()
	_client.connection_lost.emit()
	assert_int(mm.state).is_equal(Matchmaking.State.ERROR)
	_fake.sent.clear()
	mm._retry()
	_client._process(0.1)
	_recv('{"t":"welcome","v":1}')
	assert_str(_fake.last("join_room")["code"]).is_equal("ABC234")
	assert_dict(_fake.last("queue")).is_empty()


func test_an_expired_call_never_leads_to_strangers() -> void:
	Matchmaking.answer_code = "ABC234"
	var mm: Matchmaking = _matchmaking()
	_recv('{"t":"error","code":"room_not_found","msg":""}')
	_client.connection_lost.emit()
	mm._retry()
	_client._process(0.1)
	_recv('{"t":"welcome","v":1}')
	assert_dict(_fake.last("queue")).is_empty()
	assert_int(mm.state).is_equal(Matchmaking.State.FRIEND)


func test_a_failed_invite_closes_the_room() -> void:
	Matchmaking.call_friend = {"id": "f2", "name": "گردآفرید"}
	var mm: Matchmaking = _matchmaking()
	_recv('{"t":"room_created","code":"XYZ789"}')
	_recv('{"t":"error","code":"no_player","msg":""}')
	assert_dict(_fake.last("cancel_room")).is_not_empty()
	assert_int(mm.state).is_equal(Matchmaking.State.FRIEND)
	assert_str((mm.find_child("StatusLabel", true, false) as Label).text).is_equal(tr("FRIENDS_ERR_NONE"))
