shader_type canvas_item;
// گذار صفحه با گره‌چینی: کاشی‌های ستاره‌ی هشت‌پر لاجوردی از مرکز صفحه به بیرون باز می‌شوند تا صفحه را
// بپوشانند (progress ۰ تا ۱)، و هنگام برگشت به همان ترتیب جمع می‌شوند. لبه‌ی هر ستاره طلایی است.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 screen_px = vec2(720.0, 1280.0);
uniform float cell = 96.0;
uniform vec4 deep : source_color = vec4(0.04, 0.05, 0.2, 1.0);
uniform vec4 lapis : source_color = vec4(0.1, 0.16, 0.45, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.36, 1.0);

float sd_star8(vec2 p, float r) {
	vec2 a = abs(p);
	float s = max(a.x, a.y) - r;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70710678;
	float d = max(abs(q.x), abs(q.y)) - r;
	return min(s, d);
}

void fragment() {
	vec2 px = UV * screen_px;
	vec2 id = floor(px / cell);
	vec2 local = fract(px / cell) - 0.5;
	vec2 center = (id + 0.5) * cell;
	float far = length(screen_px * 0.5);
	float delay = length(center - screen_px * 0.5) / far * 0.45;
	float t = clamp((progress - delay) / 0.55, 0.0, 1.0);
	t = t * t * (3.0 - 2.0 * t);
	float d = sd_star8(local, t * 0.62);
	float w = fwidth(d) + 0.002;
	float inside = 1.0 - smoothstep(-w, w, d);
	inside = max(inside, step(0.999, t));
	// رنگ: لاجورد روشن در مرکز کاشی، تیره در لبه، با نقش ثابت ستاره و خطوط گره
	vec3 col = mix(lapis.rgb, deep.rgb, smoothstep(0.0, 0.7, length(local)));
	float motif = abs(sd_star8(local, 0.24)) - 0.012;
	float lines = min(abs(local.x + local.y), abs(local.x - local.y)) - 0.008;
	float deco = 1.0 - smoothstep(0.0, w * 1.5, min(motif, max(lines, -sd_star8(local, 0.24))));
	col = mix(col, gold.rgb * 0.8, deco * 0.55);
	// لبه‌ی طلایی ستاره‌ی در حال باز شدن
	float rim = (1.0 - smoothstep(0.0, 0.03, abs(d))) * (1.0 - step(0.999, t)) * step(0.001, t);
	col = mix(col, gold.rgb * 1.2, rim);
	COLOR = vec4(col, max(inside, rim));
}
