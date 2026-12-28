extends GdUnitTestSuite
## TierUpScene: تصویر رده‌ی تازه کامل جای قدیم را می‌گیرد، کارت آرام می‌گیرد و لمس صحنه را می‌بندد.


func _host() -> Control:
	var host: Control = auto_free(Control.new())
	add_child(host)
	host.size = Vector2(720, 1280)
	return host


func test_new_art_fills_the_card_and_settles() -> void:
	var def: CardDef = PlayerData.content().cards["kaveh"]
	var scene: TierUpScene = TierUpScene.open(_host(), def, 3, 4)
	var cards: Array[Node] = scene.find_children("*", "BoardCard", true, false)
	assert_int(cards.size()).is_equal(2)
	assert_int(int((cards[0] as BoardCard).card_info["level"])).is_equal(3)
	assert_int(int((cards[1] as BoardCard).card_info["level"])).is_equal(4)
	await await_millis(int((TierUpScene.ENTER_SECONDS + TierUpScene.CHARGE_SECONDS + TierUpScene.WIPE_SECONDS + TierEntrance.TURN_SECONDS * 2.0 + 1.4) * 1000.0))
	assert_bool(scene.finished).is_true()
	var clip: Control = (cards[1] as Node).get_parent() as Control
	assert_float(clip.size.y).is_equal_approx(TierUpScene.CARD_SIZE.y, 0.01)
	assert_float((cards[1] as Control).position.y).is_equal_approx(0.0, 0.01)
	var stage: Control = clip.get_parent() as Control
	assert_vector(stage.scale).is_equal_approx(Vector2.ONE * TierUpScene.CARD_SCALE, Vector2(0.001, 0.001))
	assert_float(stage.rotation).is_equal_approx(0.0, 0.0001)


func test_tap_closes() -> void:
	var def: CardDef = PlayerData.content().cards["kaveh"]
	var scene: TierUpScene = TierUpScene.open(_host(), def, 3, 4)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	scene._gui_input(tap)
	assert_bool(scene.is_queued_for_deletion()).is_true()


## چهره‌ی تازه باید درست روی چهره‌ی قدیم باز شود (یک بار بیرون از کادر افتاده بود و هیچ‌کس نمی‌دیدش).
func test_new_face_opens_exactly_over_the_old_one() -> void:
	var host: Control = auto_free(Control.new()) as Control
	host.size = Vector2(720, 1280)
	add_child(host)
	var s: TierUpScene = TierUpScene.open(host, PlayerData.content().cards["rostam"], 3, 4)
	s._wipe(1.0)
	assert_vector(s._clip.position + s._new_card.position).is_equal(Vector2.ZERO)
	assert_float(s._edge.position.x).is_equal(-6.0)
