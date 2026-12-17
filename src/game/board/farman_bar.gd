class_name FarmanBar
extends Button
## دکمه‌ی فرمان کنار رجز: نام فرمانده، حالت‌ها (آماده، لغو، استفاده‌شده) و نگه‌داشتن برای توضیح.

## بازیکن دکمه را (کوتاه) زد.
signal activated
## بازیکن دکمه را نگه داشت؛ توضیح فرمان.
signal info_requested

const HOLD_SEC: float = 0.5
const MEDALLION_SHADER: Shader = preload("res://assets/shaders/commander_medallion.gdshader")
## مدال کمی از لبه‌ی دکمه بیرون می‌زند.
const MEDALLION_SIZE: float = 104.0
const MEDALLION_OVERHANG: float = 22.0
const PORTRAIT_DIR: String = "res://assets/art/commanders/"

var _held_shown: bool = false
var _press_id: int = 0
var _medallion: ColorRect
var _portrait_id: String = ""


func _ready() -> void:
	pressed.connect(_on_pressed)
	button_down.connect(_on_down)
	button_up.connect(func() -> void: _press_id += 1)
	UiMotion.add_press_bounce(self)
	_medallion = ColorRect.new()
	_medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medallion.material = ShaderMaterial.new()
	(_medallion.material as ShaderMaterial).shader = MEDALLION_SHADER
	add_child(_medallion)
	_medallion.size = Vector2(MEDALLION_SIZE, MEDALLION_SIZE)
	resized.connect(_place_medallion)
	_place_medallion()


func _place_medallion() -> void:
	_medallion.position = Vector2(-MEDALLION_OVERHANG, (size.y - MEDALLION_SIZE) * 0.5)


## متن و فعال بودن را از جلسه و حالت انتخاب هدف می‌گیرد.
func refresh(session: MatchSession, busy: bool, targeting: FarmanTargeting) -> void:
	targeting.sync()
	var used: bool = session.state.players[0].farman_used
	match targeting.mode:
		FarmanTargeting.Mode.QUEUED:
			text = tr("FARMAN_READY")
		FarmanTargeting.Mode.IDLE:
			text = tr("FARMAN_USED") if used else tr("FARMAN_BTN_FMT") % commander_name(session)
		_:
			text = tr("FARMAN_CANCEL")
	var startable: bool = session.can_farman() and (session.farman_target_kind().is_empty() or not session.farman_candidates().is_empty())
	disabled = busy or (targeting.mode == FarmanTargeting.Mode.IDLE and not startable)
	_style_medallion(session.farman_commander(), used, not disabled and targeting.mode == FarmanTargeting.Mode.IDLE)


## مدال: تصویر فرمانده (اگر assets/art/commanders/<id>.png باشد)، درخشش آماده، خاکستری پس از مصرف.
func _style_medallion(commander_id: String, used: bool, ready: bool) -> void:
	var mat: ShaderMaterial = _medallion.material as ShaderMaterial
	mat.set_shader_parameter("used", 1.0 if used else 0.0)
	mat.set_shader_parameter("ready", 1.0 if ready else 0.0)
	if commander_id == _portrait_id:
		return
	_portrait_id = commander_id
	var path: String = PORTRAIT_DIR + commander_id + ".png"
	var has: bool = ResourceLoader.exists(path)
	mat.set_shader_parameter("has_portrait", has)
	if has:
		mat.set_shader_parameter("portrait", load(path))


static func commander_name(session: MatchSession) -> String:
	return (session.state.db.commanders[session.farman_commander()] as CommanderDef).name_fa


## «نام: توضیح» فرمانده‌ی بازیکن.
static func description(session: MatchSession) -> String:
	return commander_name(session) + ": " + TranslationServer.translate("FARMAN_DESC_" + session.farman_commander().to_upper())


func _on_down() -> void:
	_held_shown = false
	_press_id += 1
	var id: int = _press_id
	await get_tree().create_timer(HOLD_SEC).timeout
	if id == _press_id and button_pressed:
		_held_shown = true
		info_requested.emit()


func _on_pressed() -> void:
	if _held_shown:
		_held_shown = false
		return
	activated.emit()
