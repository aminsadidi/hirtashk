extends SceneTree
## همه‌ی صفحه‌ها را در یک اندازه باز می‌کند و متن یا دکمه‌ای را که از صفحه بیرون زده گزارش می‌دهد.
## اجرا: godot --headless --path . -s res://tools/layout_check.gd -- 720 1280
## (حالت headless گزینه‌ی --resolution را نادیده می‌گیرد؛ اندازه این‌جا دستی گذاشته می‌شود.)

const SLACK: float = 3.0
const WAIT: float = 1.6
## اجزایی که صفحه نیستند.
const PARTS: Array[String] = ["board_card.tscn", "card_zoom.tscn", "content_card_factory.tscn", "location_column.tscn", "menu_background.tscn"]


func _init() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await process_frame
	root.size = Vector2i(int(args[0]), int(args[1]))
	await process_frame
	var bad: int = 0
	var seen: int = 0
	for path: String in _scenes("res://scenes"):
		if change_scene_to_file(path) != OK:
			continue
		await create_timer(WAIT).timeout
		if current_scene == null:
			continue
		seen += 1
		for line: String in _outside(current_scene):
			bad += 1
			print("OUT ", path.get_file(), " ", line)
	print("LAYOUT size ", root.get_visible_rect().size, " screens ", seen, " outside ", bad)
	quit(1 if bad > 0 else 0)


func _scenes(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn") and not PARTS.has(f):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir.path_join(d)))
	return out


func _outside(scene: Node) -> Array[String]:
	var view: Rect2 = root.get_visible_rect().grow(SLACK)
	var out: Array[String] = []
	for n: Node in scene.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not (c is Label or c is BaseButton) or not c.is_visible_in_tree() or c.size.x < 1.0 or _scrolled(c):
			continue
		var r: Rect2 = c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		if not view.encloses(r):
			out.append("%s %s %s" % [scene.get_path_to(c), r, str(c.get("text")).left(20)])
	return out


## داخل فهرست لغزان یا قاب برش‌خورده، بیرون بودن طبیعی است.
func _scrolled(c: Control) -> bool:
	var p: Node = c.get_parent()
	while p is Control:
		if p is ScrollContainer or (p as Control).clip_contents:
			return true
		p = p.get_parent()
	return false
