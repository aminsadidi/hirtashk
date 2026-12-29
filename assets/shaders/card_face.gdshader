shader_type canvas_item;
// چهره‌ی کامل کارت در یک شیدر: قاب فلزی کمیابی، طاق محرابی تصویر، ستاره‌ی هشت‌پر هزینه،
// سپر قدرت، برق ورق طلا و هاله‌ی افسانه‌ای. همه با فاصله‌ی علامت‌دار (SDF) و بدون تصویر؛
// اگر art_texture داده شود، تصویر نگارگری جای منظره‌ی ساده‌ی درون طاق را می‌گیرد.
// مختصات p به پیکسل کارت ۱۰۰×۱۴۰ است؛ margin دور کارت جای سایه، هاله، ستاره و سپر است.

uniform vec2 card_size = vec2(100.0, 140.0);
uniform float margin = 14.0;
uniform bool is_back = false;
uniform vec4 metal_light : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 metal_mid : source_color = vec4(0.91, 0.72, 0.29, 1.0);
uniform vec4 metal_dark : source_color = vec4(0.56, 0.37, 0.07, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.95, 0.77, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float glow_strength : hint_range(0.0, 1.0) = 0.0;
uniform float foil : hint_range(0.0, 1.0) = 0.0;
uniform vec4 sky_top : source_color = vec4(0.18, 0.1, 0.4, 1.0);
uniform vec4 sky_bottom : source_color = vec4(1.0, 0.7, 0.36, 1.0);
uniform bool has_art = false;
uniform sampler2D art_texture : filter_linear_mipmap, repeat_disable;
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0); // برش cover: offset.xy, scale.zw
uniform float time_offset = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0; // کارتی که فرّش نمی‌رسد: کدر و کم‌رنگ
uniform vec2 tilt = vec2(0.0); // کج شدن زیر انگشت: جابه‌جایی تصویر و برق (عمق)
// چرخش خود کارت در فضا (رادیان: دور محور عمودی، دور محور افقی) با پرسپکتیو؛ BoardCard از tilt حسابش می‌کند.
uniform vec2 turn = vec2(0.0);
const float EYE = 420.0; // فاصله‌ی چشم از کارت به پیکسل کارت؛ همان عدد BoardCard.EYE
// لایه‌ی جلو: پهلوان جدا از پس‌زمینه که از طاق و قاب بیرون می‌زند (کارت چندلایه).
uniform bool has_figure = false;
uniform sampler2D figure_texture : filter_linear_mipmap, repeat_disable;
uniform vec4 figure_rect = vec4(-4.0, -14.0, 108.0, 136.0); // جای تصویر پهلوان به پیکسل کارت: x, y, w, h
// رده‌ی کارت (۱..۴ از سطح): رنگ‌ها همان می‌مانند، کارت عمیق‌تر می‌شود.
// ۱ پهلوان درون قاب؛ ۲ طاق دولایه و سری که از طاق رد می‌شود؛ ۳ طاق سه‌لایه و پهلوانی که از کارت بیرون می‌زند، تذهیب و اخگر؛
// ۴ طاق چهارلایه، پهلوان بزرگ از سه سو بیرون و نور زرین پشت کارت.
uniform int tier = 1;
uniform bool tier_fx = true; // جلوه‌های متحرک رده (در حالت سبک خاموش)

const float LAYER_STEP = 2.7; // هر لایه‌ی طاق چند پیکسل تنگ‌تر از لایه‌ی رویش
const vec4 PANEL = vec4(0.08, 0.045, 0.14, 1.0);
const vec4 GOLD = vec4(0.96, 0.82, 0.48, 1.0);
const vec4 TEAL = vec4(0.09, 0.66, 0.6, 1.0);
const vec4 TEAL_DARK = vec4(0.06, 0.5, 0.45, 1.0);

float sd_round_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_box(vec2 p, vec2 half_size) {
	vec2 q = abs(p) - half_size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

// ستاره‌ی هشت‌پر: یک مربع و همان مربع چرخیده ۴۵ درجه.
float sd_star8(vec2 p, float r) {
	float a = sd_box(p, vec2(r * 0.72));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float b = sd_box(q, vec2(r * 0.72));
	return min(a, b);
}

// سپر: بالای صاف با دو گوشه و پایین تیز.
float sd_shield(vec2 p, float w, float h) {
	float top = -h * 0.5;
	float side = abs(p.x) - w * (1.0 - smoothstep(0.0, h * 0.5, p.y) * 0.95);
	float up = top - p.y;
	float bottom = (p.y - h * 0.5) + abs(p.x) * 0.9;
	return max(max(side, up), bottom);
}

// طاق محرابی: بالای گرد با نوک کوچک (مثل محراب کاشی)، و مستطیل زیرش. فاصله‌ی تقریبی، برای پر کردن کافی است.
float sd_arch(vec2 p, float left, float right, float base_y, float apex_y, float bottom) {
	float half_w = (right - left) * 0.5;
	float u = clamp((p.x - (left + right) * 0.5) / half_w, -1.0, 1.0);
	float h = base_y - apex_y;
	float top = base_y - h * (sqrt(1.0 - u * u) * 0.8 + (1.0 - abs(u)) * 0.2);
	float side = abs(p.x - (left + right) * 0.5) - half_w;
	return max(max(side, top - p.y), p.y - bottom);
}

float fill(float d) {
	float aa = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-aa, aa, d);
}

vec4 over(vec4 base, vec4 top, float a) {
	return vec4(mix(base.rgb, top.rgb, a * top.a), max(base.a, a * top.a));
}

vec3 metal(float t) {
	// نوارهای براق فلز: روشن، میانه، تیره، دوباره روشن.
	float s = fract(t);
	vec3 c = mix(metal_light.rgb, metal_mid.rgb, smoothstep(0.0, 0.3, s));
	c = mix(c, metal_dark.rgb, smoothstep(0.3, 0.62, s));
	c = mix(c, metal_light.rgb, smoothstep(0.62, 0.85, s));
	return mix(c, metal_mid.rgb, smoothstep(0.85, 1.0, s));
}

// کارتی که هنوز نقاشی ندارد: آسمان دوره با کاشی گره‌ی کم‌رنگ و ستاره‌ی طلایی تپنده در میان طاق
// (جای سایه‌ی ساده‌ی پهلوان که کنار کارت‌های نقاشی‌شده خام دیده می‌شد).
vec3 emblem_color(vec2 p, float t) {
	vec3 sky = mix(sky_top.rgb, sky_bottom.rgb, smoothstep(10.0, 120.0, p.y));
	sky = mix(sky * 0.55, sky, exp(-length(p - vec2(50.0, 50.0)) / 34.0));
	vec2 tile = mod(p + 12.0, 24.0) - 12.0;
	sky = mix(sky, GOLD.rgb, fill(abs(sd_star8(tile, 9.0)) - 0.5) * 0.16);
	vec2 m = p - vec2(50.0, 50.0);
	float pulse = 0.75 + 0.25 * sin(t * 1.6);
	sky += GOLD.rgb * 0.45 * pulse * exp(-max(sd_star8(m, 20.0), 0.0) / 6.0);
	sky = mix(sky, GOLD.rgb, fill(abs(sd_star8(m, 20.0)) - 1.3));
	sky = mix(sky, mix(sky_top.rgb, vec3(0.04, 0.06, 0.2), 0.5), fill(sd_star8(m, 20.0) + 2.2));
	sky = mix(sky, GOLD.rgb, fill(abs(length(m) - 8.5) - 1.1) * pulse);
	return sky;
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// اخگرهای طلایی که آرام از پایین طاق بالا می‌روند (رده‌ی ۳ به بالا).
float embers(vec2 p, float t) {
	float e = 0.0;
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float speed = 0.07 + hash(fi + 3.1) * 0.06;
		float life = fract(t * speed + hash(fi));
		vec2 pos = vec2(14.0 + hash(fi + 7.7) * 72.0 + sin(t * 1.3 + fi) * 3.0, 118.0 - life * 100.0);
		float fade_in_out = smoothstep(0.0, 0.15, life) * (1.0 - smoothstep(0.7, 1.0, life));
		e += (exp(-dot(p - pos, p - pos) / 1.2) + exp(-dot(p - pos, p - pos) / 9.0) * 0.35) * fade_in_out;
	}
	return e;
}

// نشانه‌ی رده روی لبه‌ی پایین قاب: به تعداد رده لوزی طلایی کوچک.
float tier_pips(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < 4; i++) {
		if (i >= tier) {
			break;
		}
		float x = card_size.x * 0.5 + (float(i) - float(tier - 1) * 0.5) * 8.5;
		vec2 q = abs(p - vec2(x, card_size.y - 2.4));
		d = min(d, (q.x + q.y) - 3.2);
	}
	return d;
}

vec4 card_back(vec2 p) {
	vec2 c = p - card_size * 0.5;
	vec4 col = vec4(metal(dot(p / card_size, vec2(0.5, 0.35)) + 0.1), 1.0);
	if (has_art) { // پشت کارتی که بازیکن گذاشته (LookArt)
		col.rgb = texture(art_texture, clamp(p / card_size, 0.0, 1.0)).rgb;
		return over(col, edge_color, fill(abs(sd_round_box(c, card_size * 0.5 - 0.8, 8.0)) - 0.5) * 0.8);
	}
	float inner = sd_round_box(c, card_size * 0.5 - 5.0, 6.0);
	vec2 tile = mod(p - card_size * 0.5 + 12.0, 24.0) - 12.0;
	float star = abs(sd_star8(tile, 9.0)) - 0.6;
	vec3 lapis = mix(vec3(0.17, 0.29, 0.72), vec3(0.04, 0.08, 0.25), smoothstep(0.0, 70.0, length(c)));
	lapis = mix(lapis, GOLD.rgb, fill(star) * 0.45);
	float medal = sd_star8(c, 22.0);
	lapis = mix(lapis, GOLD.rgb, fill(abs(medal) - 1.4));
	lapis = mix(lapis, vec3(0.06, 0.1, 0.32), fill(medal + 2.0));
	lapis = mix(lapis, GOLD.rgb, fill(abs(length(c) - 10.0) - 1.2));
	col = over(col, vec4(lapis, 1.0), fill(inner));
	col = over(col, edge_color, fill(abs(inner) - 0.6));
	return col;
}

void fragment() {
	vec2 full = card_size + 2.0 * margin;
	vec2 c = UV * full - margin - card_size * 0.5;
	float rim_edge = 1e5; // ضخامت کارت که هنگام چرخش از پهلو پیداست
	if (turn != vec2(0.0)) {
		// پرتو چشم با صفحه‌ی چرخیده‌ی کارت: right و down محورهای کارت در فضا هستند
		vec3 right = vec3(cos(turn.x), 0.0, sin(turn.x));
		vec3 down = vec3(-sin(turn.x) * sin(turn.y), cos(turn.y), cos(turn.x) * sin(turn.y));
		vec3 normal = cross(right, down);
		vec3 ray = vec3(c, EYE);
		vec3 hit = ray * (normal.z * EYE / dot(normal, ray)) - vec3(0.0, 0.0, EYE);
		c = vec2(dot(hit, right), dot(hit, down));
		float thick = 2.0 + 0.9 * float(tier);
		rim_edge = sd_round_box(c + normal.xy / normal.z * thick, card_size * 0.5, 9.0);
	}
	vec2 p = c + card_size * 0.5;
	float t = TIME + time_offset;
	// عمق سه‌بعدی با رده بیشتر می‌شود: لایه‌ها دورتر از هم‌اند و از رده‌ی ۲ کارت آرام زیر نور می‌چرخد.
	float depth = 1.0 + 0.55 * float(tier - 1);
	vec2 lean = tilt;
	if (tier >= 2 && tier_fx && !is_back) {
		lean += vec2(sin(t * 0.9), cos(t * 0.63)) * (0.16 + 0.12 * float(tier - 1));
	}
	float outer = sd_round_box(c, card_size * 0.5, 9.0);

	// سایه و هاله بیرون کارت
	vec4 col = vec4(0.0);
	float fade = 1.0 - smoothstep(margin * 0.45, margin * 0.95, max(outer, 0.0));
	float shadow = exp(-max(sd_round_box(c - vec2(0.0, 4.0), card_size * 0.5, 9.0), 0.0) / 3.0) * 0.6 * fade;
	col = vec4(0.0, 0.0, 0.03, shadow * (1.0 - fill(outer)));
	if (glow_strength > 0.0) {
		float pulse = 0.65 + 0.35 * sin(t * 2.6);
		float g = exp(-max(outer, 0.0) / 3.5) * glow_strength * pulse * fade;
		col = vec4(mix(col.rgb, glow_color.rgb, g / max(g + col.a, 0.001)), max(col.a, g));
	}

	if (tier >= 4 && tier_fx && !is_back) {
		// نور گرم و نرم پشت کارت که آرام نفس می‌کشد
		float r = exp(-max(outer, 0.0) / 6.0) * (0.62 + 0.14 * sin(t * 1.3)) * fade * (1.0 - fill(outer));
		col = vec4(mix(col.rgb, GOLD.rgb, r / max(r + col.a, 0.001)), max(col.a, r));
	}

	if (rim_edge < 1e4) {
		// لبه‌ی برش کارت: فلز تیره با خط روشن، زیر چهره
		col = over(col, vec4(mix(metal_dark.rgb * 0.55, metal_mid.rgb, 0.35 + 0.35 * sin((p.x + p.y) * 0.12)), 1.0), fill(rim_edge));
	}

	vec4 card = vec4(0.0);
	vec4 pop = vec4(0.0); // بخشی از پهلوان که از قاب بیرون زده
	// کارایی گوشی: بیرون از قاب (حاشیه‌ی سایه و هاله) چیزی از چهره دیده نمی‌شود، فقط سر پهلوانِ بیرون‌زده بالای قاب؛
	// پس بدنه‌ی گران شیدر آنجا اجرا نمی‌شود.
	// (وقتی کارت کوچک کشیده می‌شود لبه‌ی نرم fill از ۲ واحد پهن‌تر است؛ پس آستانه با fwidth بزرگ می‌شود تا لبه نبُرد.)
	bool in_card = outer < max(2.0, fwidth(outer)) || (has_figure && tier >= 3 && p.y < 110.0);
	if (!in_card) {
		// پیکسل حاشیه
	} else if (is_back) {
		card = card_back(p);
	} else {
		card = vec4(metal(dot(p / card_size, vec2(0.62, 0.38)) * 1.15 + 0.05), 1.0);
		float bevel = fill(abs(outer + 1.0) - 0.7);
		card.rgb = mix(card.rgb, metal_light.rgb, bevel * 0.7);
		float inner = sd_round_box(c, card_size * 0.5 - 4.5, 6.0);
		card = over(card, PANEL, fill(inner));
		card = over(card, edge_color, fill(abs(inner) - 0.5) * 0.9);

		float win = sd_arch(p, 9.0, 91.0, 40.0, 10.0, 122.0);
		vec3 scene_rgb;
		vec2 par = p - lean * 5.0 * depth;
		// هر قدر پس‌زمینه جابه‌جا شود همان قدر نزدیک‌تر می‌آید تا لبه‌ی تصویر هیچ‌وقت پیدا یا کشیده نشود
		vec2 slide = lean * 5.0 * depth / vec2(82.0, 112.0);
		vec2 wuv = 0.5 + (vec2((p.x - 9.0) / 82.0, (p.y - 10.0) / 112.0) - 0.5) * (1.0 - 2.0 * abs(slide)) - slide;
		if (has_art) {
			scene_rgb = texture(art_texture, art_rect.xy + clamp(wuv, 0.0, 1.0) * art_rect.zw).rgb;
		} else if (has_figure) {
			// پهلوان بی‌پس‌زمینه: هاله‌ی گرم پشت سر روی آسمان دوره، نه منظره‌ی ساده (با نقاشی جور نیست)
			float halo = exp(-length((par - vec2(50.0, 42.0)) * vec2(1.0, 0.8)) / 30.0);
			scene_rgb = mix(sky_top.rgb * 0.55, sky_bottom.rgb, halo * 0.85);
			scene_rgb *= 0.75 + 0.25 * smoothstep(130.0, 20.0, par.y);
		} else {
			scene_rgb = emblem_color(par, t);
		}
		// تیرگی پایین طاق (پس از لایه‌ها) برای خوانایی نام
		// لایه‌های طاق، از ته به رو: هر کدام کمی تنگ‌تر و عقب‌تر، با سایه روی لایه‌ی پشتش (جعبه‌ی چندلایه، نه رنگ تازه)
		for (int k = tier - 1; k >= 1; k--) {
			float deep = float(k);
			vec2 lp = p - lean * 2.2 * deep;
			float lay = sd_arch(lp, 9.0, 91.0, 40.0, 10.0, 122.0) + LAYER_STEP * deep;
			float under = sd_arch(lp - vec2(1.2, 2.6), 9.0, 91.0, 40.0, 10.0, 122.0) + LAYER_STEP * deep;
			scene_rgb *= 1.0 - 0.6 * exp(-max(-under, 0.0) / 3.2);
			vec3 wall = mix(metal_mid.rgb, metal_dark.rgb, 0.25 + 0.2 * deep) * (1.0 - 0.12 * deep) * mix(1.15, 0.7, p.y / card_size.y);
			scene_rgb = mix(scene_rgb, wall, fill(-lay));
			scene_rgb = mix(scene_rgb, metal_light.rgb * (1.0 - 0.14 * deep), fill(abs(lay) - 0.4) * 0.9);
		}
		scene_rgb = mix(scene_rgb, PANEL.rgb, smoothstep(92.0, 116.0, p.y) * 0.88);
		card = over(card, vec4(scene_rgb, 1.0), fill(win));
		card = over(card, edge_color, fill(abs(win) - 0.7));
		if (tier >= 3) {
			// تذهیب: خط‌چین طلایی روی میانه‌ی قاب فلزی
			float band = abs(sd_round_box(c, card_size * 0.5 - 2.3, 7.5)) - 0.75;
			float dash = step(0.45, fract((p.x + p.y) / 6.0));
			card = over(card, vec4(0.42, 0.22, 0.03, 1.0), fill(band) * mix(0.35, 0.9, dash));
		}

		// لایه‌ی جلو با عمق بیشتر از پس‌زمینه؛ پایینش در طاق می‌ماند، بالایش از قاب بیرون می‌زند.
		vec2 fp = p + lean * 4.0 * min(depth, 1.8);
		fp.y = mix(fp.y, min(fp.y, p.y), smoothstep(60.0, 118.0, p.y)); // پایین پهلوان از کف طاق جدا نمی‌شود
		float breathe = sin(t * 1.7);
		vec4 fig = vec4(0.0);
		if (has_figure) {
			vec2 fuv = (fp - figure_rect.xy - vec2(0.0, breathe * 0.5)) / figure_rect.zw;
			if (fuv.x >= 0.0 && fuv.x <= 1.0 && fuv.y >= 0.0 && fuv.y <= 1.0) {
				fig = texture(figure_texture, fuv);
				// پرده‌ی سبز تصویر نانو بنانا: سبز خالص شفاف می‌شود و لبه‌ها سبزی‌زدایی.
				float green = fig.g - max(fig.r, fig.b);
				fig.a *= 1.0 - smoothstep(0.18, 0.4, green);
				fig.g = min(fig.g, max(fig.r, fig.b) + 0.04);
			}
		}
		// پهلوان از رده‌ی ۲ از طاق رد می‌شود (تا لبه‌ی کارت) و از رده‌ی ۳ از خود کارت؛ پایینش در طاق می‌ماند.
		float free = 0.0;
		if (has_figure && tier >= 2) {
			free = 1.0 - smoothstep(tier >= 3 ? 84.0 : 26.0, tier >= 3 ? 106.0 : 44.0, p.y);
			free *= tier >= 3 ? 1.0 : fill(outer + 2.0);
			// نقاشی‌ای که بازو یا نیزه‌اش به لبه‌ی تصویر خورده، بیرون قاب نرم تمام می‌شود نه با برش راست
			float side = (fp.x - figure_rect.x) / figure_rect.z;
			free *= smoothstep(0.0, 0.07, side) * smoothstep(0.0, 0.07, 1.0 - side);
			vec2 room = card_size * 0.5 + margin - abs(c); // تا لبه‌ی بوم کارت
			free *= smoothstep(0.0, 5.0, min(room.x, room.y));
			// سایه‌ی پهلوان روی منظره، لایه‌ها و قاب
			vec2 suv = (fp - figure_rect.xy - vec2(3.0, 4.5) * (0.6 + 0.35 * float(tier - 1)) - lean * 3.0) / figure_rect.zw;
			if (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0) {
				float shade = textureLod(figure_texture, suv, 3.0).a * (1.0 - fig.a) * 0.62;
				card.rgb = mix(card.rgb, vec3(0.03, 0.02, 0.08), shade * max(fill(win), free));
			}
		}
		if (tier >= 3 && fig.a > 0.0) {
			// نور گرم روی لبه‌ی پهلوان: از زمینه جدایش می‌کند
			vec2 ruv = (fp - figure_rect.xy - vec2(0.0, breathe * 0.5) + vec2(1.4, -1.6)) / figure_rect.zw;
			float rim = clamp(fig.a - texture(figure_texture, clamp(ruv, 0.0, 1.0)).a, 0.0, 1.0);
			fig.rgb += vec3(1.0, 0.86, 0.6) * rim * 0.55;
		}
		card = over(card, vec4(fig.rgb, 1.0), fig.a * max(fill(win), free));
		if (tier >= 3 && tier_fx) {
			float in_win = fill(win);
			if (in_win > 0.0) {
				card.rgb += vec3(1.0, 0.72, 0.28) * embers(p, t) * 1.4 * in_win;
			}
		}
		pop = vec4(fig.rgb, fig.a * free * step(-1.5, outer));

		// برق ورق طلا: نوار مورب که آرام از روی کارت رد می‌شود.
		float shine = foil;
		if (shine > 0.0) {
			float sweep = fract(t * 0.28) * 2.2 - 0.6;
			float d = dot(p / card_size, vec2(0.7, 0.3)) - sweep;
			float band = exp(-d * d * 90.0) * 0.55 + exp(-pow(d - 0.08, 2.0) * 300.0) * 0.35;
			card.rgb += vec3(1.0, 0.93, 0.7) * band * shine * fill(outer) * (1.0 - fig.a * step(2.0, float(tier))); // از رده‌ی ۲ برق پشت پهلوان می‌گذرد
		}
	}
	// برق نور هنگام کج شدن کارت
	float tl = length(tilt);
	if (tl > 0.01) {
		float glare = dot(p / card_size - 0.5, normalize(tilt + vec2(0.0001)));
		card.rgb += vec3(1.0, 0.95, 0.85) * smoothstep(0.1, 0.5, glare) * tl * 0.45;
	}
	col = over(col, card, fill(outer));
	if (pop.a > 0.0) {
		col = over(col, vec4(pop.rgb, 1.0), pop.a);
	}

	// هر نشان فقط در کادر خودش حساب می‌شود، نه روی همه‌ی کارت (کارایی گوشی)
	if (!is_back && p.y > card_size.y - 14.0) {
		float pip = tier_pips(p);
		col = over(col, vec4(0.0, 0.0, 0.0, 0.5), fill(pip - 0.9));
		col = over(col, GOLD, fill(pip));
	}

	vec2 sp = p - vec2(card_size.x - 4.0, 4.0);
	if (!is_back && max(abs(sp.x), abs(sp.y)) < 24.0) {
		// ستاره‌ی هزینه (بالا راست)
		float s = sd_star8(sp, 15.0);
		col = over(col, vec4(0.0, 0.0, 0.0, 0.45), fill(sd_star8(sp - vec2(0.0, 1.6), 15.0)));
		col = over(col, vec4(0.85, 1.0, 0.96, 1.0), fill(s));
		col = over(col, mix(TEAL, TEAL_DARK, smoothstep(-12.0, 12.0, sp.y)), fill(s + 1.8));
		col = over(col, vec4(0.04, 0.42, 0.39, 1.0), fill(length(sp) - 8.5) * 0.85);
	}
	vec2 hp = p - vec2(4.0, card_size.y - 6.0);
	if (!is_back && abs(hp.x) < 24.0 && abs(hp.y) < 28.0) {
		// سپر قدرت (پایین چپ)
		float sh = sd_shield(hp, 15.0, 34.0);
		col = over(col, vec4(0.0, 0.0, 0.0, 0.45), fill(sd_shield(hp - vec2(0.0, 1.6), 15.0, 34.0)));
		col = over(col, vec4(1.0, 0.96, 0.8, 1.0), fill(sh));
		col = over(col, mix(vec4(0.98, 0.8, 0.35, 1.0), vec4(0.72, 0.47, 0.12, 1.0), smoothstep(-16.0, 14.0, hp.y)), fill(sh + 1.8));
		col = over(col, vec4(0.62, 0.38, 0.08, 1.0), fill(sd_shield(hp - vec2(0.0, -1.0), 10.0, 24.0)) * 0.55);
	}

	float grey = dot(col.rgb, vec3(0.3, 0.59, 0.11));
	col.rgb = mix(col.rgb, vec3(grey) * 0.72, dim * 0.6);
	// با COLOR ورودی ضرب می‌شود تا modulate گره (کارت قفل، کارت گران، محو شدن) روی شیدر هم اثر کند.
	COLOR = col * COLOR;
}
