class_name SubScreen
extends Control
## پایه‌ی صفحه‌های فرعی منو: دکمه‌ی برگشت اندروید یا Esc به منوی اصلی برمی‌گرداند.

const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"


func go_back() -> void:
	Sfx.play("back")
	ScreenTransition.go(get_tree(), MAIN_MENU_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
