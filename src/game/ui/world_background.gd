class_name WorldBackground
extends ColorRect
## پس‌زمینه‌ی زنده‌ی منوها (آسمان شب، ماه، کوه، اخگر). با «جلوه‌های سبک» لایه‌های سنگین خاموش می‌شوند.


func _ready() -> void:
	if not visible: # صفحه‌ای که درون خانه نشسته آسمان خودش را نشان نمی‌دهد؛ بافتش هم ساخته نشود
		return
	SkyLook.apply(material as ShaderMaterial)
	if SettingsStore.light():
		(material as ShaderMaterial).set_shader_parameter("detail", 0.0)
		for child: Node in get_children():
			if child is CPUParticles2D:
				(child as CPUParticles2D).emitting = false
	BakedShader.apply(self) # شیدر سنگین کم‌نرخ و به‌اندازه‌ی طراحی رسم می‌شود، نه هر فریمِ تمام‌پیکسل
