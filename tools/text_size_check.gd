extends SceneTree
## اندازه‌ی واقعی هر نوشته روی صفحه (اندازه‌ی قلم × بزرگ‌نمایی) را می‌سنجد و ریزها را گزارش می‌دهد.
## صفحه ۷۲۰ واحد پهنا دارد؛ گوشی معمول ۳۶۰dp است، پس ۲۲ واحد = ۱۱sp، کوچک‌ترین اندازه‌ی راحت.
## اجرا: godot --headless --path . -s res://tools/text_size_check.gd -- 720 1280

const MIN_SIZE: float = 22.0
const WAIT: float = 1.2
const PARTS: Array[String] = ["board_card.tscn", "card_zoom.tscn", "content_card_factory.tscn", "location_column.tscn", "menu_background.tscn"]


func _init() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await process_frame
	root.size = Vector2i(int(args[0]), int(args[1]))
	var small: int = 0
	for path: String in _scenes("res://scenes"):
		if change_scene_to_file(path) != OK:
			continue
		await create_timer(WAIT).timeout
		if current_scene == null:
			continue
		var lines: Dictionary = small_texts(current_scene)
		for line: String in lines:
			small += 1
			print("SMALL ", path.get_file(), " ", line, " ×", lines[line])
	print("TEXT size ", root.get_visible_rect().size, " small ", small)
	quit(1 if small > 0 else 0)


## «اندازه نام نوشته» -> چند بار. کارت‌ها جدا: شمار روی کارت نشان است، نه متن خواندنی.
static func small_texts(scene: Node, limit: float = MIN_SIZE) -> Dictionary:
	var out: Dictionary = {}
	for n: Node in scene.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not (c is Label or c is Button or c is RichTextLabel or c is LineEdit) or not c.is_visible_in_tree() or String(c.get("text")).strip_edges() == "":
			continue
		var key: String = "normal_font_size" if c is RichTextLabel else "font_size"
		var font_size: float = c.get_theme_font_size(key)
		if c is Label and (c as Label).label_settings != null:
			font_size = (c as Label).label_settings.font_size
		var real: float = font_size * c.get_global_transform_with_canvas().get_scale().y
		if real < limit - 0.05:
			var line: String = "%.1f %s «%s»" % [real, str(scene.get_path_to(c)).right(60), String(TranslationServer.translate(String(c.get("text")))).left(28)]
			out[line] = int(out.get(line, 0)) + 1
	return out


func _scenes(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn") and not PARTS.has(f):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir.path_join(d)))
	return out
