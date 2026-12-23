@tool
extends EditorPlugin
## افزونه‌ی ویرایشگر خودمان (نه در addons/): هنگام ساخت اندروید، مجوز AD_ID را که وابستگی Myket وارد مانیفست می‌کند حذف می‌کند و راه برگشت از «ورود با گوگل» را به آن اضافه می‌کند.

var _export: AndroidPrivacyExport
var _return: AndroidReturnExport


func _enter_tree() -> void:
	_export = AndroidPrivacyExport.new()
	add_export_plugin(_export)
	_return = AndroidReturnExport.new()
	add_export_plugin(_return)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	remove_export_plugin(_return)
	_export = null
	_return = null
