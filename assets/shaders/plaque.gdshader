shader_type canvas_item;
// لوح کتیبه‌ای: خانواده‌ی مشترک دکمه‌ها و قاب‌های بازی. گوشه‌های گودِ تذهیب، جدول طلایی دولایه، نقش گره و ضخامت.
// همه‌ی اندازه‌ها به واحد طراحی‌اند (box = اندازه‌ی گره، pad = جای سایه و درخشش دور لوح).

uniform vec2 box = vec2(300.0, 90.0);
uniform float pad = 14.0;
uniform float scoop = 14.0;   // شعاع گودی گوشه‌ها
uniform float tip = 0.0;      // نوک لوزی دو سر (کتیبه)
uniform float depth = 7.0;    // ضخامت لوح
uniform float rim = 4.0;      // پهنای لبه‌ی فلزی
uniform float inner_line = 1.0; // خط نازک دوم
uniform float motif = 0.1;    // پررنگی گره
uniform float motif_size = 38.0;
uniform float gloss = 1.0;
uniform float sunken = 0.0;   // ۱ = فرورفته (سینی)
uniform float niche = 0.0;    // ۱ = محراب داخل قاب (جای صندوق)
uniform float shine = 0.0;    // ۱ = نور گذرا
uniform float glow = 0.0;     // درخشش بیرون لوح
uniform vec4 face_top : source_color = vec4(0.2, 0.3, 0.78, 1.0);
uniform vec4 face_bottom : source_color = vec4(0.07, 0.1, 0.36, 1.0);
uniform vec4 side : source_color = vec4(0.03, 0.04, 0.16, 1.0);
uniform vec4 rim_light : source_color = vec4(1.0, 0.89, 0.58, 1.0);
uniform vec4 rim_dark : source_color = vec4(0.56, 0.34, 0.1, 1.0);
uniform vec4 motif_color : source_color = vec4(0.7, 0.8, 1.0, 1.0);

float plate(vec2 p, vec2 b) {
	vec2 a = abs(p);
	vec2 q = a - b;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	d = max(d, scoop - length(a - b));
	if (tip > 0.0) {
		d = min(d, (abs(a.x - b.x) + a.y - tip) * 0.7071);
	}
	return d;
}

float star8(vec2 p, float r) {
	vec2 a = abs(p);
	vec2 q = abs(vec2(p.x + p.y, p.x - p.y)) * 0.7071;
	return min(max(a.x, a.y), max(q.x, q.y)) - r;
}

float arch(vec2 p, vec2 half_size, float spring) {
	float x = abs(p.x);
	float c = half_size.x * 0.55;
	float d = p.y > spring ? x - half_size.x : length(vec2(x + c, p.y - spring)) - (half_size.x + c);
	return max(d, p.y - half_size.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * box;
	vec2 b = box * 0.5 - vec2(pad + tip * step(0.01, tip), pad);
	b.y -= depth * 0.5;
	vec2 f = p + vec2(0.0, depth * 0.5);
	float d = plate(f, b);
	float body = min(d, min(plate(f - vec2(0.0, depth * 0.5), b), plate(f - vec2(0.0, depth), b)));

	// سایه و درخشش؛ زیر خود لوح دیده نمی‌شود، پس آنجا حساب هم نمی‌شود (کارایی گوشی)
	vec4 col = vec4(0.0);
	if (body > -0.8) {
		float below = plate(f - vec2(0.0, depth + 4.0), b);
		float shadow = (1.0 - smoothstep(-4.0, pad - 3.0, below)) * 0.55 * (1.0 - sunken);
		col = vec4(0.01, 0.01, 0.05, shadow);
		float halo = exp(-max(body, 0.0) * 0.22) * glow * (1.0 - smoothstep(pad - 5.0, pad - 1.0, body));
		col = vec4(mix(col.rgb, vec3(1.0, 0.76, 0.3), clamp(halo * 1.4, 0.0, 1.0)), max(col.a, halo * 0.8));
	}
	if (d >= 0.8) {
		// بیرون از رو: فقط سایه و ضخامت
		COLOR = mix(col, vec4(side.rgb, 1.0), 1.0 - smoothstep(-0.8, 0.8, body)) * COLOR;
	} else {

	// ضخامت
	float in_body = 1.0 - smoothstep(-0.8, 0.8, body);
	col = mix(col, vec4(side.rgb, 1.0), in_body);

	// رو
	float v = clamp((f.y + b.y) / (2.0 * b.y), 0.0, 1.0);
	vec3 face = mix(face_top.rgb, face_bottom.rgb, smoothstep(0.0, 1.0, v));
	float edge = clamp(-d / max(min(b.x, b.y), 1.0), 0.0, 1.0);
	vec2 cell = f / motif_size;
	vec2 l = fract(cell + 0.5) - 0.5;
	float s = abs(star8(l, 0.29));
	float aa = 1.2 / motif_size;
	float lines = 1.0 - smoothstep(0.012, 0.012 + aa, s);
	vec2 l2 = fract(cell) - 0.5;
	lines = max(lines, (1.0 - smoothstep(0.012, 0.012 + aa, abs(star8(l2, 0.09)))) * 0.8);
	// نقش در میانه محو می‌شود تا نوشته خوانا بماند
	float center = smoothstep(0.1, 0.95, length(f / b));
	face = mix(face, motif_color.rgb, lines * motif * mix(0.35, 1.0, center));
	face += vec3(1.0, 0.95, 0.85) * gloss * 0.2 * exp(-pow((v - 0.16) * 5.5, 2.0)) * (1.0 - sunken);
	face *= mix(1.0, 0.45 + 0.55 * smoothstep(0.0, 16.0, -d - rim), sunken * (1.0 - v * 0.6));
	face *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.5, edge)) * (1.0 - sunken);

	if (niche > 0.0) {
		vec2 n = vec2(b.x - 13.0, b.y - 12.0);
		float a = arch(f, n, -n.y + n.x * 0.98);
		float inside = 1.0 - smoothstep(-0.8, 0.8, a);
		face = mix(face, face * (0.42 + 0.3 * smoothstep(0.0, 26.0, -a)), inside * niche);
		face = mix(face, mix(rim_light.rgb, rim_dark.rgb, v), (1.0 - smoothstep(0.5, 1.5, abs(a))) * 0.6 * niche);
	}
	if (shine > 0.0) {
		float band = fract(TIME * 0.22) * 3.4 - 1.2;
		float sweep = exp(-pow((UV.x - (UV.y - 0.5) * 0.18 - band) * 9.0, 2.0));
		face += vec3(1.0, 0.97, 0.85) * sweep * 0.42 * shine;
	}

	// جدول: لبه‌ی فلزی با نور از بالا، شیار تیره، خط نازک
	float groove = 1.0 - smoothstep(rim + 1.6, rim + 3.4, -d);
	face = mix(face, face * 0.4, groove * 0.75);
	if (-d < rim + 0.7) {
		vec2 e = vec2(1.0, 0.0);
		float ny = plate(f + e.yx, b) - plate(f - e.yx, b);
		float nx = plate(f + e.xy, b) - plate(f - e.xy, b);
		float light = clamp(0.5 - ny * 0.24 - nx * 0.08, 0.0, 1.0);
		vec3 metal = mix(rim_dark.rgb, rim_light.rgb, light);
		metal *= 0.86 + 0.14 * sin(f.x * 0.05 + f.y * 0.09);
		face = mix(face, metal, 1.0 - smoothstep(rim - 0.7, rim + 0.7, -d));
	}
	float second = 1.0 - smoothstep(0.5, 1.4, abs(-d - rim - 6.0));
	face = mix(face, mix(rim_dark.rgb, rim_light.rgb, 0.65), second * 0.6 * inner_line);

	float in_face = 1.0 - smoothstep(-0.8, 0.8, d);
	col = mix(col, vec4(face, 1.0), in_face);
	COLOR = col * COLOR;
	}
}
