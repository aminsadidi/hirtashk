class_name DeckCell
extends Button
## یک کارت در صفحه‌ی دسته (چه در دسته، چه در «کارت‌های دیگرت»): چهره، نام درشت زیرش و حلقه‌ی طلایی انتخاب.

const NAME_HEIGHT: float = 34.0
const NAME_FONT: int = 25
const DIM: Color = Color(0.5, 0.5, 0.62)
const GOLD: Color = Color(1.0, 0.82, 0.36)
const RING: float = 7.0
const USE_HEIGHT: float = 72.0

var card: BoardCard
var title: Label
var touch: CardTouch
## «استفاده» روی کارت انتخاب‌شده‌ی فهرست پایین.
var use: Button
var card_id: String = ""
var _ring: Panel
var _scale: float = 1.0
var _top: float = 0.0

static var _frame: StyleBoxFlat
static var _ring_style: StyleBoxFlat


func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR # جای نام و کارت از لبه‌ی چپ حساب می‌شود
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS # کشیدن به فهرست هم می‌رسد
	add_theme_font_size_override("font_size", 64)
	if _frame == null:
		_frame = HomeUi.box(Color(1, 1, 1, 0.05), Color(1, 0.8, 0.45, 0.45), 14, 3)
		_ring_style = HomeUi.box(Color(1.0, 0.82, 0.36, 0.25), GOLD, 16, 5)
	for state: String in CardCell.BUTTON_STATES:
		add_theme_stylebox_override(state, _frame)
	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.add_theme_stylebox_override("panel", _ring_style)
	_ring.hide()
	add_child(_ring)
	card = CardCell.make_face(self, 1.0, true)
	title = HomeUi.label("", NAME_FONT, HomeUi.CREAM) # نام روی چهره برای این اندازه ریز است
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(title)
	use = Button.new()
	use.theme_type_variation = &"PrimaryButton"
	use.text = "COLLECTION_USE"
	use.focus_mode = Control.FOCUS_NONE
	use.add_theme_font_size_override("font_size", 28)
	use.hide()
	add_child(use)
	touch = CardTouch.attach(self)
	resized.connect(_place)


## اندازه‌ی کارت؛ صفحه‌ی کوتاه کارت کوچک‌تر دارد.
func fit(card_scale: float, width: float, top: float) -> void:
	_scale = card_scale
	_top = top
	custom_minimum_size = Vector2(width, top + CardCell.FACE_SIZE.y * card_scale + NAME_HEIGHT)
	card.scale = Vector2.ONE * card_scale
	_place()


func _place() -> void:
	var face: Vector2 = CardCell.FACE_SIZE * _scale
	card.position = Vector2((size.x - face.x) / 2.0, _top)
	_ring.position = card.position - Vector2.ONE * RING
	_ring.size = face + Vector2.ONE * RING * 2.0
	use.size = Vector2(size.x, USE_HEIGHT)
	use.position = Vector2(0.0, _top + face.y + NAME_HEIGHT - USE_HEIGHT)
	var room: float = 6.0 if _top == 0.0 else -4.0 # در فهرست پایین نام‌های بلند به هم نچسبند
	title.position = Vector2(-room, _top + face.y + 2.0)
	title.size = Vector2(size.x + room * 2.0, NAME_HEIGHT)


## id خالی = جای خالی دسته: قاب کم‌رنگ با نشان +.
func show_card(id: String, db: ContentDb, col: Collection) -> void:
	card_id = id
	var has: bool = id != ""
	self_modulate.a = 0.0 if has else 1.0
	text = "" if has else "+"
	card.visible = has
	title.text = (db.cards[id] as CardDef).name_fa if has else ""
	if has and (card.card_info.get("id", "") != id or int(card.card_info.get("level", 1)) != col.level_of(id)):
		card.card_info = BoardCard.face_of(db.cards[id], col.level_of(id))
		card.show_info()
		card.hide_name()


func mark(chosen: bool, dimmed: bool) -> void:
	_ring.visible = chosen
	card.modulate = DIM if dimmed else Color.WHITE


func flash(delay: float) -> void:
	card.modulate = Color(1.9, 1.7, 1.2)
	card.create_tween().tween_property(card, "modulate", Color.WHITE, 0.35).set_delay(delay)
