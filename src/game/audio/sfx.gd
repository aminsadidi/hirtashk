class_name Sfx
extends RefCounted
## پخش افکت‌های کوتاه: card_place, card_reveal, power_up, power_down, destroy, rajaz, win, lose, button, chest_shake, chest_open.
## فایل res://assets/audio/sfx/<id>.ogg اگر نباشد، بی‌صدا و بدون خطا رد می‌شود.

const DIR: String = "res://assets/audio/sfx/"
const BUS: StringName = &"SFX"

static var _volume_applied: bool = false


## مسیر فایل افکت id یا "" اگر وجود ندارد.
static func path_for(id: String) -> String:
	var path: String = DIR + id + ".ogg"
	return path if ResourceLoader.exists(path) else ""


static func play(id: String) -> void:
	var path: String = path_for(id)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if path == "" or tree == null:
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if not _volume_applied: # بلندی ذخیره‌شده، اگر منوی اصلی هنوز اعمالش نکرده
		SettingsStore.load_from().apply()
		_volume_applied = true
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
	player.finished.connect(player.queue_free)
	tree.root.add_child(player)
	player.play()
