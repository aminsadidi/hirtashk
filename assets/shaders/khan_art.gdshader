shader_type canvas_item;
// نقاشی سنگرِ خوان پشت دکمه‌ی نقشه، درون قاب دکمه. state: ۰ بسته (سنگی و تیره)،
// ۱ جاری (روشن با برق طلایی که از رویش رد می‌شود)، ۲ گذشته (فیروزه‌ای و آرام).

uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0); // برش cover: offset.xy, scale.zw
uniform vec2 box = vec2(400.0, 84.0);
uniform float skew = 0.0;
uniform float radius = 14.0;
uniform int state = 0;
uniform bool still = false; // جلوه‌های سبک: نقاشی می‌ماند، برق متحرک نه

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * box;
	// همان کجی StyleBoxFlat: لبه‌ی بالا به راست، پایین به چپ
	p.x += skew * box.y * (UV.y - 0.5);
	float d = sd_round_box(p - box * 0.5, box * 0.5 - vec2(7.0), radius);
	float mask = 1.0 - smoothstep(-1.0, 1.0, d);
	vec3 col = texture(art, art_rect.xy + UV * art_rect.zw).rgb;
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	if (state == 0) {
		col = mix(vec3(grey), vec3(0.36, 0.4, 0.66), 0.4) * 0.62;
	} else if (state == 2) {
		col = mix(col, vec3(0.3, 0.9, 0.85) * grey * 1.5, 0.22) * 0.98;
	} else {
		col *= 0.95;
		if (!still) {
			float band = fract(TIME * 0.35) * 2.6 - 0.8;
			float sweep = exp(-pow((UV.x + UV.y * 0.3 - band) * 9.0, 2.0));
			col += vec3(1.0, 0.85, 0.5) * sweep * 0.35;
		}
	}
	// تیرگی وسط برای خوانایی متن
	col *= 1.0 - 0.35 * exp(-pow((UV.x - 0.5) * 2.2, 2.0));
	COLOR = vec4(col, mask) * COLOR; // modulate گره روی شیدر هم اثر کند
}
