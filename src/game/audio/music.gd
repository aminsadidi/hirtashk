class_name Music
extends Node
## موسیقی پس‌زمینه (autoload با نام MusicPlayer): در منوها «menu»، روی تخته و آموزش «battle» و برای باس‌ها «boss»؛ با تغییر صحنه کم‌کم جایگزین می‌شود.
## آهنگ نبرد دو لایه‌ی هم‌زمان دارد: پایه همیشه می‌زند و لایه‌ی دوم (درخشش سازها) با set_intensity رویش می‌آید؛ هر دو آرام‌اند.
## روی باس Music پخش می‌شود (بلندی همان اسلایدر تنظیمات است) و وقتی برنامه به پس‌زمینه برود می‌ایستد.

const DIR: String = "res://assets/audio/music/"
const BUS: StringName = &"Music"
const FADE_SECONDS: float = 1.2
const SILENT_DB: float = -60.0
## لایه‌ی اوج آهنگ‌های چندلایه.
const HIGH_LAYER: Dictionary = {"battle": "battle_high"}
## آهنگ‌هایی که مقدمه‌ی آرامشان فقط بار اول زده می‌شود؛ تکرار از این ثانیه است.
const LOOP_FROM: Dictionary = {"menu": 12.507392, "battle": 20.645102, "battle_high": 20.645102}
const INTENSITY_SECONDS: float = 1.8
## زیر صداهای بزرگ، موسیقی کمی کنار می‌رود تا ضربه شنیده شود.
const DUCK_DB: float = -9.0
const DUCK_RELEASE_DB: float = 7.0
## پس از آهنگ برد یا باخت، موسیقی منو آرام برمی‌گردد.
const AFTER_FINALE_SECONDS: float = 7.0
## صحنه‌هایی که موسیقی نبرد دارند (بخشی از مسیر فایل صحنه).
const BATTLE_SCENES: Array[String] = ["/scenes/board/", "/scenes/tutorial/"]

## شناسه‌ی آهنگی که الان باید بزند ("menu"، "battle"، "boss" یا "" برای هیچ).
var current: String = ""
## ۰ = فقط لایه‌ی پایه، ۱ = اوج کامل.
var intensity: float = 0.0

var _players: Array[AudioStreamPlayer] = []
var _gains: Array[float] = [0.0, 0.0]
var _active: int = 0
var _scene: Node = null
var _shown_intensity: float = 0.0
var _duck: float = 0.0
var _duck_hold: float = 0.0
var _return_in: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # با مکث درخت هم موسیقی قطع نشود
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	SettingsStore.load_from().apply()


## همان نمونه‌ی autoload، یا null (مثلاً در ابزارهای خط فرمان).
static func instance() -> Music:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("MusicPlayer") as Music if tree != null else null


func _process(delta: float) -> void:
	_mix(delta)
	if _return_in > 0.0:
		_return_in -= delta
		if _return_in <= 0.0:
			play("menu")
	var scene: Node = get_tree().current_scene
	if scene == _scene:
		return
	_scene = scene
	if scene != null:
		play(track_for_scene(scene.scene_file_path))


## محو شدن نرم میان آهنگ‌ها، لایه‌ی دوم و کنار رفتن زیر صداهای بزرگ.
func _mix(delta: float) -> void:
	if _duck_hold > 0.0:
		_duck_hold -= delta
	else:
		_duck = minf(0.0, _duck + DUCK_RELEASE_DB * delta)
	_shown_intensity = move_toward(_shown_intensity, intensity, delta / INTENSITY_SECONDS)
	for i: int in _players.size():
		var player: AudioStreamPlayer = _players[i]
		if not player.playing:
			continue
		var target: float = 1.0 if i == _active and current != "" else 0.0
		_gains[i] = move_toward(_gains[i], target, delta / FADE_SECONDS)
		if _gains[i] <= 0.0 and target == 0.0:
			player.stop()
			continue
		player.volume_db = maxf(SILENT_DB, linear_to_db(sin(_gains[i] * PI * 0.5)) + _duck)
		if player.stream is AudioStreamSynchronized:
			(player.stream as AudioStreamSynchronized).set_sync_stream_volume(1, maxf(SILENT_DB, linear_to_db(_shown_intensity)))


## مسیر صحنه -> آهنگ. هر صحنه‌ی ناشناخته آهنگ منو را دارد.
static func track_for_scene(scene_path: String) -> String:
	if scene_path.contains("/scenes/prologue/"):
		return "" # مقدمه آهنگ هم‌زمان خودش را دارد
	for part: String in BATTLE_SCENES:
		if scene_path.contains(part):
			return "battle"
	return "menu"


## مسیر فایل آهنگ id یا "" اگر نیست.
static func path_for(id: String) -> String:
	var path: String = DIR + id + ".ogg"
	return path if ResourceLoader.exists(path) else ""


## آهنگ id، آماده‌ی تکرار بی‌درز؛ آهنگ چندلایه به شکل AudioStreamSynchronized برمی‌گردد. null اگر فایلی نیست.
static func stream_for(id: String) -> AudioStream:
	var base: AudioStream = _looped(id)
	if base == null or not HIGH_LAYER.has(id):
		return base
	var high: AudioStream = _looped(HIGH_LAYER[id])
	if high == null:
		return base
	var layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
	layers.stream_count = 2
	layers.set_sync_stream(0, base)
	layers.set_sync_stream(1, high)
	layers.set_sync_stream_volume(1, SILENT_DB)
	return layers


static func _looped(id: String) -> AudioStream:
	var path: String = path_for(id)
	if path == "":
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
		(stream as AudioStreamOggVorbis).loop_offset = LOOP_FROM.get(id, 0.0)
	return stream


## آهنگ id را با محو شدن آرام جایگزین می‌کند؛ اگر همان آهنگ پخش می‌شود کاری نمی‌کند. "" یعنی سکوت.
func play(id: String) -> void:
	_return_in = -1.0
	if id == current:
		return
	current = id
	intensity = 0.0
	if id == "":
		return
	Sfx.fade_stings()
	_shown_intensity = 0.0
	var stream: AudioStream = stream_for(id)
	_active = 1 - _active
	_gains[_active] = 0.0
	var player: AudioStreamPlayer = _players[_active]
	player.stop()
	if stream != null:
		player.stream = stream
		player.volume_db = SILENT_DB
		player.play()


## شدت نبرد (۰ تا ۱): لایه‌ی اوج آرام بالا یا پایین می‌آید.
func set_intensity(value: float) -> void:
	intensity = clampf(value, 0.0, 1.0)


## موسیقی چند لحظه زیر یک صدای بزرگ آرام می‌شود و خودش برمی‌گردد.
func duck(seconds: float) -> void:
	_duck = DUCK_DB
	_duck_hold = maxf(_duck_hold, seconds)


## پایان مسابقه: موسیقی نبرد محو می‌شود تا آهنگ برد یا باخت تنها شنیده شود، بعد موسیقی منو برمی‌گردد.
func finale() -> void:
	play("")
	_return_in = AFTER_FINALE_SECONDS


## بازیکنی که الان صدایش شنیده می‌شود.
func active_player() -> AudioStreamPlayer:
	return _players[_active]


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_set_paused(true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_set_paused(false)


func _set_paused(paused: bool) -> void:
	for player: AudioStreamPlayer in _players:
		player.stream_paused = paused
