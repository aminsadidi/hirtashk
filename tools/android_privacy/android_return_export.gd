@tool
class_name AndroidReturnExport
extends EditorExportPlugin
## مرورگر بعد از «ورود با گوگل» نشانی hirtashk://google/... را باز می‌کند و این درگاه، بازی را جلو می‌آورد (src/platform/google_return.gd).
## GodotApp خودش exported نیست، پس درگاه یک activity-alias است؛ همان راهی که گودو برای آیکون بازی می‌رود.

const ALIAS: String = """
<activity-alias android:name="com.godot.game.HirtashkReturn" android:exported="true" android:targetActivity="com.godot.game.GodotApp">
	<intent-filter>
		<action android:name="android.intent.action.VIEW" />
		<category android:name="android.intent.category.DEFAULT" />
		<category android:name="android.intent.category.BROWSABLE" />
		<data android:scheme="hirtashk" android:host="google" />
	</intent-filter>
</activity-alias>
"""


func _get_name() -> String:
	return "HirtashkAndroidReturn"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	return ALIAS
