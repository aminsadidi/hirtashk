shader_type canvas_item;
// کاشی یک سنگر: طاق محرابی با منظره‌ی سنگر (کوه، ستون، جنگل، دریا، کویر، غار یا مه برای سنگر پنهان)،
// لبه‌ی طلایی، و دو لوزی مجموع قدرت (حریف بالا، بازیکن پایین) که سمت برنده می‌درخشد.
// p به پیکسل کاشی است؛ margin بالا و پایین جای لوزی‌هاست.

uniform vec2 tile_size = vec2(208.0, 132.0);
uniform float margin = 18.0;
uniform int scenery = 0; // ۰ کوه، ۱ ستون، ۲ جنگل، ۳ دریا، ۴ کویر، ۵ غار، ۶ پنهان
uniform vec4 sky_top : source_color = vec4(0.18, 0.1, 0.4, 1.0);
uniform vec4 sky_bottom : source_color = vec4(1.0, 0.7, 0.36, 1.0);
uniform vec4 ground_color : source_color = vec4(0.17, 0.08, 0.25, 1.0);
uniform float lead = 0.0; // ۱ بازیکن جلوست، -۱ حریف، ۰ مساوی
uniform bool gems = true; // لوزی‌های قدرت (در کاشی کوچک صفحه‌ی نتیجه خاموش)
uniform bool has_art = false; // تصویر نقاشی‌شده‌ی سنگر به جای منظره‌ی ساده
uniform sampler2D art_texture : filter_linear_mipmap, repeat_disable;
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0); // برش cover: offset.xy, scale.zw
uniform bool has_near = false; // لایه‌ی جلو (صخره، درخت) با تکان آرام برای عمق
uniform sampler2D near_texture : filter_linear_mipmap, repeat_disable;
uniform float flash = 0.0; // برق کوتاه هنگام رو شدن سنگر
uniform bool calm = false; // «جلوه‌های سبک»: بی‌ستاره‌ی چرخان و بی‌هاله‌ی تپنده

const vec3 GOLD = vec3(0.96, 0.82, 0.48);
const vec3 INK = vec3(0.05, 0.03, 0.1);

float sd_box(vec2 p, vec2 b) {
	vec2 q = abs(p) - b;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

float fill(float d) {
	float aa = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-aa, aa, d);
}

float sd_arch(vec2 p, vec2 size) {
	float half_w = size.x * 0.5;
	float u = clamp((p.x - half_w) / half_w, -1.0, 1.0);
	float h = size.y * 0.38;
	float top = h - h * (sqrt(1.0 - u * u) * 0.8 + (1.0 - abs(u)) * 0.2);
	float side = abs(p.x - half_w) - half_w;
	float bottom = p.y - size.y;
	vec2 corner = vec2(abs(p.x - half_w) - (half_w - 10.0), p.y - (size.y - 10.0));
	float round_corner = length(max(corner, 0.0)) - 10.0;
	return max(max(max(side, top - p.y), bottom), round_corner);
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

vec3 scene(vec2 p) {
	vec2 s = tile_size;
	float v = p.y / s.y;
	vec3 c = mix(sky_top.rgb, sky_bottom.rgb, smoothstep(0.05, 0.9, v));
	vec2 sun = vec2(s.x * 0.7, s.y * 0.42);
	c += vec3(1.0, 0.85, 0.5) * 0.35 * exp(-length(p - sun) / 22.0);
	c = mix(c, vec3(1.0, 0.93, 0.72), fill(length(p - sun) - 11.0) * 0.9 * step(float(scenery), 4.5));
	float g = 0.0;
	if (scenery == 0) {
		float peak = s.y * 0.88 - max(0.0, s.y * 0.62 - abs(p.x - s.x * 0.45) * 0.95);
		c = mix(c, mix(ground_color.rgb, sky_top.rgb, 0.3), step(peak, p.y));
		c = mix(c, vec3(0.97), step(peak, p.y) * step(p.y, peak + 9.0) * step(p.y, s.y * 0.5));
		g = step(s.y * 0.96 - max(0.0, 40.0 - abs(p.x - s.x * 0.85) * 0.8), p.y);
	} else if (scenery == 1) {
		for (int i = 0; i < 6; i++) {
			float x = s.x * (0.1 + float(i) * 0.16);
			float top = s.y * (0.38 + hash(float(i) * 3.1) * 0.22);
			g = max(g, fill(sd_box(p - vec2(x, (top + s.y) * 0.5), vec2(4.0, (s.y - top) * 0.5))));
			g = max(g, fill(sd_box(p - vec2(x, top), vec2(9.0, 3.0))));
		}
		g = max(g, step(s.y * 0.88, p.y));
	} else if (scenery == 2) {
		for (int i = 0; i < 8; i++) {
			float x = s.x * (float(i) / 7.0);
			float top = s.y * (0.3 + hash(float(i) * 7.7) * 0.3);
			g = max(g, step(abs(p.x - x), (p.y - top) * 0.33) * step(top, p.y));
		}
		g = max(g, step(s.y * 0.9, p.y));
	} else if (scenery == 3) {
		float wave = s.y * 0.66 + sin(p.x * 0.12 + TIME * 1.5) * 2.0;
		c = mix(c, mix(vec3(0.05, 0.35, 0.5), vec3(0.02, 0.12, 0.25), smoothstep(wave, s.y, p.y)), step(wave, p.y));
		c = mix(c, vec3(1.0, 0.9, 0.7), step(abs(p.x - sun.x), 6.0 - (p.y - wave) * 0.1) * step(wave, p.y) * 0.5 * step(fract(p.y * 0.25), 0.5));
		float sail = max(abs(p.x - s.x * 0.3) - (p.y - s.y * 0.38) * 0.35, max(s.y * 0.38 - p.y, p.y - s.y * 0.62));
		g = fill(sail) + fill(sd_box(p - vec2(s.x * 0.3, s.y * 0.65), vec2(18.0, 4.0)));
	} else if (scenery == 4) {
		float dune = s.y * 0.72 + sin(p.x * 0.04) * 8.0 + sin(p.x * 0.11 + 1.0) * 3.0;
		c = mix(c, mix(vec3(0.85, 0.5, 0.25), vec3(0.45, 0.2, 0.1), smoothstep(dune, s.y, p.y)), step(dune, p.y));
		float wall = sd_box(p - vec2(s.x * 0.35, s.y * 0.62), vec2(34.0, 12.0));
		for (int i = 0; i < 4; i++) {
			wall = min(wall, sd_box(p - vec2(s.x * 0.35 - 30.0 + float(i) * 20.0, s.y * 0.48), vec2(4.0, 4.0)));
		}
		wall = min(wall, sd_box(p - vec2(s.x * 0.35, s.y * 0.44), vec2(8.0, 14.0)));
		g = fill(wall);
	} else if (scenery == 5) {
		float rock = s.y * 0.3 + sin(p.x * 0.05) * 10.0;
		c = mix(c, ground_color.rgb, step(p.y, rock));
		float mouth = length((p - vec2(s.x * 0.5, s.y)) * vec2(0.7, 1.0)) - s.y * 0.5;
		c = mix(mix(ground_color.rgb, sky_top.rgb, 0.2), c, fill(mouth));
		c += vec3(0.9, 0.95, 1.0) * 0.4 * exp(-length(p - vec2(s.x * 0.5, s.y * 0.85)) / 25.0);
	} else {
		float mist = 0.5 + 0.5 * sin(p.x * 0.05 + TIME * 0.6) * sin(p.y * 0.08 - TIME * 0.4);
		float veil = 0.5 + 0.5 * sin(p.x * 0.09 - TIME * 0.35 + sin(p.y * 0.06 + TIME * 0.25) * 2.0);
		c = mix(vec3(0.07, 0.08, 0.2), vec3(0.2, 0.24, 0.45), mist * smoothstep(0.0, 1.0, v));
		c += vec3(0.25, 0.3, 0.55) * veil * 0.18;
		if (calm) {
			return c;
		}
		// ستاره‌ی هشت‌پر گره، کم‌رنگ و آرام چرخان، پشت مه: سنگر هست ولی هنوز رو نشده
		vec2 q = p - s * vec2(0.5, 0.56);
		float a = TIME * 0.15;
		q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
		vec2 q45 = vec2(q.x + q.y, q.x - q.y) * 0.70710678;
		float star = min(sd_box(q, vec2(30.0)), sd_box(q45, vec2(30.0)));
		float glow = 0.6 + 0.4 * sin(TIME * 1.2);
		c = mix(c, GOLD, fill(abs(star) - 1.2) * 0.35 * glow);
		c = mix(c, GOLD, fill(abs(star + 9.0) - 0.8) * 0.18 * glow);
	}
	c = mix(c, ground_color.rgb, clamp(g, 0.0, 1.0));
	return c;
}

void fragment() {
	vec2 full = tile_size + vec2(0.0, 2.0 * margin);
	vec2 p = UV * full - vec2(0.0, margin);
	vec4 col = vec4(0.0);

	float arch = sd_arch(p, tile_size);
	float outer = arch - 3.0;
	col = vec4(0.0, 0.0, 0.05, 0.55 * exp(-max(outer, 0.0) / 5.0) * (1.0 - fill(outer)));
	vec3 lead_glow = lead > 0.5 ? vec3(0.25, 0.9, 0.8) : (lead < -0.5 ? vec3(1.0, 0.35, 0.25) : GOLD * 0.6);
	col.rgb = mix(col.rgb, lead_glow, 0.6);
	col.a *= lead == 0.0 ? 0.6 : 1.0;
	col = mix(col, vec4(INK, 1.0), fill(outer));
	vec3 sc;
	if (has_art) {
		vec2 uv = clamp(p / tile_size, 0.0, 1.0);
		vec2 drift = vec2(sin(TIME * 0.12), cos(TIME * 0.09)) * 0.006; // آسمان آرام نفس می‌کشد
		sc = texture(art_texture, art_rect.xy + (uv * 0.98 + 0.01 + drift) * art_rect.zw).rgb;
		if (has_near) {
			vec2 nuv = art_rect.xy + (uv * 0.96 + 0.02 + vec2(sin(TIME * 0.35) * 0.012, 0.0)) * art_rect.zw;
			vec4 near = texture(near_texture, nuv);
			sc = mix(sc, near.rgb, near.a);
		}
	} else {
		sc = scene(p);
	}
	sc = mix(sc, INK, smoothstep(tile_size.y * 0.55, tile_size.y, p.y) * 0.85);
	col = mix(col, vec4(sc, 1.0), fill(arch));
	col = mix(col, vec4(GOLD, 1.0), fill(abs(arch) - 1.1));
	col.rgb += vec3(1.0, 0.9, 0.6) * flash * fill(arch);

	// لوزی‌های قدرت
	for (int side = 0; side < (gems ? 2 : 0); side++) {
		vec2 gp = p - vec2(tile_size.x * 0.5, side == 0 ? 0.0 : tile_size.y);
		vec2 r = vec2(gp.x + gp.y, gp.x - gp.y) * 0.70710678;
		bool wins = side == 0 ? lead < -0.5 : lead > 0.5;
		float d = sd_box(r, vec2(wins ? 15.5 : 12.5)) - 3.0;
		vec3 base = side == 0 ? vec3(0.82, 0.26, 0.17) : vec3(0.09, 0.62, 0.56);
		vec3 dark = side == 0 ? vec3(0.45, 0.06, 0.03) : vec3(0.02, 0.3, 0.27);
		vec3 fillc = wins ? mix(base, dark, smoothstep(-14.0, 14.0, gp.y)) : mix(vec3(0.36, 0.38, 0.52), vec3(0.15, 0.16, 0.28), smoothstep(-14.0, 14.0, gp.y));
		if (wins && !calm) {
			float pulse = 0.75 + 0.25 * sin(TIME * 3.0);
			col = mix(col, vec4(base * 1.3, 1.0), exp(-max(d, 0.0) / 5.0) * pulse * (1.0 - fill(d)));
		}
		col = mix(col, vec4(0.0, 0.0, 0.0, 0.5), fill(d - 2.0) * (1.0 - fill(d)));
		col = mix(col, vec4(side == 0 ? vec3(1.0, 0.82, 0.78) : vec3(0.85, 1.0, 0.96), 1.0), fill(d));
		col = mix(col, vec4(fillc, 1.0), fill(d + 2.0));
	}
	COLOR = col * COLOR; // modulate گره (محو شدن، کم‌رنگ شدن) روی شیدر هم اثر کند
}
