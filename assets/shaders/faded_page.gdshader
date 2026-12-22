shader_type canvas_item;
// صفحه‌ی دفتر یاد: life=0 خاکستری و مات (نامی که از یاد رفته)، life=1 رنگ کامل.
uniform float life : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 old = vec3(g) * vec3(0.5, 0.5, 0.6);
	COLOR = vec4(mix(old, c.rgb, life), c.a) * COLOR.a;
}
