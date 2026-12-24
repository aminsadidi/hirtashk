shader_type canvas_item;
// نوارهای موربی که پشت سر هم از پایین چپ به بالا راست می‌گذرند: فیروزه‌ای، طلایی و میدان بنفش.
// t از ۰ تا ۱ صفحه را می‌پوشاند و از ۱ تا ۲ با همان جهت از رویش می‌گذرد. drift نقش و خط‌های سرعت را می‌لغزاند.

uniform float t : hint_range(0.0, 2.0) = 0.0;
uniform float drift = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 screen_px = vec2(720.0, 1600.0);
uniform vec4 lead : source_color = vec4(0.13, 0.8, 0.82, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.78, 0.22, 1.0);
uniform vec4 field_in : source_color = vec4(0.42, 0.24, 0.9, 1.0);
uniform vec4 field_out : source_color = vec4(0.07, 0.04, 0.24, 1.0);

const float LAG = 0.13;

// ستاره‌ی هشت‌پر: دو مربع که ۴۵ درجه از هم چرخیده‌اند
float star(vec2 q, float r) {
	vec2 a = abs(q);
	float square = max(a.x, a.y);
	float diamond = (a.x + a.y) * 0.7071;
	return min(square, diamond) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * screen_px;
	vec2 dir = normalize(vec2(0.62, -1.0));
	vec2 side = vec2(-dir.y, dir.x);
	float reach = (abs(dir.x) * screen_px.x + abs(dir.y) * screen_px.y) * 0.5;
	float s = dot(p, dir) / (reach * 2.0) + 0.5;
	float px = 1.5 / (reach * 2.0);
	float travel = 1.0 + 2.0 * LAG + 0.02;
	float a = min(t, 1.0) * travel - 0.01; // لبه‌ی جلویی نوار اول
	float b = max(t - 1.0, 0.0) * travel - 0.01; // لبه‌ی پشتی میدان بنفش
	float in_lead = smoothstep(-px, px, a - s);
	float in_gold = smoothstep(-px, px, a - LAG - s);
	float in_field = smoothstep(-px, px, a - 2.0 * LAG - s);
	// هنگام رفتن همان ترتیب برعکس دیده می‌شود: اول بنفش می‌رود و فیروزه‌ای آخر از همه
	float out_field = smoothstep(-px, px, b - s);
	float out_gold = smoothstep(-px, px, b - LAG - s);
	float out_lead = smoothstep(-px, px, b - 2.0 * LAG - s);

	float far = clamp(length(p * vec2(1.0, 0.72)) / (screen_px.y * 0.52), 0.0, 1.0);
	vec3 field = mix(field_in.rgb, field_out.rgb, pow(far, 0.8));
	vec2 q = p + dir * drift * 70.0;
	const float cell = 132.0;
	vec2 g = mod(q, cell) - cell * 0.5;
	vec2 h = mod(q + cell * 0.5, cell) - cell * 0.5;
	float line = 1.0 - smoothstep(1.2, 2.8, abs(star(g, 40.0)));
	line = max(line, 1.0 - smoothstep(1.2, 2.8, abs(star(h, 16.0))));
	field += vec3(0.5, 0.42, 0.9) * line * 0.22 * (0.35 + 0.65 * far);
	// پرتوهای پشت قهرمان
	float ang = atan(p.y, p.x);
	float ray = smoothstep(0.35, 0.5, abs(fract(ang * 18.0 / 6.28318 + drift * 0.12) - 0.5) * 1.2);
	field += vec3(0.35, 0.3, 0.6) * ray * 0.28 * (1.0 - far);
	// خط‌های سرعت
	float lane = floor(dot(p, side) / 46.0);
	float rnd = fract(sin(lane * 91.7) * 4371.3);
	float run = fract(dot(p, dir) / 1500.0 - drift * (0.5 + rnd * 0.8) + rnd);
	float thin = 1.0 - smoothstep(0.03, 0.07, abs(fract(dot(p, side) / 46.0) - 0.5));
	field += lead.rgb * thin * smoothstep(0.8, 1.0, run) * step(0.55, rnd) * 0.7 * far;
	field = mix(field, vec3(1.0, 0.97, 0.88), flash * (1.0 - far * 0.55));

	vec3 col = mix(lead.rgb * (0.9 + 0.25 * UV.x), gold.rgb, in_gold);
	col = mix(col, field, in_field);
	col = mix(col, gold.rgb, out_field);
	col = mix(col, lead.rgb, out_gold);
	// سایه‌ی نازک زیر هر لبه، تا نوارها روی هم بنشینند
	float shade = 0.0;
	shade += in_gold * exp(-(a - LAG - s) * 90.0) * step(s, a - LAG) * (1.0 - in_field);
	shade += in_field * exp(-(a - 2.0 * LAG - s) * 60.0) * (1.0 - out_field);
	col *= 1.0 - 0.35 * clamp(shade, 0.0, 1.0);
	COLOR = vec4(col, in_lead * (1.0 - out_lead));
}
