shader_type canvas_item;
// گوی فرّ: کره‌ی طلایی براق با پرتوهای چرخان دورش. fill = فرّ مانده / فرّ نوبت؛
// وقتی فرّ تمام شود گوی خاموش و کدر می‌شود. pulse برای ضربان کوتاه هنگام تغییر عدد.

uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform int segments = 0; // فرّ نوبت: حلقه به همین تعداد بخش تقسیم می‌شود (۰ = پیوسته)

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
	float on = step(ang, fill - 0.0001);
	vec3 ring_col = mix(vec3(0.25, 0.2, 0.35), vec3(1.0, 0.9, 0.55) + 0.15 * sin(TIME * 4.0 - ang * 12.0), on);
	float ring_a = aa_fill(ring);
	if (segments > 1) {
		float seg = fract(ang * float(segments));
		float gap = 0.14;
		ring_a *= smoothstep(0.0, 0.02, seg - gap * 0.5) * smoothstep(0.0, 0.02, 1.0 - gap * 0.5 - seg);
	}
	col = mix(col, vec4(ring_col, 1.0), ring_a);

	// کره
	float sphere = r - 0.6;
	vec3 gold_hi = vec3(1.0, 0.95, 0.72);
	vec3 gold = vec3(0.94, 0.62, 0.16);
	vec3 gold_lo = vec3(0.45, 0.22, 0.02);
	vec2 light = p - vec2(-0.18, -0.24);
	vec3 body = mix(gold_hi, gold, smoothstep(0.0, 0.45, length(light)));
	body = mix(body, gold_lo, smoothstep(0.3, 0.62, r));
	body += vec3(1.0, 0.9, 0.6) * 0.25 * sin(a * 6.0 - TIME * 2.0) * smoothstep(0.35, 0.6, r);
	// مایع فرّ درون کره: سطحش با فرّ مانده پایین می‌آید و موج می‌زند؛ بالای آن شیشه‌ی تیره
	float surface = 0.6 - 1.2 * fill + 0.045 * sin(p.x * 7.0 + TIME * 3.0) + 0.02 * sin(p.x * 13.0 - TIME * 4.3);
	float liquid = smoothstep(-0.02, 0.02, p.y - surface);
	float sw = 0.5 + 0.5 * sin(a * 3.0 + r * 9.0 - TIME * 2.4);
	body += vec3(1.0, 0.85, 0.45) * 0.18 * sw * liquid;
	body += vec3(1.0, 0.95, 0.75) * 0.6 * exp(-abs(p.y - surface) * 40.0) * step(0.001, fill) * (1.0 - smoothstep(0.55, 0.6, r));
	vec3 glass = vec3(0.1, 0.07, 0.2) + vec3(0.35, 0.25, 0.1) * smoothstep(0.62, 0.3, length(light)) * 0.4;
	body = mix(glass, body, liquid);
	vec3 dead = vec3(dot(body, vec3(0.3, 0.59, 0.11))) * 0.45;
	body = mix(dead, body, live);
	body += vec3(1.0) * pulse * 0.35;
	col = mix(col, vec4(body, 1.0), aa_fill(sphere));
	col = mix(col, vec4(1.0, 0.96, 0.8, 1.0), aa_fill(abs(sphere) - 0.015) * 0.8);
	COLOR = col * COLOR; // modulate گره (محو شدن، کم‌رنگ شدن) روی شیدر هم اثر کند
}
