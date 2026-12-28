extends Node
## فقط در APK آزمایشی شبیه‌ساز (emulator.yml آن را autoload می‌کند؛ در نسخه‌ی بازیکن نیست).
## چند بار در ثانیه جای دکمه‌ها، کارت‌ها و خلاصه‌ی ذخیره را در user://probe.json می‌نویسد تا play.py با لمس واقعی بازی کند.
## خودش هیچ دکمه‌ای را نمی‌زند و چیزی از بازی را عوض نمی‌کند.

const OUT: String = "user://probe.json"
const BACK: String = "user://probe_back" # فقط روی رایانه: جای دکمه‌ی بازگشت گوشی
const EVERY: float = 0.35

var _wait: float = 0.0
var _count: int = 0
var _order: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## هر «بازگشت» که به بازی می‌رسد در لاگ می‌ماند؛ یک فشار دکمه باید فقط یک خط بسازد.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		print("probe: back at %d ms, frame %d" % [Time.get_ticks_msec(), Engine.get_process_frames()])


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	_count += 1
	if OS.get_name() != "Android" and FileAccess.file_exists(BACK):
		DirAccess.remove_absolute(BACK)
		get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		return
	var file: FileAccess = FileAccess.open(OUT + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_look()))
	file.close()
	DirAccess.rename_absolute(OUT + ".tmp", OUT)


func _look() -> Dictionary:
	var root: Window = get_tree().root
	var scene: Node = get_tree().current_scene
	_order.clear()
	_walk(root, 0, Rect2(Vector2.ZERO, root.get_visible_rect().size), Vector2.ZERO, false)
	return {
		"n": _count, "scene": String(scene.name) if scene != null else "", "size": [root.size.x, root.size.y],
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"buttons": _buttons(root), "board": _board(scene), "save": _save(),
	}


## همه‌ی کنترل‌های دیدنی به ترتیب کشیده شدن؛ clip = بخشی از صفحه که والدها نشان می‌دهند، shift = جای پنجره‌ی درونی.
func _walk(node: Node, layer: int, clip: Rect2, shift: Vector2, scrolled: bool) -> void:
	if node is CanvasLayer:
		if not (node as CanvasLayer).visible:
			return
		layer = (node as CanvasLayer).layer
	elif node is Window and node != get_tree().root:
		if not (node as Window).visible:
			return
		shift = Vector2((node as Window).position)
		layer = 1000
		clip = Rect2(shift, Vector2((node as Window).size))
	elif node is SubViewport:
		return
	elif node is CanvasItem:
		if not (node as CanvasItem).visible or (node as CanvasItem).modulate.a < 0.1:
			return
	if node is Control:
		var c: Control = node
		var rect: Rect2 = c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		rect.position += shift
		_order.append({"c": c, "rect": rect, "clip": clip, "layer": layer, "scrolled": scrolled})
		if c.clip_contents:
			clip = clip.intersection(rect)
		scrolled = scrolled or c is ScrollContainer
	for child: Node in node.get_children(true):
		_walk(child, layer, clip, shift, scrolled)


func _buttons(root: Window) -> Array[Dictionary]:
	var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var to_px: Transform2D = root.get_screen_transform()
	var out: Array[Dictionary] = []
	for i: int in _order.size():
		var e: Dictionary = _order[i]
		var c: Control = e["c"]
		var is_button: bool = c is BaseButton
		if not is_button and not c is LineEdit:
			continue
		var rect: Rect2 = e["rect"]
		var seen: Rect2 = rect.intersection(e["clip"])
		if not seen.has_area() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var at: Vector2 = seen.get_center()
		var px: Vector2 = to_px * at
		var free: bool = seen.get_area() > rect.get_area() * 0.4 and not (is_button and (c as BaseButton).disabled)
		out.append({
			"name": String(c.name), "text": _text(c), "x": int(px.x), "y": int(px.y), "on": free and not _covered(i, at),
			"out": not e["scrolled"] and not screen.grow(2.0).encloses(rect), "path": String(root.get_path_to(c)).right(90),
		})
	return out


## چیزی که بعد از این دکمه کشیده شده و لمس همان نقطه را می‌گیرد؟
func _covered(index: int, at: Vector2) -> bool:
	var mine: Dictionary = _order[index]
	for i: int in _order.size():
		var e: Dictionary = _order[i]
		var above: bool = e["layer"] > mine["layer"] or (e["layer"] == mine["layer"] and i > index)
		if not above or (e["c"] as Control).mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		if (e["rect"] as Rect2).intersection(e["clip"]).has_point(at) and not (mine["c"] as Node).is_ancestor_of(e["c"]):
			return true
	return false


func _text(c: Control) -> String:
	if c is LineEdit:
		return (c as LineEdit).text
	if c is Button and not (c as Button).text.is_empty():
		return tr((c as Button).text)
	var parts: PackedStringArray = []
	for l: Node in c.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			parts.append(tr((l as Label).text))
	return " ".join(parts).left(60)


func _px(at: Vector2) -> Array[int]:
	var p: Vector2 = get_tree().root.get_screen_transform() * at
	return [int(p.x), int(p.y)]


func _board(scene: Node) -> Dictionary:
	var board: Board = scene as Board
	if board == null and scene != null and scene.name == "Tutorial":
		board = scene.get("board") as Board
	if board == null or board.session == null:
		return {}
	var session: MatchSession = board.session
	var hand: Array[Dictionary] = []
	for card: Card in board.hand._held_cards:
		var uid: int = int(card.card_info.get("uid", -1))
		var fits: Array[bool] = []
		for lane: int in board.locations.size():
			fits.append(session.can_play(uid, lane))
		hand.append({"at": _px(card.get_global_rect().get_center()), "uid": uid, "fits": fits})
	var lanes: Array[Array] = []
	for location: Node in board.locations:
		lanes.append(_px(((location as LocationColumn).player_side as Control).get_global_rect().get_center()))
	return {
		"turn": session.state.turn, "phase": str(session.state.phase), "busy": board._busy, "online": session.is_online(), "played": session.pending.size(),
		"hand": hand, "lanes": lanes, "result": is_instance_valid(board._result_screen), "winner": session.state.winner,
	}


func _save() -> Dictionary:
	if not FileAccess.file_exists("user://save.json"):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	if not data is Dictionary or not (data as Dictionary).get("profile") is Dictionary:
		return {}
	var profile: Dictionary = data["profile"]
	var chests: Array = (profile.get("chests", {}) as Dictionary).get("slots", [])
	return {
		"coins": profile.get("collection", {}).get("coins", -1), "cards": (profile.get("collection", {}).get("cards", {}) as Dictionary).size(), "gems": profile.get("gems", -1),
		"packs": chests.filter(func(c: Variant) -> bool: return c is Dictionary).size(), "khan": data.get("story_khan"), "tutorial": data.get("tutorial_done"),
		"login": data.get("login_day"), "wins": data.get("wins"), "losses": data.get("losses"),
	}
