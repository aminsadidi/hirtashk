shader_type canvas_item;
// همه‌جا جز دایره‌ای گرد کارتِ برد تاریک می‌شود.
uniform vec2 centre = vec2(0.5);
uniform vec2 area = vec2(720.0, 1600.0);
uniform float radius = 220.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float d = length((UV - centre) * area);
	COLOR = vec4(0.015, 0.01, 0.06, smoothstep(radius * 0.7, radius * 1.9, d) * strength);
}
