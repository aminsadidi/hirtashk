shader_type canvas_item;
// جای خالی کارت در سنگر: کاشی منبت‌کاری‌شده با قاب نازک، طاق محراب کم‌رنگ و ستاره‌ی هشت‌پر.
// glow (۰..۱) وقتی کارتی کشیده می‌شود خانه‌های خالی را طلایی و تپنده می‌کند.

uniform vec4 tint : source_color = vec4(0.55, 0.85, 0.95, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 0.09;

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_star8(vec2 p, float r) {
	// دو مربع روی هم، یکی ۴۵ درجه چرخیده
	float a = max(abs(p.x), abs(p.y));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float b = max(abs(q.x), abs(q.y));
	return min(a, b) - r;
}

void fragment() {
	vec2 aspect = vec2(1.0, 1.4);
	vec2 p = (UV - 0.5) * aspect;
	float px = fwidth(p.x);
	float box = sd_box(p, vec2(0.5, 0.7) - px * 1.5, radius);
	float inside = 1.0 - smoothstep(-px, px, box);
	float rim = 1.0 - smoothstep(0.0, px * 1.6, abs(box + px * 2.0));

	// طاق محراب: بدنه‌ی مستطیل با سر نوک‌تیز (دو کمان)
	vec2 a = p - vec2(0.0, 0.15);
	float body = sd_box(a - vec2(0.0, 0.08), vec2(0.36, 0.38), 0.0);
	float arch = length(vec2(abs(a.x) + 0.12, a.y + 0.3)) - 0.48;
	float window = a.y < -0.3 ? max(arch, abs(a.x) - 0.36) : body;
	float arch_line = 1.0 - smoothstep(0.0, px * 1.4, abs(window));

	float pulse = 0.75 + 0.25 * sin(TIME * 5.0);
	float star_d = sd_star8(a - vec2(0.0, 0.1), 0.12);
	float star = 1.0 - smoothstep(0.0, px * 1.4, abs(star_d));
	float star_fill = 1.0 - smoothstep(-px, px, star_d);

	vec3 col = mix(tint.rgb, glow_color.rgb, glow);
	float alpha = inside * (0.04 + 0.08 * glow * pulse);
	alpha += rim * (0.22 + 0.6 * glow * pulse);
	alpha += arch_line * inside * (0.1 + 0.25 * glow);
	alpha += star * 0.16 + star_fill * (0.04 + 0.25 * glow * pulse);
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0)) * COLOR; // modulate گره روی شیدر هم اثر کند
}
