extends SceneTree
## «میمون»: لمس، کشیدن و دکمه‌ی بازگشت تصادفی روی کل بازی. خطاهای اسکریپت در خروجی گودو دیده می‌شوند.
## هر چند ده حرکت، با بازگشت باید به خانه رسید؛ وگرنه STUCK چاپ می‌شود. نبرد آنلاین و شبکه خاموش است.
## XDG_DATA_HOME=/tmp/m godot --headless --path . -s res://tools/monkey.gd -- SEED SECONDS [HEIGHT] [ws://127.0.0.1:PORT NAME FRIEND]
## با آدرس سرور محلی، نام می‌گیرد، به FRIEND درخواست دوستی می‌دهد و جست‌وجوی حریف، دوستان و تالار هم بازی می‌شوند.

const HOME: String = "res://scenes/menu/main_menu.tscn"
const START: Array[String] = [HOME, "res://scenes/board/board.tscn", "res://scenes/story/story_map.tscn",
	"res://scenes/tutorial/tutorial.tscn", "res://scenes/prologue/prologue.tscn", HOME]
const ONLINE: Array[String] = ["res://scenes/online/matchmaking.tscn", "res://scenes/menu/friends_screen.tscn", "res://scenes/hall/hall_screen.tscn"]
const BACKS: int = 8
const SPEED: float = 4.0
## هر چند حرکت یک بار، نوشته و دکمه‌ی بیرون‌زده از صفحه هم گزارش می‌شود (OUT)؛ پنجره‌های بازشو هم.
const LOOK_EVERY: int = 3
const SLACK: float = 6.0
## شانس بیرون رفتن از برنامه، و قطع شدن اینترنت، در هر حرکت.
const BREAK_CHANCE: float = 0.03

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _trail: Array[String] = []
var _visited: Dictionary = {}
var _reported: Dictionary = {}


func _init() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_rng.seed = int(args[0])
	var online: bool = args.size() > 5
	ProjectSettings.set_setting("hirtashk/server_url", args[3] if online else "")
	await process_frame
	root.size = Vector2i(720, int(args[2]) if args.size() > 2 else 1600) # headless به --resolution گوش نمی‌دهد
	await process_frame
	_prepare_save()
	var starts: Array[String] = START.duplicate()
	if online:
		await _take_name(args[4], args[5])
		starts.append_array(ONLINE + ONLINE)
	Engine.time_scale = SPEED
	var until: int = Time.get_ticks_msec() + int(args[1]) * 1000
	var round_no: int = 0
	var moves: int = 0
	while Time.get_ticks_msec() < until:
		var start: String = starts[_rng.randi_range(0, starts.size() - 1)]
		if start.contains("board"):
			_start_battle()
		change_scene_to_file(start)
		await _wait(0.8)
		_trail.clear()
		for i: int in _rng.randi_range(20, 60):
			await _move()
			moves += 1
			if i % LOOK_EVERY == 0:
				await _look()
		await _go_home(start)
		round_no += 1
	print("MONKEY seed %s rounds %d moves %d orphans %d nodes %d scenes %s" % [args[0], round_no, moves,
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), _visited])
	quit()


func _take_name(who: String, friend: String) -> void:
	var client: Node = load("res://src/game/online/online_client.gd").new()
	root.add_child(client)
	client.connect("welcomed", func() -> void: client.call("send", {"t": "set_name", "name": who}))
	client.connect("name_changed", func() -> void: client.call("send", {"t": "friend_add", "name": friend}))
	client.call("connect_to_server")
	await _wait(6.0) # با SPEED یک هم باید برسد
	client.call("disconnect_from_server")
	client.free()


func _prepare_save() -> void:
	var data: Object = load("res://src/game/save/player_data.gd")
	var save: Object = data.load()
	save.tutorial_done = true
	save.story_khan = _rng.randi_range(0, 27)
	save.player.collection.coins = 5000
	save.player.gems = 40
	for pack: String in ["pack_s", "pack_m", "wood"]:
		save.player.chests.add(pack)
	data.save(save)
	var settings: Object = load("res://src/game/settings_store.gd").new()
	settings.tutorial_offered = true
	settings.save_to()


func _start_battle() -> void:
	var story: Object = load("res://src/game/story/story_run.gd")
	story.reset()
	match _rng.randi_range(0, 2):
		0:
			story.current_khan = _rng.randi_range(1, 28)
		1:
			load("res://src/game/puzzle/puzzle_run.gd").begin(_rng.randi_range(0, 400) * 86400)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _move() -> void:
	var size: Vector2 = root.get_visible_rect().size
	var at: Vector2 = Vector2(_rng.randf() * size.x, _rng.randf() * size.y)
	var kind: float = _rng.randf()
	if current_scene != null:
		_visited[current_scene.name] = int(_visited.get(current_scene.name, 0)) + 1
	if kind < 0.45:
		var buttons: Array[Node] = root.find_children("*", "BaseButton", true, false).filter(
			func(n: Node) -> bool: return (n as Control).is_visible_in_tree() and not (n as BaseButton).disabled and root.get_visible_rect().has_point((n as Control).get_global_rect().get_center()))
		if not buttons.is_empty():
			var b: Control = buttons[_rng.randi_range(0, buttons.size() - 1)]
			at = b.get_global_rect().get_center()
			_trail.append(str(b.get_path()).right(60))
		_tap(at)
	elif kind < 0.6:
		_trail.append("tap %s" % at)
		_tap(at)
	elif kind < 0.94:
		if _rng.randf() < 0.6: # از دست به سنگر
			at = Vector2(_rng.randf() * size.x, size.y * _rng.randf_range(0.72, 0.85))
		var to: Vector2 = Vector2(_rng.randf() * size.x, _rng.randf_range(0.1, 0.8) * size.y)
		_trail.append("drag %s %s" % [at, to])
		await _drag(at, to)
	else:
		_trail.append("back")
		_back()
	if _rng.randf() < BREAK_CHANCE:
		await _leave_and_return()
	if _rng.randf() < BREAK_CHANCE:
		_drop_network()
	_no_quit()
	await _wait(_rng.randf_range(0.02, 0.9))
	_no_quit()


func _button(at: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	root.push_input(e)


func _motion(at: Vector2, by: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)


func _tap(at: Vector2) -> void:
	_motion(at, Vector2.ZERO)
	_button(at, true)
	_button(at, false)


func _drag(from: Vector2, to: Vector2) -> void:
	_motion(from, Vector2.ZERO)
	_button(from, true)
	for i: int in 5:
		await process_frame
		_motion(from.lerp(to, (i + 1) / 5.0), (to - from) / 5.0)
	await process_frame
	_button(to, false)


func _leave_and_return() -> void:
	_trail.append("pause")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait(_rng.randf_range(0.1, 8.0))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)


func _drop_network() -> void:
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method("connect_to_server") and n.get("transport") != null:
			_trail.append("drop")
			n.get("transport").call("close")


func _back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


## پنجره‌ی «خارج می‌شوی؟» بسته می‌شود تا میمون خود بازی را نبندد.
func _no_quit() -> void:
	if current_scene != null and current_scene.scene_file_path == HOME and current_scene.has_method("_close_quit"):
		current_scene.call("_close_quit")


## فقط چیزی که تکان نمی‌خورد: دو نگاه پشت سر هم باید یک جا باشد.
func _look() -> void:
	await _wait(1.2)
	var first: Dictionary = _outside()
	if first.is_empty():
		return
	await _wait(1.2)
	var second: Dictionary = _outside()
	for key: String in first:
		if second.get(key) == first[key] and not _reported.has(key):
			_reported[key] = true
			print("OUT %s %s | after %s" % [key, first[key], _trail.back() if not _trail.is_empty() else ""])


func _outside() -> Dictionary:
	var out: Dictionary = {}
	var view: Rect2 = root.get_visible_rect()
	for n: Node in root.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not (c is Label or c is BaseButton) or not c.is_visible_in_tree() or c.size.x < 1.0 or c.modulate.a < 0.05 or _clipped(c) or c.get_viewport() != root:
			continue
		if c is Label and (c as Label).text.is_empty():
			continue
		var at: Rect2 = c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		var name_of: String = "%s '%s'" % [str(c.get_path()).right(70), str(c.get("text")).left(24)]
		if at.intersects(view) and not view.grow(SLACK).encloses(at): # کاملاً بیرون = صفحه‌ی کناری خانه
			out[name_of] = str(at)
		elif at.intersects(view) and c is Label and (c as Label).get_visible_line_count() < (c as Label).get_line_count():
			out["CUT " + name_of] = str(at)
	return out


func _clipped(c: Control) -> bool:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer or (p is Control and (p as Control).clip_contents):
			return true
		p = p.get_parent()
	return false


func _is_home() -> bool:
	return current_scene != null and current_scene.scene_file_path == HOME


## از هرجا با چند بازگشت (و «بله»ی پنجره‌ی عقب‌نشینی) باید به خانه رسید.
func _go_home(start: String) -> void:
	for i: int in BACKS:
		if _is_home():
			return
		_back()
		await _wait(1.0)
		for d: Node in root.find_children("*", "ConfirmationDialog", true, false):
			if (d as ConfirmationDialog).visible:
				(d as ConfirmationDialog).get_ok_button().pressed.emit()
				await _wait(6.0)
	await _wait(2.0)
	if not _is_home():
		print("STUCK from %s at %s trail %s" % [start, current_scene.scene_file_path if current_scene != null else "null", _trail.slice(-8)])
