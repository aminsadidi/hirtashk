extends GdUnitTestSuite
## CardZoom: فیلدهای پنل بزرگ از روی CardDef پر می‌شوند.

const SCENE: PackedScene = preload("res://scenes/board/card_zoom.tscn")


func test_zoom_fills_fields_from_def() -> void:
	var def: CardDef = CardDef.new()
	def.name_fa = "سهراب"
	def.kind = "hero"
	def.era = "myth"
	def.rarity = "epic"
	def.cost = 4
	def.power = 7
	def.text_fa = "متن کامل توانایی"
	var zoom: CardZoom = auto_free(SCENE.instantiate())
	add_child(zoom)
	zoom.show_def(def)
	var panel: Node = zoom.get_node("Stack/Panel") # کارت درشت بالای پنل هم برچسب‌های هم‌نام دارد
	assert_str((panel.find_child("NameLabel") as Label).text).is_equal("سهراب")
	assert_str((panel.find_child("MetaLabel") as Label).text).is_equal("اسطوره · قهرمان\nدر دماوند +۲ · سه اسطوره در یک سنگر +۳")
	assert_str((panel.find_child("CostLabel") as Label).text).is_equal("فرّ: ۴")
	assert_str((panel.find_child("PowerLabel") as Label).text).is_equal("قدرت: ۷")
	assert_str((panel.find_child("TextLabel") as Label).text).is_equal("متن کامل توانایی")


func test_tap_closes_zoom() -> void:
	var zoom: CardZoom = SCENE.instantiate()
	add_child(zoom)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	zoom.gui_input.emit(click)
	assert_bool(zoom.is_queued_for_deletion()).is_false()
	click.pressed = false
	zoom.gui_input.emit(click)
	assert_bool(zoom.is_queued_for_deletion()).is_true()


func test_dragging_turns_the_card_and_does_not_close() -> void:
	var def: CardDef = CardDef.new()
	def.rarity = "epic"
	var zoom: CardZoom = auto_free(SCENE.instantiate())
	add_child(zoom)
	zoom.show_def(def, 1)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(300, 600)
	click.pressed = true
	zoom.gui_input.emit(click)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = Vector2(385, 600)
	zoom.gui_input.emit(move)
	assert_vector((zoom.find_child("BigCard") as BoardCard).idle_tilt).is_equal_approx(Vector2(0.5, 0), Vector2(0.01, 0.01))
	click.pressed = false
	zoom.gui_input.emit(click)
	assert_bool(zoom.is_queued_for_deletion()).is_false()


## سپر و ستاره در شیدر و عددشان در نوشته با یک پرسپکتیو می‌چرخند.
func test_turned_card_moves_its_numbers_like_the_picture() -> void:
	assert_vector(BoardCard.seen_at(Vector2(96, 4), Vector2.ZERO)).is_equal_approx(Vector2(96, 4), Vector2(0.001, 0.001))
	assert_vector(BoardCard.seen_at(Vector2(50, 70), Vector2(0.3, -0.2))).is_equal_approx(Vector2(50, 70), Vector2(0.001, 0.001))
	var near: float = 50.0 - BoardCard.seen_at(Vector2(0, 70), Vector2(0.3, 0)).x
	var far: float = BoardCard.seen_at(Vector2(100, 70), Vector2(0.3, 0)).x - 50.0
	assert_float(near).is_greater(far)


func test_zoom_keeps_card_level_for_tier_art() -> void:
	var def: CardDef = CardDef.new()
	def.rarity = "legendary"
	var zoom: CardZoom = auto_free(SCENE.instantiate())
	add_child(zoom)
	zoom.show_def(def, 10)
	var big: BoardCard = zoom.find_child("BigCard") as BoardCard
	assert_int(int(big.card_info.get("level", 0))).is_equal(10)
