shader_type canvas_item;
// نقاشی آغاز: دوربین آرام جلو می‌رود، پرتوهای خورشید نفس می‌کشند و در پایان، نقاشی مورب کنار می‌رود (open از ۰ تا ۱).

uniform float time = 0.0;
uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform vec2 screen_px = vec2(720.0, 1600.0);
uniform vec4 rim : source_color = vec4(1.0, 0.8, 0.3, 1.0);
varying vec2 at; // جای نقطه در صفحه، از ۰ تا ۱

void vertex() {
	at = VERTEX / screen_px;
	VERTEX = (at - vec2(0.5, 0.6)) * (1.0 + 0.012 * min(time, 6.0) + open * 0.12) * screen_px + vec2(0.5, 0.6) * screen_px;
	at = VERTEX / screen_px;
}

void fragment() {
	vec4 c = COLOR;
	vec2 sun = (at - vec2(0.5, 0.52)) * screen_px;
	float ang = atan(sun.y, sun.x);
	float ray = 0.5 + 0.5 * sin(ang * 14.0 + time * 0.5) * sin(ang * 9.0 - time * 0.35);
	float up = smoothstep(0.55, 0.15, at.y) * smoothstep(1100.0, 250.0, length(sun));
	c.rgb += vec3(1.0, 0.86, 0.5) * ray * up * 0.22 * min(time, 1.0);
	vec2 dir = normalize(vec2(0.62, -1.0));
	float reach = (abs(dir.x) * screen_px.x + abs(dir.y) * screen_px.y) * 0.5;
	float s = dot((at - 0.5) * screen_px, dir) / (reach * 2.0) + 0.5;
	float edge = open * 1.08 - 0.04;
	float px = 1.5 / (reach * 2.0);
	c.rgb = mix(c.rgb, rim.rgb, 1.0 - smoothstep(edge + 0.012, edge + 0.012 + px, s));
	c.a = smoothstep(edge - px, edge + px, s);
	COLOR = c;
}
