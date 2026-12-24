class_name HomeTabBar
extends Control
## نوار زبانه‌های پایین خانه: کارت‌ها، خانه، فروشگاه.

signal tab_pressed(page: HomeMenu.Page)

const HEIGHT: float = 124.0

## نقطه‌ی خبر هر زبانه، به ترتیب [enum HomeMenu.Page].
var dots: Array[Control] = []

var _pos: float = 1.0
var _mark: Plaque
var _buttons: Array[Button] = []
var _icons: Array[Control] = []


func _init() -> void:
	name = "TabBar"
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	custom_minimum_size = Vector2(0, HEIGHT)
	# کف یکپارچه تا لبه‌ی گوشی؛ گوشه‌هایش بیرون از صفحه‌اند و فقط خط طلایی بالا دیده می‌شود
	var ground: Plaque = Plaque.attach(self, Plaque.Kind.TRAY, {"scoop": 0.0, "rim": 3.0, "motif": 0.1})
	ground.offset_left = -40.0
	ground.offset_right = 40.0
	ground.offset_bottom = 60.0
	_mark = Plaque.make(Plaque.Kind.LAPIS, {"scoop": 15.0, "motif_size": 34.0})
	add_child(_mark)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "Tabs"
	bar.add_theme_constant_override("separation", 0)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_place_mark)
	var defs: Array = [[HomeMenu.Page.CARDS, "HOME_TAB_CARDS", "cards", "CardsTab"], [HomeMenu.Page.HOME, "HOME_TAB_HOME", "home", "HomeTab"], [HomeMenu.Page.SHOP, "HOME_TAB_SHOP", "shop", "ShopTab"]]
	for d: Array in defs:
		var button: Button = Button.new()
		button.name = d[3]
		HomeUi.make_bare(button)
		button.custom_minimum_size = Vector2(0, HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(tab_pressed.emit.bind(d[0]))
		UiMotion.add_press_bounce(button)
		var inner: VBoxContainer = VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		var icon: Control = HomeUi.render_icon(d[2], 74)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
		icon.pivot_offset = Vector2(37, 60)
		_icons.append(icon)
		inner.add_theme_constant_override("separation", -8)
		var text: Label = HomeUi.label(tr(d[1]), 28, HomeUi.CREAM)
		text.add_theme_font_override("font", HomeUi.TITLE_FONT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(text)
		HomeUi.button_content(button, [inner])
		dots.append(HomeUi.dot(button))
		bar.add_child(button)
		_buttons.append(button)


## جای لوح بین زبانه‌ها؛ کسری هنگام ورق زدن.
func show_position(pos: float) -> void:
	_pos = pos
	_place_mark()


func show_page(page: HomeMenu.Page) -> void:
	for i: int in _buttons.size():
		_buttons[i].modulate = Color.WHITE if i == int(page) else Color(0.7, 0.73, 0.86)


## لوح زبانه با انگشت بین صفحه‌ها می‌لغزد و نماد صفحه‌ی باز بزرگ می‌شود.
func _place_mark() -> void:
	if _mark == null or size.x <= 0.0:
		return
	var cell: float = size.x / 3.0
	_mark.size = Vector2(cell + 8.0, HEIGHT + 22.0)
	_mark.position = Vector2(_pos * cell - 4.0, -16.0)
	for i: int in _icons.size():
		var near: float = clampf(1.0 - absf(_pos - float(i)), 0.0, 1.0)
		_icons[i].scale = Vector2.ONE * lerpf(0.86, 1.16, near)
