shader_type canvas_item;
// یک لایه‌ی نقاشی در صحنه‌ی داستان: خاکستری شدن (از یاد رفتن)، سوختن و پراکنده شدن از پایین به بالا، تکان آرام پارچه و پر،
// و رنگ‌آمیزی هم‌نور با صحنه.

uniform sampler2D smoke : filter_linear, repeat_enable;
uniform float grey : hint_range(0.0, 1.0) = 0.0;
uniform float burn : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ember : source_color = vec4(1.0, 0.5, 0.12, 1.0);
uniform vec4 grade : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 lift : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float sway = 0.0;
uniform float clock = 0.0;
uniform float fade_bottom = 0.0; // پایین لایه نرم محو می‌شود (نقاشی نیم‌تنه بی‌لبه‌ی بریده)
uniform float fade_sides = 0.0; // پهنای محو شدن دو کناره، به کسر لایه
uniform float halo = 0.0; // لبه‌ها گرد و نرم محو می‌شوند (یاد و خیال، نه عکسِ قاب‌دار)

void fragment() {
	vec2 uv = UV;
	float loose = smoothstep(0.15, 0.95, abs(uv.x - 0.5) * 1.5 + uv.y * 0.25);
	uv.x += sin(uv.y * 9.0 + clock * 1.7) * sway * loose;
	uv.y += sin(uv.x * 7.0 + clock * 1.3) * sway * 0.6 * loose;
	float edge = 0.0;
	float keep = 1.0;
	if (burn > 0.0) {
		float n = texture(smoke, UV * vec2(0.8, 1.2)).g * 0.75 + texture(smoke, UV * vec2(3.0, 4.5)).b * 0.25;
		float d = (n - 0.5) * 0.55 + (1.0 - UV.y) * 0.85 + (1.0 - UV.x) * 0.3 - (burn * 1.75 - 0.35);
		uv.x -= smoothstep(0.2, 0.0, d) * 0.05;
		keep = smoothstep(0.0, 0.05, d);
		edge = smoothstep(0.1, 0.0, d) * keep;
	}
	vec4 c = texture(TEXTURE, uv);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(l) * vec3(0.8, 0.84, 0.95) * 0.8, grey);
	c.rgb = c.rgb * grade.rgb + lift.rgb;
	c.rgb = mix(c.rgb, ember.rgb * (0.9 + edge * 1.6), smoothstep(0.1, 0.9, edge));
	c.a *= keep * (1.0 - fade_bottom * smoothstep(0.72, 1.0, UV.y));
	if (fade_sides > 0.0) {
		c.a *= smoothstep(0.0, fade_sides, UV.x) * smoothstep(0.0, fade_sides, 1.0 - UV.x);
	}
	c.a *= 1.0 - halo * smoothstep(0.5, 0.98, length((UV - 0.5) * 2.0));
	COLOR = c * vec4(1.0, 1.0, 1.0, COLOR.a);
}
