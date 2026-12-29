shader_type canvas_item;
// سفره‌ی نوروز: نقاشی خاموش و سرد است و هر چیزی که روی سفره گذاشته شد، رنگ و گرمای خودش را پس می‌گیرد.
uniform vec4 spot[7]; // مرکز و شعاع، به کسر نقاشی
uniform float lit[7];
uniform float awake : hint_range(0.0, 1.0) = 0.0; // همه‌ی سفره روشن
uniform float glow[7]; // درخشش چیزی که همین حالا گذاشته شد
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float warm = awake;
	float shine = 0.0;
	for (int i = 0; i < 7; i++) {
		float d = length((UV - spot[i].xy) / spot[i].zw);
		warm = max(warm, lit[i] * (1.0 - smoothstep(0.82, 1.12, d)));
		shine += glow[i] * (1.0 - smoothstep(0.3, 1.7, d));
	}
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 asleep = mix(vec3(g), c.rgb, 0.08) * vec3(0.34, 0.38, 0.62);
	COLOR = vec4(mix(asleep, c.rgb, warm) + vec3(1.0, 0.8, 0.4) * shine * 0.55, c.a);
}
