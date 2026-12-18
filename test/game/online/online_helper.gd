class_name OnlineHelper
extends RefCounted
## ساخت نمای ردشده‌ی سرور از یک MatchSession آفلاین و کلاینت وصل‌شده با انتقال جعلی.


## نمای بازیکن ۰ مثل سرور: دست حریف و دسته‌ها خالی، بذر صفر، سنگر پنهان "hidden".
static func view_of(s: MatchState) -> Dictionary:
	var d: Dictionary = s.to_dict()
	var hand_count: int = s.players[1].hand.size()
	var counts: Array = [s.players[0].deck.size(), s.players[1].deck.size()]
	for p: Dictionary in d["players"]:
		p["deck"] = []
	d["players"][1]["hand"] = []
	d["opponent_hand_count"] = hand_count
	d["deck_counts"] = counts
	d["seed"] = "0000000000000000"
	d["rng"] = "0000000000000000"
	d["pending"] = []
	for l: Dictionary in d["locations"]:
		if not l["revealed"]:
			l["def_id"] = "hidden"
	return d


const ACCOUNT_PATH: String = "user://online_test_account.json"


## حساب آزمایشی را می‌نویسد (account خالی = فایل حذف می‌شود).
static func set_account(account: Dictionary) -> void:
	if account.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT_PATH))
		return
	FileAccess.open(ACCOUNT_PATH, FileAccess.WRITE).store_string(JSON.stringify(account))


static func connected_client(fake: FakeTransport, welcome: String = '{"t":"welcome","v":1}') -> OnlineClient:
	var c: OnlineClient = OnlineClient.new()
	c.transport = fake
	c.device_path = "user://online_test_device"
	c.account_path = ACCOUNT_PATH
	c.url = "ws://test"
	c.connect_to_server()
	c._process(0.1)
	fake.inbox.append(welcome)
	c._process(0.1)
	return c


static func start_msg(s: MatchState) -> String:
	return JSON.stringify({"t": "match_start", "match_id": "m1", "token": "tok", "view": view_of(s), "events": [], "deadline_ms": 40000})
