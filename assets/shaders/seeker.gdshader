shader_type canvas_item;
// نشان جست‌وجوی حریف: ستاره‌ی هشت‌پر طلایی در حلقه‌ای که پرتوی رادار دورش می‌چرخد.
// active = در حال جست‌وجو (چرخش و تپش)، found = حریف پیدا شد (درخشش طلایی)، failed = خطا (سرخ و ساکن).

uniform float active : hint_range(0.0, 1.0) = 1.0;
uniform float found : hint_range(0.0, 1.0) = 0.0;
uniform float failed : hint_range(0.0, 1.0) = 0.0;

float aa_fill(float d) {
	float w = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-w, w, d);
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

mat2 rot(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * active;
	vec3 gold = vec3(1.0, 0.8, 0.35);
	vec3 tint = mix(mix(vec3(0.45, 0.85, 1.0), gold, found), vec3(1.0, 0.35, 0.3), failed);
	vec4 col = vec4(0.0);

	// موج‌های بیرون‌رونده
	for (int i = 0; i < 3; i++) {
		float wave = fract(t * 0.5 + float(i) / 3.0);
		float ring = abs(r - wave * 0.95) - 0.006;
		col += vec4(tint, (1.0 - wave) * 0.5 * aa_fill(ring) * active);
	}
	// پرتوی رادار چرخان
	float sweep = fract((a + 3.14159) / 6.28318 - t * 0.35);
	float beam = pow(sweep, 6.0) * smoothstep(0.92, 0.3, r) * step(0.3, r) * active * (1.0 - failed);
	col = mix(col, vec4(tint, 1.0), beam * 0.55);
	// حلقه‌ی ثابت با تیک‌ها
	float ring = abs(r - 0.9) - 0.025;
	float ticks = step(0.8, fract(a * 24.0 / 6.28318)) * step(abs(r - 0.82), 0.04);
	col = mix(col, vec4(gold, 1.0), max(aa_fill(ring), ticks * 0.7));
	// ستاره‌ی هشت‌پر در مرکز که آرام می‌چرخد و می‌تپد
	vec2 q = rot(t * 0.4) * p / (1.0 + 0.06 * sin(t * 4.0) + 0.15 * found);
	float star = min(sd_box(q, vec2(0.2)), sd_box(rot(0.7854) * q, vec2(0.2))) - 0.02;
	vec3 star_col = mix(vec3(1.0, 0.95, 0.75), vec3(0.75, 0.45, 0.08), smoothstep(-0.2, 0.1, q.y));
	col = mix(col, vec4(mix(star_col, vec3(0.6, 0.25, 0.2), failed), 1.0), aa_fill(star));
	col.rgb += gold * exp(-r * 4.0) * (0.25 + 0.6 * found);
	COLOR = col * COLOR; // modulate گره (محو شدن، کم‌رنگ شدن) روی شیدر هم اثر کند
}
