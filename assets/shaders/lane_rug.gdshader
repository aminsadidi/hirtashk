shader_type canvas_item;
// فرش میدان: نقش بافته‌ی بازیکن زیر جاهای کارت ستون، با لبه‌ی محو تا قاب ستون و کارت‌ها خوانا بمانند.

uniform sampler2D art : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 repeats = vec2(1.0, 4.0);

void fragment() {
	vec3 c = texture(art, (UV - vec2(0.5)) * repeats + vec2(0.5)).rgb;
	float fade = smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.95, UV.y);
	fade *= smoothstep(0.0, 0.07, UV.x) * smoothstep(1.0, 0.93, UV.x);
	COLOR = vec4(c * 0.8, fade * COLOR.a);
}
