shader_type canvas_item;
render_mode blend_add, unshaded;
// اخگرهای طلایی فرّ روی پس‌زمینه: هر اخگر یک چهارضلعی کوچک است که فقط همان‌جا پیکسل می‌کشد، پس هر فریم روان حرکت می‌کند.
// VERTEX.x = شماره‌ی اخگر، UV = گوشه‌ی چهارضلعی (−۱ تا ۱).

uniform vec2 area = vec2(720.0, 1600.0); // اندازه‌ی صفحه
uniform float count = 18.0;
uniform vec4 gold : source_color = vec4(0.98, 0.8, 0.42, 1.0);
const float REACH = 20.0; // نیم‌پهنای چهارضلعی به شعاع اخگر

varying flat float life;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	float fi = VERTEX.x;
	float speed = 0.02 + hash(vec2(fi, 1.0)) * 0.035;
	float y = 1.05 - mod(TIME * speed + hash(vec2(fi, 3.0)), 1.1);
	float x = (fi + 0.2 + 0.6 * hash(vec2(fi, 7.0))) / count * area.x + sin(TIME * (0.5 + hash(vec2(fi, 9.0))) + fi) * 0.012 * area.y;
	float r = (0.0015 + hash(vec2(fi, 11.0)) * 0.0025) * area.y;
	life = smoothstep(1.05, 0.85, y) * smoothstep(-0.05, 0.25, y);
	vec2 v = vec2(x / area.x, y) - 0.5;
	life *= 1.0 - dot(v, v) * 0.9; // همان سایه‌ی گوشه‌های پس‌زمینه
	VERTEX = vec2(x, y * area.y) + UV * r * REACH;
}

void fragment() {
	float d = length(UV) * REACH;
	float glow = exp(-d * d) + 0.2 * max(exp(-d / 5.0) - exp(-REACH / 5.0), 0.0);
	COLOR = vec4(gold.rgb * glow * life * 0.8, 1.0);
}
