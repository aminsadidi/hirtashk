class_name HomeTopBar
extends HBoxContainer
## نوار بالای خانه: دکمه‌ی منو، سکه، جم و امتیاز لیگ.

signal menu_pressed
signal league_pressed

const HEIGHT: float = 76.0

var _menu_button: Button
var _menu_dot: Control
var _wallet_label: Label
var _wallet_pill: Control
var _gems_label: Label
var _gems_pill: Control
var _rating_pill: PanelContainer
var _rating_label: Label
var _medal: TextureRect


func _init() -> void:
	name = "TopBar"
	custom_minimum_size = Vector2(0, HEIGHT)
	add_theme_constant_override("separation", 10)
	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.custom_minimum_size = Vector2(HEIGHT, HEIGHT)
	_menu_button.tooltip_text = "HOME_MENU_TITLE"
	_menu_button.pressed.connect(menu_pressed.emit)
	Plaque.attach(_menu_button, Plaque.Kind.LAPIS, {"motif": 0.0, "scoop": 11.0, "depth": 6.0})
	HomeUi.button_content(_menu_button, [_menu_glyph()])
	UiMotion.add_press_bounce(_menu_button)
	add_child(_menu_button)
	_menu_dot = HomeUi.dot(_menu_button)
	_wallet_label = Label.new()
	_wallet_label.name = "WalletLabel"
	_wallet_pill = WalletPill.wrap(_wallet_label)
	_wallet_pill.name = "WalletPill"
	add_child(_wallet_pill)
	_gems_label = Label.new()
	_gems_label.name = "GemsLabel"
	_gems_pill = WalletPill.wrap(_gems_label, RewardTile.gem())
	_gems_pill.name = "GemsPill"
	add_child(_gems_pill)
	_rating_pill = PanelContainer.new()
	_rating_pill.name = "RatingPill"
	_rating_pill.add_theme_stylebox_override("panel", HomeUi.box(HomeUi.CALM, HomeUi.CALM_EDGE, 30, 2))
	_rating_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rating_label = HomeUi.label("", 26, HomeUi.TEAL)
	_rating_label.name = "RatingLabel"
	var league: HBoxContainer = HBoxContainer.new()
	league.add_theme_constant_override("separation", 6)
	_medal = TextureRect.new()
	_medal.custom_minimum_size = Vector2(44, 44)
	_medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	league.add_child(_medal)
	league.add_child(_rating_label)
	_rating_pill.add_child(league)
	_rating_pill.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
			league_pressed.emit())
	add_child(_rating_pill)


func show_wallet(coins: int, gems: int) -> void:
	_wallet_label.text = Fa.digits(coins)
	_gems_label.text = Fa.digits(gems)


func bump_coins() -> void:
	WalletPill.bump(_wallet_pill)


func bump_gems() -> void:
	WalletPill.bump(_gems_pill)


## نمایه‌ی حساب آنلاین؛ خالی یعنی مهمان (قرص امتیاز پنهان).
func show_rating(profile: Dictionary) -> void:
	_rating_pill.visible = not profile.is_empty()
	if _rating_pill.visible:
		_rating_label.text = Fa.digits(int(profile["rating"]))
		_medal.texture = LeagueCard.medal_art(League.RANKS[League.index_of(int(profile["rating"]))]["id"])


func show_menu_dot(shown: bool) -> void:
	_menu_dot.visible = shown


func _menu_glyph() -> Control:
	var glyph: Control = Control.new()
	glyph.draw.connect(func() -> void:
		var c: Vector2 = glyph.size / 2.0
		for y: float in [-14.0, -3.0, 8.0]:
			glyph.draw_line(c + Vector2(-14, y + 2), c + Vector2(14, y + 2), Color(0.02, 0.03, 0.12, 0.7), 6.0)
			glyph.draw_line(c + Vector2(-14, y), c + Vector2(14, y), HomeUi.CREAM, 5.0))
	glyph.resized.connect(glyph.queue_redraw)
	return glyph
