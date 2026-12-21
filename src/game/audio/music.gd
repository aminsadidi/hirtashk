class_name Music
extends Node
## موسیقی پس‌زمینه (autoload با نام MusicPlayer): در منوها «menu» و روی تخته و آموزش «battle»؛ با تغییر صحنه کم‌کم جایگزین می‌شود.
## روی باس Music پخش می‌شود (بلندی همان اسلایدر تنظیمات است) و وقتی برنامه به پس‌زمینه برود می‌ایستد.

const DIR: String = "res://assets/audio/music/"
const BUS: StringName = &"Music"
const FADE_SECONDS: float = 1.2
const SILENT_DB: float = -60.0
## صحنه‌هایی که موسیقی نبرد دارند (بخشی از مسیر فایل صحنه).
const BATTLE_SCENES: Array[String] = ["/scenes/board/", "/scenes/tutorial/"]

## شناسه‌ی آهنگی که الان باید بزند ("menu" یا "battle"، یا "" برای هیچ).
var current: String = ""

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _scene: Node = null
var _tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # با مکث درخت هم موسیقی قطع نشود
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	SettingsStore.load_from().apply()


func _process(_delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene == _scene:
		return
	_scene = scene
	if scene != null:
		play(track_for_scene(scene.scene_file_path))


## مسیر صحنه -> آهنگ. هر صحنه‌ی ناشناخته آهنگ منو را دارد.
static func track_for_scene(scene_path: String) -> String:
	for part: String in BATTLE_SCENES:
		if scene_path.contains(part):
			return "battle"
	return "menu"


## مسیر فایل آهنگ id یا "" اگر نیست.
static func path_for(id: String) -> String:
	var path: String = DIR + id + ".ogg"
	return path if ResourceLoader.exists(path) else ""


## آهنگ id را با محو شدن آرام جایگزین می‌کند؛ اگر همان آهنگ پخش می‌شود کاری نمی‌کند.
func play(id: String) -> void:
	if id == current:
		return
	current = id
	var fade_in: AudioStreamPlayer = null
	var path: String = path_for(id)
	if path != "":
		var stream: AudioStream = load(path) as AudioStream
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		if stream != null:
			_active = 1 - _active
			fade_in = _players[_active]
			fade_in.stream = stream
			fade_in.volume_db = SILENT_DB
			fade_in.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	if fade_in != null:
		_tween.tween_property(fade_in, "volume_db", 0.0, FADE_SECONDS)
	var fade_out: AudioStreamPlayer = _players[1 - _active]
	if fade_out.playing:
		_tween.tween_property(fade_out, "volume_db", SILENT_DB, FADE_SECONDS)
		_tween.chain().tween_callback(fade_out.stop)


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
