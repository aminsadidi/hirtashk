@tool
class_name AndroidPrivacyExport
extends EditorExportPlugin
## play-services-ads-identifier (وابستگی افزونه‌ی مایکت) مجوز AD_ID را در مانیفست ادغام می‌کند؛ ما تبلیغ و شناسه‌ی تبلیغاتی نداریم.
## tools:node="remove" در مانیفست اصلی، آن مجوز را هنگام ادغام Gradle حذف می‌کند. tools/check_no_ad_id.sh در CI آن را می‌سنجد.

const REMOVE_AD_ID: String = "<uses-permission android:name=\"com.google.android.gms.permission.AD_ID\" tools:node=\"remove\" />"


func _get_name() -> String:
	return "HirtashkAndroidPrivacy"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	return REMOVE_AD_ID
