class_name HomeShowcase
extends Control
## ویترین وسط خانه: پرسطح‌ترین کارت بازیکن، شناور و آرام چرخان؛ تا کارتی ارتقا نگرفته، خود هیرتاشک میزبان است.
## روزهای جشن همیشه هیرتاشک میزبان است، با لباس همان جشن؛ در مناسبت‌های دیگر قهرمان همان روز.

const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const HOST: Texture2D = preload("res://assets/brand/home_hirtashk.webp")
const HERO_SCALE: float = 2.5
const HERO_MIN_FIT: float = 1.6
const HERO_MAX_FIT: float = 3.8
const FLOAT_PIXELS: float = 10.0
const FLOAT_SECONDS: float = 2.4

var _hero: BoardCard
var _bob: Tween


func _init() -> void:
	name = "Showcase"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## یک بار هنگام ساخت خانه. feast: شناسه‌ی جشن امروز یا خالی.
func setup(collection: Collection, db: ContentDb, feast: String = "", occasion: Dictionary = {}) -> void:
	if FestivalRun.HOSTS.has(feast):
		_show_host(load(FestivalRun.HOSTS[feast]))
		return
	if not occasion.is_empty():
		_show_host(OccasionLook.figure(occasion["id"], occasion["card"]), true)
		return
	var hero_id: String = hero_card(collection, db)
	if db.cards.has(hero_id):
		_show_hero(db.cards[hero_id], maxi(1, collection.level_of(hero_id)))
	else:
		_show_host(HOST)


## پرسطح‌ترین کارت بازیکن (برابری: کارت پرقدرت‌تر، بعد شناسه)؛ بی‌کارت یا همه سطح ۱: خالی، یعنی خود هیرتاشک.
static func hero_card(collection: Collection, db: ContentDb) -> String:
	var best: String = ""
	var best_level: int = 1
	var ids: Array = collection.cards.keys()
	ids.sort()
	for id: String in ids:
		var def: CardDef = db.cards.get(id) as CardDef
		if def == null:
			continue
		var lv: int = collection.level_of(id)
		var best_def: CardDef = db.cards.get(best) as CardDef
		if lv > best_level or (lv == best_level and best_def != null and def.power > best_def.power):
			best = id
			best_level = lv
	return best


## کارت قهرمان با هاله‌ی طلایی پشتش، که بالا و پایین می‌رود و آرام کج می‌شود.
func _show_hero(def: CardDef, level: int) -> void:
	_hero = BOARD_CARD.instantiate()
	_hero.name = "HeroCard"
	_hero.theme = CARD_THEME
	_hero.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero)
	_hero.card_info = BoardCard.face_of(def, level)
	_hero.show_info()
	_hero.can_be_interacted_with = false
	_hero.scale = Vector2.ONE * HERO_SCALE
	var halo: TextureRect = TextureRect.new()
	halo.texture = _halo_texture()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.size = Vector2(520, 520)
	halo.pivot_offset = halo.size / 2.0
	add_child(halo)
	move_child(halo, 0)
	resized.connect(_place_hero.bind(halo))
	_place_hero(halo)
	var pulse: Tween = halo.create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.55, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(halo, "modulate:a", 1.0, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	var sway: Tween = _hero.create_tween().set_loops()
	sway.tween_property(_hero, "idle_tilt", Vector2(0.6, -0.3), FLOAT_SECONDS * 1.5).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_hero, "idle_tilt", Vector2(-0.6, 0.3), FLOAT_SECONDS * 1.5).set_trans(Tween.TRANS_SINE)


## هیرتاشک با هاله‌ی پشتش، که آرام نفس می‌کشد.
## half: نقاشی نیم‌تنه است و پایینش نرم محو می‌شود.
func _show_host(picture: Texture2D, half: bool = false) -> void:
	var host: TextureRect = TextureRect.new()
	host.name = "Host"
	host.texture = picture
	if half:
		var fade: ShaderMaterial = ShaderMaterial.new()
		fade.shader = CinemaLayer.SHADER
		fade.set_shader_parameter("smoke", CinemaLayer.SMOKE)
		fade.set_shader_parameter("fade_bottom", 1.0)
		fade.set_shader_parameter("fade_sides", 0.1)
		host.material = fade
	var halo: TextureRect = TextureRect.new()
	halo.texture = _halo_texture()
	for r: TextureRect in [halo, host]:
		r.layout_direction = Control.LAYOUT_DIRECTION_LTR
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(halo)
	add_child(host)
	move_child(host, 0)
	move_child(halo, 0)
	var place: Callable = func() -> void:
		var s: Vector2 = size
		halo.size = Vector2.ONE * maxf(s.y * 1.25, 400.0)
		halo.position = (s - halo.size) * 0.5
		host.size = s
		host.pivot_offset = Vector2(s.x * 0.5, s.y)
	resized.connect(place)
	place.call()
	if SettingsStore.light():
		return
	var breath: Tween = host.create_tween().set_loops()
	breath.tween_property(host, "scale", Vector2(1.006, 1.018), FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	breath.tween_property(host, "scale", Vector2.ONE, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)


func _place_hero(halo: Control) -> void:
	# ویترین کوتاه‌تر شده؛ کارت به اندازه‌ای که جا شود کوچک می‌شود و در گوشی بلند تا ۳٫۲ بزرگ.
	var fit: float = (size.y - 40.0) / maxf(_hero.size.y, 1.0)
	var hero_scale: float = clampf(fit, HERO_MIN_FIT, HERO_MAX_FIT)
	_hero.scale = Vector2.ONE * hero_scale
	halo.scale = Vector2.ONE * (hero_scale / HERO_SCALE)
	var card_size: Vector2 = _hero.size * hero_scale
	var top_left: Vector2 = (size - card_size) / 2.0
	halo.position = size / 2.0 - halo.size / 2.0
	if _bob != null:
		_bob.kill()
	_hero.position = top_left
	_bob = _hero.create_tween().set_loops()
	_bob.tween_property(_hero, "position:y", top_left.y - FLOAT_PIXELS, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	_bob.tween_property(_hero, "position:y", top_left.y + FLOAT_PIXELS, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)


static func _halo_texture() -> Texture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 0.8, 0.4, 0.55))
	gradient.add_point(0.45, Color(0.45, 0.45, 1.0, 0.18))
	gradient.set_color(gradient.get_point_count() - 1, Color(0.3, 0.3, 1.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	return tex
