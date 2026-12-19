shader_type canvas_item;
// پس‌زمینه‌ی صحنه‌ی ارتقای رده: تاریکی، هاله‌ی نور در مرکز کارت، پرتوهای چرخان و حلقه‌ی ستاره‌ی هشت‌پر.
// power از ۰ تا ۱ با اوج گرفتن نور زیاد می‌شود.

uniform vec4 glow_color : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform vec2 center = vec2(0.5, 0.42);
uniform float aspect = 0.5625;
uniform float power = 0.0;
uniform float veil = 0.0;

void fragment() {
	vec2 p = UV - center;
	p.x *= aspect;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = TIME;
	float rays = pow(0.5 + 0.5 * sin(ang * 12.0 + t * 0.6), 10.0);
	rays += 0.6 * pow(0.5 + 0.5 * sin(ang * 7.0 - t * 0.9), 14.0);
	rays *= smoothstep(0.75, 0.1, r);
	float halo = exp(-r * 3.2);
	// حلقه‌ی هشت‌پر که با نور بزرگ می‌شود
	float k = 3.14159 / 8.0;
	float star = r * (0.82 + 0.18 * abs(cos(mod(ang + t * 0.2, 2.0 * k) - k) * 1.0));
	float ring = exp(-abs(star - (0.22 + 0.05 * power)) * 110.0) * smoothstep(0.2, 0.6, power);
	vec3 col = vec3(0.02, 0.015, 0.06);
	float light = (rays * 0.28 + halo * 0.75 + ring * 0.7) * power;
	col = mix(col, glow_color.rgb * 1.2, clamp(light, 0.0, 1.0));
	COLOR = vec4(col, veil * max(0.88, clamp(light, 0.0, 1.0)));
}
