shader_type canvas_item;
// پس‌زمینه‌ی زنده‌ی میدان نبرد، بدون تصویر: آسمان شب لاجوردی با کهکشان و ستاره‌های چشمک‌زن،
// ماه با هاله و پرتو، ابرهای آرام، رشته‌کوه دور با دماوند و مه، صخره‌های معلق که آرام بالا و پایین می‌روند،
// و اخگرهای طلایی فرّ. detail=0 برای گوشی ضعیف: ابر و اخگر و پرتو خاموش.
// مختصات: q.x از ۰ تا aspect، q.y از ۰ (بالا) تا ۱ (پایین).

uniform float aspect = 0.5625;
uniform float detail : hint_range(0.0, 1.0) = 1.0;
uniform vec4 sky_top : source_color = vec4(0.03, 0.03, 0.12, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.13, 0.08, 0.32, 1.0);
uniform vec4 horizon : source_color = vec4(0.95, 0.45, 0.32, 1.0);
uniform vec4 lapis : source_color = vec4(0.12, 0.2, 0.62, 1.0);
uniform vec4 gold : source_color = vec4(0.98, 0.8, 0.42, 1.0);
uniform vec2 moon_pos = vec2(0.44, 0.11);
uniform float horizon_y = 0.74;
uniform int ember_count = 18;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return v;
}

// خط‌الرأس کوه: هر چه بزرگ‌تر، کوه بلندتر.
float ridge(float x, float seed, float height) {
	float h = noise(vec2(x * 7.0, seed)) * 0.6 + noise(vec2(x * 19.0, seed + 3.0)) * 0.25;
	return h * height;
}

// صخره‌ی معلق: چندضلعی ناصاف (دایره‌ی کج با نویز) با لبه‌ی روشن.
float rock(vec2 q, vec2 c, float r, float seed) {
	vec2 d = q - c;
	float ang = atan(d.y, d.x);
	float rr = r * (0.8 + 0.25 * noise(vec2(ang * 2.2 + seed, seed)));
	d.y *= 1.35;
	return length(d) - rr;
}

void fragment() {
	vec2 q = vec2(UV.x * aspect, UV.y);
	float t = TIME;

	// آسمان
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, 0.5, q.y));
	col = mix(col, mix(sky_mid.rgb, horizon.rgb, 0.55), smoothstep(0.45, horizon_y, q.y));
	col += lapis.rgb * 0.35 * exp(-length((q - vec2(aspect * 0.5, 0.42)) * vec2(1.4, 0.9)) * 2.2);

	// کهکشان: نوار مورب کم‌رنگ
	float band = abs(dot(q - vec2(0.0, 0.05), normalize(vec2(0.55, -1.0))));
	// نویز فقط جایی که نوار دیده می‌شود (بیرون از آن سهمش صفر است؛ ارزان روی گوشی).
	if (band < 0.3 && q.y < 0.7) {
		float milky = exp(-band * band * 60.0) * (0.4 + 0.6 * fbm(q * 9.0));
		col += vec3(0.45, 0.35, 0.75) * milky * 0.35 * (1.0 - smoothstep(0.35, 0.7, q.y));
	}

	// ستاره‌ها روی شبکه، هر خانه یک ستاره با چشمک
	vec2 cell = floor(q * 90.0);
	vec2 local = fract(q * 90.0) - 0.5;
	float rnd = hash(cell);
	if (rnd > 0.86) {
		vec2 off = vec2(hash(cell + 1.3), hash(cell + 7.1)) - 0.5;
		float d = length(local - off * 0.6);
		float tw = 0.55 + 0.45 * sin(t * (1.0 + rnd * 3.0) + rnd * 40.0);
		float size = 0.06 + 0.1 * fract(rnd * 13.0);
		col += vec3(0.9, 0.9, 1.0) * smoothstep(size, 0.0, d) * tw * (1.0 - smoothstep(0.4, horizon_y, q.y));
	}

	// ماه هلالی با هاله و پرتوهای چرخان
	vec2 m = q - moon_pos;
	float md = length(m);
	col += gold.rgb * 0.22 * exp(-md * 9.0);
	if (detail > 0.5) {
		float ang = atan(m.y, m.x);
		float rays = pow(0.5 + 0.5 * sin(ang * 9.0 + t * 0.15), 6.0) * exp(-md * 5.0);
		col += gold.rgb * rays * 0.08;
	}
	float disc = smoothstep(0.042, 0.039, md);
	float bite = smoothstep(0.036, 0.033, length(m - vec2(0.016, -0.01)));
	col = mix(col, vec3(1.0, 0.95, 0.82), disc * (1.0 - bite));

	// ابرها
	if (detail > 0.5 && q.y > 0.08 && q.y < 0.72) {
		float cl = fbm(vec2(q.x * 3.0 + t * 0.012, q.y * 7.0));
		float mask = smoothstep(0.52, 0.8, cl) * (smoothstep(0.08, 0.25, q.y) * (1.0 - smoothstep(0.55, 0.72, q.y)));
		vec3 cloud = mix(sky_mid.rgb * 1.6, horizon.rgb, smoothstep(0.3, 0.7, q.y) * 0.6);
		col = mix(col, cloud, mask * 0.55);
		col += gold.rgb * mask * 0.12 * exp(-md * 3.0);
	}

	// رشته‌کوه دور با دماوند و برف
	float far_top = horizon_y - 0.05 - ridge(q.x, 1.0, 0.09);
	float dam = 0.13 - abs(q.x - aspect * 0.3) * 0.75 + (noise(vec2(q.x * 40.0, 2.0)) - 0.5) * 0.012;
	far_top = min(far_top, horizon_y - 0.02 - max(dam, 0.0));
	vec3 far_col = mix(sky_mid.rgb, lapis.rgb * 0.6, 0.5);
	float far_mask = smoothstep(far_top, far_top + 0.002, q.y);
	float snow = far_mask * (1.0 - smoothstep(far_top + 0.008, far_top + 0.03, q.y)) * smoothstep(horizon_y - 0.11, horizon_y - 0.14, far_top);
	col = mix(col, far_col, far_mask);
	col = mix(col, vec3(0.85, 0.82, 0.95), snow * 0.8);
	// مه روی کوه دور
	float mist = exp(-abs(q.y - horizon_y + 0.02) * 22.0);
	if (detail > 0.5 && mist > 0.01) {
		mist *= 0.6 + 0.4 * fbm(vec2(q.x * 6.0 - t * 0.03, q.y * 20.0));
	}
	col = mix(col, mix(horizon.rgb, sky_mid.rgb, 0.4), mist * 0.55);
	// رشته‌کوه نزدیک، تیره
	float near_top = horizon_y + 0.04 - ridge(q.x + 3.0, 5.0, 0.12);
	float near_mask = smoothstep(near_top, near_top + 0.002, q.y);
	vec3 ground = mix(vec3(0.05, 0.03, 0.12), vec3(0.02, 0.01, 0.05), smoothstep(near_top, 1.0, q.y));
	col = mix(col, ground, near_mask);
	col += horizon.rgb * 0.25 * near_mask * (1.0 - smoothstep(0.0, 0.012, q.y - near_top)); // نور لبه‌ی کوه

	// صخره‌های معلق کنار صفحه که آرام شناورند
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 c = vec2(i < 2 ? -0.01 + fi * 0.03 : aspect + 0.01 - (fi - 2.0) * 0.03, 0.2 + fi * 0.17);
		c.y += sin(t * 0.5 + fi * 1.7) * 0.006;
		float r = 0.035 + 0.015 * hash(vec2(fi, 2.0));
		if (length((q - c) * vec2(1.0, 1.35)) > r * 1.3) {
			continue; // دور از صخره: atan و نویز لازم نیست
		}
		float d = rock(q, c, r, fi * 3.1);
		float body = smoothstep(0.002, -0.002, d);
		vec3 rc = mix(vec3(0.16, 0.1, 0.28), vec3(0.06, 0.04, 0.12), smoothstep(-r, r, q.y - c.y));
		float rim = smoothstep(0.006, 0.0, abs(d)) * smoothstep(0.0, -r, q.y - c.y);
		col = mix(col, rc, body);
		col += gold.rgb * rim * 0.6;
	}

	// اخگرهای طلایی فرّ
	if (detail > 0.5) {
		// هر اخگر در ستون خودش؛ هر پیکسل فقط اخگر ستون خود و دو همسایه را حساب می‌کند (ارزان روی گوشی).
		float glow = 0.0;
		float w = aspect / float(max(ember_count, 1));
		int k0 = int(floor(q.x / w));
		for (int j = -1; j <= 1; j++) {
			int i = k0 + j;
			if (i < 0 || i >= ember_count) {
				continue;
			}
			float fi = float(i);
			float speed = 0.02 + hash(vec2(fi, 1.0)) * 0.035;
			float y = 1.05 - mod(t * speed + hash(vec2(fi, 3.0)), 1.1);
			float x = (fi + 0.2 + 0.6 * hash(vec2(fi, 7.0))) * w + sin(t * (0.5 + hash(vec2(fi, 9.0))) + fi) * 0.012;
			float size = 0.0015 + hash(vec2(fi, 11.0)) * 0.0025;
			float life = smoothstep(1.05, 0.85, y) * smoothstep(-0.05, 0.25, y);
			float d = length(q - vec2(x, y));
			glow += life * (exp(-d * d / (size * size)) + 0.2 * exp(-d / (size * 5.0)));
		}
		col += gold.rgb * glow * 0.8;
	}

	// سایه‌ی گوشه‌ها
	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 0.9;
	COLOR = vec4(col, 1.0);
}
