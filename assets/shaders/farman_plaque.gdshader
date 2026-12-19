shader_type canvas_item;
// لوح فرمان زیر دکمه‌ی فرمان: لاجورد با ستاره‌های گره‌ی کم‌رنگ، به شکل همان دکمه‌ی کج.
// ready = ۱: نوار نور طلایی آرام از رویش می‌گذرد و لبه می‌تپد؛ ready = ۰: آرام و کدرتر.

uniform vec2 box = vec2(300.0, 84.0);
uniform float skew = 0.2;
uniform float radius = 16.0;
uniform float ready = 0.0;
uniform float used = 0.0;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_star8(vec2 p, float r) {
	vec2 a = abs(p);
	float s = max(a.x, a.y) - r;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	return min(s, max(abs(q.x), abs(q.y)) - r);
}

void fragment() {
	vec2 p = UV * box;
	p.x += skew * box.y * (UV.y - 0.5);
	float d = sd_round_box(p - box * 0.5, box * 0.5 - vec2(1.0), radius);
	float mask = 1.0 - smoothstep(-1.0, 1.0, d);
	vec3 top = vec3(0.16, 0.26, 0.72);
	vec3 bottom = vec3(0.06, 0.09, 0.3);
	vec3 col = mix(top, bottom, UV.y);
	// گره: ستاره‌های هشت‌پر تکرارشونده
	vec2 cell = p / 42.0;
	vec2 l = fract(cell) - 0.5;
	float star = abs(sd_star8(l, 0.22)) - 0.02;
	col += vec3(0.5, 0.6, 1.0) * (1.0 - smoothstep(0.0, 0.03, star)) * 0.12;
	// نور
	float t = TIME;
	float band = fract(t * 0.28) * 2.4 - 0.7;
	float sweep = exp(-pow((UV.x - UV.y * 0.35 - band) * 7.0, 2.0)) * ready;
	col += vec3(1.0, 0.85, 0.5) * sweep * 0.45;
	float rim = exp(-max(-d, 0.0) * 0.35) * ready * (0.55 + 0.45 * sin(t * 3.0));
	col += vec3(1.0, 0.8, 0.4) * rim * 0.5;
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(grey) * 0.6, used);
	COLOR = vec4(col, mask) * COLOR; // modulate گره روی شیدر هم اثر کند
}
