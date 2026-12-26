class_name HomeModeBar
extends SegmentBar
## انتخاب حالت بازی در خانه: داستان، با ربات، آنلاین.

const HEIGHT: float = 76.0
const KEYS: Dictionary = {"story": "HOME_MODE_STORY", "offline": "HOME_MODE_OFFLINE", "online": "HOME_MODE_ONLINE"}
const CLOSED: Color = Color(1, 1, 1, 0.45)


func _init() -> void:
	super(SettingsStore.MODES.map(func(key: String) -> Array: return [key, KEYS[key], "Mode" + key.capitalize()]), HEIGHT)
	name = "ModeTray"


func show_mode(mode: String, online_ready: bool) -> void:
	select(mode)
	if not online_ready:
		(buttons["online"] as Button).modulate = CLOSED
