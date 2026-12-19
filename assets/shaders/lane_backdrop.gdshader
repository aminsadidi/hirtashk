shader_type canvas_item;
// نقاشی سنگر پشت ستون: برش cover، لبه‌ها محو تا قاب ستون و کارت‌ها خوانا بمانند.

uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0); // offset.xy, scale.zw

void fragment() {
	vec3 c = texture(art, art_rect.xy + UV * art_rect.zw).rgb;
	float fade = smoothstep(0.0, 0.14, UV.y) * smoothstep(1.0, 0.8, UV.y);
	fade *= smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	COLOR = vec4(c, fade);
}
