shader_type canvas_item;
// پرتوهای چرخان پشت عنوان نتیجه: پیروزی طلایی و پرتوافشان، شکست سرخ و کم‌سو، مساوی لاجوردی.

uniform vec4 burst_color : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float rays = 1.0; // ۰ = بدون پرتو
uniform float intensity = 1.0;
uniform float ray_count = 14.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.4, 1.0) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float beam = pow(0.5 + 0.5 * sin(a * ray_count + TIME * 0.35), 5.0);
	float beam2 = pow(0.5 + 0.5 * sin(a * ray_count * 0.5 - TIME * 0.22 + 1.3), 9.0);
	float fade = smoothstep(1.0, 0.1, r);
	float glow = exp(-r * 2.4);
	float alpha = ((beam * 0.4 + beam2 * 0.3) * rays * fade + glow * 0.75) * intensity;
	vec2 edge = min(UV, 1.0 - UV);
	alpha *= smoothstep(0.0, 0.2, edge.y) * smoothstep(0.0, 0.08, edge.x);
	COLOR = vec4(burst_color.rgb + glow * 0.35, clamp(alpha, 0.0, 1.0));
}
