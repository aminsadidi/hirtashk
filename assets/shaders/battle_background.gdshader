shader_type canvas_item;
// پس‌زمینه‌ی میدان نبرد: شب لاجوردی با هاله‌ی آبی وسط، نقش ستاره‌ی هشت‌پر کاشی خیلی کم‌رنگ،
// و اخگرهای طلایی فرّ که آرام بالا می‌روند. بدون تصویر.

uniform vec4 center_color : source_color = vec4(0.12, 0.19, 0.53, 1.0);
uniform vec4 mid_color : source_color = vec4(0.06, 0.09, 0.31, 1.0);
uniform vec4 edge_color : source_color = vec4(0.03, 0.04, 0.15, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.96, 0.82, 0.48, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.78, 0.35, 1.0);
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.04;
uniform float tile_size = 88.0;
uniform int ember_count = 24;

float star8(vec2 p, float r) {
	float square = max(abs(p.x), abs(p.y));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float diamond = max(abs(q.x), abs(q.y));
	return min(square, diamond) - r;
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 d = (UV - vec2(0.5, 0.42)) * vec2(1.0, 1.4);
	float r = length(d);
	vec3 color = mix(center_color.rgb, mid_color.rgb, smoothstep(0.0, 0.45, r));
	color = mix(color, edge_color.rgb, smoothstep(0.45, 0.95, r));

	vec2 cell = mod(FRAGCOORD.xy, tile_size) - tile_size * 0.5;
	float line = 1.0 - smoothstep(0.6, 1.8, abs(star8(cell, tile_size * 0.24)));
	line = max(line, 1.0 - smoothstep(0.6, 1.8, abs(length(cell) - tile_size * 0.1)));
	color = mix(color, pattern_color.rgb, line * pattern_strength);

	vec2 screen = FRAGCOORD.xy;
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float glow = 0.0;
	for (int i = 0; i < ember_count; i++) {
		float fi = float(i);
		float speed = 30.0 + hash(fi) * 50.0;
		float life = res.y * 0.9;
		float y = res.y - mod(TIME * speed + hash(fi + 3.0) * life, life);
		float x = hash(fi + 7.0) * res.x + sin(TIME * (0.5 + hash(fi)) + fi) * 16.0;
		float size = 1.5 + hash(fi + 11.0) * 2.5;
		float fade = smoothstep(0.0, 0.25, (res.y - y) / life) * (1.0 - smoothstep(0.6, 1.0, (res.y - y) / life));
		float dist = length(screen - vec2(x, y));
		glow += fade * (exp(-dist * dist / (size * size)) + 0.25 * exp(-dist / (size * 4.0)));
	}
	color += ember_color.rgb * glow * 0.8;
	COLOR = vec4(color, 1.0);
}
