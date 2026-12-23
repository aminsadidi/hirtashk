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
	assert_bool(zoom.is_queued_for_deletion()).is_true()


func test_zoom_keeps_card_level_for_tier_art() -> void:
	var def: CardDef = CardDef.new()
	def.rarity = "legendary"
	var zoom: CardZoom = auto_free(SCENE.instantiate())
	add_child(zoom)
	zoom.show_def(def, 10)
	var big: BoardCard = zoom.find_child("BigCard") as BoardCard
	assert_int(int(big.card_info.get("level", 0))).is_equal(10)
