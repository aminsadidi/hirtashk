shader_type canvas_item;
render_mode blend_premul_alpha;
// هوای صحنه روی همه‌ی لایه‌ها: پرتوهای نور، مه روان، تیرگی گوشه‌ها، تیرگی پایین برای متن و درخشش لحظه‌ای. همه در یک گذر.

uniform sampler2D smoke : filter_linear, repeat_enable;
uniform float clock = 0.0;
uniform vec2 source = vec2(0.5, 0.3);
uniform vec4 ray_color : source_color = vec4(1.0, 0.8, 0.45, 1.0);
uniform float rays = 0.0;
uniform vec4 fog_color : source_color = vec4(0.5, 0.55, 0.8, 1.0);
uniform float fog = 0.0;
uniform float vignette = 0.6;
uniform vec4 flash : source_color = vec4(0.0);
uniform float ground = 0.86; // تیرگی پایین برای خوانایی متن
uniform float aspect = 2.0;

void fragment() {
	vec2 d = (UV - source) * vec2(1.0, aspect);
	float r = length(d);
	float a = atan(d.y, d.x);
	float beam = texture(smoke, vec2(a * 0.6366 + clock * 0.012, 0.13 + clock * 0.01)).b * 0.6 + texture(smoke, vec2(a * 1.2732 - clock * 0.02, 0.61)).b * 0.4;
	beam = smoothstep(0.42, 0.85, beam) * exp(-r * 1.35);
	float core = exp(-r * r * 9.0);
	vec3 light = ray_color.rgb * (beam * 1.1 + core * 0.75) * rays;
	float f = texture(smoke, UV * vec2(0.7, 0.7 * aspect * 0.8) + vec2(clock * 0.018, clock * 0.004)).r * 0.6 + texture(smoke, UV * vec2(1.3, 1.6) - vec2(clock * 0.03, 0.0)).g * 0.4;
	f = smoothstep(0.42, 0.95, f) * (0.35 + 0.65 * smoothstep(0.25, 1.0, UV.y)) * fog;
	light += fog_color.rgb * f;
	float dark = smoothstep(0.35, 1.05, length((UV - vec2(0.5, 0.46)) * vec2(1.05, 1.25))) * vignette;
	dark = max(dark, smoothstep(0.68, 0.93, UV.y) * ground);
	vec3 col = light * (1.0 - dark) + vec3(0.012, 0.014, 0.05) * dark;
	float al = max(dark, f * 0.5);
	COLOR = vec4(mix(col, flash.rgb, flash.a), mix(al, 1.0, flash.a));
}
