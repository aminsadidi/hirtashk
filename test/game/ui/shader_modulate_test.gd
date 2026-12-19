extends GdUnitTestSuite
## شیدرهای ویجت (صندوق، مدال، گوی فر، کاشی سنگر و...) باید modulate گره را نگه دارند،
## وگرنه محو شدن ورود صفحه و کم‌رنگیِ حالت قفل روی آن‌ها بی‌اثر می‌ماند.

const SHADERS: Array[String] = [
	"card_face", "chest", "commander_medallion", "farman_plaque", "farr_orb",
	"khan_art", "location_tile", "seeker", "slot_inlay",
]


func test_widget_shaders_multiply_by_input_color() -> void:
	for name: String in SHADERS:
		var code: String = (load("res://assets/shaders/%s.gdshader" % name) as Shader).code
		assert_bool(code.contains("* COLOR;")).override_failure_message(name).is_true()
