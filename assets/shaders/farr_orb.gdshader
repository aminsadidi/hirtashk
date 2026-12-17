shader_type canvas_item;
// گوی فرّ: کره‌ی طلایی براق با پرتوهای چرخان دورش. fill = فرّ مانده / فرّ نوبت؛
// وقتی فرّ تمام شود گوی خاموش و کدر می‌شود. pulse برای ضربان کوتاه هنگام تغییر عدد.

uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;

float aa_fill(float d) {
	float w = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-w, w, d);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0; // -۱ تا ۱
	float r = length(p);
	float a = atan(p.y, p.x);
	float live = step(0.001, fill);
	vec4 col = vec4(0.0);

	// پرتوهای چرخان و هاله
	float rays = pow(0.5 + 0.5 * cos(a * 12.0 + TIME * 1.6), 6.0);
	float halo = exp(-max(r - 0.62, 0.0) * 7.0) * (1.0 - aa_fill(r - 0.62));
	float glow = (halo * 0.7 + rays * halo * 0.6) * (0.6 + 0.4 * live) * (1.0 + pulse);
	col = vec4(1.0, 0.72, 0.25, clamp(glow * (0.35 + 0.65 * live), 0.0, 1.0));

	// حلقه‌ی پیشرفت فرّ
	float ring = abs(r - 0.7) - 0.045;
	float ang = fract((a / 6.2831853) + 0.25);
	vec3 ring_col = ang < fill ? vec3(1.0, 0.9, 0.55) : vec3(0.25, 0.2, 0.35);
	col = mix(col, vec4(ring_col, 1.0), aa_fill(ring));

	// کره
	float sphere = r - 0.6;
	vec3 gold_hi = vec3(1.0, 0.95, 0.72);
	vec3 gold = vec3(0.94, 0.62, 0.16);
	vec3 gold_lo = vec3(0.45, 0.22, 0.02);
	vec2 light = p - vec2(-0.18, -0.24);
	vec3 body = mix(gold_hi, gold, smoothstep(0.0, 0.45, length(light)));
	body = mix(body, gold_lo, smoothstep(0.3, 0.62, r));
	body += vec3(1.0, 0.9, 0.6) * 0.25 * sin(a * 6.0 - TIME * 2.0) * smoothstep(0.35, 0.6, r);
	vec3 dead = vec3(dot(body, vec3(0.3, 0.59, 0.11))) * 0.45;
	body = mix(dead, body, live);
	body += vec3(1.0) * pulse * 0.35;
	col = mix(col, vec4(body, 1.0), aa_fill(sphere));
	col = mix(col, vec4(1.0, 0.96, 0.8, 1.0), aa_fill(abs(sphere) - 0.015) * 0.8);
	COLOR = col;
}
