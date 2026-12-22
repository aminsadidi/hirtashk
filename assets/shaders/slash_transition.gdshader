shader_type canvas_item;
// دو تیغه‌ی مورب که صفحه را می‌بندند (gap = ۰) و در راستای شکاف از هم باز می‌شوند (gap = ۱).
// لبه‌ی هر تیغه یک نوار روشن دارد و هنگام برخورد، شکاف برق می‌زند (flash).

uniform float gap : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 screen_px = vec2(720.0, 1600.0);
uniform vec4 upper : source_color = vec4(0.13, 0.27, 0.86, 1.0);
uniform vec4 lower : source_color = vec4(0.29, 0.13, 0.66, 1.0);
uniform vec4 edge : source_color = vec4(1.0, 0.8, 0.27, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * screen_px;
	vec2 along = normalize(vec2(1.0, -0.42));
	vec2 across = vec2(-along.y, along.x); // رو به پایین
	float reach = abs(across.x) * screen_px.x * 0.5 + abs(across.y) * screen_px.y * 0.5 + 60.0;
	float side = dot(p, across);
	float half_gap = gap * reach;
	float d = abs(side) - half_gap; // مثبت: داخل تیغه
	float px = fwidth(side);
	float blade = smoothstep(-px, px, d);
	bool is_upper = side < 0.0;
	vec3 base = is_upper ? upper.rgb : lower.rgb;
	// نوارهای پهنِ هم‌راستا با لبه، تیره‌تر رو به بیرون: حس سرعت بدون بافت
	float band = step(0.5, fract((abs(side) - half_gap) / 230.0)) * 0.07;
	float far = clamp(d / (reach * 0.95), 0.0, 1.0);
	vec3 col = base * (1.12 - 0.75 * far - band);
	float streak = fract(dot(p, along) / 900.0 + (is_upper ? 0.3 : 0.75) - gap * 0.5);
	col += base * 0.35 * smoothstep(0.94, 1.0, streak) * (1.0 - far);
	float rim = smoothstep(-px, px, d) * (1.0 - smoothstep(9.0 - px, 9.0 + px, d));
	col = mix(col, edge.rgb, rim);
	float dark = smoothstep(9.0, 9.0 + px, d) * (1.0 - smoothstep(16.0 - px, 16.0 + px, d));
	col = mix(col, vec3(0.06, 0.03, 0.2), dark * 0.7);
	float glow = exp(-abs(side) / 90.0) * flash;
	col = mix(col, vec3(1.0, 0.97, 0.85), clamp(glow * 1.5, 0.0, 1.0));
	float fall = exp(d / 26.0) * 0.45 * step(d, 0.0); // سایه‌ی تیغه روی صفحه
	COLOR = vec4(mix(vec3(0.02, 0.01, 0.08), col, blade), max(blade, fall));
}
