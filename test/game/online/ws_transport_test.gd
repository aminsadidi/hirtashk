extends GdUnitTestSuite
## سوکت در رشته‌ی جدا: هیچ کار شبکه‌ای رشته‌ی اصلی را نگه نمی‌دارد.

const PORT: int = 19873


## سروری که می‌پذیرد ولی هیچ‌وقت جواب نمی‌دهد.
func test_a_silent_server_never_blocks_the_game() -> void:
	var server: TCPServer = TCPServer.new()
	assert_int(server.listen(PORT, "127.0.0.1")).is_equal(OK)
	var t: WsTransport = WsTransport.new()
	var start: int = Time.get_ticks_msec()
	assert_int(t.open("wss://127.0.0.1:%d" % PORT)).is_equal(OK)
	assert_int(t.status()).is_equal(WebSocketPeer.STATE_CONNECTING)
	await await_millis(200)
	assert_int(t.status()).is_equal(WebSocketPeer.STATE_CONNECTING)
	start = Time.get_ticks_msec()
	t.close()
	assert_int(Time.get_ticks_msec() - start).is_less(50)
	assert_int(t.status()).is_equal(WebSocketPeer.STATE_CLOSED)
	await await_millis(200)
	WsTransport._reap()
	assert_int(WsTransport._threads.size()).is_equal(0)
	server.stop()


func test_talks_both_ways_and_delivers_the_last_message_before_closing() -> void:
	var server: TCPServer = TCPServer.new()
	assert_int(server.listen(PORT + 1, "127.0.0.1")).is_equal(OK)
	var t: WsTransport = WsTransport.new()
	t.open("ws://127.0.0.1:%d" % (PORT + 1))
	var peer: WebSocketPeer = WebSocketPeer.new()
	for i: int in 100:
		await await_millis(10)
		if server.is_connection_available():
			peer.accept_stream(server.take_connection())
		peer.poll()
		if t.status() == WebSocketPeer.STATE_OPEN and peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
			break
	assert_int(t.status()).is_equal(WebSocketPeer.STATE_OPEN)
	peer.send_text("سلام")
	peer.poll()
	await await_millis(100)
	assert_str(str(t.next_text())).is_equal("سلام")
	assert_object(t.next_text()).is_null()
	t.send_text("retreat")
	t.close() # همان لحظه: پیام آخر باید برسد
	var got: String = ""
	for i: int in 400:
		OS.delay_msec(1)
		peer.poll()
		if peer.get_ready_state() == WebSocketPeer.STATE_OPEN and peer.get_available_packet_count() > 0:
			got = peer.get_packet().get_string_from_utf8()
	assert_str(got).is_equal("retreat")
	assert_int(peer.get_ready_state()).is_equal(WebSocketPeer.STATE_CLOSED)
	WsTransport._reap()
	assert_int(WsTransport._threads.size()).is_equal(0)
	server.stop()


func test_a_bad_address_is_just_a_closed_connection() -> void:
	var t: WsTransport = WsTransport.new()
	t.open("nonsense://")
	for i: int in 100: # زمان واقعی، نه ساعت موتور
		if t.status() == WebSocketPeer.STATE_CLOSED:
			break
		OS.delay_msec(5)
	assert_int(t.status()).is_equal(WebSocketPeer.STATE_CLOSED)
	t.close()


func test_quitting_collects_every_thread() -> void:
	var server: TCPServer = TCPServer.new()
	assert_int(server.listen(PORT + 2, "127.0.0.1")).is_equal(OK)
	var a: WsTransport = WsTransport.new()
	a.open("wss://127.0.0.1:%d" % (PORT + 2))
	WsTransport.shutdown()
	assert_int(WsTransport._threads.size()).is_equal(0)
	assert_int(WsTransport._links.size()).is_equal(0)
	server.stop()
