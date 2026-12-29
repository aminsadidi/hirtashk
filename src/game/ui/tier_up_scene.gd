class_name TierUpScene
extends Control
## صحنه‌ی تمام‌صفحه‌ی رده‌ی تازه: کارت بزرگ وسط می‌آید، می‌لرزد و نور می‌گیرد، تصویر تازه با لبه‌ای از نور طلایی
## از پایین روی تصویر قدیم بالا می‌آید، بعد انفجار نور و نام رده. لمس هرجا می‌بندد.

const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const SHADER: Shader = preload("res://assets/shaders/tier_up.gdshader")
const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const CARD_SIZE: Vector2 = Vector2(100, 140)
const CARD_SCALE: float = 3.2
const CENTER_Y: float = 0.42
const ENTER_SECONDS: float = 0.4
const CHARGE_SECONDS: float = 0.8
const WIPE_SECONDS: float = 1.0
const SFX_HIT_AT: float = 0.8 # ضربه‌ی صدای ارتقا این‌قدر بعد از شروعش است
const EDGE_COLOR: Color = Color(1.0, 0.86, 0.5)
const TITLE_COLOR: Color = Color(1.0, 0.82, 0.36)
## رنگ نور هر رده (۱ تا ۴): مس، طلای روشن، طلا، طلای گرم.
const TIER_GLOW: Array[Color] = [Color(0.9, 0.6, 0.4), Color(1.0, 0.88, 0.6), Color(1.0, 0.75, 0.3), Color(1.0, 0.62, 0.2)]

## پایان نمایش (برای تست و کنترل)
var finished: bool = false
var _stage: Control
var _clip: Control
var _new_card: BoardCard
var _edge: Control
var _bg_mat: ShaderMaterial
var _labels: Array[Control] = []
var _id: String = ""
var _tier: int = 1


## صحنه را روی host (تمام‌صفحه) می‌گذارد و پخش می‌کند.
static func open(host: Control, def: CardDef, old_level: int, new_level: int) -> TierUpScene:
	var scene: TierUpScene = TierUpScene.new()
	host.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.z_index = 70
	scene._build(def, old_level, new_level)
	scene._play()
	return scene


func _build(def: CardDef, old_level: int, new_level: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var tier: int = CardLook.art_tier(new_level)
	_id = def.id
	_tier = tier
	var bg: ColorRect = ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = SHADER
	_bg_mat.set_shader_parameter("glow_color", TIER_GLOW[tier - 1])
	_bg_mat.set_shader_parameter("center", Vector2(0.5, CENTER_Y))
	_bg_mat.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	bg.material = _bg_mat
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.layout_direction = Control.LAYOUT_DIRECTION_LTR # جاها مطلق‌اند؛ در فارسی آینه نشوند
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = CARD_SIZE
	_stage.pivot_offset = CARD_SIZE / 2.0
	_stage.position = Vector2(size.x / 2.0, size.y * CENTER_Y) - CARD_SIZE / 2.0
	add_child(_stage)
	_stage.add_child(_card(def, old_level))
	_clip = Control.new()
	_clip.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.position = Vector2(0, CARD_SIZE.y)
	_clip.size = Vector2(CARD_SIZE.x, 0)
	_stage.add_child(_clip)
	_new_card = _card(def, new_level)
	_clip.add_child(_new_card)
	_new_card.position = Vector2(0, -CARD_SIZE.y) # پس از پیوستن؛ پیش از آن گودو در فارسی x را آینه می‌کرد و چهره‌ی تازه بیرون کادر می‌افتاد
	# لبه‌ی نور: هاله‌ی پهن کم‌رنگ و خط باریک داغ
	_edge = Control.new()
	_edge.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.modulate.a = 0.0
	_stage.add_child(_edge)
	_edge.position = Vector2(-6.0, CARD_SIZE.y)
	for band: Vector2 in [Vector2(9.0, 0.3), Vector2(4.0, 0.6), Vector2(1.2, 1.0)]:
		var line: ColorRect = ColorRect.new()
		line.layout_direction = Control.LAYOUT_DIRECTION_LTR
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.color = Color(EDGE_COLOR, band.y) if band.y < 1.0 else Color(1, 1, 0.92)
		line.size = Vector2(CARD_SIZE.x + 12.0, band.x)
		line.position = Vector2(0, -band.x / 2.0)
		_edge.add_child(line)
	var title: Label = _label(tr("COLLECTION_NEW_TIER"), 64, TITLE_COLOR)
	title.position.y = size.y * CENTER_Y - CARD_SIZE.y * CARD_SCALE / 2.0 - 130.0
	var sub: Label = _label(tr("TIERUP_TIER_FMT") % [def.name_fa, Fa.digits(tier)], 48, Color.WHITE)
	sub.position.y = size.y * CENTER_Y + CARD_SIZE.y * CARD_SCALE / 2.0 + 50.0
	var hint: Label = _label(tr("TIERUP_TAP"), 28, Color(1, 1, 1, 0.6))
	hint.position.y = size.y - 140.0
	_labels = [title, sub, hint]
	for l: Control in _labels:
		l.modulate.a = 0.0


func _card(def: CardDef, level: int) -> BoardCard:
	var card: BoardCard = BOARD_CARD.instantiate()
	card.theme = CARD_THEME
	card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	card.card_info = BoardCard.face_of(def, level)
	card.can_be_interacted_with = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = CARD_SIZE
	card.ready.connect(card.show_info, CONNECT_ONE_SHOT)
	return card


func _label(text: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.size = Vector2(size.x, 0)
	return l


func _play() -> void:
	var big: Vector2 = Vector2.ONE * CARD_SCALE
	_stage.scale = big * 0.3
	var t: Tween = create_tween()
	t.tween_method(_set_bg.bind("veil"), 0.0, 1.0, 0.25)
	t.parallel().tween_property(_stage, "scale", big, ENTER_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_labels[0], "modulate:a", 1.0, 0.3).set_delay(0.15)
	# لرزش و نور گرفتن
	t.tween_method(_set_bg.bind("power"), 0.0, 0.6, CHARGE_SECONDS).set_ease(Tween.EASE_IN)
	var beats: int = 6
	for i: int in beats:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		t.parallel().tween_property(_stage, "rotation", deg_to_rad(1.5 + i * 0.5) * side, CHARGE_SECONDS / beats).set_delay(CHARGE_SECONDS * i / beats)
	t.tween_callback(func() -> void: Haptics.buzz(20))
	t.tween_property(_stage, "rotation", 0.0, 0.08)
	# تصویر تازه از پایین بالا می‌آید
	t.tween_property(_edge, "modulate:a", 1.0, 0.08)
	t.tween_method(_wipe, 0.0, 1.0, WIPE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(_set_bg.bind("power"), 0.6, 1.0, WIPE_SECONDS)
	t.parallel().tween_callback(Sfx.play.bind("tier_up")).set_delay(WIPE_SECONDS - SFX_HIT_AT)
	t.tween_callback(_impact)
	t.tween_property(_edge, "modulate:a", 0.0, 0.15)
	t.parallel().tween_property(_stage, "scale", big * 1.08, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_stage, "scale", big, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_labels[1], "modulate:a", 1.0, 0.3)
	t.parallel().tween_method(_set_bg.bind("power"), 1.0, 0.7, 0.6)
	t.tween_callback(_enter_the_field)
	t.tween_interval(TierEntrance.TURN_SECONDS * 2.0 + TierEntrance.leap_seconds(_id, _tier))
	t.tween_property(_labels[2], "modulate:a", 1.0, 0.4)
	t.tween_callback(func() -> void: finished = true)


func _set_bg(v: float, param: String) -> void:
	_bg_mat.set_shader_parameter(param, v)


## v از ۰ تا ۱: چه بخشی از کارت (از پایین) تصویر تازه را نشان می‌دهد.
func _wipe(v: float) -> void:
	var h: float = CARD_SIZE.y * v
	_clip.position.y = CARD_SIZE.y - h
	_clip.size.y = h
	_new_card.position.y = -(CARD_SIZE.y - h)
	_edge.position.y = CARD_SIZE.y - h


func _impact() -> void:
	_clip.clip_contents = false # پرتوهای رده‌ی ۴ بیرون قاب
	Juice.flash_screen(self, Juice.FLASH_COLOR, 0.35)
	# Juice فقط مقیاس خود کارت را می‌بیند؛ جانشینی به اندازه‌ی کارت بزرگ‌شده
	var proxy: Control = Control.new()
	proxy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(proxy)
	proxy.size = CARD_SIZE * CARD_SCALE
	proxy.global_position = _stage.global_position
	Juice.flash_ring(self, proxy)
	Juice.burst(self, proxy, Juice.GOLD_COLOR)
	Juice.burst(self, proxy)
	proxy.queue_free()
	Haptics.buzz(50)


## همان ورودی که از این به بعد در نبرد می‌بیند.
func _enter_the_field() -> void:
	for c: Node in _stage.get_children(): # چهره‌ی قدیم دیگر پشتش پیدا نشود
		if c is BoardCard:
			(c as BoardCard).hide()
	TierEntrance.show_off(self, _new_card, _tier)


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		accept_event()
		queue_free()
