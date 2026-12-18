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
uniform vec4 ground_color : source_color = vec4(0.17, 0.08, 0.25, 1.0);
uniform int scenery = 0; // ۰ کوه، ۱ ستون، ۲ جنگل
uniform bool has_art = false;
uniform sampler2D art_texture : filter_linear_mipmap, repeat_disable;
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0); // برش cover: offset.xy, scale.zw
uniform float time_offset = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0; // کارتی که فرّش نمی‌رسد: کدر و کم‌رنگ
uniform vec2 tilt = vec2(0.0); // کج شدن زیر انگشت: جابه‌جایی تصویر و برق (عمق)
// لایه‌ی جلو: پهلوان جدا از پس‌زمینه که از طاق و قاب بیرون می‌زند (کارت چندلایه).
uniform bool has_figure = false;
uniform sampler2D figure_texture : filter_linear_mipmap, repeat_disable;
uniform bool break_out = true; // پهلوان رده‌ی پایین داخل قاب می‌ماند
uniform vec4 figure_rect = vec4(-4.0, -14.0, 108.0, 136.0); // جای تصویر پهلوان به پیکسل کارت: x, y, w, h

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

vec3 scenery_color(vec2 p) {
	// p درون طاق: x از ۹ تا ۹۱، y از ۸ تا ۱۲۰.
	float v = clamp((p.y - 8.0) / 112.0, 0.0, 1.0);
	vec3 c = mix(sky_top.rgb, sky_bottom.rgb, smoothstep(0.05, 0.85, v));
	vec2 sun = vec2(68.0, 52.0);
	c = mix(c, vec3(1.0, 0.92, 0.7), fill(length(p - sun) - 11.0) * 0.85);
	c += vec3(1.0, 0.85, 0.5) * 0.25 * exp(-length(p - sun) / 18.0);
	if (scenery == 0) {
		float m1 = 112.0 - max(0.0, 60.0 - abs(p.x - 38.0) * 1.3);
		float m2 = 120.0 - max(0.0, 40.0 - abs(p.x - 78.0) * 1.1);
		float snow = step(m1, p.y) * step(p.y, m1 + 7.0) * step(p.y, 66.0);
		c = mix(c, mix(ground_color.rgb, sky_top.rgb, 0.35), step(m1, p.y));
		c = mix(c, vec3(0.97), snow);
		c = mix(c, ground_color.rgb, step(m2, p.y));
	} else if (scenery == 1) {
		float cols = 0.0;
		for (int i = 0; i < 4; i++) {
			float x = (i < 2) ? 16.0 + float(i) * 14.0 : 70.0 + float(i - 2) * 14.0;
			float top = 58.0 + mod(float(i) * 7.0, 13.0);
			cols = max(cols, fill(sd_box(p - vec2(x, top + 30.0), vec2(3.2, 30.0))));
			cols = max(cols, fill(sd_box(p - vec2(x, top), vec2(7.0, 2.6))));
		}
		cols = max(cols, step(108.0, p.y));
		c = mix(c, ground_color.rgb, cols);
	} else {
		float trees = step(110.0, p.y);
		for (int i = 0; i < 5; i++) {
			float x = 6.0 + float(i) * 22.0;
			float top = 50.0 + mod(float(i) * 17.0, 26.0);
			float w = (p.y - top) * 0.32;
			trees = max(trees, step(abs(p.x - x), w) * step(top, p.y));
		}
		c = mix(c, ground_color.rgb, trees);
	}
	return c;
}


// پهلوان پیش‌فرض (بدون تصویر): نیم‌تنه با کلاه‌خود پَردار و نیزه‌ای که از بالای قاب بیرون می‌زند.
// خروجی: فاصله‌ی علامت‌دار؛ مختصات p به پیکسل کارت.
float sd_figure(vec2 p, float breathe) {
	vec2 q = (p - vec2(54.0, 124.0)) / (1.15 + breathe * 0.01);
	float body = sd_round_box(q - vec2(0.0, -12.0), vec2(31.0, 20.0), 16.0);
	body = min(body, length((q - vec2(-21.0, -28.0)) * vec2(1.0, 1.3)) - 10.0);
	body = min(body, length((q - vec2(21.0, -28.0)) * vec2(1.0, 1.3)) - 10.0);
	body = min(body, sd_box(q - vec2(0.0, -38.0), vec2(5.5, 6.0)));
	body = min(body, length(q - vec2(0.0, -50.0)) - 10.0);
	body = min(body, max(length(q - vec2(0.0, -54.0)) - 12.0, q.y + 54.0));
	// تیغه‌ی کلاه‌خود و پر
	body = min(body, sd_box(q - vec2(0.0, -70.0), vec2(1.6, 6.0)));
	float plume = length((q - vec2(5.0 + (q.y + 78.0) * -0.6, -78.0)) * vec2(1.6, 1.0)) - 5.0;
	body = min(body, plume);
	// نیزه سمت چپ، نوکش از طاق بیرون می‌زند
	body = min(body, sd_box(q - vec2(-33.0, -46.0), vec2(1.4, 48.0)));
	body = min(body, sd_box(q - vec2(-33.0, -98.0), vec2(max(0.0, 3.6 - abs(q.y + 98.0) * 0.45), 8.0)));
	return body * 1.15;
}

// رنگ پهلوان پیش‌فرض: جوهر تیره با نور لبه از سمت خورشید و سایه‌روشن ملایم.
vec4 figure_color(vec2 p, float breathe) {
	float d = sd_figure(p, breathe);
	float a = fill(d);
	if (a <= 0.0) {
		return vec4(0.0);
	}
	// نور از سمت خورشید (بالا راست): لبه‌ی روبه‌نور روشن‌تر و پهن‌تر.
	float lit = clamp((sd_figure(p + vec2(-2.0, 2.0), breathe) - d) * 0.8, 0.0, 1.0);
	vec3 ink = mix(vec3(0.2, 0.11, 0.26), vec3(0.05, 0.03, 0.09), smoothstep(30.0, 125.0, p.y));
	vec3 rim = mix(sky_bottom.rgb, vec3(1.0, 0.95, 0.85), 0.5);
	float edge = 1.0 - smoothstep(0.0, 1.2 + lit * 2.2, -d);
	vec3 col = mix(ink, rim, edge * (0.35 + lit * 0.65));
	return vec4(col, a);
}

vec4 card_back(vec2 p) {
	vec2 c = p - card_size * 0.5;
	vec4 col = vec4(metal(dot(p / card_size, vec2(0.5, 0.35)) + 0.1), 1.0);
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
	vec2 p = UV * full - margin;
	vec2 c = p - card_size * 0.5;
	float t = TIME + time_offset;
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

	vec4 card;
	vec4 pop = vec4(0.0); // بخشی از پهلوان که از قاب بیرون زده
	if (is_back) {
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
		vec2 par = p - tilt * 5.0;
		vec2 wuv = vec2((par.x - 9.0) / 82.0, (par.y - 10.0) / 112.0);
		if (has_art) {
			scene_rgb = texture(art_texture, art_rect.xy + clamp(wuv, 0.0, 1.0) * art_rect.zw).rgb;
		} else if (has_figure) {
			// پهلوان بی‌پس‌زمینه: هاله‌ی گرم پشت سر روی آسمان دوره، نه منظره‌ی ساده (با نقاشی جور نیست)
			float halo = exp(-length((par - vec2(50.0, 42.0)) * vec2(1.0, 0.8)) / 30.0);
			scene_rgb = mix(sky_top.rgb * 0.55, sky_bottom.rgb, halo * 0.85);
			scene_rgb *= 0.75 + 0.25 * smoothstep(130.0, 20.0, par.y);
		} else {
			scene_rgb = scenery_color(par);
		}
		// تیرگی پایین طاق برای خوانایی نام
		scene_rgb = mix(scene_rgb, PANEL.rgb, smoothstep(92.0, 116.0, p.y) * 0.88);
		card = over(card, vec4(scene_rgb, 1.0), fill(win));
		card = over(card, edge_color, fill(abs(win) - 0.7));

		// لایه‌ی جلو با عمق بیشتر از پس‌زمینه؛ پایینش در طاق می‌ماند، بالایش از قاب بیرون می‌زند.
		vec2 fp = p + tilt * 4.0;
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
		} else if (!has_art) {
			fig = figure_color(fp, breathe);
		}
		// درون طاق کامل؛ بیرون طاق فقط بالای شانه‌ی طاق (سر، پر، نوک نیزه) روی قاب می‌آید.
		card = over(card, vec4(fig.rgb, 1.0), fig.a * fill(win));
		pop = vec4(fig.rgb, fig.a * float(break_out) * (1.0 - fill(win)) * (1.0 - smoothstep(24.0, 40.0, p.y)));

		// برق ورق طلا: نوار مورب که آرام از روی کارت رد می‌شود.
		if (foil > 0.0) {
			float sweep = fract(t * 0.28) * 2.2 - 0.6;
			float d = dot(p / card_size, vec2(0.7, 0.3)) - sweep;
			float band = exp(-d * d * 90.0) * 0.55 + exp(-pow(d - 0.08, 2.0) * 300.0) * 0.35;
			vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (p.y / card_size.y + vec3(0.0, 0.33, 0.67) + t * 0.1));
			card.rgb += mix(vec3(1.0, 0.93, 0.7), rainbow, 0.35) * band * foil * fill(outer);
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

	if (!is_back) {
		// ستاره‌ی هزینه (بالا راست)
		vec2 sp = p - vec2(card_size.x - 4.0, 4.0);
		float s = sd_star8(sp, 15.0);
		col = over(col, vec4(0.0, 0.0, 0.0, 0.45), fill(sd_star8(sp - vec2(0.0, 1.6), 15.0)));
		col = over(col, vec4(0.85, 1.0, 0.96, 1.0), fill(s));
		col = over(col, mix(TEAL, TEAL_DARK, smoothstep(-12.0, 12.0, sp.y)), fill(s + 1.8));
		col = over(col, vec4(0.04, 0.42, 0.39, 1.0), fill(length(sp) - 8.5) * 0.85);
		// سپر قدرت (پایین چپ)
		vec2 hp = p - vec2(4.0, card_size.y - 6.0);
		float sh = sd_shield(hp, 15.0, 34.0);
		col = over(col, vec4(0.0, 0.0, 0.0, 0.45), fill(sd_shield(hp - vec2(0.0, 1.6), 15.0, 34.0)));
		col = over(col, vec4(1.0, 0.96, 0.8, 1.0), fill(sh));
		col = over(col, mix(vec4(0.98, 0.8, 0.35, 1.0), vec4(0.72, 0.47, 0.12, 1.0), smoothstep(-16.0, 14.0, hp.y)), fill(sh + 1.8));
		col = over(col, vec4(0.62, 0.38, 0.08, 1.0), fill(sd_shield(hp - vec2(0.0, -1.0), 10.0, 24.0)) * 0.55);
	}

	float grey = dot(col.rgb, vec3(0.3, 0.59, 0.11));
	col.rgb = mix(col.rgb, vec3(grey) * 0.72, dim * 0.6);
	COLOR = col;
}
