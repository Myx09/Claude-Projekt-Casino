shader_type canvas_item;
// Casino-Teppich: Rautenmuster mit goldenen Ornamenten - komplett auf der GPU, kein Texturspeicher.
uniform vec4 base_color : source_color = vec4(0.30, 0.05, 0.09, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.45, 0.09, 0.14, 1.0);
uniform vec4 gold : source_color = vec4(0.80, 0.60, 0.25, 1.0);
uniform float scale = 110.0;

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
}

void fragment() {
	vec2 p = wpos / scale;
	vec2 cell = fract(p) - 0.5;
	float d = abs(cell.x) + abs(cell.y);
	float aa = fwidth(d) * 1.5;
	float inner = 1.0 - smoothstep(0.34 - aa, 0.34 + aa, d);
	float ring = 1.0 - smoothstep(0.0, aa * 2.0, abs(d - 0.38));
	float dotc = 1.0 - smoothstep(0.05, 0.05 + aa * 2.0, length(cell));
	vec2 c2 = fract(p + 0.5) - 0.5;
	float star = 1.0 - smoothstep(0.0, aa * 2.0, abs(abs(c2.x) + abs(c2.y) - 0.1));
	vec3 col = mix(base_color.rgb, pattern_color.rgb, inner * 0.8);
	col = mix(col, gold.rgb, max(ring * 0.7, max(dotc * 0.9, star * 0.5)));
	COLOR = vec4(col, 1.0);
}
