extends GdUnitTestSuite
## تأیید خرید با سرور: نگاشت پاسخ‌ها، اتصال کوتاه با انتقال جعلی، زمان‌گذشتن و حالت بی‌سرور.

const WELCOME: String = '{"t":"welcome","v":1}'

var fake: FakeTransport


func before_test() -> void:
	fake = FakeTransport.new()
	OnlineHelper.set_account({})


func after_test() -> void:
	OnlineHelper.set_account({})


func _verifier(timeout: float = 0.3) -> ServerPurchaseVerifier:
	var v: ServerPurchaseVerifier = ServerPurchaseVerifier.new()
	v.url = "ws://test"
	v.timeout_seconds = timeout
	v.client_factory = func() -> OnlineClient:
		var c: OnlineClient = OnlineClient.new()
		c.transport = fake
		c.device_path = "user://online_test_device"
		c.account_path = OnlineHelper.ACCOUNT_PATH
		c.url = "ws://test"
		return c
	return v


func _reply(sku: String, token: String, fields: Dictionary) -> String:
	var msg: Dictionary = {"t": "purchase_verified", "sku": sku, "token": token}
	msg.merge(fields)
	return JSON.stringify(msg)


func test_base_verifier_is_always_unknown() -> void:
	assert_str(PurchaseVerifier.new().verify("coins_small", "t")).is_equal("unknown")


func test_result_mapping() -> void:
	var small: String = Store.COINS_SMALL
	assert_str(ServerPurchaseVerifier.result_for({"valid": true}, small)).is_equal("valid")
	for reason: String in ["not_found", "not_purchased"]:
		assert_str(ServerPurchaseVerifier.result_for({"valid": false, "reason": reason}, small)).is_equal("invalid")
	for reason: String in ["not_configured", "unavailable", "bad_request", "weird", ""]:
		assert_str(ServerPurchaseVerifier.result_for({"valid": false, "reason": reason}, small)).is_equal("unknown")
	var used: Dictionary = {"valid": false, "reason": "token_used"}
	assert_str(ServerPurchaseVerifier.result_for(used, small)).is_equal("invalid")
	assert_str(ServerPurchaseVerifier.result_for(used, Store.GOLD_CHEST)).is_equal("invalid")
	assert_str(ServerPurchaseVerifier.result_for(used, Store.STARTER_PACK)).is_equal("unknown")


func test_no_server_url_is_unknown_without_connecting() -> void:
	var v: ServerPurchaseVerifier = _verifier()
	v.url = ""
	assert_str(await v.verify("coins_small", "t1")).is_equal("unknown")
	assert_int(fake.opens).is_equal(0)


func test_valid_reply_and_cleanup() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("coins_small", "t1", {"valid": true, "purchaseTime": 1}))
	assert_str(await _verifier().verify("coins_small", "t1")).is_equal("valid")
	var sent: Dictionary = fake.last("verify_purchase")
	assert_str(sent["sku"]).is_equal("coins_small")
	assert_str(sent["token"]).is_equal("t1")
	assert_str(fake.last("hello")["t"]).is_equal("hello")
	assert_int(fake.state).is_equal(WebSocketPeer.STATE_CLOSED)


func test_invalid_replies() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("coins_small", "t1", {"valid": false, "reason": "not_found"}))
	assert_str(await _verifier().verify("coins_small", "t1")).is_equal("invalid")


func test_token_used_depends_on_product() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("coins_small", "t1", {"valid": false, "reason": "token_used"}))
	assert_str(await _verifier().verify("coins_small", "t1")).is_equal("invalid")
	fake = FakeTransport.new()
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("starter_pack", "t2", {"valid": false, "reason": "token_used"}))
	assert_str(await _verifier().verify("starter_pack", "t2")).is_equal("unknown")


func test_not_configured_is_unknown() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("coins_small", "t1", {"valid": false, "reason": "not_configured"}))
	assert_str(await _verifier().verify("coins_small", "t1")).is_equal("unknown")


func test_timeout_is_unknown() -> void:
	fake.inbox.append(WELCOME) # سرور جواب نمی‌دهد
	assert_str(await _verifier(0.2).verify("coins_small", "t1")).is_equal("unknown")
	assert_int(fake.state).is_equal(WebSocketPeer.STATE_CLOSED)


func test_reply_for_another_token_is_ignored() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append(_reply("coins_small", "other", {"valid": false, "reason": "not_found"}))
	assert_str(await _verifier(0.2).verify("coins_small", "t1")).is_equal("unknown")


func test_connection_failure_is_unknown() -> void:
	fake.open_result = ERR_CANT_CONNECT
	assert_str(await _verifier().verify("coins_small", "t1")).is_equal("unknown")


func test_server_error_before_the_reply_is_unknown_at_once() -> void:
	fake.inbox.append(WELCOME)
	fake.inbox.append('{"t":"error","code":"bad_version","msg":"x"}')
	var started: int = Time.get_ticks_msec()
	assert_str(await _verifier(5.0).verify("coins_small", "t1")).is_equal("unknown")
	assert_int(Time.get_ticks_msec() - started).is_less(3000) # نه ۱۰ ثانیه انتظار
