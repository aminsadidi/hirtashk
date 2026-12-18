@tool
extends EditorPlugin
## افزونه‌ی ویرایشگر خودمان (نه در addons/): هنگام ساخت اندروید، مجوز AD_ID را که وابستگی Myket وارد مانیفست می‌کند حذف می‌کند.

var _export: AndroidPrivacyExport


func _enter_tree() -> void:
	_export = AndroidPrivacyExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
