class_name BoonRow
extends Button
## یک توشه: نقاشی در قاب، نوعش، نامش و کاری که می‌کند. در پیشنهاد قابل انتخاب است و در کوله‌پشتی فقط خواندنی.

const HEIGHT: float = 218.0
const ART: Vector2 = Vector2(100, 140)
const PLATE: Color = Color(0.07, 0.075, 0.2, 0.96)
const TINTS: Dictionary = {"join": Color(0.36, 0.85, 0.78), "might": Color(1.0, 0.55, 0.38), "charm": Color(0.98, 0.78, 0.36)}

var boon: String = ""
var kind: String = "charm"
var chosen: bool = false:
	set(v):
		chosen = v
		queue_redraw()
var _texts: VBoxContainer
var _slim: bool = false


static func make(id: String, slim: bool = false) -> BoonRow:
	var row: BoonRow = BoonRow.new()
	row.boon = id
	row._slim = slim
	row.kind = "join" if id.begins_with(Journey.JOIN) else ("might" if id.begins_with(Journey.MIGHT) else "charm")
	return row


## نقاشی توشه: کارتِ خودش، یا کارت/سنگری که نماد طلسم است.
static func art_of(id: String) -> Texture2D:
	var key: String = icon_of(id)
	if PlayerData.content().cards.has(key):
		return CardLook.art_for(key, "_fg")
	return LocationLook.art_for(key, "")


static func icon_of(id: String) -> String:
	return Journey.card_of(id) if id.contains(":") else str(Journey.talisman(id).get("icon", "simorgh"))


static func is_card(id: String) -> bool:
	return PlayerData.content().cards.has(icon_of(id))


static func title_of(id: String) -> String:
	if not id.contains(":"):
		return str(Journey.talisman(id).get("name_fa", ""))
	return str((PlayerData.content().cards[Journey.card_of(id)] as CardDef).name_fa)


static func text_of(id: String) -> String:
	if not id.contains(":"):
		return str(Journey.talisman(id).get("text_fa", ""))
	if id.begins_with(Journey.MIGHT):
		return TranslationServer.translate("JOURNEY_MIGHT_FMT") % Fa.digits(int(Journey.data()["might"]))
	var def: CardDef = PlayerData.content().cards[Journey.card_of(id)]
	return TranslationServer.translate("JOURNEY_JOIN_FMT") % [Fa.digits(def.cost), Fa.digits(def.power + int(Journey.data()["join"]))]


func _ready() -> void:
	name = "Boon_" + boon.replace(":", "_")
	custom_minimum_size = Vector2(0, HEIGHT * (0.66 if _slim else 1.0))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if _slim:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		UiMotion.add_press_bounce(self)
	var art: Control = _card_face() if kind != "charm" else _painting()
	_texts = VBoxContainer.new()
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_texts.add_theme_constant_override("separation", 0 if _slim else 2)
	add_child(_texts)
	if not _slim:
		_line(tr("JOURNEY_KIND_" + kind.to_upper()), 24, TINTS[kind])
	var head: Label = _line(title_of(boon), 32 if _slim else 38, Color(1.0, 0.95, 0.82))
	head.theme_type_variation = &"HeadingLabel"
	_line(text_of(boon), 24 if _slim else 28, Color(0.88, 0.89, 0.96))
	var fit: Callable = func() -> void:
		var h: float = size.y - 28.0
		var w: float = h * ART.x / ART.y
		if kind == "charm":
			art.size = Vector2(w, h)
		art.position = Vector2(size.x - w - 18.0, 14.0)
		_texts.position = Vector2(24.0, 8.0)
		_texts.size = Vector2(size.x - w - 66.0, size.y - 16.0)
	resized.connect(fit)
	_texts.minimum_size_changed.connect(fit)
	fit.call()


## چهره‌ی واقعی کارت.
func _card_face() -> Control:
	var h: float = custom_minimum_size.y - 28.0
	var face: BoardCard = CardCell.make_face(self, h / CardCell.FACE_SIZE.y, true)
	var id: String = Journey.card_of(boon)
	face.card_info = BoardCard.face_of(PlayerData.content().cards[id] as CardDef, 1)
	face.card_info["power"] = int(face.card_info["power"]) + int(Journey.data()["join" if kind == "join" else "might"]) # عددی که در نبرد خواهد داشت
	face.show_info()
	return face


## نقاشی نماد طلسم در قاب خودش: منظره و پهلوانش، یا یک سنگر.
func _painting() -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var round: StyleBoxFlat = StyleBoxFlat.new()
	round.bg_color = Color(0.1, 0.1, 0.25)
	round.set_corner_radius_all(18)
	frame.add_theme_stylebox_override("panel", round)
	add_child(frame)
	var key: String = icon_of(boon)
	var layers: Array[Texture2D] = []
	if is_card(boon):
		layers = [CardLook.art_for(key, "_bg"), CardLook.art_for(key, "_fg")]
	else:
		layers = [LocationLook.art_for(key, "")]
	for texture: Texture2D in layers:
		var rect: TextureRect = TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(rect)
	return frame


func _line(text: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	_texts.add_child(l)
	return l


func _draw() -> void:
	var tint: Color = TINTS[kind]
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE.lerp(tint, 0.2) if chosen else PLATE
	plate.border_color = Color(tint, 1.0 if chosen else 0.5)
	plate.set_border_width_all(5 if chosen else 2)
	plate.set_corner_radius_all(24)
	plate.shadow_color = Color(tint, 0.4) if chosen else Color(0, 0, 0, 0.4)
	plate.shadow_size = 18 if chosen else 8
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
