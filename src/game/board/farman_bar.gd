class_name FarmanBar
extends Button
## دکمه‌ی فرمان کنار رجز: نام فرمانده، حالت‌ها (آماده، لغو، استفاده‌شده) و نگه‌داشتن برای توضیح.

## بازیکن دکمه را (کوتاه) زد.
signal activated
## بازیکن دکمه را نگه داشت؛ توضیح فرمان.
signal info_requested

const HOLD_SEC: float = 0.5
## مدال کمی از لبه‌ی دکمه بیرون می‌زند.
const MEDALLION_SIZE: float = 104.0
const MEDALLION_OVERHANG: float = 22.0
const PLAQUE_SHADER: Shader = preload("res://assets/shaders/farman_plaque.gdshader")

var _held_shown: bool = false
var _press_id: int = 0
var _medallion: CommanderMedallion
var _plaque: ColorRect


func _ready() -> void:
	pressed.connect(_on_pressed)
	button_down.connect(_on_down)
	button_up.connect(func() -> void: _press_id += 1)
	UiMotion.add_press_bounce(self)
	_add_plaque()
	_medallion = CommanderMedallion.make(MEDALLION_SIZE)
	add_child(_medallion)
	resized.connect(_place_medallion)
	_place_medallion()


## لوح گره‌دار زیر متن (پس‌زمینه‌ی سبک دکمه شفاف می‌شود و فقط لبه‌ی طلایی‌اش می‌ماند).
func _add_plaque() -> void:
	_plaque = ColorRect.new()
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque.show_behind_parent = true
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PLAQUE_SHADER
	_plaque.material = mat
	add_child(_plaque)
	_plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(func() -> void: mat.set_shader_parameter("box", size))
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = get_theme_stylebox(st).duplicate()
		if style is StyleBoxFlat:
			(style as StyleBoxFlat).bg_color.a = 0.0
		else: # لوح تم زیر لوح خودش دیده نشود؛ فقط حاشیه‌های درونی می‌ماند
			var blank: StyleBoxEmpty = StyleBoxEmpty.new()
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				blank.set_content_margin(side, style.get_content_margin(side))
			style = blank
		add_theme_stylebox_override(st, style)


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
	_medallion.set_commander(session.farman_commander())
	_medallion.set_state(not disabled and targeting.mode == FarmanTargeting.Mode.IDLE, used)
	var mat: ShaderMaterial = _plaque.material as ShaderMaterial
	mat.set_shader_parameter("ready", 1.0 if not disabled else 0.0)
	mat.set_shader_parameter("used", 1.0 if used else 0.0)


static func commander_name(session: MatchSession) -> String:
	return (session.state.db.commanders[session.farman_commander()] as CommanderDef).name_fa


## «نام: توضیح» فرمانده‌ی بازیکن. فرمان هیرتاشک از نامه‌ی مجهزش می‌آید (Farman.ability)، پس توضیح هم از نامه است.
static func description(session: MatchSession) -> String:
	var key: String = "FARMAN_DESC_" + session.farman_commander().to_upper()
	var p: PlayerState = session.state.players[0]
	if p.commander_id == "hirtashk" and session.state.db.letters.has(p.letter_id):
		key = "LETTER_DESC_" + p.letter_id.to_upper()
	return commander_name(session) + ": " + TranslationServer.translate(key)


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
