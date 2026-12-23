class_name LeagueCard
extends PanelContainer
## کارت لیگ بالای جدول: مدال رده، راه تا رده‌ی بعد، روزهای مانده‌ی فصل و جایزه‌ی فصل گذشته.

const MEDAL_DIR: String = "res://assets/ui/league/league_%s.webp"
const MEDAL: Vector2 = Vector2(176, 176)
const GOLD: Color = Color(1.0, 0.84, 0.45)
const SOFT: Color = Color(0.78, 0.8, 0.9)
const TRACK: Color = Color(0.06, 0.07, 0.18, 0.95)
const TRACK_EDGE: Color = Color(1.0, 0.8, 0.45, 0.55)
const FILL: Color = Color(0.36, 0.8, 0.76)

var claim_button: Button
var medal: TextureRect
var _name: Label
var _next: Label
var _bar: ProgressBar
var _season: Label


static func medal_art(id: String) -> Texture2D:
	return load(MEDAL_DIR % id) as Texture2D


func _init() -> void:
	name = "LeagueCard"
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	medal = TextureRect.new()
	medal.custom_minimum_size = MEDAL
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(medal)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 8)
	row.add_child(texts)
	_name = _label(texts, 42, GOLD)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 20)
	var track: StyleBoxFlat = _box(TRACK)
	track.set_border_width_all(2)
	track.border_color = TRACK_EDGE
	_bar.add_theme_stylebox_override("background", track)
	_bar.add_theme_stylebox_override("fill", _box(FILL))
	texts.add_child(_bar)
	_next = _label(texts, 26, SOFT)
	_season = _label(texts, 24, SOFT)
	claim_button = Button.new()
	claim_button.name = "ClaimButton"
	claim_button.theme_type_variation = &"PrimaryButton"
	claim_button.custom_minimum_size = Vector2(0, 88)
	claim_button.add_theme_font_size_override("font_size", 30)
	claim_button.hide()
	UiMotion.add_press_bounce(claim_button)
	column.add_child(claim_button)


## profile از AccountStore؛ خالی = هنوز وصل نشده.
func show_profile(profile: Dictionary, missions: Dictionary, now: int) -> void:
	visible = not profile.is_empty()
	if not visible:
		return
	var rating: int = int(profile["rating"])
	var i: int = League.index_of(rating)
	var rank: Dictionary = League.RANKS[i]
	medal.texture = medal_art(rank["id"])
	_name.text = tr("LEAGUE_NAME_FMT") % [tr("LEAGUE_%s" % String(rank["id"]).to_upper()), Fa.digits(rating)]
	var top: bool = i == League.RANKS.size() - 1
	_bar.visible = not top
	if top:
		_next.text = tr("LEAGUE_TOP")
	else:
		var goal: Dictionary = League.RANKS[i + 1]
		_bar.min_value = float(rank["min"])
		_bar.max_value = float(goal["min"])
		_bar.value = float(rating)
		_next.text = tr("LEAGUE_NEXT_FMT") % [Fa.digits(int(goal["min"]) - rating), tr("LEAGUE_%s" % String(goal["id"]).to_upper())]
	var best: Dictionary = League.RANKS[League.index_of(maxi(int(profile.get("peak", 0)), rating))]
	var games_left: int = League.MIN_GAMES - int(profile.get("season_games", 0))
	if games_left > 0:
		_season.text = tr("LEAGUE_GAMES_FMT") % Fa.digits(games_left)
	else:
		_season.text = tr("LEAGUE_PRIZE_FMT") % prize_text(best)
	_season.text += "\n" + tr("LEAGUE_DAYS_FMT") % Fa.digits(MonthPath.days_left(now))
	var due: Dictionary = League.due(profile, missions)
	claim_button.visible = not due.is_empty()
	if not due.is_empty():
		claim_button.text = tr("LEAGUE_CLAIM_FMT") % [tr("MONTH_%d" % int(String(due["season"]).get_slice("-", 1))), prize_text(due["rank"])]


static func prize_text(rank: Dictionary) -> String:
	var coins: String = String(TranslationServer.translate("LEAGUE_COINS_FMT")) % Fa.digits(rank["coins"])
	if int(rank["gems"]) == 0:
		return coins
	return String(TranslationServer.translate("LEAGUE_BOTH_FMT")) % [coins, Fa.digits(rank["gems"])]


func _label(parent: Node, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _box(color: Color) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(10)
	return b
