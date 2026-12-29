shader_type canvas_item;
// مدال فرمانده کنار دکمه‌ی فرمان: حلقه‌ی طلای تذهیب، درون لاجوردی، نیم‌تنه‌ی تاج‌دار.
// ready = فرمان آماده (درخشش چرخان)، used = مصرف‌شده (خاکستری)، portrait = تصویر فرمانده اگر باشد.

uniform float ready : hint_range(0.0, 1.0) = 1.0;
uniform float used : hint_range(0.0, 1.0) = 0.0;
uniform bool has_portrait = false;
uniform sampler2D portrait : filter_linear, repeat_disable;
uniform vec4 portrait_rect = vec4(0.0, 0.0, 1.0, 1.0); // برش تصویر (x، y، پهنا، بلندی)

float aa_fill(float d) {
	float w = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-w, w, d);
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// نیم‌تنه با تاج کنگره‌دار (سیلوئت)
float sd_bust(vec2 p) {
	float head = length(p - vec2(0.0, -0.08)) - 0.2;
	float neck = sd_box(p - vec2(0.0, 0.14), vec2(0.08, 0.08));
	float shoulders = length((p - vec2(0.0, 0.5)) * vec2(0.8, 1.3)) - 0.42;
	float crown = sd_box(p - vec2(0.0, -0.3), vec2(0.19, 0.07));
	float teeth = sd_box(vec2(mod(p.x + 0.19, 0.095) - 0.0475, p.y + 0.4), vec2(0.022, 0.05));
	teeth = max(teeth, abs(p.x) - 0.19);
	return min(min(min(head, neck), shoulders), min(crown, teeth));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec4 col = vec4(0.0);

	// هاله‌ی آماده بودن
	float rays = pow(0.5 + 0.5 * cos(a * 8.0 - TIME * 1.2), 5.0);
	float halo = exp(-max(r - 0.8, 0.0) * 9.0) * (1.0 - aa_fill(r - 0.8));
	col = vec4(0.55, 0.8, 1.0, clamp((halo * 0.6 + rays * halo * 0.8) * ready * (0.75 + 0.25 * sin(TIME * 3.0)), 0.0, 1.0));

	// درون لاجوردی با ستاره‌ی هشت‌پر محو
	vec2 q = p;
	float star = min(sd_box(q, vec2(0.38)), sd_box(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * q, vec2(0.38)));
	vec3 inner = mix(vec3(0.14, 0.22, 0.55), vec3(0.04, 0.06, 0.2), smoothstep(0.0, 0.8, r));
	inner += vec3(0.25, 0.4, 0.8) * 0.18 * aa_fill(abs(star) - 0.01);
	vec4 face = vec4(inner, 1.0);
	if (has_portrait) {
		vec4 t = texture(portrait, portrait_rect.xy + (UV * 1.25 - 0.125) * portrait_rect.zw);
		face.rgb = mix(face.rgb, t.rgb, t.a);
	} else {
		float b = sd_bust(p * 0.92 - vec2(0.0, 0.02));
		vec3 bust = mix(vec3(0.96, 0.78, 0.36), vec3(0.42, 0.24, 0.06), smoothstep(-0.4, 0.5, p.y));
		face.rgb = mix(face.rgb, bust, aa_fill(b) * 0.92);
		face.rgb += vec3(1.0, 0.85, 0.5) * 0.4 * aa_fill(abs(b) - 0.012) * step(p.x, 0.0);
	}
	col = mix(col, face, aa_fill(r - 0.68));

	// حلقه‌ی طلا با برق چرخان
	float ring = abs(r - 0.72) - 0.07;
	vec3 gold = mix(vec3(1.0, 0.92, 0.6), vec3(0.62, 0.36, 0.06), 0.5 + 0.5 * sin(a * 2.0 + 1.0));
	float glint = pow(0.5 + 0.5 * cos(a - TIME * 1.8), 24.0) * ready;
	gold += vec3(1.0) * glint * 0.8;
	gold *= 1.0 - 0.35 * aa_fill(abs(r - 0.72) - 0.012);
	col = mix(col, vec4(gold, 1.0), aa_fill(ring));

	// مصرف‌شده: خاکستری و کدر
	float grey = dot(col.rgb, vec3(0.3, 0.59, 0.11));
	col.rgb = mix(col.rgb, vec3(grey) * 0.6, used);
	COLOR = col * COLOR; // modulate گره (محو شدن، کم‌رنگ شدن) روی شیدر هم اثر کند
}
