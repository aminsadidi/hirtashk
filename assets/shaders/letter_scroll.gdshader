shader_type canvas_item;
// طومار نامه: کاغذ میان دو غلتک که از بالا باز می‌شود. قاب نازک لاجورد و زر، سایه‌ی غلتک‌ها و لبه‌ی کهنه.
uniform vec2 room = vec2(640.0, 500.0); // اندازه به پیکسل
uniform float open : hint_range(0.0, 1.0) = 1.0;
const float ROLL = 40.0; // کلفتی غلتک
const float KNOB = 26.0; // سر زرین غلتک
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec4 roller(vec2 p, float cy, vec4 under) {
	float side = min(p.x, room.x - p.x);
	float d = abs(p.y - cy);
	float half_size = side < KNOB ? ROLL * 0.5 * (0.72 + 0.34 * sin(side / KNOB * 3.1416)) : ROLL * 0.5;
	float a = 1.0 - smoothstep(half_size - 1.2, half_size + 0.6, d);
	float t = (p.y - cy) / half_size;
	float light = 0.42 + 0.62 * sqrt(max(0.0, 1.0 - (t + 0.28) * (t + 0.28)));
	vec3 paper = vec3(0.93, 0.8, 0.56) * (0.94 + 0.1 * noise(p * vec2(0.03, 0.6)));
	vec3 gold = vec3(1.0, 0.76, 0.3) + 0.35 * pow(max(0.0, 1.0 - abs(t + 0.35) * 2.2), 2.0);
	vec3 c = (side < KNOB ? gold : paper) * light;
	c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 3.0, abs(side - KNOB)));
	return vec4(mix(under.rgb, c, a), max(under.a, a));
}
void fragment() {
	vec2 p = UV * room;
	float top = ROLL * 0.5;
	float low = mix(top + ROLL * 0.9, room.y - ROLL * 0.5, open);
	float wave = noise(vec2(p.y * 0.035, p.x < room.x * 0.5 ? 1.0 : 7.0)) * 7.0;
	float side = min(p.x, room.x - p.x) - KNOB - 4.0 - wave;
	float inside = smoothstep(-0.8, 0.8, side) * step(top, p.y) * step(p.y, low);
	vec3 c = vec3(0.985, 0.92, 0.77);
	c *= 0.955 + 0.06 * noise(p * vec2(0.012, 0.02)) + 0.035 * noise(p * vec2(0.5, 0.05));
	c = mix(vec3(0.72, 0.5, 0.26), c, smoothstep(0.0, 46.0, side) * 0.55 + 0.45);
	float from_roll = min(p.y - top - ROLL * 0.5, low - ROLL * 0.5 - p.y);
	c *= 0.62 + 0.38 * smoothstep(-6.0, 34.0, from_roll);
	float ring = min(side + wave - 20.0, from_roll - 16.0);
	c = mix(c, vec3(0.72, 0.5, 0.16), (1.0 - smoothstep(1.0, 2.2, abs(ring))) * 0.9);
	c = mix(c, vec3(0.1, 0.24, 0.5), (1.0 - smoothstep(0.4, 1.4, abs(ring - 7.0))) * 0.75);
	vec4 o = vec4(c, inside);
	o = roller(p, low, o);
	o = roller(p, top, o);
	COLOR = o;
}
