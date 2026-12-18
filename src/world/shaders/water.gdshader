shader_type canvas_item;
// Brunnenwasser mit bewegten Wellen und Glanzlichtern.
uniform vec4 deep : source_color = vec4(0.05, 0.35, 0.45, 1.0);
uniform vec4 shallow : source_color = vec4(0.25, 0.65, 0.75, 1.0);

varying vec2 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float r = length(lpos);
	float w = sin(r * 0.12 - TIME * 2.2) * 0.5 + 0.5;
	float w2 = sin(lpos.x * 0.05 + TIME * 1.3) * sin(lpos.y * 0.06 - TIME * 1.1);
	vec3 col = mix(deep.rgb, shallow.rgb, w * 0.5 + w2 * 0.25);
	col += vec3(0.25) * smoothstep(0.85, 1.0, w2);
	COLOR = vec4(col, COLOR.a);
}
