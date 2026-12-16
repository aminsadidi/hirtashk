shader_type canvas_item;
// پس‌زمینه‌ی منو: شیب لاجوردی شب، نقش ستاره‌ی هشت‌پر کاشی ایرانی خیلی کم‌رنگ،
// هاله‌ی طلایی پشت عنوان و تاریکی لبه‌ها. بدون تصویر، پس حجم بازی بالا نمی‌رود.

uniform vec4 top_color : source_color = vec4(0.10, 0.07, 0.24, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.03, 0.09, 0.18, 1.0);
uniform vec4 glow_color : source_color = vec4(0.95, 0.66, 0.22, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.36, 0.78, 0.82, 1.0);
uniform vec2 glow_center = vec2(0.5, 0.26);
uniform float glow_strength : hint_range(0.0, 1.0) = 0.28;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.07;
uniform float tile_size = 120.0;

// فاصله تا یک ستاره‌ی هشت‌پر (دو مربع روی هم، یکی ۴۵ درجه چرخیده).
float star8(vec2 p, float r) {
	float square = max(abs(p.x), abs(p.y));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float diamond = max(abs(q.x), abs(q.y));
	return min(square, diamond) - r;
}

void fragment() {
	vec2 uv = UV;
	vec3 color = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, uv.y));

	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 glow_delta = (uv - glow_center) * vec2(1.0, aspect);
	float pulse = 0.85 + 0.15 * sin(TIME * 0.8);
	color += glow_color.rgb * glow_strength * pulse * exp(-dot(glow_delta, glow_delta) * 9.0);

	vec2 cell = mod(FRAGCOORD.xy, tile_size) - tile_size * 0.5;
	float d = abs(star8(cell, tile_size * 0.28));
	float line = 1.0 - smoothstep(0.8, 2.2, d);
	float shimmer = 0.6 + 0.4 * sin(TIME * 0.5 + FRAGCOORD.y * 0.004);
	color = mix(color, pattern_color.rgb, line * pattern_strength * shimmer);

	vec2 v = uv - 0.5;
	color *= 1.0 - dot(v, v) * 0.9;
	COLOR = vec4(color, 1.0);
}
