shader_type canvas_item;
// صندوق گنج ایرانی، بدون تصویر: بدنه‌ی گرد، درِ قوسی، نوارهای فلزی با ستاره‌ی هشت‌پر،
// قفل نورانی. wood/silver/gold با رنگ‌ها؛ ready = پرتو و هاله‌ی طلایی و درخشش قفل؛
// opening = لرزش و باز شدن در (۰ تا ۱)؛ empty = فقط سایه‌نمای کم‌رنگ.
// مختصات p: x از -۱ تا ۱، y از -۱ (بالا) تا ۱.

uniform vec4 body_light : source_color = vec4(0.62, 0.36, 0.18, 1.0);
uniform vec4 body_dark : source_color = vec4(0.32, 0.16, 0.07, 1.0);
uniform vec4 band_color : source_color = vec4(0.96, 0.78, 0.4, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float ready = 0.0;
uniform float unlocking = 0.0;
uniform float empty = 0.0;
uniform float opening = 0.0;
uniform float charge = 0.0; // پیش از باز شدن: لرزش فزاینده و نور از درزها (۰ تا ۱)
uniform float aspect = 1.2; // عرض به ارتفاع

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_star8(vec2 p, float r) {
	vec2 a = abs(p);
	float s = max(a.x, a.y) - r * 0.72;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float d = max(abs(q.x), abs(q.y)) - r * 0.72;
	return min(s, d);
}

float fill(float d) {
	float w = max(fwidth(d), 0.0005);
	return 1.0 - smoothstep(-w, w, d);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.x *= aspect;
	float t = TIME;
	// لرزش هنگام آماده بودن یا باز شدن
	float jiggle = (ready * 0.012 * step(0.82, fract(t * 0.45)) + opening * 0.03 + charge * charge * 0.05) * sin(t * (60.0 + charge * 25.0));
	p.x += jiggle;
	vec4 col = vec4(0.0);

	// پرتوهای چرخان پشت صندوق آماده
	float r = length(p - vec2(0.0, 0.05));
	float ang = atan(p.y - 0.05, p.x);
	float rays = pow(0.5 + 0.5 * sin(ang * 10.0 + t * 0.8), 8.0) * smoothstep(1.25, 0.2, r);
	float halo = exp(-r * 2.2);
	float shine = max(max(ready, opening), charge);
	vec2 edge = min(UV, 1.0 - UV);
	float frame_fade = smoothstep(0.0, 0.18, min(edge.x, edge.y));
	col = vec4(glow_color.rgb, (rays * 0.55 + halo * 0.5) * shine * frame_fade);
	// هاله‌ی آرام هنگام باز شدن زمان‌دار
	col.a = max(col.a, exp(-r * 3.0) * 0.35 * unlocking * (0.6 + 0.4 * sin(t * 2.0)) * frame_fade);

	// سایه
	float shadow = sd_round_box((p - vec2(0.0, 0.72)) * vec2(1.0, 4.0), vec2(0.72, 0.2), 0.2);
	col = mix(col, vec4(0.0, 0.0, 0.0, 0.45), fill(shadow) * 0.6 * (1.0 - empty));

	// بدنه
	vec2 bp = p - vec2(0.0, 0.3);
	float body = sd_round_box(bp, vec2(0.78, 0.36), 0.08);
	vec3 bcol = mix(body_light.rgb, body_dark.rgb, smoothstep(-0.36, 0.36, bp.y));
	// تخته‌های چوب
	bcol *= 0.9 + 0.1 * step(0.5, fract(bp.y * 5.0 + 0.5));
	// در (قوس) که با opening بالا می‌رود و کج می‌شود
	vec2 lp = p - vec2(0.0, -0.08 - opening * 0.5);
	float lc = cos(opening * 0.6);
	float ls = sin(opening * 0.6);
	lp = vec2(lc * lp.x - ls * lp.y, ls * lp.x + lc * lp.y);
	float lid = max(sd_round_box(lp - vec2(0.0, 0.06), vec2(0.82, 0.26), 0.06), length((lp - vec2(0.0, 0.38)) * vec2(0.55, 1.0)) - 0.62);
	vec3 lcol = mix(body_light.rgb * 1.12, body_dark.rgb, smoothstep(-0.25, 0.3, lp.y));

	// نور درون صندوق باز
	float inside = sd_round_box(bp - vec2(0.0, -0.3), vec2(0.7, 0.08), 0.04);
	vec4 bodyc = vec4(bcol, 1.0);
	// نوارهای فلزی عمودی و ستاره‌ها
	float bands = min(abs(bp.x - 0.48), abs(bp.x + 0.48)) - 0.07;
	bodyc.rgb = mix(bodyc.rgb, band_color.rgb * (0.8 + 0.3 * (0.5 - bp.y)), fill(bands));
	float lbands = min(abs(lp.x - 0.48), abs(lp.x + 0.48)) - 0.07;
	lcol = mix(lcol, band_color.rgb * (0.9 + 0.3 * (-lp.y)), fill(lbands));
	// لبه‌ی فلزی در
	float rim = abs(lid) - 0.025;
	lcol = mix(lcol, band_color.rgb, fill(rim));

	// قفل: ستاره‌ی هشت‌پر نورانی
	vec2 kp = bp - vec2(0.0, -0.18);
	float lock_d = sd_star8(kp, 0.17);
	float pulse = 0.6 + 0.4 * sin(t * 3.0);
	vec3 lock_col = mix(band_color.rgb, glow_color.rgb * 1.4, (ready + unlocking * 0.5) * pulse);
	bodyc.rgb = mix(bodyc.rgb, lock_col, fill(lock_d));
	bodyc.rgb = mix(bodyc.rgb, body_dark.rgb * 0.6, fill(length(kp) - 0.045));

	vec4 chest = vec4(0.0);
	chest = mix(chest, bodyc, fill(body));
	chest = mix(chest, vec4(glow_color.rgb * 1.3, 1.0), fill(inside) * opening);
	chest = mix(chest, vec4(lcol, 1.0), fill(lid));
	// خط دور
	float outline = min(abs(body), abs(lid)) - 0.012;
	chest.rgb = mix(chest.rgb, body_dark.rgb * 0.5, fill(outline) * chest.a);

	// صندوق خالی: سایه‌نمای کم‌رنگ
	if (empty > 0.5) {
		float sil = min(body, lid);
		chest = vec4(0.7, 0.8, 1.0, fill(abs(sil) - 0.015) * 0.35 + fill(sil) * 0.06);
	}
	col.rgb = mix(col.rgb, chest.rgb, chest.a);
	col.a = max(col.a, chest.a);

	// نور از درزها: خط داغ زیر در، ترک‌های روی نوارها و پرتوهای باریک رو به بالا
	float seam_k = charge * (1.0 - opening);
	if (seam_k > 0.001) {
		float seam_y = bp.y + 0.06;
		float along = smoothstep(0.82, 0.6, abs(bp.x));
		float seam = (exp(-abs(seam_y) * 26.0) + 0.35 * exp(-abs(seam_y) * 7.0)) * along;
		float cracks = exp(-abs(abs(bp.x) - 0.48) * 60.0) * smoothstep(0.3, -0.06, bp.y) * step(-0.08, bp.y) * smoothstep(0.35, 0.8, charge);
		float flick = 0.8 + 0.2 * sin(t * 37.0 + bp.x * 9.0);
		float beams = pow(0.5 + 0.5 * sin(p.x * 22.0 + t * 3.0), 12.0) * smoothstep(0.0, -0.9, seam_y) * step(seam_y, 0.0) * along * smoothstep(0.5, 1.0, charge);
		float light = (seam * 2.0 + cracks * 1.3 + beams * 0.8) * seam_k * flick;
		col.rgb = mix(col.rgb, glow_color.rgb * 1.5 + vec3(0.25), clamp(light, 0.0, 1.0));
		col.a = max(col.a, clamp(light, 0.0, 1.0) * frame_fade);
	}
	COLOR = col * COLOR; // modulate گره (محو شدن، کم‌رنگ شدن) روی شیدر هم اثر کند
}
