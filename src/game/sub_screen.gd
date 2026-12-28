class_name SubScreen
extends Control
## پایه‌ی صفحه‌های فرعی منو: دکمه‌ی برگشت اندروید یا Esc به منوی اصلی برمی‌گرداند.

const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"

## وقتی صفحه داخل منوی اصلی جاسازی شده، برگشت و Esc را خود میزبان مدیریت می‌کند.
var embedded: bool = false


func go_back() -> void:
	if embedded:
		return
	Sfx.play("back")
	ScreenTransition.go(get_tree(), MAIN_MENU_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and BackGuard.fresh(self):
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if embedded:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
